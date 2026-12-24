## EXTRACT-01 顺路的货车、信号烟：每张图各搭一次车、车厢装卸、会丢的列得出来、到点开走、不开下一档难度；
## 信号烟等人、猎手逼近、打赢接着等、走开作废、点不着的地方；没遇到时逐种子不变；存读；商店与配方
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const Support := preload("res://tests/run/flow_support.gd")
const H := preload("res://tests/run/test_hunters.gd")
const PREFIX := "extract_01"
const MAPS := ["free_mode", "clockwork_hourglass", "thunder_ridge", "sunken_mine", "frozen_ford", "tangled_wood"]


static func _start(c: TestSupport.Content, map: String, seed_: int, on := true) -> RunState:
	var r := RunState.start(load("res://data/chapters/%s.tres" % map) as ChapterDef, seed_, c.items, c.enemies, c.sets, [] as Array[StringName], {},
		[] as Array[StringName], CS._character(c, &"marcus"))
	r.library_enabled = true
	r.store_enabled = true
	r.ways_out = on
	r.events.smoke_shop = on
	r.pick_spawn(r.map.entry_ids[0])
	return r


static func _rolls(seed_: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("road_wagon:%d" % seed_)
	return rng.randi_range(0, 99) < RoadWagon.CHANCE


## 有货车的一局（只开掷得中的种子）
static func with_wagon(c: TestSupport.Content, map: String) -> RunState:
	for i in range(1, 60):
		if _rolls(i):
			var r := _start(c, map, i)
			if not r.wagon.is_empty():
				return r
			r.dispose()
	return null


static func _copy(r: RunState) -> RunState:
	return RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, r.items, r.enemies, r.sets)


## 【构造】人直接站到点上，这个点的事已经了结
static func stand(r: RunState, id: int) -> void:
	r.events.pending = {}
	r.travel.current_id = id
	r.map.get_node(id).state = MapNode.State.VISITED


static func clear(r: RunState) -> void:
	for i in MineCart.unpack(r.board):
		pass
	r.board.remove_roots(r.board.root_cells())


static func put(r: RunState, id: StringName, at: Vector2i) -> ItemInstance:
	var it := ItemInstance.create(r.items.get_def(id))
	return it if r.board.place(it, at, 0) else null


static func run_offer(t: TestCase) -> void:
	t.begin("EXTRACT-01 · 货车停在哪：没掷中的局和关着时一样；停的是普通休息点，商队不同局，后面的特殊点避开它")
	var c := CS._content()
	for i in [2, 3, 4, 5, 6, 7, 8]:
		if _rolls(i):
			continue
		var a := _start(c, "free_mode", i, false)
		var b := _start(c, "free_mode", i)
		var da := a.to_dict()
		var db := b.to_dict()
		db.erase("ways_out")
		for d: Dictionary in [da, db]:
			d.erase("run_id")
		t.eq(JSON.stringify(db), JSON.stringify(da), "种子 %d 没掷中，一字不变" % i)
		a.dispose()
		b.dispose()
	for map: String in MAPS:
		var r := with_wagon(c, map)
		t.not_null(r, "%s 遇得到货车" % map)
		if r == null:
			continue
		var n := r.map.get_node(r.wagon.node)
		t.check(NodeEvents.effective_type(n) == &"rest" and not n.is_visited() and not CaravanStop.ordinary(n), "%s 停在休息点，别的特殊点不再用它" % map)
		t.check(not r.map.node_ids().any(func(id: int) -> bool: return r.map.get_node(id).content.has("caravan_until")), "同局没有商队")
		t.eq(RoadWagon.left(r), floori(CountdownModule.of(r).limit() * 0.6) - CountdownModule.of(r).spent(), "停到六成")
		if HunterSystem.has_one_way_roads(r.map):
			t.check(CloudStation.row_of(n) * 2 < CloudStation.row_count(r), "雷鸣山径停在半山以下")
		r.dispose()


