extends RefCounted
## MOD-07 A1：局内七项能力的单关（暂存、合成、地图增益、腰带、主动技能、进食与营地餐食、烤制）。

const SK := preload("res://tests/run/test_character_skills.gd")
const K := preload("res://core/run/mod_07/mod07_keys.gd")
const C := preload("res://core/run/mod_07/mod07_config.gd")


static func _start(c: TestSupport.Content, flags: Dictionary, ch: CharacterDef = null) -> RunState:
	for seed_ in range(1, 60):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName], {},
			[] as Array[StringName], ch, [], null, {}, &"", {RunState.SWITCH_INPUT: flags})
		if s != null:
			s.pick_spawn(s.map.entry_ids[0])
			return s
	return null


static func _def_where(c: TestSupport.Content, pred: Callable) -> ItemDef:
	var ids: Array = c.items.ids(true)
	ids.sort()
	for id in ids:
		var d := c.items.get_def(id)
		if d != null and pred.call(d):
			return d
	return null


static func _neighbour(s: RunState) -> int:
	var moves := s.travel.available_moves()
	return moves[0] if not moves.is_empty() else -1


static func _go(s: RunState, id: int) -> bool:
	s.events.pending = {}
	s.events.pending_battle = {}
	return s.step_to(id)


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-07 · 新增独立键：默认开、关、坏值回默认、快照与续玩")
	var none := C.from({})
	t.check(none.on(K.SKILLS) and none.on(K.ROAST), "未写 = 开")
	var off := C.from({"run.skills": false, "run.roast": "no"})
	t.check(not off.on(K.SKILLS), "关主动技能")
	t.eq(off.query(K.SKILLS).reason, "disabled", "原因 disabled")
	t.check(off.on(K.ROAST), "坏值不启用新候选，回到默认开")
	t.eq(off.query(K.ROAST).reason, "invalid", "原因 invalid")
	t.eq(off.query(&"run.nope").reason, "unknown", "不认识的键")
	t.eq(K.ABILITIES.size(), 8, "七项能力 + 营地餐食，键表完整")
	for a in K.ABILITIES:
		var e: Dictionary = K.ABILITIES[a]
		t.check(e.kind == "own" or RunModules.standard({}, e.key).size() == 1, "%s 沿用已有模块键 %s" % [a, e.key])
	var c := TestSupport.load_content("free_mode")
	var s := _start(c, {"run.skills": false})
	t.not_null(s, "开局")
	if s == null:
		return
	t.check(not s.mod07.on(K.SKILLS), "开局冻结")
	var d := JSON.parse_string(JSON.stringify(s.to_dict())) as Dictionary
	t.eq(d.mod07, {"run.skills": false}, "存档带原值快照")
	var replay := RunState.from_dict(d, c.chapter, c.items, c.enemies, c.sets)
	t.check(not replay.mod07.on(K.SKILLS), "回放按快照")
	var formal := RunState.from_dict(d, c.chapter, c.items, c.enemies, c.sets, null, {})
	t.check(formal.mod07.on(K.SKILLS), "正式续玩按当前共享设置")
	for x in [s, replay, formal]:
		x.dispose()


static func run_stash(t: TestCase) -> void:
	t.begin("MOD-07 · 关暂存：原有暂存只可取回，离点遗留的实物留在该点，不丢、不带走、不复制")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c, {})
	t.not_null(s, "开局")
	if s == null:
		return
	var a := s.travel.current_id
	var b := _neighbour(s)
	t.check(b >= 0, "有邻点")
	var old := ItemInstance.create(c.items.get_def(&"shortsword"))
	s.storage.insert(old)
	t.check(_go(s, b), "开着暂存走开")
	t.eq(NodeStorageModule.of(s).stored_at(a).size(), 1, "旧暂存留在起点")
	t.check(s.set_module_enabled(&"node_storage", false), "暂停暂存")
	var loose := ItemInstance.create(c.items.get_def(&"shortsword"))
	s.storage.insert(loose)
	t.check(_go(s, a), "带着地上的东西回起点")
	t.check(s.storage.has_item(old.uid), "暂停时旧暂存照样取回")
	t.check(not s.storage.has_item(loose.uid), "地上的东西没跟着走")
	t.eq(s.ground_kept.stored_at(b).size(), 1, "遗留实物按原整理流程留在 %d" % b)
	var mod := s.modules[&"node_storage"] as NodeStorageModule
	t.check(mod.stored_at(a).is_empty(), "取回后不留副本")
	s.storage.remove(old.uid)
	if not s.board.try_add(old, true):
		s.storage.insert(old)
	var saved := RunSave.to_text(s)
	t.check(_go(s, b), "再去 %d" % b)
	t.check(s.storage.has_item(loose.uid), "回来取回遗留的那件")
	t.eq(s.storage.items().filter(func(x): return x.uid == loose.uid).size(), 1, "只有一件，不复制")
	t.check(s.ground_kept.stored_at(b).is_empty(), "取回后该点清空")
	var back := RunSave.from_text(saved, c.items, c.enemies, c.sets, null, {"node_storage": false})
	t.not_null(back, "带遗留存读")
	if back != null:
		t.eq(back.ground_kept.stored_at(b).size(), 1, "遗留实物跟存档")
		back.dispose()
	s.dispose()
	var bare := _start(c, {"node_storage": false})
	t.check(NodeStorageModule.of(bare) == null, "开局就关暂存")
	var x0 := bare.travel.current_id
	var x1 := _neighbour(bare)
	var item := ItemInstance.create(c.items.get_def(&"shortsword"))
	bare.storage.insert(item)
	t.check(_go(bare, x1) and not bare.storage.has_item(item.uid), "未装暂存也不带走")
	t.check(_go(bare, x0) and bare.storage.has_item(item.uid), "回去取回")
	t.check(bare.to_dict().modules.is_empty() or not bare.to_dict().modules.has("node_storage"), "不造暂存模块")
	bare.dispose()


