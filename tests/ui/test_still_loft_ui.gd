## HIDDEN-02 停摆夹层：正式准备页出发 → 搜完入口点 → 进夹层 → 二选一 → 出口回大图 → 回营图鉴 → 第二局不搜也认得
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")


static func frame_loft(t: TestCase, root: Window) -> void:
	t.begin("HIDDEN-02 · 从准备页走到夹层：拨钟一趟、拿零件一趟，回营记进图鉴，下一局直接认出入口")
	for mode in ["clock", "cabinet"]:
		var game = Setup._game(root, "loft")
		_trip(t, game, mode)
		game.free()
		S.cleanup("loft")


static func depart(t: TestCase, game, value: int) -> RunState:
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"clockwork_hourglass":
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.choose_difficulty(0)
	s.set_run_seed(value)
	if s.needs_spawn():
		s.pick_spawn(s.preview().entry_ids()[0])
	t.check(S.depart(s), "出发")
	S.skip_opening_pick(game.base(), game.flow.run)
	return game.flow.run


## 走到入口（途中的事都打发掉），再回到地图
static func reach(t: TestCase, game, r: RunState) -> void:
	r.player_baseline = CombatantBaseline.with_hp(100000)
	var path := LockedStore._path(r, r.travel.current_id, [r.loft.node], [])
	for id in path.slice(1):
		t.check(game.flow.step_to(id), "走到 %d" % id)
		S.settle(game.flow)
	game.base()._drop_level_pick()
	game.base().close_rules()


## 棋子的走动和落地动画当场走完
static func _still(m) -> void:
	m.close_level_pick()
	m.close_rules()
	m._view._hop.clear()
	m._view.finish_land()
	m._sync_loft()


static func _press(box: StillLoftBox, key: String) -> void:
	(box.find_child(key, true, false) as Button).pressed.emit()


static func _trip(t: TestCase, game, mode: String) -> void:
	var f: GameFlow = game.flow
	var r: RunState = null
	for v in range(1, 40):
		r = depart(t, game, v)
		if not r.loft.is_empty():
			print("loft seed ", v, " ", r.loft)
			break
		f.run.dispose()
		f.new_run()
	if r.loft.is_empty():
		t.check(false, "找到有夹层的一局")
		return
	var door: int = r.loft.node
	t.check(not r.loft.found and StillLoftBox.label(r, door) == "", "没搜之前没有记号")
	reach(t, game, r)
	r = f.run
	var m = game.base()
	t.eq([r.travel.current_id, r.loft.found, f.screen], [door, true, GameFlow.Screen.MAP], "搜完：认出入口、回到地图")
	_still(m)
	m._sync_station()
	t.check(m._view.store_labels.has(door), "地图上多一个记号")
	t.check(StillLoftBox.label(r, door, true).contains("齿印"), "浮窗写线索")
	t.check(m.loft_do(&"enter") and m.loft_box() != null, "进去，窗开着")
	_press(m.loft_box(), "Spot1")
	var other := "Spot3" if mode == "clock" else "Spot2"
	_press(m.loft_box(), "Spot2" if mode == "clock" else "Spot3")
	t.check(f.save_and_quit() and f.continue_run(), "在里面存退、续玩")
	r = f.run
	m = game.base()
	_still(m)
	t.check(m.loft_box() != null, "续玩时窗自己开着")
	if m.loft_box() == null:
		return
	var cd := CountdownModule.of(r)
	var left := cd.left()
	if mode == "clock":
		var gain := StillLoft.wind_gain(r)
		_press(m.loft_box(), "Wind")
		t.check(gain > 0 and cd.left() == left + gain and (m.loft_box().find_child("Wind", true, false) as Button).disabled, "拨回 %d 步，键灰掉" % gain)
	else:
		var want: String = r.loft.items[2]
		_press(m.loft_box(), "Take2")
		t.eq([f.screen, cd.left()], [GameFlow.Screen.LOOT, left - 1], "战利品屏，扣一步")
		t.eq(String(r.pending_loot.items()[0].def.id), want, "就是挑的那件")
		t.eq(f.take_all_loot(), 1, "收进背包")
		S.settle(f)
		m = game.base()
		_still(m)
	t.check(m.loft_box() != null, "还在里面")
	_press(m.loft_box(), "Spot1")
	t.check((m.loft_box().find_child(other, true, false) as Button).disabled, "另一边锁着")
	_press(m.loft_box(), "Spot2" if mode == "clock" else "Spot3")
	_press(m.loft_box(), "Spot4")
	var to := StillLoft.exit_node(r)
	_press(m.loft_box(), "Depart")
	t.eq(r.travel.current_id, to if to >= 0 else door, "从出口回到大图")
	t.check(r.loft.done and m.loft_box() == null and StillLoftBox.label(r, door) == "", "合上了，记号没了")
	S.settle(f)
	f.run.fail(&"abandon")
	f.resume()
	f.finish_result()
	t.check(MetaSave.read(f.items, f.meta_path).loft_learned, "记进存档")
	var camp = game.base()
	camp.open_shelf("codex")
	camp._codex_filter_btns.cores.pressed.emit()
	t.check(camp._journal_page.find_child("LoftKnowledge", true, false) != null, "图鉴有一条")
	f.new_run()
	for v in range(40, 80):
		r = depart(t, game, v)
		if not r.loft.is_empty():
			break
		f.run.dispose()
		f.new_run()
	t.check(r.loft.found and StillLoftBox.label(r, r.loft.node).contains("停摆夹层"), "第二局一开始就认得")
