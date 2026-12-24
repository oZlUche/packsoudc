## EVENT-MORE-03 老图上的六件新事：六则每个选项各走一遍；写给以后的变化用完就没；罐笼和小路不把人送到出不去的地方；
## 读档不重来；没抽到的局地图一个字不变；山径的柴火和回话隔局兑现
extends RefCounted

const PREFIX := "user://event_more_03"
const M4 := preload("res://tests/run/test_map04_events.gd")
const O := preload("res://core/run/old_map_events.gd")
const RUINS := &"free_mode"
const HOURGLASS := &"clockwork_hourglass"
const RIDGE := &"thunder_ridge"
const MINE := &"sunken_mine"
const FORD := &"frozen_ford"
const WOOD := &"tangled_wood"


#region 工具
static func _flow() -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	for id: StringName in O.BY_MAP:
		f.meta.grant_unlock(StringName("main:%s" % id))
	f.skip_prologue()
	f.hunter_defs = {}
	return f


## 开一局真的图；[param share] = 这则事件露面的机会
static func _begin(f: GameFlow, chapter: StringName, share: float, p_seed: int = 7) -> RunState:
	NodeTrial.leave(f)
	var c := f.chapter_of(chapter)
	var was := c.old_event_share
	var sky := c.sky_event_share
	c.sky_event_share = 0.0     # NIGHT-EVENT-01 也顶普通事件
	var hands := c.hands_share
	var later := c.later_share
	c.hands_share = 0.0     # HANDS-01 先占普通事件点，这里只看老图这一则
	c.later_share = 0.0     # LATER-01 也换普通事件点
	c.old_event_share = share
	var run := f.begin(c, f.loadout_of(&"standard"), p_seed, [] as Array[int], null, [], null, &"", 0, c.map_source.resolve(p_seed, &"").entry_ids[0])
	c.old_event_share = was
	c.sky_event_share = sky
	c.hands_share = hands
	c.later_share = later
	var lv := LevelModule.of(run)
	while lv != null and lv.pending() > 0:
		lv.pick(0)
	return run


static func _placed(run: RunState) -> Array:
	return run.map.node_ids().filter(func(id: int) -> bool: return String(run.map.get_node(id).content.get("event", "")) == String(O.BY_MAP[run.chapter.id]))


## 站到放着它的那个点上，把它弹出来
static func _stand(run: RunState) -> int:
	var at: int = _placed(run)[0]
	run.travel.current_id = at
	run.travel.history.append(at)
	run.events.set_pending(run.map.get_node(at), run.events.def_by_id(O.BY_MAP[run.chapter.id]), &"event")
	return at


static func _try(t: TestCase, f: GameFlow, i: int) -> void:
	var why: String = run_why(f.run, i)
	t.check(f.choose_event(i), "第 %d 项选得了 %s" % [i, why])


static func run_why(run: RunState, i: int) -> String:
	return String(run.events.option_state(i).get("why", ""))


static func _ground(run: RunState) -> Array:
	return run.storage.items().map(func(i: ItemInstance) -> StringName: return i.def.id)


static func _count(run: RunState, id: StringName) -> int:
	return run.storage.items().reduce(func(a: int, x: ItemInstance) -> int: return a + (maxi(1, x.stack_count()) if x.def.id == id else 0), 0)


static func _has(run: RunState, id: StringName) -> bool:
	return BuffModule.of(run).has(id)


static func _reload(f: GameFlow) -> RunState:
	f.save()
	f.continue_run()
	return f.run


