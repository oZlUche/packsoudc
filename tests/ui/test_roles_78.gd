extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"scavenger", &"mechanist"]:
		t.begin("进化和缝补 %s" % id)
		var prefix := "roles78_%s" % id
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
	S.skip_opening_pick(game.base(), r)
	if id == &"mechanist":
		for choice in [-1, 5, 11, 12, 13]:
			for i in 30:
				if lv.pending() == 0:
					lv.gain(lv.rules().cost_at(lv.level()), &"test")
				if MechanistCase.can_evolve(lv):
					break
				lv.pick(0)
			var stage := MechanistCase.stage(lv.run_state())
			if stage == 1:
				t.check(not MechanistCase.evolution_plan(lv, 4).is_empty(), "自己的皮革包会让开，可以横扩")
				var pack: ItemInstance = r.board.items().filter(func(it: ItemInstance) -> bool: return it.def.id == &"bag_leather")[0]
				pack.set_pinned(true)
				t.check(MechanistCase.evolution_plan(lv, 4).is_empty(), "钉死的包阻挡横扩")
				pack.set_pinned(false)
			var panel := LevelPickPanel.new(lv)
			game.add_child(panel)
			panel._evolve_menu()
			if stage == 0:
				panel._finish_evolve(choice)
			else:
				var option := panel.find_child("Option%d" % choice, true, false) as Button
				if option == null:
					t.check(false, "缺少进化选择 %d" % choice)
					panel.free()
					return
				option.pressed.emit()
				t.eq(MechanistCase.stage(lv.run_state()), stage, "预览不消费")
				panel.find_child("ConfirmUpgrade", true, false).pressed.emit()
			panel.free()
			t.eq(MechanistCase.stage(lv.run_state()), stage + 1, "确认后进阶")
			if not f.save_and_quit() or not f.continue_run():
				t.check(false, "进化存读")
				return
			r = f.run
			lv = LevelModule.of(r)
			t.eq(MechanistCase.stage(lv.run_state()), stage + 1, "读档保留")
		var box := MechanistCase.Roles.bag(r, &"gear_case")
		t.eq(box.def.rarity, 5, "红匣")
		t.eq(MechanistBattle.of(r.compile_player()).cards.energy, 1, "节能入战")
		t.eq(MechanistBattle.of(r.compile_player()).cards.loss, 1, "减损入战")
	else:
		t.check(not lv.eligible(&"card_scavenger_stitch"), "前置")
		for card in [&"card_scavenger_patch", &"card_scavenger_stitch"]:
			for i in 20:
				if lv.pending() <= 0:
					lv.gain(lv.rules().cost_at(lv.level()), &"test")
				if lv._next_is_qual() == lv.rules().is_qual(card):
					break
				lv.pick(0)
			preload("res://tests/ui/test_roles_63.gd")._take(t, game, lv, card)
		var bag := MechanistCase.Roles.bag(r, &"rag_bag")
		var mat := ItemInstance.create(r.items.get_def(&"wool_cloth"))
		t.check(r.board.try_add(mat), "随身材料")
		var panel := preload("res://ui/game/inventory_panel.gd").new()
		panel.setup(r, null)
		game.add_child(panel)
		panel._patch_select(null)
		panel._patch_select(bag)
		panel._patch_reset()
		t.check(r.board.has_item(mat.uid), "取消保料")
		panel._patch_select(bag)
		if panel._patch_mask == null:
			t.check(false, "没有可选边缘")
			panel.free()
			return
		var edge := panel.Patch.edges(r.board, bag)[0]
		var old_cell := bag.origin
		panel._patch_mask.get_child(0).pressed.emit()
		panel.free()
		t.check(not r.board.has_item(mat.uid), "确认扣料")
		t.eq(bag.cells().size(), 5, "扩格")
		if not f.save_and_quit() or not f.continue_run():
			t.check(false, "补丁续玩")
			return
		r = f.run
		t.eq(MechanistCase.Roles.bag(r, &"rag_bag").cells().size(), 5, "补丁保留")
		_check_stack(t, r, edge, old_cell)
		Roles._scavenge(t, r)
	Roles._extract(t, game, f)


static func run_performance(t: TestCase) -> void:
	const A := preload("res://tests/battle/test_p04_call.gd")
	const D := preload("res://tests/run/test_drive_65.gd")
	for n in 3:
		var gear := A._def(&"brass_gear", [])
		gear.rarity = 2
		var left := D._dmg_callee([A._stamina(10.0)], 20.0)
		var row := A._row([D._driver(), left, gear])
		var spec := CombatantSpec.new()
		MechanistBattle.of(spec).cards = {"train": 1, "energy": n, "loss": n}
		preload("res://core/battle/gear_train.gd").prepare(row.board, [row.uids[0], row.uids[1]] as Array[int], spec)
		t.check(is_equal_approx(MechanistBattle.of(spec).cards.network[row.uids[2]].relay, [0.7, 0.76, 0.808][n]), "减损乘算")
		var ctx := A._ctx(row.board)
		var me := ctx.sides[0] as CombatantRuntime
		MechanistBattle.of(me).cards = MechanistBattle.of(spec).cards
		MechanistBattle.of(me).drives[row.uids[0]] = [row.uids[1]]
		A._put(ctx, BattleStats.RES_STAMINA, 20)
		A._run(ctx, 2.1)
		t.eq(me.resources.current(BattleStats.RES_STAMINA), StatMath.from_float([0.0, 2.0, 3.8][n]), "节能实付")


static func _check_stack(t: TestCase, r: RunState, edge: Vector2i, old_cell: Vector2i) -> void:
	const B := preload("res://core/run/scavenger_bundle.gd")
	var bag := MechanistCase.Roles.bag(r, &"rag_bag")
	t.eq(B.unpack(bag)[0].cells().size(), 4, "离场恢复原包")
	t.eq(bag.cells().size(), 5, "预估不改在局实例")
	var item := ItemInstance.create(r.items.get_def(&"metal_clasp"))
	t.check(r.board.place(item, edge), "落在新增格")
	var cap := B.capacity(r, item.def)
	t.eq(B.limit(r, item), cap + 1, "一层密针脚")
	var lv := LevelModule.of(r)
	for n in [2, 3]:
		for i in 15:
			if lv.pending() <= 0:
				lv.gain(lv.rules().cost_at(lv.level()), &"test")
			if not lv._next_is_qual():
				break
			lv.pick(0)
		var slot := S.offer_slot(lv, &"card_scavenger_stitch")
		if slot < 0:
			t.check(false, "密针脚后续选项")
			return
		t.eq(lv.pick(slot), &"card_scavenger_stitch", "复选")
		t.eq(B.limit(r, item), cap + n, "按层增加")
	t.check(not lv.eligible(&"card_scavenger_stitch"), "三层退出")
	var overflow: Array[int] = []
	for i in cap + 2:
		var part := ItemInstance.create(item.def)
		if i >= cap - 1:
			overflow.append(part.uid)
		t.check(r.storage.admit(part) and B.join(r, part, r.storage, item, r.board), "并入至上限")
	t.eq(item.stack_count(), cap + 3, "新增格超出普通三件")
	t.check(InventoryService.move(r.board, item.uid, r.board, old_cell), "移动回原格")
	t.eq(item.stack_count(), cap, "非合并移动也分摞")
	t.eq(B.limit(r, item), cap, "旧格无加成")
	for extra in overflow:
		t.check(r.storage.has_item(extra), "多余原件落地")
	t.eq(B.unpack(item).size(), cap, "原摞保留准确数量")
	r.board.remove(item.uid)
	for extra in overflow:
		r.storage.remove(extra)
