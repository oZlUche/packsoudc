extends RefCounted

const E := preload("res://tests/run/test_erosion.gd")
const A := preload("res://tests/run/test_ten_ascensions_320.gd")
const Fuse := preload("res://tests/run/test_blessed_fusion_312.gd")


static func _walk(t: TestCase, s: RunState, dest: int, wait := false) -> void:
	var clock := s.travel.clock.total
	var vit := s.vitality.current
	var rng := s.rng.to_dict().duplicate(true)
	var ids := s.board.items().map(func(i): return i.uid)
	var field := s.travel.erosion
	var node := s.map.get_node(dest)
	var p := ActionPreview.waiting(s, 1) if wait else ActionPreview.of(s, [dest] as Array[int])
	t.eq([s.travel.clock.total, s.vitality.current, s.rng.to_dict()], [clock, vit, rng], "取消预告无消耗")
	t.eq([p[ActionPreview.ITEM_LAYER], ItemErosion.entry_warning(s, node)], [0, ""], "无毁装预警")
	var paid := [0]
	var record := func(_now: int, _max: int, delta: int, reason: StringName):
		if reason == &"erosion":
			paid[0] -= delta
	s.vitality.changed.connect(record)
	var origin := s.travel.current_id
	if wait:
		s.travel.wait(1)
	else:
		t.check(s.step_to(dest), "沿邻边进入")
	t.eq(s.travel.clock.total - clock, p[ActionPreview.ACTIONS], "预告步数")
	s.vitality.changed.disconnect(record)
	t.eq(paid[0], p[ActionPreview.VITALITY], "预告实扣一致")
	t.eq(s.board.items().map(func(i): return i.uid), ids, "装备保持")
	print("Q46 ", JSON.stringify([s.run_seed, s.difficulty_id, origin, dest, wait, field.depth_of(node), s.buff_context().erosion_resist, vit, s.vitality.current, paid[0], p[ActionPreview.VITALITY], p[ActionPreview.ACTIONS], ids, s.end_reason]))


static func run_path(t: TestCase) -> void:
	t.begin("Q46 正式难度与移动")
	var c := E._content()
	for level in range(8, 13):
		var d := A._by_id(StringName("ascension_%d" % level))
		var s := E._start(c, d)
		var field := s.travel.erosion
		t.check(field.mechanic.effects.any(func(e): return e is ErodeSpendVitality), "体力规则在")
		t.check(not field.mechanic.effects.any(func(e): return e is ErodeItemLayer), "无累层")
		if level == 9:
			s.vitality.set_max(30)
		var start := s.travel.current_id
		var to := s.travel.available_moves()[0]
		field.eroded_bands = s.map.get_node(to).erosion_band + 2
		_walk(t, s, to)
		if level == 9:
			field.eroded_bands = s.map.get_node(to).erosion_band + 3
			_walk(t, s, to, true)
			t.check(start in s.travel.available_moves(), "可折返")
			_walk(t, s, start)
	var chain := E._start(c, A._by_id(&"ascension_9"))
	chain.vitality.set_max(30)
	chain.travel.erosion.eroded_bands = chain.travel.erosion.max_band
	var start_id := chain.travel.current_id
	var next := chain.travel.available_moves()[0]
	var quote := ActionPreview.of(chain, [next, start_id] as Array[int])
	var spent := [0]
	chain.vitality.changed.connect(func(_c: int, _m: int, delta: int, reason: StringName):
		if reason == &"erosion":
			spent[0] -= delta)
	var before := chain.travel.clock.total
	_walk(t, chain, next)
	_walk(t, chain, start_id)
	t.eq([spent[0], chain.travel.clock.total - before], [quote[ActionPreview.VITALITY], quote[ActionPreview.ACTIONS]], "连续两步与整段一致")
	var resistant := A._by_id(&"ascension_9").duplicate(true) as DifficultyDef
	var resist := ErosionResist.new()
	resist.amount = 8
	resistant.effects.append(resist)
	var r := E._start(c, resistant)
	r.travel.erosion.eroded_bands = r.travel.erosion.max_band
	_walk(t, r, r.travel.available_moves()[0])
	t.eq(r.buff_context().erosion_resist, 8, "抗性已挂载")
	var empty := E._start(c, A._by_id(&"ascension_9"), [&"bag_leather"] as Array[StringName])
	empty.travel.erosion.eroded_bands = 3
	_walk(t, empty, empty.travel.available_moves()[0])
	var low := E._start(c, A._by_id(&"ascension_9"))
	var ends := [0]
	low.phase_changed.connect(func(_phase: int, reason: StringName):
		if reason == &"erosion":
			ends[0] += 1)
	low.vitality.current = 1
	low.travel.erosion.eroded_bands = low.travel.erosion.max_band
	_walk(t, low, low.travel.available_moves()[0])
	t.eq([low.end_reason, ends[0]], [&"erosion", 1], "耗尽结算")


