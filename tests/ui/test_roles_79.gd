extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"brutus"]:
		t.begin("轻装赶路、归途 %s" % id)
		var prefix := "roles79_%s" % id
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

	var keys := ["light", "home"]
	if id == &"brutus":
		S.skip_opening_pick(game.base(), r)
	for key in keys:
		var card := StringName("card_%s_%s" % [id, key])
		var special := lv.rules().is_qual(card)
		for i in 15:
			if lv.pending() <= 0:
				lv.gain(lv.rules().cost_at(lv.level()), &"test")
			if lv._next_is_qual() == special:
				break
			if not lv.offer().is_empty():
				lv.pick(0)
		preload("res://tests/ui/test_roles_63.gd")._take(t, game, lv, card)
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式续玩")
		return
	r = f.run
	lv = LevelModule.of(r)
	for key in keys:
		t.eq(lv.count_of(StringName("card_brutus_" + key)), 1, "存档牌层")
	var cd := CountdownModule.of(r)
	t.check(cd != null and cd.has_countdown(), "本图有倒计时")
	_gate(t, r)
	var initial := cd.spent()
	var path: Array[int] = [6, 5, 6]
	var preview := ActionPreview.of(r, path)
	t.check(not r.map.layout_meta.has("brutus_refund"), "预览不入账")
	for id2 in path:
		t.check(f.step_to(id2), "首次及两次回访")
		for j in 20:
			if not GameFlow.is_overlay(f.screen):
				break
			if f.screen == GameFlow.Screen.LOOT:
				f.discard_loot()
			elif f.screen == GameFlow.Screen.EVENT and r.events.pending_event() != null:
				f.choose_event(r.events.pending_event().options.size() - 1)
			else:
				S.settle_one(f)
	t.eq(cd.spent() - initial, preview.get(ActionPreview.COUNTDOWN), "回访预览与实走一致")
	t.eq(int(r.map.layout_meta.get("brutus_refund", {}).get("refunded", 0)), 1, "归途返一")
	t.check(f.save_and_quit() and f.continue_run(), "保留首访余数及回访已返")
	r = f.run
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
	t.eq(int(r.map.layout_meta.get("brutus_refund", {}).get("refunded", 0)), 2, "首访三次再返一")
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


static func _gate(t: TestCase, original: RunState) -> void:
	const Ledger := preload("res://tests/run/test_p02_ledger.gd")
	var s := Ledger._reload(original)
	s.travel.on_node_event = func(_n): pass
	t.check(s.travel.step_to(6) and s.travel.step_to(5), "首访与第一次回访")
	var cd := CountdownModule.of(s)
	while cd.left() > 1 and s.travel.clock.total < 1000:
		s.travel.clock.total += 1
	t.eq(cd.left(), 1, "末点")
	s.travel.arrival_gate = func(_i, _first): return true
	t.check(s.travel.step_to(6) and s.travel.is_holding(), "第二次回访拦截")
	t.eq(cd.left(), 0, "未提前返时")
	t.eq(s.phase, RunState.Phase.ON_MAP, "待放行未超时")
	for finish in [true, false]:
		var saved := Ledger._reload(s)
		saved.travel.on_node_event = func(_n): pass
		if finish:
			t.check(saved.travel.finish_arrival(), "读档放行")
			t.check(not saved.travel.finish_arrival(), "不能再次兑现")
			t.eq(CountdownModule.of(saved).left(), 1, "抵达返时")
			t.eq(saved.phase, RunState.Phase.ON_MAP, "仍在地图")
		else:
			t.check(saved.travel.cancel_arrival(), "读档取消")
			t.check(saved.phase != RunState.Phase.ON_MAP, "取消按原价超时")
		saved.dispose()
	s.dispose()
