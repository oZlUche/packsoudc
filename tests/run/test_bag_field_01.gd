## BAG-FIELD-01（docs/collaboration/推进/发布/2026-12-23-内容第九批.md#bag-field-01）：实验匣、折页图囊、行愿袋、对开货囊。
## 每只包走一遍完整流程：摆好 → 自己走到新地点数步 → 办事 → 用过；摆错停着不数、换同种不重发、各自的边界、存读前后一致
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "bag_field_01"


## 开一局，棋盘清空，只在左上角放一只 [param bag_id]
static func _start(t: TestCase, tag: String, bag_id: StringName) -> Array:
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX + tag)
	var run := f.begin(c.chapter, NodeScreens._kit(c), 4)
	if run == null:
		t.check(false, "开局")
		return []
	f.pick_spawn(run.map.entry_ids[0])
	for bags in [false, true]:     # 先清内容物，再摘空包
		for raw in run.board.items().duplicate():
			if run.board.acts_as_bag((raw as ItemInstance).def) == bags:
				run.board.remove((raw as ItemInstance).uid)
	var bag := _bag(run, bag_id)
	t.not_null(bag, "放上 %s" % bag_id)
	return [f, run, bag, FieldBagModule.of(run)] if bag != null else []


static func _bag(run: RunState, id: StringName, at := Vector2i(0, 0), rot := 0) -> ItemInstance:
	var bag := ItemInstance.create(run.items.get_def(id))
	return bag if run.board.place(bag, at, rot) else null


static func _put(run: RunState, id: StringName, at: Vector2i, rot := 0, source := "search") -> ItemInstance:
	var it := ItemInstance.create(run.items.get_def(id))
	if not run.board.place(it, at, rot):
		return null
	run.record_source(it, source)
	return it


## 真走一步到一个没到过的地点（不管点上是什么：打架、开店都不处理，只要步子算数）
static func _walk(run: RunState, n: int) -> int:
	var done := 0
	for _i in n:
		var next := -1
		for id in run.map.neighbors(run.travel.current_id):
			if not run.travel.arrivals.has(id):
				next = id
				break
		if next < 0:
			break
		run.map.get_node(next).state = MapNode.State.VISITED     # 事不发生，只走路
		if not run.travel.step_to(next):
			break
		done += 1
	return done


static func _reload(run: RunState) -> RunState:
	return RunState.from_dict(run.to_dict(), run.chapter, run.items, run.enemies, run.sets)


static func run_data(t: TestCase) -> void:
	t.begin("BAG-FIELD-01 数据：四种三档、尺寸、档位、包池都有")
	var db: ItemDatabase = NodeScreens._content().items
	var size := {"lab_case": Vector2i(3, 2), "map_folder": Vector2i(3, 2), "prayer_pouch": Vector2i(2, 2), "twin_sack": Vector2i(3, 2)}
	var pool := load("res://data/bag_pools/standard.tres")
	var in_pool: Array = pool.entries.map(func(e): return String(e.bag))
	for kind in FieldBags.KINDS:
		for r in [2, 3, 4]:
			var id := "%s_%d" % [kind, r]
			var def := db.get_def(StringName(id))
			t.not_null(def, id)
			if def == null:
				continue
			t.check(def.is_bag and def.rarity == r and def.shape.size_rotated(0) == size[kind], "%s 是 %s 的包、档 %d" % [id, size[kind], r])
			t.eq(FieldBags.kind_of(def), kind, "%s 认得出是哪一种" % id)
			t.check(FieldBags.rule_line(def) != "" and not FieldBags.rule_line(def).contains("%d"), "%s 有一句规则" % id)
			t.eq(def.description, "", "%s 说明留空" % id)
			t.check(in_pool.has(id), "%s 进了包池" % id)
	for e in ["fire", "ice", "lightning"]:
		t.eq(FieldBags.element_of(db.get_def(StringName(e + "_crystal_high"))), "", "高阶晶石不能换元素：%s" % e)
	for id in [&"raw_amber", &"quartz_cluster", &"prism_crystal", &"earth_crystal"]:
		t.eq(FieldBags.element_of(db.get_def(id)), "", "特殊晶石不能换元素：%s" % id)


