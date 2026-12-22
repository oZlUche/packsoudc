extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Take := preload("res://tests/ui/test_roles_63.gd")
const Parallel := &"card_mechanist_parallel"
const Series := &"card_mechanist_series"
const Train := &"card_mechanist_train"


static func frame_card(t: TestCase, root: Window) -> void:
	t.begin("机关传动进阶入口")
	_case_pair(t, root)
	_case_single(t, root)


static func _case_pair(t: TestCase, root: Window) -> void:
	var prefix := "mechanist_advance_pair"
	var info := _start(t, root, prefix)
	var game: Variant = info.get("game", null)
	var lv: LevelModule = info.get("lv", null)
	if lv == null:
		if game != null and is_instance_valid(game):
			game.free()
		S.cleanup(prefix)
		return
	var train_ids: Array[StringName] = [Train]
	var no_train: Array[StringName] = [Parallel]
	t.check(LevelPickPanel.train_upgrade_hint(lv, 30, train_ids) != "", "30 级首次传动提示")
	t.eq(LevelPickPanel.train_upgrade_hint(lv, 29, train_ids), "", "未到 30 级不提示")
	t.eq(LevelPickPanel.train_upgrade_hint(lv, 30, no_train), "", "非传动牌不提示")
	_next_qual(lv)
	Take._take(t, game, lv, Train)
	t.eq(lv.count_of(Train), 1, "先取得传动")
	var pair: Array[StringName] = [Parallel, Series]
	_force_offer(lv, pair)
	var panel := LevelPickPanel.new(lv)
	root.add_child(panel)
	var pending := lv.pending()
	var entry := panel.find_child("AdvanceEntry", true, false) as Button
	t.not_null(entry, "两方向合成一个传动进阶入口")
	t.eq(panel._cards.get_child_count(), 1, "合成后只摆一张")
	t.check(panel.find_child("Card0", true, false) == null, "不直接摆并联牌")
	t.check(panel.find_child("Card1", true, false) == null, "不直接摆串联牌")
	t.eq(panel._advance_dirs.size(), 2, "记录两个原始索引")
	if panel._advance_dirs.size() == 2:
		t.eq(panel._advance_dirs[0], 0, "并联索引 0")
		t.eq(panel._advance_dirs[1], 1, "串联索引 1")
	if entry != null:
		entry.pressed.emit()
	t.check(panel._advance_open, "点入口进入预览")
	t.check(panel.find_child("AdvanceEntry", true, false) == null, "预览时不再摆入口")
	var card0 := panel.find_child("Card0", true, false) as Button
	var card1 := panel.find_child("Card1", true, false) as Button
	t.not_null(card0, "预览并联")
	t.not_null(card1, "预览串联")
	t.eq(panel._cards.get_child_count(), 2, "两方向并排")
	var back := panel.find_child("AdvanceBack", true, false) as Button
	t.not_null(back, "预览有返回键")
	t.check(back != null and back.visible, "返回键显示")
	t.eq(lv.pending(), pending, "预览不占质变")
	t.eq(lv.count_of(Parallel), 0, "预览不拿并联")
	t.eq(lv.count_of(Series), 0, "预览不拿串联")
	if back != null:
		back.pressed.emit()
	t.check(not panel._advance_open, "返回关闭预览")
	entry = panel.find_child("AdvanceEntry", true, false) as Button
	t.not_null(entry, "返回后恢复合并入口")
	t.eq(lv.pending(), pending, "返回不占质变")
	if entry != null:
		entry.pressed.emit()
	card1 = panel.find_child("Card1", true, false) as Button
	t.not_null(card1, "再次预览串联")
	if card1 != null:
		card1.pressed.emit()
	t.eq(lv.count_of(Series), 1, "选方向走原索引 1（串联）")
	t.eq(lv.count_of(Parallel), 0, "并联未被误选")
	t.eq(lv.pending(), pending - 1, "确认方向才耗质变")
	panel.free()
	game.free()
	S.cleanup(prefix)


static func _case_single(t: TestCase, root: Window) -> void:
	var prefix := "mechanist_advance_single"
	var info := _start(t, root, prefix)
	var game: Variant = info.get("game", null)
	var lv: LevelModule = info.get("lv", null)
	if lv == null:
		if game != null and is_instance_valid(game):
			game.free()
		S.cleanup(prefix)
		return
	_next_qual(lv)
	Take._take(t, game, lv, Train)
	var pair: Array[StringName] = [Parallel, Series]
	_force_offer(lv, pair)
	var panel := LevelPickPanel.new(lv)
	root.add_child(panel)
	panel.removing = true
	panel.rebuild()
	var entry := panel.find_child("AdvanceEntry", true, false) as Button
	t.not_null(entry, "删除态仍合并两方向")
	if entry != null:
		entry.pressed.emit()
	t.check(panel._advance_open, "删除态也先进入预览")
	t.check(panel.removing, "预览不改删除态")
	var card1 := panel.find_child("Card1", true, false) as Button
	t.not_null(card1, "删除态预览两方向")
	var back := panel.find_child("AdvanceBack", true, false) as Button
	if back != null:
		back.pressed.emit()
	t.check(not panel._advance_open, "删除态可返回入口")
	t.check(panel.removing, "返回仍保持删除态")
	if lv.removals_left() > 0:
		entry = panel.find_child("AdvanceEntry", true, false) as Button
		if entry != null:
			entry.pressed.emit()
		card1 = panel.find_child("Card1", true, false) as Button
		if card1 != null:
			card1.pressed.emit()
		var left := lv.offer()
		t.eq(left.size(), 1, "删除模式只移除所选方向")
		t.check(left.size() == 1 and left[0] == Parallel, "留下另一方向")
		t.check(not panel.removing, "移除后退出删除态")
	else:
		panel.removing = false
		var one: Array[StringName] = [Parallel]
		lv.offer_ids.assign(one)
		lv.offer_qual = true
		panel.rebuild()
	t.check(panel.find_child("AdvanceEntry", true, false) == null, "仅余一个方向不再合并")
	var single := panel.find_child("Card0", true, false) as Button
	t.not_null(single, "单方向照常出牌")
	var pending := lv.pending()
	if single != null:
		single.pressed.emit()
	t.eq(lv.count_of(Parallel), 1, "单方向仍走原选牌索引")
	t.eq(lv.pending(), pending - 1, "单方向确认后耗一次质变")
	panel.free()
	game.free()
	S.cleanup(prefix)


static func _start(t: TestCase, root: Window, prefix: String) -> Dictionary:
	S.cleanup(prefix)
	var game: Variant = Setup._game(root, prefix, false)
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
	var ch := f.character_of(&"mechanist")
	t.check(ch != null and ch in s._characters, "可选机关师")
	if ch == null or ch not in s._characters:
		return {"game": game}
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
		t.check(false, "无法正式出征机关师")
		return {"game": game}
	var lv := LevelModule.of(f.run)
	t.eq(f.run.character_id, &"mechanist", "出征机关师")
	return {"game": game, "lv": lv}


static func _force_offer(lv: LevelModule, ids: Array[StringName]) -> void:
	_next_qual(lv)
	lv.offer_ids.assign(ids)
	lv.offer_qual = true


static func _next_qual(lv: LevelModule) -> void:
	for i in 15:
		if lv.pending() <= 0:
			lv.gain(lv.rules().cost_at(lv.level()), &"advance_test")
		if lv._next_is_qual():
			return
		if not lv.offer().is_empty():
			lv.pick(0)
