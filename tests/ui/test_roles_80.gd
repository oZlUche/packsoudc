extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"brutus"]:
		t.begin("顺手牵回、旧路识物 %s" % id)
		var prefix := "roles80_%s" % id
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

	t.check(not lv.eligible(&"card_brutus_roads"), "无前置不展示")
	S.skip_opening_pick(game.base(), r)
	_take(t, game, lv, &"card_brutus_haul")
	var ids := []
	for i in 5:
		var it := ItemInstance.create(r.items.get_def(&"iron_ore"))
		t.check(r.storage.admit(it), "出生点留物")
		ids.append(it.uid)
	t.check(f.step_to(6), "正式首步")
	for j in 20:
		if not GameFlow.is_overlay(f.screen):
			break
		if f.screen == GameFlow.Screen.LOOT:
			f.discard_loot()
		elif f.screen == GameFlow.Screen.EVENT and r.events.pending_event() != null:
			f.choose_event(r.events.pending_event().options.size() - 1)
		else:
			S.settle_one(f)
	t.eq(r.map.layout_meta.get("haul_left"), 3, "首步额度")
	_choose(t, game, 1, true)
	t.eq(r.map.layout_meta.get("haul_left"), 3, "取消不扣")
	_choose(t, game, 1, false)
	t.eq(r.map.layout_meta.get("haul_left"), 2, "分批额度")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "续玩")
		return
	r = f.run
	t.eq(int(r.map.layout_meta.get("haul_left", -1)), 2, "读档不重置")
	_choose(t, game, 2, false)
	t.eq(game.base()._haul_mode(), "", "用完关闭")
	t.eq(NodeStorageModule.of(r).stored_at(5).size(), 2, "远端还剩两件")
	_take(t, game, LevelModule.of(r), &"card_brutus_roads")
	_choose(t, game, 2, false)
	t.check(NodeStorageModule.of(r).stored_at(5).is_empty(), "升级当场解除额度")
	for uid in ids:
		t.check(r.storage.has_item(uid) and not r.board.has_item(uid), "原件到脚下")
	t.check(r.equip(ids[0]), "取回后手动装包")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "升级续玩")
		return
	r = f.run
	t.eq(LevelModule.of(r).count_of(&"card_brutus_roads"), 1, "连续质变保留")
	t.check(r.board.has_item(ids[0]), "装包原件保留")
	for stop in [7, 16, 22, 21]:
		if not f.step_to(stop):
			t.check(false, "移动至 %s" % stop)
			return
		for j in 20:
			if not GameFlow.is_overlay(f.screen) or (stop == 21 and f.screen == GameFlow.Screen.EVENT):
				break
			if f.screen == GameFlow.Screen.LOOT:
				f.discard_loot()
			elif f.screen == GameFlow.Screen.EVENT and r.events.pending_event() != null:
				f.choose_event(r.events.pending_event().options.size() - 1)
			else:
				S.settle_one(f)
	t.eq(int(r.map.layout_meta.get("brutus_refund", {}).get("refunded", 0)), 0, "未选返时牌不返时")
	if not f.extract():
		t.check(false, "实际撤离")
		return
	var result := f.result
	t.eq(result.carried.filter(func(it): return it.def.id == &"iron_ore").size(), 1, "只有装包的一件撤出")
	for uid in ids:
		t.eq(result.destinations.get(uid, {}).get("target"), "carried" if uid == ids[0] else "lost", "逐件局内归属")
	t.check(result.is_extracted(), "实际撤离成功")
	print("extract ", result.character_id, " items=", result.carried.map(func(it): return it.def.id))
	for it in result.carried:
		t.check(not it.is_pinned(), "配发不带回")
	game.base().to_step(2)
	game.base().store_all()
	var home := MetaSave.read(f.items, f.meta_path, f.meta_rules, f.tech_defs)
	t.check(home != null, "回营存档")
	t.eq(home.warehouse.items().filter(func(it): return it.def.id == &"metal_clasp").size(), 2 if result.character_id == &"scavenger" else 0, "结算数量")


static func _take(t: TestCase, game: Variant, lv: LevelModule, card: StringName) -> void:
	var special := lv.rules().is_qual(card)
	for i in 15:
		if lv.pending() <= 0:
			lv.gain(lv.rules().cost_at(lv.level()), &"test")
		if lv._next_is_qual() == special:
			break
		if not lv.offer().is_empty():
			lv.pick(0)
	preload("res://tests/ui/test_roles_63.gd")._take(t, game, lv, card)


static func _choose(t: TestCase, game: Variant, count: int, cancel: bool) -> void:
	preload("res://tests/ui/test_q115_guardian_rack.gd")._finish_map(game)
	var m: Variant = game.base()
	m._haul_menu()
	t.check(m.confirm_open(), "取货入口打开")
	if not m.confirm_open():
		return
	var boxes: Array = m._confirm.find_children("*", "CheckBox", true, false).filter(func(box): return box.has_meta("index"))
	t.check(boxes.size() >= count, "可选行")
	for i in mini(count, boxes.size()):
		boxes[i].button_pressed = true
	for b in m._confirm.find_children("*", "Button", true, false):
		if b.text == ("取消" if cancel else "取到脚下"):
			b.pressed.emit()
			return
	t.check(false, "缺确认按钮")