static func run_lab(t: TestCase) -> void:
	t.begin("BAG-FIELD-01 实验匣：上排两颗不同晶石、走够步数、换元素、同一颗不换第二次、次数按档")
	for tier in [2, 3, 4]:
		var got := _start(t, "_lab%d" % tier, StringName("lab_case_%d" % tier))
		if got.is_empty():
			return
		var run: RunState = got[1]
		var bag: ItemInstance = got[2]
		var m: FieldBagModule = got[3]
		var need: int = {2: 4, 3: 3, 4: 2}[tier]
		var a := _put(run, &"fire_crystal_low", Vector2i(0, 0), 1)
		t.not_null(a, "火晶石竖放在左列")
		t.eq(m.why(bag), "field.lab_layout", "只有一颗：摆法不对")
		_walk(run, 1)
		t.eq(m.steps.get("lab_case", 0), 0, "摆法不对：走了不数")
		var b := _put(run, &"ice_crystal_low", Vector2i(1, 0))
		t.not_null(b, "冰晶石横放在上排")
		t.eq(m.why(bag), "field.walk", "摆对了：还差步数")
		t.check(m.choices(bag).is_empty() and m.ready_uids().is_empty(), "步数不够：没有选项、不亮记号")
		run.stepped.emit(run.travel.current_id, &"wait")
		t.eq(m.steps_left(bag), need, "原地耗时不算步")
		_walk(run, 1)
		var back := int(run.travel.history[run.travel.history.size() - 2])
		run.travel.step_to(back)
		t.eq(m.steps_left(bag), need - 1, "走回头路不算新地点")
		# 拿走一颗：停着；放回来接着数
		run.board.remove(b.uid)
		_walk(run, 1)
		t.eq(m.steps_left(bag), need - 1, "摆法坏了：停着，不清零")
		run.board.place(b, Vector2i(1, 0))
		_walk(run, need - 1)
		t.eq(m.steps_left(bag), 0, "档 %d：走满 %d 个新地点" % [tier, need])
		t.eq(m.ready_uids(), [bag.uid] as Array[int], "亮记号")
		t.eq(m.choices(bag).size(), 2 if tier == 2 else 4, "蓝档只有没放的那种，紫金两种都能选")
		var node := run.travel.current_id
		t.check(not m.recolor(bag, a.uid, &"fire_crystal_low"), "换成自己：不行")
		t.check(m.recolor(bag, a.uid, &"lightning_crystal_low"), "火换雷")
		t.eq(a.def.id, &"lightning_crystal_low", "原来那颗换了元素、还是低阶")
		t.check(run.board.get_item(a.uid) == a and a.origin == Vector2i(0, 0), "还在原位")
		t.eq(run.board.items().size(), 3, "没多出一颗")
		if tier < 4:
			t.eq(m.why(bag), "field.used", "一趟一次")
			run.board.remove(a.uid)
			run.board.remove(b.uid)
			run.board.remove(bag.uid)
			var other := _bag(run, StringName("lab_case_%d" % tier))
			t.eq(m.uses_left(other), 0, "换一只同种的：次数不重发")
		else:
			t.eq(m.steps_left(bag), need, "金档第二次重新走")
			m.steps["lab_case"] = need
			t.eq(m.why(bag), "field.lab_elsewhere", "同一处不能用第二次")
			_walk(run, 1)
			t.check(m.choices(bag).all(func(c: Dictionary) -> bool: return not String(c["label"]).contains("把「%s」" % Names.of(a.def))), "换过的那颗不再列出")
			t.check(not m.recolor(bag, a.uid, &"fire_crystal_low"), "换过的不能再换")
			t.check(run.travel.current_id != node and m.recolor(bag, b.uid, &"fire_crystal_low"), "换个地点换另一颗")
			t.eq(m.uses_left(bag), 0, "两次用完")
		Support.cleanup(PREFIX + "_lab%d" % tier)


