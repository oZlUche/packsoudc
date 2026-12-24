extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")


static func frame_roles(t: TestCase, root: Window) -> void:
	t.begin("三角色正式出征")
	for id in [&"astrologer", &"mechanist", &"scavenger"]:
		var prefix := "role_%s" % id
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
	for it in s.board.items():
		if it.is_pinned():
			t.check(not s.rack_bag(it.uid) and not s.carry_out(it.uid), "配发不能转存")
	for it: ItemInstance in s.board.items():
		if not it.state.has("role_loan"):
			continue
		if it.def.id == &"gear_case":
			t.check(not s.return_loan(it.uid), "机关匣不能卸下")
		elif not s.board.is_bag_with_contents(it.uid):
			var count := ch.loan_kit.size()
			t.check(s.return_loan(it.uid), "可归还配发")
			t.eq(s._departure_character().loan_kit.size(), count - 1, "归还后不补发")
			t.eq(ch.loan_kit.size(), count, "配发定义不变")
			break
	var n := f.meta.rack.item_count()
	s.choose_character(0)
	s.choose_character(index)
	t.eq(f.meta.rack.item_count(), n, "切人不送包")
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
	var loans := r.board.items().filter(func(it: ItemInstance) -> bool: return it.is_pinned())
	print(id, " loans=", loans.map(func(it): return it.def.id))
	t.eq(loans.size(), ch.loan_kit.size(), "配发唯一")
	var lv := LevelModule.of(r)
	_check_pool(t, r, lv)
	var cards := lv.offer()
	print(id, " cards=", cards)
	t.check(not cards.is_empty(), "开局有牌")
	for card in cards:
		t.eq(StringName(lv.rules().card(card).get("character", "")), id, "开局专属")
		t.check(not lv.card_text(card).is_empty(), "牌面可读")
	if cards.is_empty():
		return
	t.eq(lv.pick(0), cards[0], "领取")
	S.skip_opening_pick(game.base(), r)
	if id == &"mechanist":
		var spec := r.compile_player()
		var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(r.compile_player(), 1), RandomNumberGenerator.new())
		ctx.overtime = OvertimeRules.or_default(null)
		BattleSim.run_context(ctx, 2.0)
		t.check(ctx.calls.any(func(rec): return rec.ok), "真实机关匣调用")
		print("calls ", ctx.calls.size())
	elif id == &"astrologer":
		var actor := CombatantRuntime.from_spec(r.compile_player(), 0)
		actor.resources.change(BattleStats.RES_HP, -20 * StatMath.ONE, &"fixture")
		t.eq(actor.heal(null, StatMath.ONE), 5 * StatMath.ONE, "细流：多回 4（STAR-TUNE-01）")
		t.eq(actor.heal(null, StatMath.ONE), StatMath.ONE, "一秒里只多回一次")
		var ids := AstrologerChart.targets(r)
		t.check(not ids.is_empty(), "改星目标")
		if not ids.is_empty():
			var before := AstrologerChart.stars(r)
			t.check(AstrologerChart.rechart(r, ids[0], 0), "改星")
			t.eq(AstrologerChart.stars(r), before - 1, "扣次数")
			t.check(not AstrologerChart.rechart(r, ids[0], 0), "不能重复")
			lv.taken["card_astrologer_fulfill"] = 1
			lv.taken["card_astrologer_colors"] = 1
			lv.taken["card_astrologer_glow"] = 1
			t.not_null(r.compile_player(), "同辉与四色编译")
			for i in 7:
				AstrologerChart.first_step(r, MoveIntent.step(5, ids[0], 1))
			t.eq(AstrologerChart.stars(r), before - 1, "七站未满")
			AstrologerChart.first_step(r, MoveIntent.step(5, ids[0], 1))
			t.eq(AstrologerChart.stars(r), before, "应验恢复")
			for key in ["fulfill", "colors", "glow"]:
				lv.taken.erase("card_astrologer_" + key)
	else:
		var sword := ItemInstance.create(r.items.get_def(&"shortsword"))
		r.storage.admit(sword)
		t.check(not ScavengerRun.salvage(r, sword.uid), "不能拆地上物")
		_scavenge(t, r)
	lv.gain(lv.rules().cost_at(1) + 10, &"test")
	var ordinary := lv.offer().filter(func(cid): return lv.rules().card(cid).has("character"))
	t.check(not ordinary.is_empty(), "普通专属可选")
	for cid in ordinary:
		t.eq(lv.rules().card(cid).character, String(id), "普通专属隔离")
	t.check(f.save(), "存档")
	var recovered := RunSave.read(f.items, f.enemies, f.sets, f.save_path)
	t.check(recovered != null, "读回")
	if recovered != null:
		t.eq(recovered.character_id, id, "读档角色")
		t.eq(recovered.board.items().filter(func(it): return it.is_pinned()).size(), loans.size(), "读档不补发")
		t.eq(LevelModule.of(recovered).offer(), lv.offer(), "读档不重抽")
		if id == &"astrologer":
			t.eq(AstrologerChart.stars(recovered), AstrologerChart.stars(r), "次数保留")
		if id == &"scavenger":
			t.eq(RunResult.estimate(recovered).carried.size(), 2, "整摞带回拆成两件")
		recovered.dispose()
	var pick := LevelPickPanel.new(lv)
	t.check(pick._pages.visible, "普通牌与专属牌分栏")
	pick._select_page(pick._pages.get_child_count() - 1)
	t.check(pick._cards.get_child_count() <= 4, "每页不超四张")
	var last := lv.offer().back() as StringName
	var slot := lv.offer().size() - 1
	var old_count := lv.count_of(last)
	pick.choose(slot)
	t.eq(lv.count_of(last), old_count + 1, "翻页后选牌")
	pick.free()
	while lv.pending() > 0 and not lv.offer().is_empty():
		if lv.pick(0) == &"":
			break
	S.skip_opening_pick(game.base(), r)
	_extract(t, game, f)


