## HUNTER-04：赶羊的、收拾的人 —— 各占猎手池一份，没抽到的局一步不变；不追人，撞上了先说话。
## 说话、绕开、打一场各走完；第四只羊够得着；收走的和车上一致，读档不变
extends RefCounted

const Hunt := preload("res://tests/run/test_ridge_hunter_01.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "hunter_04"
const SEEDS := 240


static func _start(run_seed: int, chapter: StringName = &"free_mode", bare := false) -> RunState:
	var c := TestSupport.load_content(String(chapter), ["hunter_defs", "buffs"])
	if bare:
		for id in ErrandHunter.WHO:
			c.enemies._enemies.erase(id)
	var s := RunState.start(c.chapter, run_seed, c.items, c.enemies, c.sets, [&"bag_leather", &"bag_leather", &"warhammer"] as Array[StringName],
		{}, [] as Array[StringName], null, [], Hunt._diff(), c.hunter_defs, &"small")
	if s == null:
		return null
	s.buff_defs = c.buffs
	s.pick_spawn(s.map.entry_ids[0])
	if s.hunters != null and not s.hunters.has_spawned:
		s.hunters.spawn()
	return s


## 一局里唯一的那只猎手换成 [param who]，站在离人三步开外
static func _with(who: StringName, run_seed := 3, chapter: StringName = &"free_mode") -> RunState:
	var s := _start(run_seed, chapter)
	var h := s.hunters.hunters[0]
	s.hunters.hunters = [h] as Array[Hunter]
	h.errand = {}
	h.cart = null
	ErrandHunter.begin(s.hunters, h, who)
	return s


static func _one(s: RunState) -> Hunter:
	return s.hunters.hunters[0]


## 走到他那个点上（只挪人），说上话
static func _meet(s: RunState) -> EventDef:
	s.travel.current_id = _one(s).node_id
	_one(s).errand.erase("met")
	s.hunters.check_engagement()
	return s.events.pending_event()


static func _choose(s: RunState, key: String, name := "") -> bool:
	var ev := s.events.pending_event()
	for i in ev.options.size():
		if ev.options[i].label == (UiText.t(key) if name == "" else UiText.t(key) % [name, ErrandHunter.PRICE]):
			return s.events.choose(i)
	return false


static func _turn(s: RunState) -> void:
	s.hunters.on_player_step()


static func _names(list: Array) -> Array:
	var out := list.map(func(i: ItemInstance) -> String: return "%s#%d" % [i.def.id, i.uid])
	out.sort()
	return out


static func _reload(s: RunState) -> RunState:
	var out := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), s.chapter, s.items, s.enemies, s.sets)
	out.buff_defs = s.buff_defs
	out.difficulty = s.difficulty
	out.hunter_defs = s.hunter_defs
	out.install_modules()
	return out


static func run_share(t: TestCase) -> void:
	t.begin("HUNTER-04 · 各占猎手池一份（十二分之一），一局最多一名；没抽到的局猎手一模一样；固定地图、教学没有")
	var got := {}
	var many := 0
	var changed: Array = []
	for run_seed in range(1, SEEDS + 1):
		var state := _start(run_seed)
		var there := state.hunters.hunters.filter(func(h: Hunter) -> bool: return h.is_errand())
		many = maxi(many, there.size())
		if not there.is_empty():
			got[there[0].local] = int(got.get(there[0].local, 0)) + 1
		elif run_seed <= 40:
			var plain := _start(run_seed, &"free_mode", true)
			if JSON.stringify(plain.hunters.to_dict()) != JSON.stringify(state.hunters.to_dict()):
				changed.append(run_seed)
			plain.dispose()
		state.dispose()
	t.eq([many, changed], [1, []], "一局最多一名；没抽到就不变")
	for who in ErrandHunter.WHO:
		t.check(absf(float(got.get(who, 0)) / SEEDS - 1.0 / 12.0) < 0.05, "%s %d / %d" % [who, got.get(who, 0), SEEDS])
	var s := _start(1)
	var fixed := TestSupport.on_map(s.chapter, "one_search")
	var was := s.chapter
	t.check(ErrandHunter.allowed(s), "平常的局有")
	s.chapter = fixed
	t.check(not ErrandHunter.allowed(s), "固定地图没有")
	s.chapter = was
	s.dispose()


