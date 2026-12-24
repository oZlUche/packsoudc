extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"astrologer"]:
		t.begin("引星面板领取、选路与撤离 %s" % id)
		var prefix := "guide82_%s" % id
		S.cleanup(prefix)
		var game: Variant = Setup._game(root, prefix, false)
		_play(t, game, id)
		game.free()
		S.cleanup(prefix)


static func _play(t: TestCase, game: Variant, id: StringName) -> void:
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	f.meta.funds = 300
	f.meta.grant_unlock(&"ascension_3")
	f.show_meta()
	f.new_run()
	var s: Variant = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	var ch := f.character_of(id)
	t.check(ch != null and ch in s._characters, "可选 %s" % id)
	if ch == null or ch not in s._characters:
		return
	var index: int = s._characters.find(ch)
	s.choose_character(index)
	s.choose_preset(-1)
	s.show_page(1)
	s.set_carry_funds(100)
	s.show_page(2)
	s.choose_scale(&"small")
	s.choose_difficulty(3)
	s.set_run_seed(2)
	s._sync_preview()
	if not s.pick_spawn(5) or not S.depart(s):
		t.check(false, "无法正式出征 %s" % id)
		return
	var r := f.run
	t.eq(r.character_id, id, "出征角色")
	var lv := LevelModule.of(r)

	const Guard := preload("res://tests/ui/test_q115_guardian_rack.gd")
	Guard._finish_map(game)
	var m: Variant = game.base()
	t.check(not m._has_guide(), "无牌不可用")
	preload("res://tests/ui/test_roles_80.gd")._take(t, game, lv, &"card_astrologer_guide")
	t.check(not lv.eligible(&"card_astrologer_guide"), "引星限一次")
	Guard._finish_map(game)
	var ore := ItemInstance.create(r.items.get_def(&"iron_ore"))
	t.check(r.storage.admit(ore), "起点留物")
	m.refresh()
	var selected := false
	m._route_menu()     # ROLE-ACTIONS-01：归航 / 征途收进「星路」一颗键
	if m.confirm_open():
		for b in m._confirm.find_children("*", "Button", true, false):
			if b.text.begins_with("归航") and not b.is_queued_for_deletion():
				b.pressed.emit()
				selected = true
				break
	var state: Dictionary = r.map.layout_meta.get("star_guide", {})
	t.check(selected and state.get("kind") == "extract", "从地图选择归航")
	if state.is_empty():
		return
	t.eq(m._view.guide_path, state.path, "星环线路对应正式路线")
	m._on_node_hovered(int(state.target))
	m._on_node_hovered(-1)
	var path: Array = state.path.duplicate()
	path.pop_front()
	for stop in path:
		if not f.step_to(int(stop)):
			t.check(false, "无法走到 %s" % stop)
			return
		for j in 20:
			if not GameFlow.is_overlay(f.screen):
				break
			if f.screen == GameFlow.Screen.LOOT:
				f.discard_loot()
			elif f.screen == GameFlow.Screen.EVENT and r.events.pending_event() != null:
				f.choose_event(1 if r.events.pending_event().id == &"extract_default" else r.events.pending_event().options.size() - 1)
			else:
				S.settle_one(f)
	t.check(state.get("arrived", false), "按路线抵达")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "末站续玩")
		return
	if f.screen == GameFlow.Screen.EVENT:
		if f.run.events.pending_event() != null:
			f.choose_event(1)
		else:
			f.resume()
	Guard._finish_map(game)
	m = game.base()
	m._route_menu()
	if m.confirm_open():
		for b in m._confirm.find_children("*", "Button", true, false):
			if b.text == "归航 · 撤离前整理":
				b.pressed.emit()
				break
	if not m.confirm_open():
		t.check(false, "打开正常撤离")
		return
	for b in m._confirm.find_children("*", "Button", true, false):
		if b.text.begins_with("归航"):
			b.pressed.emit()
			break
	if not m.confirm_open():
		t.check(false, "打开回收列表")
		return
	for box in m._confirm.find_children("*", "CheckBox", true, false):
		if box.has_meta("index") and box.text.contains(Names.of(ore.def)):
			box.button_pressed = true
			break
	for b in m._confirm.find_children("*", "Button", true, false):
		if b.text == "取到脚下":
			b.pressed.emit()
			break
	t.check(f.run.storage.has_item(ore.uid), "起点原件到脚下")
	t.eq(m._haul_mode(), "", "回收仅一次")
	t.check(m.extract() and m.confirm_extract(), "重新确认撤离")
	if f.result != null:
		t.eq(f.result.destinations.get(ore.uid, {}).get("target"), "lost", "地面物不自动装包")