static func run_lab_layout(t: TestCase) -> void:
	t.begin("BAG-FIELD-01 实验匣：包转了向按自己的上排算；满下排、同元素、高阶、锁住的都不行")
	var got := _start(t, "_labl", &"lab_case_3")
	if got.is_empty():
		return
	var run: RunState = got[1]
	var bag: ItemInstance = got[2]
	var a := _put(run, &"fire_crystal", Vector2i(0, 0), 1)
	var b := _put(run, &"ice_crystal", Vector2i(1, 0))
	t.eq(FieldBags.layout_why(run.board, bag), "", "中阶晶石也算")
	var fill := _put(run, &"ration", Vector2i(1, 1))
	t.eq(FieldBags.layout_why(run.board, bag), "", "下排还空一格")
	var fill2 := _put(run, &"ration", Vector2i(2, 1))
	t.eq(FieldBags.layout_why(run.board, bag), "field.lab_layout", "下排满了：停")
	for it in [fill, fill2, b]:
		run.board.remove(it.uid)
	b = _put(run, &"fire_crystal_low", Vector2i(1, 0))
	t.eq(FieldBags.layout_why(run.board, bag), "field.lab_layout", "两颗都是火：不行")
	run.board.remove(b.uid)
	b = _put(run, &"ice_crystal_high", Vector2i(1, 0))
	t.eq(FieldBags.layout_why(run.board, bag), "field.lab_layout", "高阶的不收")
	run.board.remove(b.uid)
	b = _put(run, &"ice_crystal", Vector2i(1, 0))
	a.set_locked(true)
	t.check(FieldBags.lab_choices(run.board, bag).all(func(c: Dictionary) -> bool: return int(c["uid"]) == b.uid), "锁住的那颗不列出来")
	for it in [a, b, bag]:
		run.board.remove(it.uid)
	# 转 90°：包变 2 宽 3 高，本地上排是一整列
	a.set_locked(false)
	bag = _bag(run, &"lab_case_3", Vector2i(0, 0), 1)
	var row: Array[Vector2i] = []
	for y in 3:
		for x in 2:
			if bag.def.shape.untransform_point(Vector2i(x, y), 1).y == 0:
				row.append(Vector2i(x, y))
	t.eq(row.size(), 3, "转了向，本地上排还是三格")
	t.check(run.board.place(a, Vector2i(0, 0), 0), "横放一颗：压着上排一格")
	t.check(run.board.place(b, Vector2i(row[0].x, 1), 1), "竖放一颗在上排")
	t.eq(FieldBags.layout_why(run.board, bag), "", "转了向也认得出")
	Support.cleanup(PREFIX + "_labl")


static func run_map(t: TestCase) -> void:
	t.begin("BAG-FIELD-01 折页图囊：中列空着走路、看清岔路、按档看几条、没有岔路 / 都看得清写原因")
	for tier in [2, 3, 4]:
		var got := _start(t, "_map%d" % tier, StringName("map_folder_%d" % tier))
		if got.is_empty():
			return
		var run: RunState = got[1]
		var bag: ItemInstance = got[2]
		var m: FieldBagModule = got[3]
		var plug := _put(run, &"ration", Vector2i(1, 0))
		t.eq(FieldBags.layout_why(run.board, bag) == "", tier > 2, "中列占一格：蓝档停，紫金照走")
		var plug2 := _put(run, &"ration", Vector2i(1, 1))
		t.check(FieldBags.layout_why(run.board, bag) != "", "中列满了：都停")
		run.board.remove(plug.uid)
		run.board.remove(plug2.uid)
		var need := m.steps_left(bag)
		_walk(run, need)
		t.eq(m.steps_left(bag), 0, "走满 %d" % need)
		var f := m.fork()
		t.check(int(f["at"]) >= 0 and (f["ways"] as Array).size() >= 2, "前面有岔路")
		for id in f["ways"]:
			var n := run.map.get_node(id)
			n.type = &"search"
			n.content.erase("resolved_type")
		t.eq(m.why(bag), "field.map_known", "都看得清：写原因，不耗次数")
		t.eq(m.uses_left(bag), 2 if tier == 4 else 1, "次数还在")
		for id in (f["ways"] as Array).slice(0, 2):
			run.map.get_node(id).type = &"random"
		t.eq(m.choices(bag).size(), 2, "两条看不透的：各一个选择")
		var labels: Array = m.choices(bag).map(func(c: Dictionary) -> String: return c["label"])
		t.check(labels[0] != labels[1], "两个选择写得不一样")
		var pick := int((f["ways"] as Array)[0])
		t.check(m.look(bag, pick), "看清一条")
		var seen := run.map.get_node(pick)
		var type := NodeEvents.shown_type(seen)
		t.check(type != &"random", "变得看得清了")
		t.eq(MapNodeStyle.kind_key(seen), type, "地图上画成它的样子")
		t.check(not seen.is_visited(), "没替玩家走过去")
		t.check(String(seen.content.get("resolved_type", "")) == "" and not EnemyKit.has_enemy(seen.content), "只看类别：里面有什么没造也没说")
		t.eq(NodeTooltip.text_for(run, run.chapter, seen).split("\n")[0], MapNodeTypes.hint_of(type), "悬停写它是哪一类")
		t.eq(run.events.reveal(seen), type, "走上去还是同一种")
		if tier == 4:
			t.check(m.look(bag, int((f["ways"] as Array)[1])), "金档看第二条")
		t.eq(m.why(bag), "field.used", "用完了")
		t.not_null(_put(run, &"ration", Vector2i(1, 0)), "看过以后可以装满")
		Support.cleanup(PREFIX + "_map%d" % tier)
	var got2 := _start(t, "_mapn", &"map_folder_2")
	if got2.is_empty():
		return
	var run2: RunState = got2[1]
	for id in run2.map.node_ids():
		run2.travel.arrivals[id] = true
	(got2[3] as FieldBagModule).steps["map_folder"] = 3
	t.eq((got2[3] as FieldBagModule).tip_line(got2[2]), TipTone.dark(UiText.t("field.map_no_fork")), "没有岔路：写原因")
	Support.cleanup(PREFIX + "_mapn")