static func run_herd_walks(t: TestCase) -> void:
	t.begin("HUNTER-04 · 羊群每两步挪一个点，不站首领和撤离点；挤过去多 1 点，别处不变，所以路堵不死")
	for run_seed in [3, 4, 5]:
		var s := _with(ErrandHunter.SHEPHERD, run_seed)
		var h := _one(s)
		s.hunters.metric = MapMetric.new(s.map)
		var at: Array = [h.node_id]
		for i in 12:
			_turn(s)
			at.append(h.node_id)
			t.check(not s.map.get_node(h.node_id).type in [&"core", &"extract"], "站得住")
		for i in range(1, at.size()):
			t.eq(at[i] != at[i - 1], i % 2 == 0, "第 %d 步" % i)
		var beside: int = s.map.neighbors(h.node_id)[0]
		s.travel.current_id = beside
		var into := MapNavigator.resolve_step(s.map, beside, h.node_id)
		var with_herd := s.travel.cost_of(into)
		var bare := s.travel.least_cost_of(into)
		h.alive = false
		t.eq([with_herd - bare, s.travel.cost_of(into)], [1, bare], "多一点，没有羊就不多")
		s.dispose()


static func run_buy(t: TestCase) -> void:
	t.begin("HUNTER-04 · 赶羊的：撞上先说话；买羊毛呢、奶酪各 15 金，买完接着说；走开不打；离开再回来又能说")
	var s := _with(ErrandHunter.SHEPHERD)
	s.wallet.earn(100 - s.wallet.balance, &"t")
	t.check(_meet(s) != null and _choose(s, "errand.buy", "羊毛呢"), "买羊毛呢")
	t.check(s.hunters.check_engagement() and _choose(s, "errand.buy", "羊奶酪"), "接着买奶酪")
	t.eq([s.wallet.balance, s.storage.items().map(func(i: ItemInstance) -> StringName: return i.def.id)], [70, [&"wool_cloth", &"sheep_cheese"]], "花 30，两件在脚下")
	s.hunters.check_engagement()
	t.eq(s.events.pending_event().options.filter(func(o: EventOption) -> bool: return o.label.begins_with("买")).size(), 0, "一样只有一份")
	t.check(_choose(s, "errand.leave") and not s.hunters.check_engagement() and s.events.last_battle.is_empty(), "走开：站着不再问，没打")
	s.travel.current_id = s.map.entry_ids[0]
	_turn(s)
	t.check(_meet(s) != null, "再碰上又能说")
	s.dispose()


static func run_sheep(t: TestCase) -> void:
	t.begin("HUNTER-04 · 第四只羊：放在没去过的普通搜索点，走得到、回得来；还给他 60 金，猎手绕着羊群走")
	var found := 0
	for run_seed in range(1, 41):
		var state := _with(ErrandHunter.SHEPHERD, run_seed)
		_meet(state)
		var from := state.travel.current_id
		if _choose(state, "errand.find"):
			found += 1
			var him := _one(state)
			var at := int(him.errand["sheep"])
			var steps := state.hunters.metric.steps(from, at) + state.hunters.metric.steps(at, him.node_id)
			t.check(steps < 1 << 20 and state.map.get_node(at).type == &"search" and not state.map.get_node(at).is_visited() and ErrandHunter.labels(state).has(at), "种子 %d：%d 步来回" % [run_seed, steps])
		state.dispose()
	t.check(found >= 30, "40 局里 %d 局有得找" % found)
	var s := _with(ErrandHunter.SHEPHERD)
	var h := _one(s)
	_meet(s)
	_choose(s, "errand.find")
	var spot := int(h.errand["sheep"])
	var home := h.node_id
	for i in 4:
		_turn(s)
	t.eq(h.node_id, home, "他在原地等")
	s = _reload(s)
	h = _one(s)
	t.eq([int(h.errand["sheep"]), h.node_id], [spot, home], "读档不变")
	_meet(s)
	t.eq(s.events.option_state(0)["ok"], false, "没带来就还不了")
	_choose(s, "errand.leave")
	NodeStorageModule.of(s)._on_arrived(spot, true)
	t.check(s.storage.items().any(func(i: ItemInstance) -> bool: return i.def.id == &"lost_sheep"), "到了那儿羊在地上")
	var coins := s.wallet.balance
	s.travel.current_id = s.map.entry_ids[0]
	_meet(s)
	t.check(_choose(s, "errand.give"), "还给他")
	t.eq([s.wallet.balance - coins, s.storage.item_count()], [60, 0], "60 金，羊归他")
	var other := Hunter.new()
	other.def_id = &"hunter_1"
	other.uid = 99
	s.hunters.hunters.append(other)
	var near := s.map.neighbors(home)
	var afraid := true
	for id in near:
		other.node_id = id
		afraid = afraid and not s.hunters.allowed_moves(other).any(func(n: int) -> bool: return n == home or near.has(n))
	t.check(afraid, "别的猎手不走近")
	s.dispose()


