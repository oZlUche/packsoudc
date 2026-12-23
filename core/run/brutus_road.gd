extends RefCounted

const Roles := preload("res://core/run/role_rules.gd")


static func arrive(run: RunState, intent: MoveIntent, fresh: bool) -> void:
	var meta := run.map.layout_meta
	var walk := intent.kind == MoveIntent.STEP
	if Roles.rank(run, "haul") > 0:
		meta["haul_left"] = 3 if walk else 0
	meta["return_guard"] = walk and not fresh and Roles.rank(run, "return_guard") > 0
	if walk and fresh and Roles.rank(run, "ration") > 0:
		var count := int(meta.get("ration_steps", 0)) + 1
		meta["ration_steps"] = count % 4
		if count >= 4:
			meta["ration_ready"] = true


static func compile(run: RunState, spec: CombatantSpec) -> void:
	if run == null:
		return
	if _breath_active(run):
		var breath := _breath(run)
		if breath > 0:
			spec.baseline.ensure(BattleStats.MAX_ARMOR).base += roundi(spec.max_hp * 0.1 * breath)
	if run.map == null:
		return
	var meta := run.map.layout_meta
	if meta.get("ration_ready", false):
		spec.ration_pct = 5 * mini(5, Roles.rank(run, "ration"))
	if meta.get("return_guard", false):
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += roundi(spec.max_hp * 0.03 * Roles.rank(run, "return_guard"))
	var reserve_rank := clampi(Roles.rank(run, "reserve"), 0, 5)
	if reserve_rank > 0:
		var hearts := maxi(0, int(run.vitality.current))
		if hearts > 0:
			spec.baseline.ensure(BattleStats.MAX_ARMOR).base += roundi(spec.max_hp * 0.005 * hearts * reserve_rank)
	var unload_rank := clampi(Roles.rank(run, "unload"), 0, 5)
	if unload_rank > 0:
		var capacity := maxi(0, run.carry_capacity())
		var weight := clampi(run.carry_weight(), 0, capacity)
		if weight > 0:
			spec.unload_fp += roundi(float(weight * StatMath.ONE) * 0.2 * unload_rank)


static func consume(run: RunState) -> void:
	if run == null:
		return
	if run.map != null:
		run.map.layout_meta.erase("ration_ready")
		run.map.layout_meta.erase("return_guard")
	if _breath_active(run):
		var lv := LevelModule.of(run)
		if lv != null:
			lv.god_state.erase("brutus_breath")


static func restored(run: RunState, delta: int, reason: StringName) -> void:
	if run == null or delta <= 0:
		return
	if reason != &"rest" and reason != &"field_rest":
		return
	if not _breath_active(run):
		return
	var lv := LevelModule.of(run)
	if lv == null:
		return
	var count := maxi(0, int(lv.god_state.get("brutus_breath", 0))) + delta
	lv.god_state["brutus_breath"] = count


static func _breath(run: RunState) -> int:
	if run == null:
		return 0
	var lv := LevelModule.of(run)
	if lv == null:
		return 0
	return maxi(0, int(lv.god_state.get("brutus_breath", 0)))


static func _breath_active(run: RunState) -> bool:
	return run != null and Roles.rank(run, "breath") > 0


static func discount(run: RunState, rules: Array) -> int:
	if run == null or run.board == null:
		return 0
	var packer_rank := clampi(Roles.rank(run, "packer"), 0, 5)
	if packer_rank <= 0:
		return 0
	var board := run.board
	var packer_pct := -10 * packer_rank
	var before := 0.0
	var after := 0.0
	for raw in board.items():
		var inst := raw as ItemInstance
		if inst == null or inst.def == null:
			continue
		var weight := ItemWeight.of_in(inst, board)
		if weight == 0:
			continue
		var base_factor := _weight_factor(inst.def, rules, 0)
		before += float(weight) * base_factor
		if _is_cargo(run, inst):
			after += float(weight) * _weight_factor(inst.def, rules, packer_pct)
		else:
			after += float(weight) * base_factor
	return maxi(0, roundi(before) - roundi(after))