## 奉太阳神，站着的点当作一座没用过的神坛
static func _altar(run: RunState) -> StringName:
	run.faith_defs = FaithDef.load_all()
	run.faith_enabled = true
	run.faith_bless = true
	run.choose_starting_faith(&"sun")
	AltarModule.of(run).node = run.travel.current_id
	return run.active_faith_id()


## 地上放几件能赐福的不同道具
static func _blessables(run: RunState, god: StringName, n: int) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for id in run.items.all_ids():
		if out.size() >= n:
			break
		var def := run.items.get_def(id)
		if def == null or def.has_tag(&"food") or not Blessings.eligible(def) or Blessings.variant_of(run.items, id, god) == null:
			continue
		var it := ItemInstance.create(def)
		if run.storage.insert(it):
			out.append(it)
	return out


static func run_prayer(t: TestCase) -> void:
	t.begin("BAG-FIELD-01 行愿袋：带供品走路、神坛换看、原本那件也能选、占神坛那一次、没得换不收供品")
	for tier in [2, 3, 4]:
		var got := _start(t, "_pr%d" % tier, StringName("prayer_pouch_%d" % tier))
		if got.is_empty():
			return
		var run: RunState = got[1]
		var bag: ItemInstance = got[2]
		var m: FieldBagModule = got[3]
		var herb := _put(run, &"dried_herbs", Vector2i(0, 0))
		t.eq(FieldBags.layout_why(run.board, bag) == "", tier > 2, "草药：蓝档不收，紫金收")
		run.board.remove(herb.uid)
		var food := _put(run, &"ration", Vector2i(0, 0))
		var need := m.steps_left(bag)
		_walk(run, need)
		t.eq(m.steps_left(bag), 0, "走满 %d" % need)
		t.eq(m.why(bag), "field.prayer_no_altar", "不在神坛旁：写原因")
		var god := _altar(run)
		t.eq(god, &"sun", "奉着能赐福的神")
		t.eq(m.why(bag), "field.prayer_none", "没有别的可赐福：写原因")
		t.check(not m.offer(bag) and run.board.has_item(food.uid), "供品没收走")
		run.faith_bless = false
		_blessables(run, god, 5)
		t.eq(m.why(bag), "field.prayer_locked", "没到能赐福的档：绕不过去")
		run.faith_bless = true
		t.eq(m.why(bag), "", "可以献了")
		var original := Blessings.best_candidate(run.storage, run.items, god)
		t.check(m.offer(bag), "献上口粮")
		t.check(not run.board.has_item(food.uid), "口粮收走了")
		var opts := m.prayer_options()
		t.eq(opts.size(), 3 if tier == 4 else 2, "原本一件 + 换看 %d 件" % (2 if tier == 4 else 1))
		t.eq(opts[0], original.uid, "第一个是神坛原本会赐福的那件")
		t.check(not AltarModule.of(run).used.has(run.travel.current_id), "只是看：神坛的机会还在")
		var back := _reload(run)
		t.not_null(back, "存读")
		if back != null:
			var mb := FieldBagModule.of(back)
			t.eq(mb.prayer, m.prayer, "读档后换出来的选择还是那几件")
			t.eq(mb.uses, m.uses, "读档后次数不变")
			back.dispose()
		var said := [0]
		m.prayed.connect(func(_l: String): said[0] += 1)
		t.check(m.pray(opts[1]), "选换出来的那件")
		t.check(run.holder_of(opts[1]).get_item(opts[1]).def.is_blessed(), "它赐福了")
		t.check(not original.def.is_blessed(), "原本那件没动")
		t.eq(said[0], 1, "告诉神坛屏一次")
		t.check(not AltarModule.of(run).is_open(), "神坛这一次用掉了")
		t.check(not m.pray(opts[0]), "不能再选第二件")
		t.eq(m.uses_left(bag), 0, "一趟一次")
		Support.cleanup(PREFIX + "_pr%d" % tier)