static func run_ride(t: TestCase) -> void:
	t.begin("EXTRACT-01 · 每张图搭一次：只带走装上的，包和包里的一起走，其余算丢")
	var c := CS._content()
	for map: String in MAPS:
		var r := with_wagon(c, map)
		if r == null:
			continue
		r.hunters = null
		t.check(not RoadWagon.can_board(r), "没走到不能搭")
		stand(r, r.wagon.node)
		clear(r)
		var bag := put(r, &"bag_small", Vector2i.ZERO)
		var dagger := put(r, &"knife", Vector2i.ZERO)
		var far := put(r, &"bag_small", Vector2i(3, 0))
		var ore := put(r, &"iron_ore", Vector2i(3, 0))
		t.check(bag != null and dagger != null and far != null and ore != null, "摆好")
		var coins := r.wallet.balance
		r.cart = WagonBed.open(r)
		t.check(InventoryService.transfer_auto(r.board, bag.uid, r.cart.bed), "包带着里面的一起上车")
		t.check(r.cart.bed.has_item(dagger.uid) and r.cart.bed.bag_of(dagger.uid) == bag.uid, "短刀还在包里")
		var lost := RoadWagon.left_behind(r)
		t.eq(lost.map(func(i: ItemInstance) -> int: return i.uid).filter(func(u: int) -> bool: return u in [far.uid, ore.uid]).size(), 2, "没装的列得出来")
		t.check(RoadWagon.worth(lost) >= ItemValue.of_instance(ore), "写得出合计")
		t.check(RoadWagon.depart(r) and r.is_over() and r.end_reason == RoadWagon.REASON, "%s 走了" % map)
		var res := RunResult.settle(r)
		t.check(res.is_extracted() and res.balance == coins, "算成功撤离，不收钱")
		t.eq(res.carried.map(func(i: ItemInstance) -> int: return i.uid), [bag.uid, dagger.uid], "只带走装上的")
		t.eq([res.destinations[ore.uid].target, res.destinations[far.uid].target], ["lost", "lost"], "其余算丢")
		t.check(not res.boss_cleared, "不算击败首领")
		r.dispose()


static func run_bed(t: TestCase) -> void:
	t.begin("EXTRACT-01 · 车厢：4×4 摆满就满；锁着的、借来的不行；收起、存档都退回原处；到点开走")
	var c := CS._content()
	var r := with_wagon(c, "free_mode")
	r.hunters = null
	stand(r, r.wagon.node)
	clear(r)
	var bag := put(r, &"bag_small", Vector2i.ZERO)
	var a := put(r, &"knife", Vector2i.ZERO)
	r.cart = WagonBed.open(r)
	a.set_locked(true)
	t.eq([r.cart.why_not(a), r.cart.why_not(bag)], ["kept", "kept"], "锁着的不行，装着它的包也不行")
	a.set_locked(false)
	a.state["role_loan"] = true
	t.eq(r.cart.why_not(a), "borrowed", "借来的不行")
	a.state.erase("role_loan")
	var home := [bag.origin, a.origin]
	InventoryService.transfer_auto(r.board, bag.uid, r.cart.bed)
	t.check(a in r._owned_now() and bag in r._owned_now(), "车上的还算手上的")
	var back := _copy(r)
	t.check(back.cart == null and back.board.has_item(bag.uid) and back.board.bag_of(a.uid) == bag.uid, "装到一半存档：读回来连包带东西都在背包里")
	t.eq(back.wagon, r.wagon, "货车存得住")
	back.dispose()
	t.eq(r.cart.unload(), 0, "收起")
	t.check(r.board.has_item(a.uid) and [bag.origin, a.origin] == home, "各回原处")
	var n := 0
	while r.cart.bed.try_add(ItemInstance.create(r.items.get_def(&"signal_smoke"))):
		n += 1
	t.eq(n, 16, "一格一件最多 16 件")
	r.cart = null
	t.check(RoadWagon.can_board(r), "还在")
	r.travel.clock.spend(RoadWagon.left(r))
	t.check(not RoadWagon.can_board(r) and not RoadWagon.visible_to_player(r), "倒计时过六成就开走")
	r.dispose()


static func _flow(t: TestCase, c: TestSupport.Content, hunters: bool) -> GameFlow:
	var f := Support.flow(c, PREFIX)
	var dd: DifficultyDef = null
	if hunters:
		var defs := H._copy_defs(c.hunter_defs)
		var def: HunterDef = defs[H._first_def(c).id]
		def.sense_range = 0.0
		def.engage_range = 0.0
		def.territory_radius = 1.0
		f.hunter_defs = defs
		dd = H._difficulty([def.id] as Array[StringName])
		f.difficulties = [dd] as Array[DifficultyDef]
	var r := f.begin(c.chapter, null, 5, [] as Array[int], c.characters[0], [], dd, &"", 0, -1, 0)
	t.not_null(r, "开局")
	if r.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(r.map.entry_ids[0])
	Support.settle(f)
	return f


