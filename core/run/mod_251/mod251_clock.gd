## MOD-251 普通武器的冷却快照：只读的「现在排在几时、按此刻属性一轮多长、受寒会拉长多少」，不调会写入的
## CooldownCadence.next_time（没排过时会写 READY_AT）与 chilled（会让寒冷减半）。轮转杖（CycleCadence）不归这里（MOD-245）。
class_name Mod251Clock
extends RefCounted


## 这条规则是不是本卡管的普通冷却（不是轮转杖）
static func is_plain(rt: RuleRuntime) -> bool:
	return rt != null and rt.rule != null and rt.rule.cadence is CooldownCadence and not (rt.rule.cadence is CycleCadence)


## 一方所有带普通冷却、来自装备的规则：[{uid, order, rt}]
static func rules_of(who: CombatantRuntime) -> Array:
	var out: Array = []
	for r in who.rules:
		var rt := r as RuleRuntime
		if rt.source_uid != 0 and is_plain(rt):
			out.append({"uid": rt.source_uid, "order": rt.order, "rt": rt})
	return out


## 按此刻属性的一轮时长（定点；与 CooldownCadence._duration 同算法，只读）
static func duration_now(who: CombatantRuntime, rt: RuleRuntime) -> int:
	var cad := rt.rule.cadence as CooldownCadence
	var from_stats := who.item_stat(rt.source_uid, BattleStats.COOLDOWN, -1)
	var period := from_stats if from_stats > 0 else StatMath.from_float(cad.seconds)
	period = maxi(CooldownCadence.MIN_PERIOD, period)
	if not cad.use_haste:
		return period
	var rate := maxi(1, who.item_stat(rt.source_uid, BattleStats.HASTE, StatMath.ONE))
	@warning_ignore("integer_division")
	return maxi(CooldownCadence.MIN_PERIOD, (period * StatMath.ONE) / rate)


## 受寒的话这一次会排多长（与 CooldownCadence.chilled 同算法，只读、不减半）；不是武器 / 没受寒原样
static func chilled_now(who: CombatantRuntime, rt: RuleRuntime, period: int) -> int:
	if rt.buff != null or not who.tags_of(rt.source_uid).has(&"weapon"):
		return period
	var pct := who.percent_on(BuffDef.HALVE_WEAPON_FIRED)
	if pct <= 0.0:
		return period
	return maxi(CooldownCadence.MIN_PERIOD, StatMath.mul(period, StatMath.ONE + StatMath.from_float(pct / 100.0)))


## 某件装备此刻的时间表预览：{uid, order, ready_at（已排定，没排过 = -1）, period（此刻一轮）, if_fired_now（此刻出手的话下次就绪）, chill_pct}
static func peek(ctx: BattleContext, side: int, uid: int) -> Array:
	var who := ctx.sides[side] as CombatantRuntime
	var out: Array = []
	for r in rules_of(who):
		if int(r["uid"]) != uid:
			continue
		var rt: RuleRuntime = r["rt"]
		var period := duration_now(who, rt)
		out.append({"uid": uid, "order": int(r["order"]), "ready_at": int(rt.state.get(CooldownCadence.READY_AT, -1)), "period": period,
			"if_fired_now": ctx.now + chilled_now(who, rt, period), "chill_pct": who.percent_on(BuffDef.HALVE_WEAPON_FIRED)})
	return out


## 开战排定：两方每件普通冷却装备的首次就绪（读既有状态）
static func first_schedule(ctx: BattleContext) -> Array:
	var out: Array = []
	for s in 2:
		for r in rules_of(ctx.sides[s]):
			out.append({"side": s, "uid": int(r["uid"]), "order": int(r["order"]), "ready_at": int((r["rt"] as RuleRuntime).state.get(CooldownCadence.READY_AT, -1))})
	return out