static func _shop(run: RunState) -> ShopSession:
	for n: MapNode in run.map.nodes.values():
		if n.type == &"shop":
			var s := ShopSession.new(n, run.economy, run.items, run.wallet)
			s.home_board = run.board
			s.home_ground = run.storage
			run.events.current_shop = s
			run.events.shop_opened.emit(n, s)
			return s
	return null


static func run_twin(t: TestCase) -> void:
	t.begin("BAG-FIELD-01 对开货囊：左右各一件不同的货、成对卖补差价、不超上限、和封蜡不叠、只卖一件不补")
	for tier in [2, 3, 4]:
		var got := _start(t, "_tw%d" % tier, StringName("twin_sack_%d" % tier))
		if got.is_empty():
			return
		var run: RunState = got[1]
		var bag: ItemInstance = got[2]
		var m: FieldBagModule = got[3]
		var a := _put(run, &"fire_crystal", Vector2i(0, 0), 1)
		var b := _put(run, &"fire_crystal", Vector2i(2, 0), 1)
		t.eq(FieldBags.twin_pair(run.board, bag).size(), 0, "两件同一种：不算")
		run.board.remove(b.uid)
		b = _put(run, &"ice_crystal", Vector2i(2, 0), 1)
		t.eq(m.why(bag), "field.twin_no_shop", "不在店里：写原因")
		var mid := _put(run, &"ration", Vector2i(1, 0))
		t.eq(FieldBags.layout_why(run.board, bag) == "", tier > 2, "中列放一件：蓝档不行")
		run.board.remove(mid.uid)
		var shop := _shop(run)
		t.not_null(shop, "本图有店")
		if shop == null:
			continue
		run.item_sources[str(b.uid)]["source"] = "departure"
		t.eq(m.why(bag), "field.twin_goods", "开局带入的不算")
		run.item_sources[str(b.uid)]["source"] = "search"
		b.state[FieldBags.RECOLORED] = true
		t.eq(m.why(bag), "field.twin_goods", "换过元素的不算")
		b.state.erase(FieldBags.RECOLORED)
		KitModule.of(run).seals[str(b.uid)] = {"node": 1, "price": 10, "def": "ice_crystal", "pct": 10}
		t.eq(m.why(bag), "field.twin_sealed", "封过蜡的不能成对卖")
		KitModule.of(run).seals.clear()
		var sum := shop.sell_price_of(a.def, a) + shop.sell_price_of(b.def, b)
		var pct: int = {2: 20, 3: 25, 4: 30}[tier]
		var cap: int = {2: 40, 3: 80, 4: 160}[tier]
		t.eq(m.twin_bonus(bag), mini(cap, floori(sum * pct / 100.0)), "多得按档算、不超 %d" % cap)
		t.check(m.twin_bonus(bag) <= cap and m.twin_bonus(bag) > 0, "有得多")
		var bonus := m.twin_bonus(bag)
		t.check(m.put_pair(bag), "两件一起放上桌")
		t.check(shop.board.has_item(a.uid) and shop.board.has_item(b.uid), "都在桌上")
		# 只卖一件：不补、记录作废
		var before := run.wallet.balance
		shop.dealt.emit([], [a], 0, 0)
		t.eq(run.wallet.balance, before, "只卖了一件：不补")
		t.check(m.bundle.is_empty() and m.uses_left(bag) == 1, "不成对，次数还在")
		# 退回来重新放：真成交
		for it in [a, b]:
			shop.board.remove(it.uid)
		run.board.place(a, Vector2i(0, 0), 1)
		run.board.place(b, Vector2i(2, 0), 1)
		t.check(m.put_pair(bag), "再放一次")
		t.check(m.is_bundled(a) and KitModule.of(run).seal_why(a) != "", "放上桌的不能封蜡")
		shop.purse = maxi(shop.purse, 5000)
		shop.settle()
		before = run.wallet.balance
		var found := [0]
		shop.dealt.connect(func(_g: Array, _s: Array, _p: int, change: int): found[0] = change)
		t.check(shop.deal(), "成交")
		t.check(found[0] > 0, "店家找了钱")
		t.eq(run.wallet.balance, before + int(found[0]) + bonus, "找的钱之外多 %d" % bonus)
		t.eq(m.bundle_paid, bonus, "对账")
		t.eq(m.uses_left(bag), 0, "一趟一次")
		shop.dealt.emit([], [a, b], 0, 0)
		t.eq(m.bundle_paid, bonus, "同一对不补第二次")
		Support.cleanup(PREFIX + "_tw%d" % tier)