static func run_one_way(t: TestCase) -> void:
	t.begin("HUNTER-04 · 雷鸣山径：两位都在前头；羊在前头，他赶到羊再前头等")
	for run_seed in range(1, 11):
		for who in ErrandHunter.WHO:
			var s := _with(who, run_seed, &"thunder_ridge")
			var h := _one(s)
			t.check(s.hunters.metric.steps(s.travel.current_id, h.node_id) < 1 << 20, "种子 %d 碰得上" % run_seed)
			if who == ErrandHunter.SHEPHERD:
				_meet(s)
				var from := s.travel.current_id
				if _choose(s, "errand.find"):
					var at := int(h.errand["sheep"])
					t.check(s.hunters.metric.steps(from, at) < 1 << 20 and s.hunters.metric.steps(at, h.node_id) < 1 << 20, "种子 %d 先到羊再到他" % run_seed)
			s.dispose()


static func run_cart(t: TestCase) -> void:
	t.begin("HUNTER-04 · 收拾的人：打赢以后隔 3 步收走地上没捡的，委托的不动；车上就是收走的，读档不变")
	var s := _with(ErrandHunter.TENDER)
	var h := _one(s)
	var site: int = s.map.neighbors(s.travel.current_id)[0]
	var left: Array = []
	for id in [&"knife", &"round_shield", &"bandage", &"rescue_parcel"]:
		left.append(ItemInstance.create(s.items.get_def(id), 0))
	s.leave_on_node(site, left)
	s.hunters._on_battle(s.map.get_node(site), null, false)
	t.eq((h.errand["jobs"] as Array).size(), 0, "输了不来")
	s.hunters._on_battle(s.map.get_node(site), null, true)
	_turn(s)
	_turn(s)
	t.eq([h.cart.item_count(), NodeStorageModule.of(s).stored_at(site).size()], [0, 4], "两步还没到")
	s = _reload(s)
	h = _one(s)
	_turn(s)
	t.eq([h.node_id, _names(h.cart.items()), _names(NodeStorageModule.of(s).stored_at(site))], [site, _names(left.slice(0, 3)), _names(left.slice(3))], "第三步到，收走三件")
	var again := _reload(s)
	t.eq(JSON.stringify(again.hunters.to_dict()), JSON.stringify(s.hunters.to_dict()), "读档不变")
	again.dispose()
	s.hunters._on_battle(s.map.get_node(s.travel.current_id), null, true)
	for i in 5:
		_turn(s)
	t.check(h.node_id != s.travel.current_id and (h.errand["jobs"] as Array).size() == 1, "人还站在那儿，他就等着")
	s.dispose()


static func run_swap(t: TestCase) -> void:
	t.begin("HUNTER-04 · 换东西：你的至少值他的八成；换完两边对得上；锁着的不能换")
	var s := _with(ErrandHunter.TENDER)
	var h := _one(s)
	s.travel.current_id = h.node_id
	var his := ItemInstance.create(s.items.get_def(&"bandage"), 0)
	h.cart.try_add(his)
	s.board.remove(s.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"warhammer")[0].uid)
	var mine := ItemInstance.create(s.items.get_def(&"round_shield"), 0)     # 战锤太长，上不了他的车
	t.check(s.board.try_add(mine), "背包里有一面圆盾")
	var wrong: Array = []
	for a: StringName in [&"round_shield", &"bandage", &"warhammer", &"knife", &"steel_broadsword", &"leather_armor", &"salve"]:
		for b: StringName in [&"round_shield", &"bandage", &"warhammer", &"knife", &"steel_broadsword", &"leather_armor", &"salve"]:
			var x := ItemInstance.create(s.items.get_def(a), 0)
			var y := ItemInstance.create(s.items.get_def(b), 0)
			if (ErrandHunter.swap_why(s, h, x, y) != "cheap") != (ErrandHunter.worth(s, y) * 100 >= ErrandHunter.worth(s, x) * 80):
				wrong.append([a, b])
	t.eq(wrong, [], "够八成就换，不够就不换")
	t.check(ErrandHunter.cart_here(s) == h and ErrandHunter.swap(s, h, his.uid, mine.uid), "换成了")
	t.eq([_names(h.cart.items()), s.board.has_item(mine.uid), s.board.has_item(his.uid) or s.storage.has_item(his.uid)], [_names([mine]), false, true], "一件换一件")
	t.check(not ErrandHunter.swap(s, h, his.uid, mine.uid), "换过的不能再换一次")
	s.dispose()


