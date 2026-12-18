## MOD-240：格挡、护甲和穿透的逐击实收。对照 [method DamageResolver.resolve] / [code]_land[/code]：
## 原管线把格挡、庇护、护甲吸收、落血都算在一包伤害里，事件里只给结果（block / aegis / absorbed / amount），
## 不给「护甲吸之前、吸之后、血落之前、落之后」，也不给这一下原本要落多少血，过量伤害和实际扣血分不开。
## 这里：一份只看不改的逐击账。挂在战斗的内部日志口上（[member BattleContext.trace]，原来有日志就照转给它），
## 管线每结算一包伤害，当场按原事件号记一行：双方、类型、途径、真实伤害、穿透、格挡、庇护、最终伤害、
## 护甲吸前吸后、血量前后、实际扣血、过量（打到 0 以后多出来的）、治疗（反转成的）。
## 护甲两列：absorbed = 实际耗甲；armor_cut = 这些甲抵消掉的最终伤害（破甲时按原管线折回，不破甲时同耗甲）；应落血 = 最终 − 抵消。
## 所有数都在结算那一刻当场读，不靠最终伤害倒推。不改伤害包、不发事件、不派发规则，记不记同一场逐条一样。
## 开关 [constant KEY]（共享设置，没写 = 开）：关了不挂，原日志照旧。
class_name Mod240HitLedger
extends BattleTrace

const KEY := &"battle.hit_ledger"

## 原来的内部日志（没有 = null）：每一条照转
var inner: BattleTrace = null
## 挂在哪一场
var ctx: BattleContext = null
## 逐击账：每一包伤害一行（按结算顺序）
var hits: Array[Dictionary] = []


## 挂上：[param switches] 里 [constant KEY] 关着就不挂、返回 null。挂上后战斗的内部日志口换成本账，原日志由本账转交
static func attach(p_ctx: BattleContext, switches: Dictionary = {}) -> Mod240HitLedger:
	if p_ctx == null or not bool(switches.get(String(KEY), switches.get(KEY, true))):
		return null
	if p_ctx.trace is Mod240HitLedger:
		return p_ctx.trace as Mod240HitLedger
	var l := Mod240HitLedger.new()
	l.ctx = p_ctx
	l.inner = p_ctx.trace
	if l.inner != null:
		l.next_snapshot = l.inner.next_snapshot
		l.header = l.inner.header
	p_ctx.trace = l
	return l


## 摘下：战斗的内部日志口还给原来那份
func detach() -> void:
	if ctx != null and ctx.trace == self:
		ctx.trace = inner
		if inner != null:
			inner.next_snapshot = next_snapshot
	ctx = null


## 照 [method BattleSim.run] 开一场（同样的建场、加时），开打前挂账，打完摘下、补齐事件。返回 [code]{result, ledger}[/code]；
## 开关关着 ledger = null，这一场照原样打
static func run(a: CombatantSpec, b: CombatantSpec, rng: RandomNumberGenerator, switches: Dictionary = {},
		time_limit_sec: float = BattleSim.DEFAULT_TIME_LIMIT, overtime: OvertimeRules = null) -> Dictionary:
	var c := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)
	c.overtime = OvertimeRules.or_default(overtime)
	var l := attach(c, switches)
	var result := BattleSim.run_context(c, time_limit_sec)
	result.passives = [a.passives.duplicate(), b.passives.duplicate()]
	if l != null:
		l.detach()
		l.join(result.log)
	return {"result": result, "ledger": l}


func record(t: int, side: int, kind: String, data: Dictionary = {}) -> void:
	if inner != null:
		inner.record(t, side, kind, data)
		inner.next_snapshot = next_snapshot
	if kind != BattleTrace.DAMAGE:
		return
	var victim_side := int(data.get("victim", side))
	var victim: CombatantRuntime = null
	if ctx != null and victim_side >= 0 and victim_side < ctx.sides.size():
		victim = ctx.sides[victim_side]
	var armor_after := victim.resources.current(BattleStats.RES_ARMOR) if victim != null and victim.resources.has(BattleStats.RES_ARMOR) else 0
	var absorbed := int(data.get("absorbed", 0))
	var final := int(data.get("final", 0))
	var hp_before := int(data.get("hp_before", 0))
	var hp_after := int(data.get("hp_after", 0))
	var lost := maxi(0, hp_before - hp_after)
	var healed := maxi(0, hp_after - hp_before)
	var bonus := int(data.get("armor_bonus", 0))
	var cut := mini(absorbed, maxi(0, final))
	if bonus > 0 and absorbed > 0 and final > 0:
		var boosted := StatMath.mul(final, StatMath.ONE + StatMath.from_percent(bonus))
		if boosted != final:
			@warning_ignore("integer_division")
			cut = mini(final, (absorbed * final) / maxi(1, boosted))     # 同原管线：破甲按放大的量扣甲，折回原值向下取整
	var to_hp := maxi(0, final - cut) if final > 0 else 0
	hits.append({
		"i": hits.size(), "event": ctx.event_seq if ctx != null else -1, "t": t,
		"victim": victim_side, "source_side": int(data.get("source_side", -1)), "uid": int(data.get("uid", 0)),
		"type": String(data.get("type", "")), "route": int(data.get("route", -1)), "direct": bool(data.get("direct", false)),
		"penetration": bool(data.get("penetration", false)), "cancelled": bool(data.get("cancelled", false)),
		"inverted": bool(data.get("inverted", false)),
		"raw_in": int(data.get("raw_in", 0)), "raw": int(data.get("raw", 0)),
		"block": int(data.get("block", 0)), "aegis": int(data.get("aegis", 0)), "final": final,
		"armor_before": armor_after + absorbed, "armor_after": armor_after, "absorbed": absorbed, "armor_bonus": bonus, "armor_cut": cut,
		"hp_before": hp_before, "hp_after": hp_after, "hp_lost": lost, "healed": healed,
		"to_hp": to_hp, "overkill": maxi(0, to_hp - lost) if hp_after <= 0 and to_hp > 0 else 0,
	})


## 一场打完后补上原事件里才有的几项（真实伤害、免疫、反击、实际的事件号核对）：按事件号对 [member BattleContext.log] 里的 damage 事件
func join(events: Array) -> void:
	var by_seq := {}
	for e in events:
		var ev := e as BattleEvent
		if ev != null and ev.name == BattleEvent.DAMAGE:
			by_seq[ev.seq] = ev
	for h in hits:
		var ev: BattleEvent = by_seq.get(int(h["event"]), null)
		h["joined"] = ev != null
		if ev != null:
			h["pure"] = bool(ev.payload.get("pure", false))
			h["immune"] = bool(ev.payload.get("immune", false))
			h["counter"] = bool(ev.payload.get(DamageResolver.COUNTER, false))
			h["event_amount"] = int(ev.payload.get("amount", 0))


## 某一方挨的（[param side] = 挨打方）
func of_victim(side: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h in hits:
		if int(h["victim"]) == side:
			out.append(h)
	return out


## 合计：格挡、庇护、护甲吸收（耗甲）、护甲抵消、实际扣血、过量、治疗
func totals(side: int) -> Dictionary:
	var out := {"hits": 0, "block": 0, "aegis": 0, "absorbed": 0, "armor_cut": 0, "hp_lost": 0, "overkill": 0, "healed": 0}
	for h in of_victim(side):
		out["hits"] = int(out["hits"]) + 1
		for k in ["block", "aegis", "absorbed", "armor_cut", "hp_lost", "overkill", "healed"]:
			out[k] = int(out[k]) + int(h[k])
	return out
