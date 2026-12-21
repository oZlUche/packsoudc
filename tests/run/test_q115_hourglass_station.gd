extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Q := preload("res://tests/run/test_q31_core.gd")
const Station := preload("res://core/run/hourglass_station.gd")


static func frame_q115(t: TestCase, root: Window) -> void:
	t.begin("Q115 沙漏校时台地图模块")
	var game = Setup._game(root, "q115")
	var f: GameFlow = game.flow
	f.meta.core_journal = {}
	f.meta.core_clears.append(&"clockwork_hourglass")
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"clockwork_hourglass":
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.choose_difficulty(0)
	s.set_run_seed(2)
	if s.needs_spawn():
		s.pick_spawn(s.preview().entry_ids()[0])
	if not S.depart(s):
		game.free()
		S.cleanup("q115")
		t.check(false, "准备页")
		return
	var r := f.run
	S.skip_opening_pick(game.base(), r)
	var core := Q._core(r)
	t.eq(core.content.enemy, "pendulum_foreman", "核心是监工")
	t.check(r.hourglass_station_node >= 0, "已选校时台")
	if r.hourglass_station_node < 0:
		print("Q115 no station reason=", r.hourglass_station_reason)
		game.free()
		S.cleanup("q115")
		return
	var station_id := r.hourglass_station_node
	var station_node := r.map.get_node(station_id)
	t.check(not station_node.content.has("pendulum_reverse"), "选点不提前给增益")
	t.check(station_id != r.travel.current_id and station_node.type not in [&"core", &"extract"], "站点合法")
	t.check(not Station.activate(r), "未到站不能触发")
	var ok := f.save_and_quit() and f.continue_run()
	t.check(ok, "存退续玩")
	r = f.run
	t.eq(r.hourglass_station_node, station_id, "读档保留站点")
	t.check(not r.map.get_node(r.hourglass_station_node).content.has("pendulum_reverse"), "未用不写增益")
	var core_after := Q._core(r)
	core_after.content["pendulum_reverse"] = true
	Station.sanitize(r)
	core_after = Q._core(r)
	t.check(not core_after.content.has("pendulum_reverse"), "非法伪造字段被剔除")
	t.check(not Station.activate(r), "仍未到站不触发")
	var data := r.to_dict()
	for record in [null, [station_id, core_after.id, 1], [station_id, core_after.id, "true"], [station_id, core_after.id, 2], [station_id, -1, 0]]:
		var sample := data.duplicate(true)
		if record == null:
			sample.erase("hourglass_station")
		else:
			sample.hourglass_station = record
		var restored := RunState.from_dict(sample, r.chapter, r.items, r.enemies, r.sets)
		t.check(restored.hourglass_station_node < 0 and not restored.hourglass_station_used and not Q._core(restored).content.has("pendulum_reverse"), "旧档或非法记录不给增益")
		restored.dispose()
	r.hourglass_station_used = true
	Station.sanitize(r)
	t.check(not r.hourglass_station_used, "无使用标记的used被剔除")
	game.free()
	S.cleanup("q115")
