extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_expand(t: TestCase, root: Window) -> void:
	for branch in ["active", "driven"]:
		t.begin("机关匣拓展 %s" % branch)
		var prefix := "roles75_%s" % branch
		S.cleanup(prefix)
		var game: Variant = Setup._game(root, prefix, false)
		_play(t, game, &"mechanist", branch)
		game.free()
		S.cleanup(prefix)


static func _play(t: TestCase, game: Variant, id: StringName, branch: String) -> void:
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
	S.fill_kit(t, r)
	var lv := LevelModule.of(r)
	S.skip_opening_pick(game.base(), r)
	var box := MechanistCase.Roles.bag(r, &"gear_case")
	var original := box.def
	var ids := MechanistCase.EXPANSIONS.duplicate()
	if branch == "driven":
		ids.reverse()
	for i in 2:
		var card: StringName = ids[i]
		if lv.pending() == 0:
			lv.gain(lv.rules().cost_at(lv.level()), &"test")
		if not _take(t, game, lv, card, true):
			return
		t.check(lv.eligible(card), "可复选")
		t.eq(original.shape.cell_count(), 6, "原模板未变")
		t.check(box.def != original, "私有形状")
		if not f.save_and_quit() or not f.continue_run():
			t.check(false, "正式存退续玩")
			return
		r = f.run
		lv = LevelModule.of(r)
		box = r.board.get_item(box.uid)
		t.check(box != null and box.is_pinned(), "同一机关匣")
		t.eq(lv.count_of(card), 1, "保留拓展")
	var dims := preload("res://core/inventory/bag_geometry.gd").dims(box)
	t.eq(dims, Vector4i(1, 3, 2, 3), "两区分别增长")
	var spec := r.compile_player()
	t.check(not MechanistBattle.of(spec).periods.is_empty(), "右区仍有主动件")
	var occupied := 0
	for y in dims.w:
		for x in range(dims.x, dims.x + dims.z):
			if r.board.cell_uid(box.origin + box.def.shape.transform_point(Vector2i(x,y), box.rotation)) != GridInventory.EMPTY_UID:
				occupied += 1
	for uid in MechanistBattle.of(spec).periods:
		var n := r.board.get_item(uid).def.shape.cell_count()
		t.check(is_equal_approx(MechanistBattle.of(spec).periods[uid], (0.6 + 0.8 * occupied / 6) * (0.8 + 0.1 * n)), "六格填充率")
	Roles._extract(t, game, f)


static func _take(t: TestCase, game: Variant, lv: LevelModule, card: StringName, vertical: bool) -> bool:
	for attempt in 300:
		var slot := S.offer_slot(lv, card)
		if slot < 0:
			lv.offer_ids.clear()
			continue
		var panel := LevelPickPanel.new(lv)
		game.add_child(panel)
		panel.choose(slot)
		t.eq(lv.count_of(card), 0, "预览不扣牌")
		var btn := panel.find_child("Vertical" if vertical else "Horizontal", true, false) as Button
		if btn != null and not btn.disabled:
			btn.pressed.emit()
		panel.free()
		t.eq(lv.count_of(card), 1, "正式方向确认 %s" % card)
		return lv.count_of(card) == 1
	t.check(false, "未抽到 %s" % card)
	return false