## 【构造】临走前算成契约局，只看点数记没记，前面的走法不受影响
static func _as_pact(r: RunState) -> void:
	r.difficulty = Pact.compose(Pact.legacy(3))


## 走过、没有事、离首领够远的一个普通点；[param hunter] 站到离它 [param gap] 步
static func _camp(r: RunState) -> int:
	for id in r.map.node_ids():
		var n := r.map.get_node(id)
		if n.type == &"search" and not SignalSmoke.near_core(r, id):
			return id
	return -1


static func _smoke(t: TestCase, f: GameFlow) -> int:
	var id := _camp(f.run)
	stand(f.run, id)
	clear(f.run)
	put(f.run, &"bag_small", Vector2i.ZERO)
	t.not_null(put(f.run, &"signal_smoke", Vector2i.ZERO), "带着信号烟")
	return id


static func _content() -> TestSupport.Content:
	var c := TestSupport.load_content("free_mode", ["characters", "events", "loadouts", "hunter_defs", "difficulties", "buffs", "meta_rules"])
	for who in ErrandHunter.WHO:     # HUNTER-04：这里要的是会追人的
		c.enemies._enemies.erase(who)
	return c


static func run_smoke_quiet(t: TestCase) -> void:
	t.begin("EXTRACT-01 · 信号烟：没有猎手等 6 点就走，东西全带走；首领附近、时间不够、没走过的点点不着")
	var f := _flow(t, _content(), false)
	var r := f.run
	r.hunters = null
	_smoke(t, f)
	var p := SignalSmoke.preview(r)
	t.eq([p["shown"], p["why"], p["wait"]], [true, "", 6], "能点，等 6")
	var id := r.travel.current_id
	for core in r.map.node_ids():
		if NodeEvents.effective_type(r.map.get_node(core)) == &"core":
			for near in r.map.neighbors(core):
				if NodeEvents.effective_type(r.map.get_node(near)) != &"extract":
					stand(r, near)
					t.eq(SignalSmoke.preview(r)["why"], "core", "首领旁边点不着")
					t.check(not SignalSmoke.light(r), "点了也没用")
					break
			break
	stand(r, id)
	var cd := CountdownModule.of(r)
	var total := r.travel.clock.total
	r.travel.clock.total = total + cd.left() - 6
	t.eq(SignalSmoke.preview(r)["why"], "time", "时间不够")
	r.travel.clock.total = total
	r.map.get_node(id).state = MapNode.State.UNVISITED
	t.check(not SignalSmoke.preview(r)["shown"], "没走过的点不给键")
	r.map.get_node(id).state = MapNode.State.VISITED
	var count := r.board.item_count()
	t.check(f.light_smoke(), "点着")
	t.check(r.is_over() and r.end_reason == SignalSmoke.REASON and f.screen == GameFlow.Screen.RESULT, "等满就走，进结算")
	t.eq(r.travel.clock.total - total, 6, "倒计时走了 6")
	t.check(f.result.is_extracted() and f.result.carried.size() == count - 1, "除了烟全带走")
	f.run.dispose()
	Support.cleanup(PREFIX)


