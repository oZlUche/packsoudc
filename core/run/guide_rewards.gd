extends RefCounted

const KEY_CORE_DAMAGE_PCT := &"sg_core_damage_pct"
const KEY_CORE_HASTE_PCT := &"sg_core_haste_pct"
const KEY_CORE_OPENING_ARMOR_PCT := &"sg_core_opening_armor_pct"


static func compile(run: RunState, spec: CombatantSpec) -> void:
	if run == null or spec == null:
		return
	if run.character_id != &"astrologer" or run.active_faith_id() != &"":
		return
	var state: Dictionary = run.map.layout_meta.get("star_guide", {})
	if state.is_empty() or bool(state.get("deviation", false)):
		return
	if spec.baseline == null:
		spec.baseline = StatSet.new()
	var kind := StringName(state.get("kind", &""))
	var stars: int = int(state.get("stars", 0))
	if kind == &"extract":
		var pct: float = minf(float(stars), 6.0) * 0.03
		if pct > 0.0:
			var armor := StatMath.mul(spec.max_hp, StatMath.from_float(pct))
			var entry := spec.baseline.ensure(BattleStats.MAX_ARMOR)
			entry.base += armor
	elif kind == &"core":
		var damage_pct: float = minf(float(stars), 6.0) * 5.0
		spec.baseline.ensure(KEY_CORE_DAMAGE_PCT).base = int(damage_pct)
		var haste_pct: float = 0.0
		if stars >= 3:
			haste_pct += 15.0
		if stars >= 6:
			haste_pct += 15.0
		spec.baseline.ensure(KEY_CORE_HASTE_PCT).base = int(haste_pct)
		if bool(state.get("arrived", false)) and not state.get("opening_used", false):
			spec.baseline.ensure(KEY_CORE_OPENING_ARMOR_PCT).base = 10


static func award(run: RunState, result: Dictionary) -> void:
	if run == null or result.is_empty():
		return
	if run.character_id != &"astrologer" or run.active_faith_id() != &"":
		return
	var state: Dictionary = run.map.layout_meta.get("star_guide", {})
	if state.is_empty() or bool(state.get("deviation", false)):
		return
	var kind := StringName(state.get("kind", &""))
	if kind != &"extract":
		return
	var milestone: int = int(result.get("milestone", 0))
	if milestone != 3 and milestone != 6:
		return
	if _issued_has(state, milestone):
		return
	var at: int = int(result.get("break", -1))
	var node: MapNode = null
	if at >= 0:
		node = run.map.get_node(at)
	if node == null:
		return
	var mats := _material_candidates(run)
	if mats.is_empty():
		return
	var depth: float = run.events._depth_of(node)
	var weights := SearchSession.item_weights(mats, run.events.rules.search, run.items, depth, node.danger, node.produce)
	var rng := run.events._rng_for(node, "star_guide_%d" % milestone)
	if weights.max() <= 0.0:
		return
	var picked := SearchSession._pick(mats, weights, rng)
	var def := run.items.get_def(picked)
	if def == null:
		return
	if not run.storage.room_for(1):
		return
	var inst := ItemInstance.create(def)
	if not run.storage.insert(inst, -1):
		return
	state["sg_material_%d" % milestone] = String(picked)
	_mark_issued(state, milestone)


static func haste(ctx: BattleContext, owner: CombatantRuntime) -> void:
	if ctx == null or owner == null or owner.base == null:
		return
	var total_pct: float = float(owner.base.total_of(KEY_CORE_HASTE_PCT))
	if total_pct <= 0.0:
		return
	total_pct = clampf(total_pct + float(owner.glimmer_pct), 0.0, 100.0)
	var best_rt := _select_earliest_weapon(ctx, owner)
	if best_rt == null:
		return
	var current := int(best_rt.state[CooldownCadence.READY_AT])
	var glimmer_pct := float(owner.glimmer_pct)
	var base_t: float = float(current)
	if glimmer_pct > 0.0 and glimmer_pct < 100.0:
		base_t = float(current) * 100.0 / (100.0 - glimmer_pct)
	var reduced := maxi(0, int(roundf(base_t * (100.0 - total_pct) / 100.0)))
	best_rt.state[CooldownCadence.READY_AT] = reduced


static func opening(ctx: BattleContext, owner: CombatantRuntime) -> void:
	if ctx == null or owner == null or owner.base == null:
		return
	var pct: float = float(owner.base.total_of(KEY_CORE_OPENING_ARMOR_PCT))
	if pct <= 0.0:
		return
	owner.base.ensure(KEY_CORE_OPENING_ARMOR_PCT).base = 0
	var best_rt := _select_earliest_weapon(ctx, owner)
	if best_rt == null:
		var max_hp := owner.resources.maximum(BattleStats.RES_HP)
		var armor := StatMath.mul(max_hp, StatMath.from_float(pct / 100.0))
		if armor > 0:
			owner.add_max(BattleStats.RES_ARMOR, armor)
		return
	var rc := RuleContext.create(ctx, owner, best_rt)
	rc.kind = RuleEngine.KIND_EXTRA
	rc.parent = -1
	rc.root = -1
	RuleEngine._settle(ctx, owner, best_rt, rc, null)


static func damage(owner: CombatantRuntime, amount: int) -> int:
	if owner == null or owner.base == null:
		return amount
	var pct: float = float(owner.base.total_of(KEY_CORE_DAMAGE_PCT))
	if pct <= 0.0:
		return amount
	var mult := StatMath.from_float(pct / 100.0)
	var bonus := StatMath.mul(amount, mult)
	return amount + bonus


static func _select_earliest_weapon(ctx: BattleContext, owner: CombatantRuntime) -> RuleRuntime:
	var best_t: int = 9223372036854775807
	var best_rt: RuleRuntime = null
	for rule_rt in owner.rules:
		var rrt := rule_rt as RuleRuntime
		if rrt == null or rrt.source_uid == 0 or rrt.rule == null or not rrt.rule.is_valid():
			continue
		if owner.stopped_uids.has(rrt.source_uid):
			continue
		if not rrt.rule.trigger.is_self_driven():
			continue
		if not owner.tags_of(rrt.source_uid).has(&"weapon"):
			continue
		if not rrt.rule.cadence is CooldownCadence:
			continue
		var cd := rrt.rule.cadence as CooldownCadence
		if cd == null:
			continue
		var t: int = cd.next_time(RuleContext.create(ctx, owner, rrt), 0)
		if t == Cadence.NEVER:
			continue
		if t < best_t or (t == best_t and best_rt != null and rrt.order < best_rt.order):
			best_t = t
			best_rt = rrt
	return best_rt


static func _issued_has(state: Dictionary, milestone: int) -> bool:
	var issued: Dictionary = state.get("sg_material_issued", {})
	return issued.has(milestone) or issued.has(str(milestone))


static func _mark_issued(state: Dictionary, milestone: int) -> void:
	var issued: Dictionary = state.get("sg_material_issued", {})
	issued[str(milestone)] = true
	state["sg_material_issued"] = issued


static func _material_candidates(run: RunState) -> Array[StringName]:
	var pool: Array[StringName] = SearchSession.candidates(run.events.rules.search, run.items)
	var mats: Array[StringName] = []
	for id in pool:
		var def := run.items.get_def(id)
		if def == null or not SearchSession.is_material(def):
			continue
		if def.is_unique():
			continue
		mats.append(id)
	return mats
