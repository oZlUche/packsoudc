## BOSS-STAY-01 打赢首领以后可以暂不撤离：留在图上接着走，走回首领那一格再撤；读档不丢；山径能往下走；教程照旧直接撤离
extends RefCounted

const Link := preload("res://tests/run/test_link_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "user://test_boss_stay"
const S := GameFlow.Screen


## 三个点一条线，人站在首领那儿，刚打赢（直接判赢，不模拟）、战利品还没收
static func _won(t: TestCase) -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	t.eq(NodeTrial.enter(f, {"kind": "core"}), "", "站到首领跟前")
	var r := f.run
	t.eq(f.screen, S.PREBATTLE, "是一场仗")
	t.check(r.events.smite_pending_battle() and r.boss_cleared, "打赢了")
	f._flush()
	while f.screen == S.BATTLE:
		f.resume()
	return f


static func _done(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_stay(t: TestCase) -> void:
	t.begin("BOSS-STAY-01 · 收完战利品问一句；暂不撤离回地图，走开、读档都不自己撤离；走回来再问，撤离照打赢首领结算")
	var f := _won(t)
	t.eq(f.screen, S.LOOT, "先看战利品")
	var left: int = (f.run.pending_loot.items()[0] as ItemInstance).uid
	t.check(f.hide_overlay(), "收起")
	t.eq([f.screen, f.run.is_over()], [S.BOSS_LEAVE, false], "问撤不撤")
	t.eq([f.hide_overlay(), f.screen], [false, S.BOSS_LEAVE], "选了才走")
	t.check(f.run.storage.has_item(left), "没拿的留在地上")
	t.check(f.continue_run(), "这时退出再进")
	t.eq(f.screen, S.BOSS_LEAVE, "还问")
	t.check(f.stay_after_boss(), "暂不撤离")
	t.eq([f.screen, f.run.is_over()], [S.MAP, false], "回到地图")
	t.check(not f.run.extract_after_boss(), "选了留下，不会自己撤离")
	t.check(f.can_reopen() and f.reopen_node() and f.screen == S.BOSS_LEAVE, "站着不动也能再打开")
	f.stay_after_boss()
	t.check(f.step_to(NodeTrial.SPAWN), "走开")
	Support.settle(f)
	t.eq([f.screen, f.can_reopen(), f.run.extract_after_boss()], [S.MAP, false, false], "别处撤不了")
	t.check(f.continue_run(), "读档")
	t.eq([f.screen, f.run.boss_stay], [S.MAP, RunState.BossStay.AWAY], "还留在图上")
	t.check(f.step_to(NodeTrial.TARGET), "走回首领那儿")
	t.eq(f.screen, S.BOSS_LEAVE, "又问一次")
	t.check(f.leave_after_boss(), "撤离")
	t.eq([f.screen, f.result.is_extracted(), f.result.reason, f.result.boss_cleared], [S.RESULT, true, &"boss", true], "照打赢首领结算")
	_done(f)


static func run_other_exit(t: TestCase) -> void:
	t.begin("BOSS-STAY-01 · 留下以后，别的撤离点照样能走；教程、规则关掉的照旧")
	var f := _won(t)
	f.hide_overlay()
	f.stay_after_boss()
	f.run.wallet.balance = 999
	t.check(f.step_to(NodeTrial.EXIT), "走到撤离点")
	t.check(f.screen == S.RESULT or f.extract() or f.choose_event(0), "撤离")
	t.eq([f.result.is_extracted(), f.result.boss_cleared], [true, true], "算撤离，也算打赢首领")
	_done(f)
	var g := _won(t)
	g.run.chapter.hidden_by_unlock = &"any"     # 【构造】当作教程
	g.hide_overlay()
	t.eq(g.screen, S.RESULT, "教程：收起直接结算")
	_done(g)


static func run_link(t: TestCase) -> void:
	t.begin("BOSS-STAY-01 · 能接着走下一张图的，在那一屏也能选；摆进去的退回来，走回来还能选下一张图")
	var c := Link._content()
	var f := Link._flow(t, c)
	var core := f.run.map.node_ids().filter(func(id: int) -> bool: return f.run.map.get_node(id).type == &"core")[0] as int
	f.run.travel.current_id = core
	f.run.map.get_node(core).state = MapNode.State.VISITED
	Link._win(f)
	t.eq(f.screen, S.LINK, "问接着走")
	var it := ItemInstance.create(f.items.get_def(&"round_shield"))
	f.run.cart.bed.try_add(it, true)
	t.check(f.stay_after_boss(), "暂不撤离")
	t.eq([f.screen, f.run.cart], [S.MAP, null], "回到地图")
	t.check(f.run.board.has_item(it.uid) or f.run.storage.has_item(it.uid), "摆进去的退回来")
	var g := Link._reload(f, c)
	t.eq(g.screen, S.MAP, "读档还在图上")
	t.check(g.run.board.has_item(it.uid) or g.run.storage.has_item(it.uid), "东西也在")
	t.check(g.reopen_node() and g.screen == S.LINK, "再打开还是那一屏")
	t.eq(g.take_link(g.link_targets()[0]), "", "接着走")
	t.eq(g.run.boss_stay, RunState.BossStay.ASK, "新图从头算")
	Support.cleanup(Link.PREFIX)


static func run_ridge(t: TestCase) -> void:
	t.begin("BOSS-STAY-01 · 雷鸣山径：留下来就能往下走，走得到撤离点")
	var c := Link._content()
	var ch: ChapterDef = GameFlow.load_chapters().filter(func(x: ChapterDef) -> bool: return x.id == &"thunder_ridge")[0]
	var r := RunState.start(ch, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs, [], null, [], c.difficulties[0], {}, &"small")
	r.pick_spawn(r.map.entry_ids[0])
	r.boss_cleared = true
	for id in r.map.node_ids():
		if r.map.get_node(id).type == &"core":
			r.travel.current_id = id
	t.eq(r.travel.available_moves().size(), 0, "本来走不下去")
	t.check(r.stay_after_boss(), "留下")
	t.check(r.travel.available_moves().size() > 0, "能往下走")
	t.check(MapNavigator.distance_map(r.map, r.travel.current_id).keys().any(func(id: int) -> bool: return r.map.get_node(id).type == &"extract"), "走得到撤离点")
