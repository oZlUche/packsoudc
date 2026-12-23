## 星轨导师（82）在战斗里的三处结算：开局把最早出手的武器提前、开幕护甲、直伤加成。
## 数值由 core/run/guide_rewards.gd 开战前写进战斗基线（下面三个键）；这里只读基线（101 第 5 刀：战斗不认识一局）
extends RefCounted

const KEY_CORE_DAMAGE_PCT := &"sg_core_damage_pct"
const KEY_CORE_HASTE_PCT := &"sg_core_haste_pct"
const KEY_CORE_OPENING_ARMOR_PCT := &"sg_core_opening_armor_pct"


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