static func run_craft_buff_belt(t: TestCase) -> void:
	t.begin("MOD-07 · 关合成摆放照常、关增益不发、禁腰带不冻固有技能")
	var c := SK._content()
	var ch := SK._assaulter(SK._character(c, &"marcus"))
	var s := _start(c, {"crafting": false, "buff": false, "belt": false}, ch)
	t.not_null(s, "开局")
	if s == null:
		return
	t.check(CraftingModule.of(s) == null, "合成关")
	var sword := ItemInstance.create(c.items.get_def(&"shortsword"))
	t.check(s.board.try_add(sword, true), "关合成照常摆放")
	var loose := ItemInstance.create(c.items.get_def(&"shortsword"))
	s.storage.insert(loose)
	t.check(s.storage.has_item(loose.uid), "地上照常放")
	t.check(not s.hooks.has(&"grant_map_buff"), "地图增益不发")
	t.check(not s.hooks.has(&"belt_use"), "腰带不能用")
	var skill: RunSkill = s.skills.active_skills()[0]
	t.eq(s.skills.can_use(skill.id), "", "禁腰带时固有主动技能照常")
	t.eq(s.use_skill(skill.id), "", "照常使用")
	s.dispose()
	var off := _start(c, {"run.skills": false}, ch)
	var sk: RunSkill = off.skills.active_skills()[0]
	t.ne(off.skills.can_use(sk.id), "", "关主动技能：不能用")
	t.ne(off.use_skill(sk.id), "", "直调也拒绝")
	t.eq(off.skills.uses_of(sk.id), sk.uses, "不扣次数")
	t.check(BeltModule.of(off) != null, "关主动技能不影响腰带")
	off.dispose()


static func run_food_roast(t: TestCase) -> void:
	t.begin("MOD-07 · 关营地餐食仍可吃口粮；关烤制不改生食规则")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c, {"meal": false, "run.roast": false})
	t.not_null(s, "开局")
	if s == null:
		return
	t.check(MealModule.of(s) == null and FoodModule.of(s) != null, "餐食关、进食开")
	var food := _def_where(c, func(d): return FoodModule.is_edible(d) and not Roast.is_raw_meat(d))
	t.not_null(food, "有口粮")
	if food != null:
		var inst := ItemInstance.create(food)
		t.check(s.board.try_add(inst, true), "口粮上棋盘")
		t.check(FoodModule.can_eat(s, inst), "关营地餐食仍可吃")
		t.check(not FoodModule.of(s).eat(inst).is_empty(), "吃了")
	var raw := _def_where(c, func(d): return Roast.is_raw_meat(d))
	t.not_null(raw, "有生肉")
	var fire := -1
	for id in s.map.node_ids():
		if NodeEvents.effective_type(s.map.get_node(id)) == &"rest":
			fire = id
			break
	t.check(fire >= 0, "图上有篝火")
	if raw != null and fire >= 0:
		var meat := ItemInstance.create(raw)
		t.check(s.board.try_add(meat, true), "生肉上棋盘")
		s.travel.current_id = fire
		t.check(Roast.at_fire(s) and not Roast.can_roast(s), "在篝火边但本趟不能烤")
		t.is_null(Roast.roast_on_board(s, meat), "单件烤拒绝")
		t.eq(Roast.roast_all_on_board(s), 0, "全部烤拒绝")
		t.check(s.board.get_item(meat.uid) != null, "生肉原样")
		var on := _start(c, {})
		t.check(Roast.is_raw_meat(raw) and Roast.enabled(on), "生肉判定不看开关，另一局照常可烤")
		var meat2 := ItemInstance.create(raw)
		on.board.try_add(meat2, true)
		var meat3 := ItemInstance.create(raw)
		s.board.try_add(meat3, true)
		t.eq(FoodModule.can_eat(s, meat3), FoodModule.can_eat(on, meat2), "关烤制时生肉能不能吃与开着一样")
		on.dispose()
	s.dispose()