static func run_legacy(t: TestCase) -> void:
	t.begin("Q46 旧快照、合成与撤离")
	var c := E._content()
	var old := A._by_id(&"ascension_9").duplicate(true) as DifficultyDef
	old.enemy_hp_percent = 99
	var mech := old.mechanics[0] as ErosionMechanic
	mech.effects.append(ErodeItemLayer.new())
	var custom := RunState.new()
	old.id = &"custom_9"
	custom.difficulty_id = old.id
	custom.difficulty_rules = JSON.stringify(ResourceSnapshot.dump(old))
	t.eq((custom.difficulty_from_snapshot().mechanics[0] as ErosionMechanic).effects.size(), mech.effects.size(), "同数字自定义难度不变")
	old.id = &"ascension_9"
	var s := E._start(c, A._by_id(old.id), [&"bag_leather", &"shortsword"] as Array[StringName])
	s.difficulty_rules = JSON.stringify(ResourceSnapshot.dump(old))
	var weapon: ItemInstance
	for it in s.board.items():
		if ItemErosion.eligible(it):
			weapon = it
	t.not_null(weapon, "唯一武器")
	ItemErosion.add(weapon)
	ItemErosion.add(weapon)
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	var resolved := back.resolve_difficulty(A._by_id(old.id))
	t.eq(resolved.enemy_hp_percent, 99, "旧档独立参数不漂移")
	t.eq(back.difficulty_rules, s.difficulty_rules, "保留原始快照")
	t.eq((resolved.mechanics[0] as ErosionMechanic).effects.size(), mech.effects.size() - 1, "只去旧累层")
	back.difficulty = resolved
	back.install_modules()
	back.vitality.set_max(30)
	var node := back.map.get_node(back.travel.current_id)
	A._deepen(back, node, 3)
	for i in 4:
		back.travel.erosion.settle(node, true)
	t.check(back.board.has_item(weapon.uid), "旧临界武器仍在")
	t.eq(ItemErosion.count(back.board.get_item(weapon.uid)), 2, "旧层不增")
	node.type = &"extract"
	back.wallet.earn(1000, &"test")
	t.check(back.try_extract(), "正常撤离结算入口")
	var result := RunResult.settle(back)
	t.eq(result.erosion_cleared, 1, "旧层清零")
	t.eq(result.carried.filter(func(i): return i.uid == weapon.uid).size(), 1, "实物唯一")
	print("Q46 legacy ", JSON.stringify([resolved.enemy_hp_percent, weapon.uid, result.erosion_cleared, result.outcome, result.carried.map(func(i): return i.uid)]))
	var f := Fuse._run()
	f.difficulty_id = old.id
	var knife := Fuse._put(f, &"knife_brute", Vector2i.ZERO)
	var vial := Fuse._put(f, &"poison_vial", Vector2i.RIGHT)
	for i in 3:
		ItemErosion.add(knife)
	t.check(CraftingModule.of(f).fuse(knife.uid, vial.uid)["ok"], "满层旧料合成")
	t.eq(f.board.items().filter(func(i): return i.def.id == &"poisoned_knife_brute").size(), 1, "完整成品仅一件")