static func run_pile(t: TestCase) -> void:
	t.begin("HUNTER-04 · 车装不下就走，堆在免费撤离点旁边，按原价三成卖；读档不变")
	var s := _with(ErrandHunter.TENDER)
	var h := _one(s)
	var site: int = s.map.neighbors(s.travel.current_id)[0]
	var lots: Array = []
	for i in 7:
		lots.append(ItemInstance.create(s.items.get_def(&"leather_armor"), 0))
	s.leave_on_node(site, lots)
	var said: Array = []
	s.hunters.told.connect(func(k: String) -> void: said.append(k))
	s.hunters._on_battle(s.map.get_node(site), null, true)
	for i in 3:
		_turn(s)
	var at := ErrandHunter.pile_node(h)
	t.eq([h.alive, said, h.cart.item_count() + NodeStorageModule.of(s).stored_at(site).size()], [false, ["errand.left"], 7], "走了，一件没少")
	t.check(at >= 0 and s.map.neighbors(at).any(func(id: int) -> bool: return s.map.get_node(id).type == &"extract"), "在撤离点旁边")
	s = _reload(s)
	h = _one(s)
	t.check(ErrandHunter.labels(s).has(at), "图上标着")
	s.travel.current_id = at
	var inst: ItemInstance = h.cart.items()[0]
	var full := ShopSession.price_for(inst.def, s.economy)
	t.eq(ErrandHunter.pile_price(s, inst), maxi(1, roundi(full * 0.3)), "三成")
	s.wallet.earn(200, &"t")
	var coins := s.wallet.balance
	t.check(ErrandHunter.cart_here(s) == h and ErrandHunter.buy(s, h, inst.uid), "买得下")
	t.eq(coins - s.wallet.balance, maxi(1, roundi(full * 0.3)), "花的就是写的")
	s.wallet.spend(s.wallet.balance, &"t")
	t.check(not ErrandHunter.buy(s, h, (h.cart.items()[0] as ItemInstance).uid), "没钱买不了")
	s.dispose()


static func run_fights(t: TestCase) -> void:
	t.begin("HUNTER-04 · 动手：赶羊的掉三份羊毛呢，商店贵一成；收拾的人穿着车上的甲和盾，打赢车上的全归你，这一局倒下不留包裹")
	var s := _with(ErrandHunter.SHEPHERD)
	s.player_baseline = CombatantBaseline.with_hp(90000)
	_meet(s)
	t.check(_choose(s, "errand.fight"), "打")
	t.eq([_one(s).alive, s.pending_loot.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"wool_cloth").size() >= 3], [false, true], "赢了，三份")
	t.check(is_equal_approx(s.buff_context().shop_price_mult, 1.1), "贵一成")
	t.eq(String(s.events.last_battle["content"]["enemy"]), "toll_shepherd", "打的是他")
	s.dispose()
	s = _with(ErrandHunter.TENDER)
	s.player_baseline = CombatantBaseline.with_hp(90000)
	var h := _one(s)
	var on_cart: Array = []
	for id in [&"round_shield", &"leather_armor", &"bandage"]:
		on_cart.append(ItemInstance.create(s.items.get_def(id), 0))
		h.cart.try_add(on_cart[-1])
	var content := s.hunters.build_content(h, s.current_node())
	var worn := EnemyKit.entries_of(content).map(func(e: Variant) -> String: return str(e))
	t.check(worn.any(func(e: String) -> bool: return e.contains("round_shield")) and worn.any(func(e: String) -> bool: return e.contains("leather_armor")), "%s" % [worn])
	_meet(s)
	t.check(_choose(s, "errand.fight"), "打")
	var got := _names(s.pending_loot.items())
	t.check(_names(on_cart).all(func(n: String) -> bool: return got.has(n)), "车上的都在：%s" % [got])
	t.eq([h.alive, int(s.tally.get(ErrandHunter.NO_PARCEL, 0)), s.hunters.last_fought], [false, 1, &"grave_tender"], "记下了，说的是他自己的话")
	s.dispose()


static func run_nudge(t: TestCase) -> void:
	t.begin("HUNTER-04 · 背着羊：每走一步把挨着的一件往外拱一格；没地方拱、锁着的不动；不碰没羊的背包")
	var s := _with(ErrandHunter.SHEPHERD)
	var before := JSON.stringify(s.board.to_dict())
	t.check(ErrandHunter.nudge(s) == null and JSON.stringify(s.board.to_dict()) == before, "没有羊")
	var box := GridInventory.new(Vector2i(6, 4), 0, false)
	s.board = box
	var sheep := ItemInstance.create(s.items.get_def(&"lost_sheep"), 0)
	var knife := ItemInstance.create(s.items.get_def(&"bandage"), 0)
	box.place(sheep, Vector2i(0, 0), 0)
	box.place(knife, Vector2i(2, 0), 0)
	t.eq([ErrandHunter.nudge(s), knife.origin], [knife, Vector2i(3, 0)], "拱开一格")
	t.eq([ErrandHunter.nudge(s), knife.origin], [null, Vector2i(3, 0)], "不挨着就不动")
	s.dispose()
