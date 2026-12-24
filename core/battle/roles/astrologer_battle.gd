## 占星师在战斗里的专属部分（报告 478）。牌和星路的数值由 [AstrologerRun] 开战前填好。
##
## - 【拾光】、引星「征途」：缩短最早那件武器的首次等待，见 [method opening]
## - 引星「征途」：直接伤害加成是 [DamageAmp]；进核心战先白打一次，见 [method entered]
## - 【连星】：猎户座追加一次、天秤座回一口血
## - 【借星】【合相】：第一次有效治疗多回几成，见 [method healing]、[FirstHealMore]；加伤害的两条是 [DamageAmp]
## - 【辉映】：武器自主出手少耗耐力；经尺上排两件治疗品：首次治疗多回几点
class_name AstrologerBattle
extends RoleBattle

#region 牌（开战前填好）
## 【辉映】武器 uid → 自主出手少耗百分之几
var discount: Dictionary = {}
## 经尺的首次治疗额外回多少（定点）
var stream := 0
## 【拾光】首次等待缩短百分之几
var glimmer := 0
## 引星「征途」：直接伤害加百分之几、首次等待再缩短百分之几、开战白打一次（没有武器就按生命上限给百分之几的护甲；0 = 不打）
var guide_damage := 0
var guide_haste := 0
var guide_strike := 0
## 猎户座、天秤座这一场用得上吗（用掉就没了）
var orion := false
var libra := false
## 【借星】借到水：第一次有效治疗多回百分之几
var first_heal := 0
#endregion

#region 场上（只在这一场里）
## 上面那次用掉了；【合相】同线的药已经多回过一次的（uid → true）
var first_heal_spent := false
var rung: Dictionary = {}
#endregion


## [CombatantSpec] 或 [CombatantRuntime] 上的那一份；没有就现放一份
static func of(holder: RefCounted) -> AstrologerBattle:
	var role := holder.get("role") as AstrologerBattle
	if role == null:
		role = AstrologerBattle.new()
		holder.set("role", role)
	return role


func fresh() -> RoleBattle:
	var r := AstrologerBattle.new()
	r.discount = discount.duplicate()
	r.stream = stream
	r.glimmer = glimmer
	r.guide_damage = guide_damage
	r.guide_haste = guide_haste
	r.guide_strike = guide_strike
	r.orion = orion
	r.libra = libra
	r.first_heal = first_heal
	return r


func started(me: CombatantRuntime) -> void:
	if guide_damage > 0:
		me.amps.append(DamageAmp.make(&"star_guide", guide_damage, DamageAmp.When.ALWAYS, DamageAmp.At.SWING))


#region 开场
## 拾光先缩短；征途和拾光的百分数相加，从没缩短的时刻重新算一次
func opening(ctx: BattleContext, me: CombatantRuntime) -> void:
	if glimmer > 0:
		var first := _earliest_weapon(ctx, me)
		if first != null:
			var wait := (first.rule.cadence as CooldownCadence).next_time(RuleContext.create(ctx, me, first), 0)
			first.state[CooldownCadence.READY_AT] = maxi(0, roundi(float(wait) * (100.0 - float(clampi(glimmer, 0, 100))) / 100.0))
	if guide_haste <= 0:
		return
	var best := _earliest_weapon(ctx, me)
	if best == null:
		return
	var base := float(int(best.state[CooldownCadence.READY_AT]))
	if glimmer > 0 and glimmer < 100:
		base = base * 100.0 / (100.0 - float(glimmer))
	var total := clampf(float(guide_haste + glimmer), 0.0, 100.0)
	best.state[CooldownCadence.READY_AT] = maxi(0, int(roundf(base * (100.0 - total) / 100.0)))


func entered(ctx: BattleContext, me: CombatantRuntime) -> void:
	if guide_strike <= 0:
		return
	var pct := guide_strike
	guide_strike = 0
	var best := _earliest_weapon(ctx, me)
	if best == null:
		var armor := StatMath.mul(me.resources.maximum(BattleStats.RES_HP), StatMath.from_float(pct / 100.0))
		if armor > 0:
			me.add_max(BattleStats.RES_ARMOR, armor)
		return
	var rc := RuleContext.create(ctx, me, best)
	rc.kind = RuleEngine.KIND_EXTRA
	rc.parent = -1
	rc.root = -1
	RuleEngine._settle(ctx, me, best, rc, null)


static func _earliest_weapon(ctx: BattleContext, owner: CombatantRuntime) -> RuleRuntime:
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
#endregion


#region 出手与治疗
func price(rc: RuleContext, key: StringName, amount: int) -> int:
	if rc.kind != RuleEngine.KIND_AUTO or key != BattleStats.RES_STAMINA or discount.is_empty():
		return amount
	return roundi(amount * (100 - int(discount.get(rc.source_uid(), 0))) / 100.0)


## 猎户座：首件武器自主出手成了，免耐力再来一次
func acted(rc: RuleContext) -> void:
	var me := rc.owner
	if not orion or not me.tags_of(rc.source_uid()).has(&"weapon"):
		return
	orion = false
	if not me.is_alive() or rc.opponent() == null or not rc.opponent().is_alive() or not me.owns_rule(rc.runtime):
		return
	var bonus := RuleContext.create(rc.battle, me, rc.runtime)
	bonus.kind = RuleEngine.KIND_EXTRA
	bonus.root = rc.root
	bonus.parent = rc.fire_seq
	RuleEngine._settle(rc.battle, me, rc.runtime, bonus, null)


func healing(me: CombatantRuntime, amount: int) -> int:
	if first_heal <= 0 or first_heal_spent or amount <= 0 or not hurt_now(me):
		return amount
	first_heal_spent = true
	return amount + StatMath.mul(amount, StatMath.from_percent(first_heal))


## 没满血，回了才算有效
static func hurt_now(me: CombatantRuntime) -> bool:
	return me.resources.current(BattleStats.RES_HP) < me.resources.maximum(BattleStats.RES_HP)


func heal_more(_me: CombatantRuntime) -> int:
	var extra := stream
	stream = 0
	return extra


## 天秤座：第一次受伤后还活着，回已损生命的两成
func aftermath(ctx: BattleContext, me: CombatantRuntime, victim: CombatantRuntime, packet: DamagePacket) -> void:
	if not libra or me != victim or packet.applied >= 0 or me.resources.current(BattleStats.RES_HP) <= 0:
		return
	libra = false
	var missing := me.resources.maximum(BattleStats.RES_HP) - me.resources.current(BattleStats.RES_HP)
	if missing > 0:
		me.heal(ctx, roundi(missing * 0.2))
#endregion