static func load_armor(run: RunState) -> int:
	if run == null:
		return 0
	var capacity := maxi(0, run.carry_capacity())
	var weight := maxi(0, run.carry_weight())
	weight = mini(weight, capacity)
	if weight <= 0:
		return 0
	var straps_rank := clampi(Roles.rank(run, "straps"), 0, 5)
	var pct := 50 + 10 * straps_rank
	return roundi(float(weight) * float(pct) * 0.01 * float(StatMath.ONE))


static func _is_cargo(run: RunState, inst: ItemInstance) -> bool:
	if run == null or inst == null or inst.def == null:
		return false
	var def := inst.def
	if inst.is_locked_by_player() or inst.is_pinned():
		return false
	if run.board != null and run.board.is_locked(inst.uid):
		return false
	if def.is_bag or def.is_commission() or def.is_signature() or def.is_keepsake() or def.is_ticket():
		return false
	if not (def.has_tag(&"material") or def.is_valuable() or def.is_bullion()):
		return false
	if _has_effect(def):
		return false
	if not ItemAffixes.of(inst).is_empty():
		return false
	if inst.state.has(TempLayers.MARK_KEY):
		return false
	return true


static func _has_effect(def: ItemDef) -> bool:
	if def == null:
		return false
	if def.has_effect() or def.combat != null or def.adjacency != null:
		return true
	if def.growth != null or def.enchant != null or def.wild != null:
		return true
	if not def.effects.is_empty() or not def.applies.is_empty() or not def.wild_applies.is_empty():
		return true
	if not def.faith_bonuses.is_empty() or not def.bag_mods.is_empty() or not def.eat_trait.is_empty():
		return true
	if def.eat_steps > 0:
		return true
	return false


static func _weight_factor(def: ItemDef, rules: Array, extra_pct: int) -> float:
	var additive := extra_pct
	var multiplier := 1.0
	if def == null:
		return multiplier
	for raw_rule in rules:
		if not (raw_rule is Dictionary):
			continue
		var rule := raw_rule as Dictionary
		var tags_value: Variant = rule.get("tags", [])
		if not (tags_value is Array):
			continue
		var matched := false
		for raw_tag in (tags_value as Array):
			if def.has_tag(StringName(raw_tag)):
				matched = true
				break
		if not matched:
			continue
		var pct := int(rule.get("percent", 0))
		if bool(rule.get("multiply", false)):
			multiplier *= (100.0 + float(pct)) / 100.0
		else:
			additive += pct
	return (100.0 + float(additive)) / 100.0 * multiplier


## 76：开战前把棋盘上的货按重量排成抛掷清单（战斗里由 [code]core/battle/brutus_toss.gd[/code] 按这份清单结算；101 第 5 刀：读一局的这一半住在 core/run）
static func toss_spec(run: RunState, layers: int) -> Dictionary:
	var out := {"layers": clampi(layers, 0, preload("res://core/battle/brutus_toss.gd").MAX_CHAIN_LEVEL), "items": []}
	if run == null:
		return out
	var board = run.board
	if board == null:
		return out
	var candidates: Array = []
	var index := 0
	for inst: ItemInstance in board.items():
		if not _is_cargo(run, inst):
			index += 1
			continue
		var weight := int(ItemWeight.of(inst.def))
		candidates.append({
			"uid": inst.uid,
			"weight": weight,
			"index": index,
			"x": inst.origin.x,
			"y": inst.origin.y,
		})
		index += 1
	candidates.sort_custom(func(a, b):
		if int(a["weight"]) != int(b["weight"]):
			return int(a["weight"]) > int(b["weight"])
		if int(a["y"]) != int(b["y"]):
			return int(a["y"]) < int(b["y"])
		if int(a["x"]) != int(b["x"]):
			return int(a["x"]) < int(b["x"])
		return int(a["index"]) < int(b["index"])
	)
	var items: Array = []
	for c in candidates:
		items.append({"uid": int(c["uid"]), "weight": int(c["weight"])})
	out["items"] = items
	return out