static func _done(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
#endregion


static func run_content(t: TestCase) -> void:
	t.begin("EVENT-MORE-03 · 中英文齐，没有剩下的占位符；每则三项")
	var f := _flow()
	for chapter: StringName in O.BY_MAP:
		var run := _begin(f, chapter, 1.0)
		t.eq(_placed(run).size(), 1, "%s：正好一处" % chapter)
		_stand(run)
		var def := run.events.pending_event()
		t.eq([def.options.size(), def.titles.has("en"), def.texts.has("en")], [3, true, true], String(def.id))
		for i in 3:
			for lang in ["", "en"]:
				var text := M4._label(run, i, lang)
				t.check(text != "" and not text.contains("{"), "选项：%s" % text)
	for id in [O.NOD, O.SCREW, O.SOCKS, O.NAME, O.GATE]:
		var def: RunBuffDef = f.buff_defs[id]
		t.check(def.descriptions.has("en"), "%s 有英文" % id)
	_done(f)


static func run_place(t: TestCase) -> void:
	t.begin("EVENT-MORE-03 · 抽到的局只改一个点、走得到；没抽到的局地图一个字不变；份额大致对")
	var f := _flow()
	for chapter: StringName in O.BY_MAP:
		var hit := 0
		for s in range(1, 13):
			var off := _begin(f, chapter, 0.0, s).map.to_dict()
			t.check(not (off["layout_meta"] as Dictionary).has(O.KEY) if off.has("layout_meta") else true, "没抽到：图里没多东西")
			var run := _begin(f, chapter, f.chapter_of(chapter).old_event_share, s)
			var at := _placed(run)
			var now := run.map.to_dict()
			if at.is_empty():
				t.eq(JSON.stringify(now), JSON.stringify(off), "%s %d：没抽到，一个字不变" % [chapter, s])
				continue
			hit += 1
			var differ := range((now["nodes"] as Array).size()).filter(func(i: int) -> bool: return JSON.stringify(now["nodes"][i]) != JSON.stringify(off["nodes"][i]))
			t.eq([at.size(), differ.size() <= 1, JSON.stringify(now["edges"]) == JSON.stringify(off["edges"])], [1, true, true], "%s %d：只动那一个点" % [chapter, s])
			t.check(MapGenerator.reachable_from(run.map, [run.travel.current_id] as Array[int]).has(at[0]), "走得到")
		t.check(hit >= 1 and hit <= 9, "%s：十二局里露面 %d 局" % [chapter, hit])
	_done(f)


static func run_ways_out(t: TestCase) -> void:
	t.begin("EVENT-MORE-03 · 罐笼和小路：每一个能送人的点，落脚处都走得到撤离点、不是首领以外的死路；冰桥两头真的没桥")
	var f := _flow()
	for s in range(1, 21):
		var mine := _begin(f, MINE, 1.0, s)
		var wood_ok := 0
		for id in mine.map.node_ids():
			var to := O.down_from(mine.map, id)
			if to >= 0:
				t.check(O.row_of(mine.map, to) == O.row_of(mine.map, id) + 1 and O.has_way_out(mine.map, to), "矿井 %d：%d → %d" % [s, id, to])
		if not _placed(mine).is_empty():
			t.check(O.down_from(mine.map, _placed(mine)[0]) >= 0, "矿井 %d：放的地方一定下得去" % s)
		var wood := _begin(f, WOOD, 1.0, s)
		for id in wood.map.node_ids():
			var to := O.glade_after(wood.map, id)
			if to >= 0:
				wood_ok += 1
				t.check(O.row_of(wood.map, to) != O.row_of(wood.map, id) and O.has_way_out(wood.map, to), "林海 %d：%d → %d" % [s, id, to])
		t.check(wood_ok > 0, "林海 %d：有小路可走" % s)
		if not _placed(wood).is_empty():
			t.check(O.glade_after(wood.map, _placed(wood)[0]) >= 0, "林海 %d：放的地方一定走得通" % s)
		var ford := _begin(f, FORD, 1.0, s)
		var gap := O.bridge_gap(ford.map, ford.map.entry_ids[0])
		if not gap.is_empty():
			t.check(not ford.map.neighbors(gap[0]).has(gap[1]) and O.row_of(ford.map, gap[0]) == O.row_of(ford.map, gap[1]), "渡口 %d：两岸对着、原来没桥" % s)
	_done(f)


static func run_mirror(t: TestCase) -> void:
	t.begin("EVENT-MORE-03 · 走廊尽头：跟着走不花钟、镜子换银锭、点头救一次")
	var f := _flow()
	var run := _begin(f, RUINS, 1.0)
	var at := _stand(run)
	var clock := run.travel.clock.total
	_try(t, f, 0)
	t.check(run.travel.current_id != at and run.map.neighbors(at).has(run.travel.current_id), "到了相邻的点")
	t.eq(run.travel.clock.total, clock, "不花行动钟")
	run = _begin(f, RUINS, 1.0)
	_stand(run)
	_try(t, f, 1)
	t.eq(_count(run, &"silver_ingot"), 1, "银锭 ×1")
	run = _begin(f, RUINS, 1.0)
	_stand(run)
	_try(t, f, 2)
	t.check(_has(run, O.NOD), "点过头了")
	run = _reload(f)
	t.check(_has(run, O.NOD) and run.events.pending_event() == null, "读档还在，事件不重来")
	_done(f)


## 真打一场；返回 [体力扣了几点, 有几次回到这么多血]
static func _fight(f: GameFlow, buff: StringName, items: String, enemy: String, strength: int) -> Dictionary:
	NodeTrial.enter(f, {"kind": "battle", "id": enemy, "items": items, "strength": strength})
	var run := f.run
	if buff != &"":
		BuffModule.of(run).grant(buff)
	var vit := run.vitality.current
	f.start_battle()
	var r := f.last_payload.get("result") as BattleResult
	var won := bool(f.last_payload.get("won", false))
	f.resume()
	if f.screen == GameFlow.Screen.RANSOM:
		f.refuse_ransom()     # 不求饶：照原来那样扣体力
	return {"run": run, "won": won, "spent": vit - run.vitality.current, "r": r}


static func _low(r: BattleResult) -> bool:
	return r.log.any(func(e: BattleEvent) -> bool:
		return e.name == BattleEvent.RESOURCE_CHANGED and e.side == 0 and e.get_name(&"key") == &"hp" and e.get_int(&"current") * 100 <= e.get_int(&"max") * 20)


static func run_later(t: TestCase) -> void:
	t.begin("EVENT-MORE-03 · 写给以后的只生效该生效的次数：点头一次、名字一次、螺丝只快机关")
	var f := _flow()
	var plain := _fight(f, &"", "bag_leather", "flame_wolf", 60)
	t.check(not plain["won"], "空着手打不过")
	var nod := _fight(f, O.NOD, "bag_leather", "flame_wolf", 60)
	t.check(not nod["won"] and _low(nod["r"]), "输了，也跌破过两成")
	var heals := (nod["r"] as BattleResult).log.filter(func(e: BattleEvent) -> bool:
		return e.name == BattleEvent.RESOURCE_CHANGED and e.side == 0 and e.get_name(&"key") == &"hp" and e.get_int(&"delta") >= 25)
	t.eq(heals.size(), 1, "只回了一次")
	t.check(not _has(nod["run"], O.NOD), "用掉了")
	var name_ := _fight(f, O.NAME, "bag_leather", "flame_wolf", 60)
	t.eq(int(name_["spent"]), int(plain["spent"]) - 1, "输了少扣一点（平时 %d）" % plain["spent"])
	t.check(not _has(name_["run"], O.NAME), "只管一次")
	t.eq(O.spare_loss(name_["run"], 2), 2, "用掉以后照原数扣")
	var win := _fight(f, O.NAME, "bag_leather,shortsword,shortsword,round_shield", "ember_wisp", 0)
	t.check(win["won"] and _has(win["run"], O.NAME), "赢了不算用掉")
	for id: StringName in [&"flame_wolf", &"clockwork_sentry", &"arc_coil"]:
		var foe := CombatantSpec.new()
		O.before_battle(win["run"], foe, id)
		t.eq(int(foe.axes.get(&"attack_speed", 0)), 0, "没装螺丝：%s 不变" % id)
		BuffModule.of(win["run"]).grant(O.SCREW)
		O.before_battle(win["run"], foe, id)
		t.eq(int(foe.axes.get(&"attack_speed", 0)), 0 if id == &"flame_wolf" else O.FAST, "装了螺丝：%s" % id)
		BuffModule.of(win["run"]).remove(O.SCREW)
	_done(f)


static func run_hourglass(t: TestCase) -> void:
	t.begin("EVENT-MORE-03 · 多出来的一颗螺丝：钟多三点、齿轮两个、花一点也得齿轮两个再挑一件稀有零件；读档还是那三件")
	var f := _flow()
	var run := _begin(f, HOURGLASS, 1.0)
	var limit := CountdownModule.of(run).limit()
	_stand(run)
	_try(t, f, 0)
	t.eq(CountdownModule.of(run).limit(), limit + 3, "多三点")
	t.check(_has(run, O.SCREW), "机关快一点")
	run = _reload(f)
	t.eq([CountdownModule.of(run).limit(), _has(run, O.SCREW)], [limit + 3, true], "读档还在")
	run = _begin(f, HOURGLASS, 1.0)
	_stand(run)
	_try(t, f, 1)
	t.eq(_count(run, &"brass_gear"), 2, "齿轮 ×2")
	run = _begin(f, HOURGLASS, 1.0)
	_stand(run)
	var clock := run.travel.clock.total
	_try(t, f, 2)
	t.eq(run.travel.clock.total - clock, 1, "花一点")
	t.eq(_count(run, &"brass_gear"), 2, "再拆一遍也有齿轮 ×2")
	t.eq(run.events.pending_event().id, &"event_hourglass_spare_pick", "接着挑")
	var look := func(r: RunState) -> Array: return range(3).map(func(i: int) -> String: return M4._label(r, i))
	var three: Array = look.call(run)
	t.check(three[0] != three[1] and three[1] != three[2] and three[0] != three[2], "三件不一样：%s" % [three])
	run = _reload(f)
	t.eq(look.call(run), three, "读档还是这三件")
	var before := _ground(run)
	_try(t, f, 1)
	var got := _ground(run)
	t.eq(got.size(), before.size() + 1, "拿到一件")
	var def := f.items.get_def(got[-1])
	t.check(def.rarity == 2 and def.tags.has(&"component") and def.tags.has(&"clockwork"), "稀有的机关零件：%s" % def.id)
	_done(f)


## 从 [param at] 往上走一步能到的点
static func _above(run: RunState) -> int:
	for id in run.map.neighbors(run.travel.current_id):
		if O.row_of(run.map, id) > O.row_of(run.map, run.travel.current_id) and run.map.get_node(id).type != &"core":
			return id
	return -1


static func run_hut(t: TestCase) -> void:
	t.begin("EVENT-MORE-03 · 最后一间屋：袜子只数往上的三步；添过柴下次一定在，只管一次；写过字下次看得到回话，只看一次")
	var f := _flow()
	var run := _begin(f, RIDGE, 1.0)
	_stand(run)
	_try(t, f, 0)
	t.eq(O.sock_steps(run), 3, "三步")
	var m := BuffModule.of(run)
	m.tick(false)
	t.eq(O.sock_steps(run), 3, "横着走、等着都不算")
	for left in [2, 1, 0]:
		m.tick(true)
		t.eq(O.sock_steps(run), left, "往上走一步少一步")
	# 真走一步：上去才少
	run = _begin(f, RIDGE, 0.0)
	BuffModule.of(run).grant(O.SOCKS)
	run.travel.wait(1)
	t.eq(O.sock_steps(run), 3, "原地等不算")
	var up := _above(run)
	t.check(up >= 0, "上面有路")
	t.check(f.step_to(up), "走上去")
	t.eq(O.sock_steps(run), 2, "少一步")
	t.check(O.shrugs_cloud(run, true) and not O.shrugs_cloud(run, false), "这一步不怕雷云，待着照样怕")
	# 添柴
	run = _begin(f, RIDGE, 1.0)
	_stand(run)
	t.check(not f.choose_event(1), "没有木头添不了")
	run.storage.insert(ItemInstance.create(run.items.get_def(&"hardwood_plank")))
	run.vitality.spend(1, &"test")
	var vit := run.vitality.current
	_try(t, f, 1)
	t.eq([_count(run, &"hardwood_plank"), run.vitality.current - vit, f.meta.flag(O.FIRE)], [0, 1, 1], "交了木头，体力 +1，记下了")
	run = _begin(f, RIDGE, 0.0, 8)
	t.eq([_placed(run).size(), f.meta.flag(O.FIRE)], [1, 0], "下次一定还在，只管这一次")
	for s in range(9, 21):
		f.meta.set_flag(O.FIRE, 1)
		t.eq(_placed(_begin(f, RIDGE, 0.0, s)).size(), 1, "说好还在就一定在：种子 %d" % s)
	t.eq(_placed(_begin(f, RIDGE, 0.0, 9)).size(), 0, "再下一次照常掷")
	# 写字
	run = _begin(f, RIDGE, 1.0)
	_stand(run)
	_try(t, f, 2)
	t.eq([f.meta.flag(O.NOTE), _ground(run).size()], [1, 0], "记下了，别的什么也没有")
	run = _begin(f, RIDGE, 1.0, 10)
	t.check(String(O.words(run)["old_reply"]) != "", "纸上多一句：%s" % O.words(run)["old_reply"])
	_stand(run)
	_try(t, f, 0)
	t.eq(f.meta.flag(O.NOTE), 0, "看过了")
	t.eq(String(O.words(_begin(f, RIDGE, 1.0, 11))["old_reply"]), "", "再下一次没有新回话")
	_done(f)


static func run_mine(t: TestCase) -> void:
	t.begin("EVENT-MORE-03 · 不是这一层：指过的那层「？」都写着是什么、和真翻开的一样；名单；罐笼往下一层不花钟")
	var f := _flow()
	var run: RunState = null
	for s in range(1, 9):
		run = _begin(f, MINE, 1.0, s)
		if not _placed(run).is_empty() and O.deepest_unknown(run.map) >= 0:
			break
	var row := O.deepest_unknown(run.map)
	_stand(run)
	_try(t, f, 0)
	var signs := O.signs(run)
	t.check(not signs.is_empty(), "最深一层有字")
	run = _reload(f)
	t.eq(O.signs(run), signs, "读档还是一样的字")
	for id: int in signs:
		t.eq(O.row_of(run.map, id), row, "就是那一层")
	run = _begin(f, MINE, 1.0)
	_stand(run)
	_try(t, f, 1)
	t.check(_has(run, O.NAME), "名字划掉了")
	run = _begin(f, MINE, 1.0)
	var at := _stand(run)
	var clock := run.travel.clock.total
	_try(t, f, 2)
	t.eq([O.row_of(run.map, run.travel.current_id), run.travel.clock.total], [O.row_of(run.map, at) + 1, clock], "往下一层，不花钟")
	t.check(O.has_way_out(run.map, run.travel.current_id), "出得去")
	_done(f)


static func run_ford(t: TestCase) -> void:
	t.begin("EVENT-MORE-03 · 对岸的人招手：稀有换一级寒意；要绳子，多一座走得过去的桥、读档还在；不理他什么都没有")
	var f := _flow()
	var run := _begin(f, FORD, 1.0)
	_stand(run)
	var cold := ChillModule.of(run)
	var level := cold.level
	_try(t, f, 0)
	t.eq(cold.level, level + 1, "寒意升一级")
	t.eq(_ground(run).map(func(id: StringName) -> int: return f.items.get_def(id).rarity), [2], "一件稀有")
	run = _begin(f, FORD, 1.0)
	var at := _stand(run)
	t.check(not f.choose_event(1), "没有绳子扔不了")
	run.storage.insert(ItemInstance.create(run.items.get_def(&"rope_coil")))
	var gap := O.bridge_gap(run.map, at)
	_try(t, f, 1)
	t.eq(_count(run, &"rope_coil"), 1, "绳子还是你的")
	t.check(run.map.neighbors(gap[0]).has(gap[1]) and run.map.neighbors(gap[1]).has(gap[0]), "两头都连上了")
	run = _reload(f)
	t.check(run.map.neighbors(gap[0]).has(gap[1]), "读档桥还在")
	run.travel.current_id = gap[0]
	t.check(run.travel.step_to(gap[1]), "走得过去")
	run = _begin(f, FORD, 1.0)
	_stand(run)
	_try(t, f, 2)
	t.eq([_ground(run).size(), ChillModule.of(run).level], [0, level], "什么都没有")
	_done(f)


static func run_wood(t: TestCase) -> void:
	t.begin("EVENT-MORE-03 · 借过：收两格或给草药、跨过去长两格、修门以后隔一次长一次")
	var f := _flow()
	var run := _begin(f, WOOD, 1.0)
	_stand(run)
	_try(t, f, 0)
	t.eq(_count(run, O.HERB), 2, "没有根须：草药 ×2")
	run = _begin(f, WOOD, 1.0)
	_stand(run)
	t.eq(RootModule.of(run).sprout(3), 3, "先长三格")
	_try(t, f, 0)
	t.eq([run.board.root_cells().size(), _count(run, O.HERB)], [1, 0], "收掉两格，不给草药")
	run = _begin(f, WOOD, 1.0)
	var at := _stand(run)
	_try(t, f, 1)
	t.eq(run.board.root_cells().size(), 2, "长两格")
	t.check(O.row_of(run.map, run.travel.current_id) != O.row_of(run.map, at) and O.has_way_out(run.map, run.travel.current_id), "到了下一块空地，出得去")
	var grown := []
	for mended in [false, true]:
		run = _begin(f, WOOD, 1.0)
		_stand(run)
		var clock := run.travel.clock.total
		if mended:
			_try(t, f, 2)
			t.eq(run.travel.clock.total - clock, 1, "花一点")
		var roots := RootModule.of(run)
		for i in roots.rule.steps_per_root * 4:
			roots._on_walking(MoveIntent.step(run.travel.current_id, run.travel.current_id, 1))
		grown.append(run.board.root_cells().size())
	t.eq(grown, [4, 2], "修好门：长得慢一半")
	_done(f)

