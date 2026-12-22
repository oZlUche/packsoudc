extends RefCounted

const Roles := preload("res://core/run/role_rules.gd")


static func arrive(run: RunState, intent: MoveIntent, fresh: bool) -> void:
	var meta := run.map.layout_meta
	var walk := intent.kind == MoveIntent.STEP
	meta["return_guard"] = walk and not fresh and Roles.rank(run, "return_guard") > 0
	if walk and fresh and Roles.rank(run, "ration") > 0:
		var count := int(meta.get("ration_steps", 0)) + 1
		meta["ration_steps"] = count % 4
		if count >= 4:
			meta["ration_ready"] = true


static func compile(run: RunState, spec: CombatantSpec) -> void:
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
	run.map.layout_meta.erase("ration_ready")
	run.map.layout_meta.erase("return_guard")