static func run_save(t: TestCase) -> void:
	t.begin("BAG-FIELD-01 存读：步数、次数、用过的地点都在；经过一次真的 JSON")
	var got := _start(t, "_sv", &"lab_case_4")
	if got.is_empty():
		return
	var run: RunState = got[1]
	var m: FieldBagModule = got[3]
	var a := _put(run, &"fire_crystal_low", Vector2i(0, 0), 1)
	_put(run, &"ice_crystal_low", Vector2i(1, 0))
	_walk(run, 2)
	m.recolor(got[2], a.uid, &"lightning_crystal_low")
	_walk(run, 1)
	var d: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	var back := RunState.from_dict(d, run.chapter, run.items, run.enemies, run.sets)
	t.not_null(back, "整局存读")
	if back != null:
		var mb := FieldBagModule.of(back)
		t.eq(mb.to_dict(), m.to_dict(), "账一字不差")
		var ab := back.board.get_item(a.uid)
		t.eq(ab.def.id, &"lightning_crystal_low", "换过的元素还在")
		t.check(ab.state.has(FieldBags.RECOLORED), "换过的记号还在")
		var before := mb.steps_left(mb.active("lab_case"))
		_walk(back, 1)
		t.eq(mb.steps_left(mb.active("lab_case")), before - 1, "读档后接着数，一步只数一次")
		back.dispose()
	Support.cleanup(PREFIX + "_sv")


## 背包面板：包上的记号、按钮；点记号展开选择，不替玩家做
static func frame_panel(t: TestCase, root: Window) -> void:
	t.begin("BAG-FIELD-01 界面：办得了亮记号、点它展开选择、办不了一颗灰的写原因")
	var got := _start(t, "_ui", &"lab_case_3")
	if got.is_empty():
		return
	var run: RunState = got[1]
	var bag: ItemInstance = got[2]
	var m: FieldBagModule = got[3]
	var a := _put(run, &"fire_crystal_low", Vector2i(0, 0), 1)
	_put(run, &"ice_crystal_low", Vector2i(1, 0))
	var panel = preload("res://ui/game/inventory_panel.gd").new()
	root.add_child(panel)
	panel.setup(run, ThemeDB.fallback_font)
	var acts: Array = panel.field_actions(bag)
	t.check(acts.size() == 1 and not acts[0].enabled and acts[0].reason == UiText.t("field.walk") % 3, "还差三步：一颗灰的")
	t.check(panel.board_view._bag_mark_uids().is_empty(), "没有记号")
	m.steps["lab_case"] = 3
	acts = panel.field_actions(bag)
	t.eq(acts.size(), 4, "四个选择四颗按钮")
	t.eq(panel.board_view._bag_mark_uids(), [bag.uid], "亮记号")
	t.check(panel.field_actions(a).is_empty(), "别的东西没有这些按钮")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = panel.board_view.bag_mark_rect(bag.uid).get_center()
	panel.board_view._gui_input(click)
	t.eq(m.uses_left(bag), 1, "点记号只展开，不替玩家选")
	t.check(panel.tip.is_pinned(), "说明窗钉住了")
	acts[0].run.call()
	t.eq(m.uses_left(bag), 0, "点了选择才办")
	t.check(panel.board_view._bag_mark_uids().is_empty(), "记号灭了")
	t.check(ItemTooltip.describe(bag, run.board).contains("任选两种放在上排"), "说明里有规则")
	panel.queue_free()
	Support.cleanup(PREFIX + "_ui")