static func run_smoke_hunters(t: TestCase) -> void:
	t.begin("EXTRACT-01 · 信号烟：猎手一点走一步、追上就打，打赢接着等；走开作废；货车不记最高点数")
	var c := _content()
	var f := _flow(t, c, true)
	var r := f.run
	r.player_baseline = CombatantBaseline.with_hp(100000)
	var id := _smoke(t, f)
	if not r.hunters.has_spawned:
		r.hunters.spawn()
	var h: Hunter = r.hunters.alive()[0]
	for other in r.hunters.alive():
		other.cooldown = 0 if other == h else 999
	for at in r.map.node_ids():     # 【构造】放到两步外，领地只有它脚下
		if int(r.hunters.distance_to_player(h)) != 2 and r.hunters.metric.steps(at, id) == 2:
			h.node_id = at
	h.territory = [h.node_id] as Array[int]
	h.cooldown = 0
	h.sensed = false
	t.eq(SignalSmoke.preview(r)["wait"], 4, "有猎手等 4")
	t.check(SignalSmoke.light(r), "点着")
	t.check(h.sensed, "猎手立刻知道")
	t.check(not f.can_reopen(), "等的时候不能搜")
	r.vitality.spend(1, &"test")
	t.eq(FieldRest.preview(r)["reason"], &"busy", "也不能休整")
	var back := _copy(r)
	t.eq(back.smoke, r.smoke, "存得住")
	back.dispose()
	f.wait_smoke()
	t.eq([h.node_id, int(r.smoke["left"])], [id, 2], "两点走两步，追上了")
	t.eq(f.screen, GameFlow.Screen.EVENT, "先过猎手的事件屏")
	t.eq(f.wait_smoke(), 0, "没打完不能接着等")
	r.events.choose(0)
	f.resume()
	var guard := 0
	while f.screen != GameFlow.Screen.MAP and not r.is_over() and guard < 12:
		Support.settle_one(f)
		guard += 1
	t.check(not h.alive and SignalSmoke.can_wait(r), "打赢了，还在原地，能接着等")
	_as_pact(r)
	f.wait_smoke()
	t.check(r.is_over() and f.result != null and f.result.is_extracted(), "等满离开")
	t.eq(f.meta.pact_best, Pact.points(Pact.legacy(3)), "信号烟和普通撤离一样记最高点数（466）")
	r.dispose()

	f = _flow(t, c, true)
	r = f.run
	_smoke(t, f)
	r.hunters.hunters.clear()
	r.hunters.has_spawned = true
	SignalSmoke.light(r)
	r.step_to(r.travel.available_moves()[0])
	t.check(int(r.smoke["left"]) == -1 and not SignalSmoke.burning(r) and SignalSmoke.carried(r) == null, "走开作废，烟也没了")
	put(r, &"signal_smoke", Vector2i(1, 0))
	t.check(not SignalSmoke.preview(r)["shown"], "一趟只能点一次")
	r.dispose()

	f = _flow(t, c, true)
	r = f.run
	r.hunters.hunters.clear()
	r.hunters.has_spawned = true
	var stop := _camp(r)
	r.wagon = {"node": stop, "until": 999, "seen": true}     # 【构造】车停在脚下
	stand(r, stop)
	t.check(f.open_wagon() and f.screen == GameFlow.Screen.WAGON, "打开车厢")
	_as_pact(r)
	t.eq(f.leave_by_wagon(), "", "空车也能走")
	t.check(f.screen == GameFlow.Screen.RESULT and f.result.is_extracted() and f.meta.extractions == 1, "算成功撤离")
	t.eq(f.meta.pact_best, 0, "搭车不记最高点数（466）")
	t.check(f.backfill_difficulty_unlocks().is_empty(), "补发也不给")
	r.dispose()
	Support.cleanup(PREFIX)


static func run_sources(t: TestCase) -> void:
	t.begin("EXTRACT-01 · 信号烟从哪来：商店偶尔多一支、没掷中的店货架不变；铁匠铺木 1 布 1 加 25 金；别处不出")
	var c := CS._content()
	var def := c.items.get_def(&"signal_smoke")
	t.check(def.cell_count() == 1 and ItemWeight.of(def) == 1 and def.rarity == 2 and def.description == "", "1×1，重 1，稀有")
	t.check(not c.items.ids().has(&"signal_smoke"), "不进随机来源")
	var rules := load("res://data/economy_rules/standard.tres") as EconomyRules
	var hits := 0
	for i in 200:
		var shelves := []
		for on in [false, true]:
			var n := MapNode.new()
			n.id = 1
			n.type = &"shop"
			n.content_seed = 1000 + i
			var s := ShopSession.new(n, rules, c.items, Wallet.new(100), 0.5, 1.0, null, false, Callable(), 0, on)
			shelves.append(s.board.items().map(func(x: ItemInstance) -> Array: return [x.def.id, x.origin, x.rotation]))
		if shelves[0] != shelves[1]:
			hits += 1
			var rest: Array = shelves[1].filter(func(x: Array) -> bool: return x[0] != &"signal_smoke")
			t.check(rest == shelves[0], "只多了一支烟，别的货不动")
	t.check(hits >= 15 and hits <= 45, "200 家店里 %d 家有" % hits)
	var recipe := load("res://data/smith_recipes/smith_signal_smoke.tres") as SmithRecipeDef
	t.eq([recipe.output, recipe.funds, recipe.material_slots.map(func(m: Dictionary) -> String: return String(m["material"]))], [&"signal_smoke", 25, ["wood", "cloth"]], "配方")


static func run_note(t: TestCase) -> void:
	t.begin("EXTRACT-01 · 写明从撤离点离开的联合委托不算，别的不受影响")
	t.check(JointNotes.needs_exit({"joint": "lit_way_home"}) and not JointNotes.needs_exit({"joint": "split_lamp"}) and not JointNotes.needs_exit({}), "只有「归途亮灯」")