static func _extract(t: TestCase, game: Variant, f: GameFlow) -> void:
	var r := f.run
	for id in [6, 7, 16, 22, 21]:
		if not f.step_to(id):
			t.check(false, "移动至 %s" % id)
			return
		for j in 20:
			if not GameFlow.is_overlay(f.screen) or (id == 21 and f.screen == GameFlow.Screen.EVENT):
				break
			if f.screen == GameFlow.Screen.LOOT:
				f.discard_loot()
			elif f.screen == GameFlow.Screen.EVENT and r.events.pending_event() != null:
				f.choose_event(r.events.pending_event().options.size() - 1)
			else:
				S.settle_one(f)
	if not f.extract():
		t.check(false, "实际撤离")
		return
	var result := f.result
	t.check(result.is_extracted(), "实际撤离成功")
	print("extract ", result.character_id, " items=", result.carried.map(func(it): return it.def.id))
	for it in result.carried:
		t.check(not it.is_pinned(), "配发不带回")
	game.base().to_step(2)
	game.base().store_all()
	var home := MetaSave.read(f.items, f.meta_path, f.meta_rules, f.tech_defs)
	t.check(home != null, "回营存档")
	t.eq(home.warehouse.items().filter(func(it): return it.def.id == &"metal_clasp").size(), 2 if result.character_id == &"scavenger" else 0, "结算数量")


static func _scavenge(t: TestCase, r: RunState) -> void:
	var bundle = preload("res://core/run/scavenger_bundle.gd")
	var armor := ItemInstance.create(r.items.get_def(&"brass_plating"))
	t.check(r.board.try_add(armor), "护板入袋")
	t.check(ScavengerRun.salvage(r, armor.uid), "拆分")
	t.check(not ScavengerRun.salvage(r, armor.uid), "不得重复拆分")
	var parts := r.storage.items().filter(func(it): return it.def.id == &"metal_clasp")
	t.eq(parts.size(), 2, "双扣件")
	if parts.size() != 2:
		return
	t.check(InventoryService.transfer_auto(r.storage, parts[0].uid, r.board), "拾取")
	t.check(bundle.join(r, parts[1], r.storage, parts[0], r.board), "打捆")
	t.eq(ItemWeight.total(r.board), 2, "打捆重量")
	t.check(bundle.split(r, parts[0]), "拆摞")
	t.check(bundle.join(r, r.storage.get_item(parts[1].uid), r.storage, parts[0], r.board), "重打捆")
	var ore := ItemInstance.create(r.items.get_def(&"iron_ore"))
	t.check(r.board.try_add(ore), "材料入袋")
	var w: Array[float] = [10.0, 10.0, 10.0]
	RoleRun.of(r).tilt_search(r, [&"iron_ore", &"brass_plating", &"shortsword"], w, true)
	t.check(is_equal_approx(w[0], 2 * w[1]) and is_equal_approx(w[0] + w[1], 20) and w[2] == 10, "同档重分")
	r.board.remove(ore.uid)


static func _check_pool(t: TestCase, r: RunState, lv: LevelModule) -> void:
	var local := 0
	var rules := lv.rules()
	var original := lv.taken.duplicate()
	for cid in rules.card_ids():
		var row := rules.card(cid)
		if not row.has("character"):
			continue
		if StringName(row.character) != r.character_id:
			t.check(not lv.eligible(cid), "其他角色牌不出现 %s" % cid)
			continue
		local += 1
		t.not_null(lv.card_def(cid), "角色牌定义 %s" % cid)
		t.not_null(LevelPickPanel.card_icon(lv, cid), "角色牌图标 %s" % cid)
		t.check(not lv.card_text(cid).is_empty(), "角色牌说明 %s" % cid)
		if row.has("after"):
			t.check(not lv.eligible(cid), "次生牌需前置")
			lv.taken[String(row.after)] = 1
		if cid == &"card_mechanist_amplify":
			t.check(not lv.eligible(cid), "只有传动不足以增幅")
			lv.taken["card_mechanist_charge"] = 1
			t.check(lv.eligible(cid), "传动加蓄力允许增幅")
			lv.taken.erase("card_mechanist_charge")
			lv.taken["card_mechanist_shift"] = 1
		t.check(lv.eligible(cid), "满足条件可选 %s" % cid)
		lv.taken[String(cid)] = maxi(1, int(row.max))
		if cid in MechanistCase.EXPANSIONS:
			t.check(lv.eligible(cid), "尚有空间允许复选 %s" % cid)
		else:
			t.check(not lv.eligible(cid), "满级退出 %s" % cid)
		lv.taken = original.duplicate()
	t.eq(local, {&"mechanist": 23, &"astrologer": 20, &"scavenger": 22}[r.character_id], "角色独立牌数")
	for key in [&"gear_case", &"star_ruler", &"rag_bag", &"ratchet_hammer", &"metal_clasp", &"link_pin"]:
		t.check(key not in r.items.ids(), "专属物不进通用随机库 %s" % key)
