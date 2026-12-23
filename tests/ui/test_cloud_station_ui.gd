## HIDDEN-05 云上驿站：正式准备页出发 → 搜完入口点 → 看两边通往哪 → 进驿站 → 吊篮一趟、栈道一趟 → 回营图鉴 → 第二局不搜也认得
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")


static func frame_cloud(t: TestCase, root: Window) -> void:
	t.begin("HIDDEN-05 · 从准备页走到驿站：坐吊篮一趟、走栈道一趟，回营记进图鉴，下一局直接认出入口")
	for mode in ["basket", "plank"]:
		var game = Setup._game(root, "cloud")
		game.flow.meta.grant_unlock(&"main:thunder_ridge")
		game.flow.new_run()
		_trip(t, game, mode)
		game.free()
		S.cleanup("cloud")


static func depart(t: TestCase, game, value: int) -> RunState:
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"thunder_ridge":
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.choose_difficulty(0)
	s.choose_scale(&"medium")     # 小图只有四层，栈道上不去
	s.set_run_seed(value)
	if s.needs_spawn():
		s.pick_spawn(s.preview().entry_ids()[0])
	t.check(S.depart(s), "出发")
	S.skip_opening_pick(game.base(), game.flow.run)
	return game.flow.run


static func reach(t: TestCase, game, r: RunState) -> void:
	r.player_baseline = CombatantBaseline.with_hp(100000)
	for id in LockedStore._path(r, r.travel.current_id, [r.cloud.node], []).slice(1):
		t.check(game.flow.step_to(id), "走到 %d" % id)
		S.settle(game.flow)
	game.base()._drop_level_pick()
	game.base().close_rules()


## 棋子的走动和落地动画当场走完
static func still(m) -> void:
	m.close_level_pick()
	m.close_rules()
	m._view._hop.clear()
	m._view.finish_land()
	m._sync_cloud()


static func key(m, name_: String) -> Button:
	return m.cloud_box().find_child(name_, true, false) as Button


## 找一局有驿站、两边都走得通的
static func find(t: TestCase, game, from: int) -> RunState:
	for v in range(from, from + 80):
		if not CloudStation._hit(CloudStation._rng(v)):
			continue     # 没掷中的种子不用开局
		var r := depart(t, game, v)
		if not r.cloud.is_empty() and CloudStation.blocked(r, CloudStation.PLANK) == &"" and not LockedStore._path(r, r.travel.current_id, [r.cloud.node], []).is_empty():
			return r
		game.flow.run.dispose()
		game.flow.new_run()
	return null


static func _trip(t: TestCase, game, mode: String) -> void:
	var f: GameFlow = game.flow
	var r := find(t, game, 1)
	if r == null:
		t.check(false, "找到有驿站的一局")
		return
	var door: int = r.cloud.node
	t.check(not r.cloud.found and CloudStationBox.label(r, door) == "", "没搜之前没有记号")
	reach(t, game, r)
	r = f.run
	var m = game.base()
	t.eq([r.travel.current_id, r.cloud.found, f.screen], [door, true, GameFlow.Screen.MAP], "搜完：认出入口、回到地图")
	still(m)
	m._sync_station()
	t.check(m._view.store_labels.has(door) and CloudStationBox.label(r, door, true).contains("绳子"), "地图上多一个记号，浮窗写线索")
	m._cloud_button.pressed.emit()
	t.check(m.cloud_box() != null and not CloudStation.inside(r), "先看两边通往哪，还没进去")
	var row := CloudStation.row_of(r.map.get_node(door))
	t.check(CloudStationBox.route_line(r, CloudStation.BASKET).contains("第 %d 层" % row) and CloudStationBox.route_line(r, CloudStation.PLANK).contains("第 %d 层" % (row + 3)), "两边的层数对")
	key(m, "Stay").pressed.emit()
	t.check(m.cloud_box() == null and not r.cloud.entered, "先不去：什么都没变")
	m._cloud_button.pressed.emit()
	key(m, "Enter").pressed.emit()
	key(m, "Spot1").pressed.emit()
	key(m, "Spot2" if mode == "basket" else "Spot3").pressed.emit()
	t.check(f.save_and_quit() and f.continue_run(), "在里面存退、续玩")
	r = f.run
	m = game.base()
	still(m)
	t.check(m.cloud_box() != null, "续玩时窗自己开着")
	if m.cloud_box() == null:
		return
	key(m, "Spot1").pressed.emit()
	t.check(key(m, "Spot3" if mode == "basket" else "Spot2").disabled, "另一边断了")
	key(m, "Spot2" if mode == "basket" else "Spot3").pressed.emit()
	var cd := CountdownModule.of(r)
	var left := cd.left()
	var hearts := r.vitality.current
	var to := -1
	if mode == "basket":
		to = CloudStation.below(r)[0]
		for id in r.map.node_ids():
			if CloudStation.row_of(r.map.get_node(id)) == row - 1:
				t.eq(key(m, "Land%d" % id).disabled, id not in CloudStation.below(r), "点 %d 的灰亮" % id)
		var cost := CloudStation.basket_cost(r, to)
		key(m, "Land%d" % to).pressed.emit()
		t.eq([cd.left(), r.vitality.current], [left - cost, hearts], "扣倒计时 %d" % cost)
	else:
		to = CloudStation.plank_node(r)
		key(m, "Climb").pressed.emit()
		t.eq([cd.left(), r.vitality.current], [left, hearts - 1], "失去一点体力")
	t.eq(r.travel.current_id, to, "到位")
	t.check(r.cloud.done and CloudStationBox.label(r, door) == "", "合上了，记号没了")
	S.settle(f)
	t.eq(f.screen, GameFlow.Screen.MAP, "落地那个点的事照常办完，回到地图")
	t.check(r.is_over() or not r.travel.available_moves().is_empty(), "接着能走")
	f.run.fail(&"abandon")
	f.resume()
	f.finish_result()
	t.check(MetaSave.read(f.items, f.meta_path).cloud_learned, "记进存档")
	var camp = game.base()
	camp.open_shelf("codex")
	camp._codex_filter_btns.cores.pressed.emit()
	t.check(camp._journal_page.find_child("CloudKnowledge", true, false) != null, "图鉴有一条")
	f.new_run()
	r = find(t, game, 80)
	t.check(r != null and r.cloud.found and CloudStationBox.label(r, r.cloud.node).contains("云上驿站"), "第二局一开始就认得")
