## MOD-246：蓄力、限次和资源不足时的实际扣费。对照 [method RuleEngine._settle] / [method RuleEngine.unpaid]：
## 原流程每次轮到先让每条消耗「攒一下」（[method Cost.on_attempt]，蓄力 +1），再查付不付得起；
## 付不起整单不扣、蓄力留着，付得起才逐条扣（蓄力清零、限次 +1、耐力等资源扣掉）。原日志只在给了内部日志口时
## 记「放了 / 没放、缺什么」，不记这条规则自己的蓄力、限次前后，也分不清「攒的」和「付的」。
## 这里：一份只看不改的逐次账。挂在战斗的内部日志口上（原来有日志就照转），每条规则实例每轮到一次记一行：
## 何时、哪件（uid）、哪条（order）、结果（放了 / 没付起 / 没轮到 / 免费放）、缺什么、蓄力和限次前后、
## 实付的资源、下一次就绪。前后状态都在原流程记日志那一刻当场读规则实例自己的状态，不再执行一次规则。
## 开关 [constant KEY]（共享设置，没写 = 开）：关了不挂，原日志照旧。
class_name Mod246PayLedger
extends BattleTrace

const KEY := &"battle.pay_ledger"
const FIRED := "fired"
const REFUSED := "refused"
const CADENCE := "cadence"
const FREE := "free"

## 原来的内部日志（没有 = null）：每一条照转
var inner: BattleTrace = null
## 挂在哪一场
var ctx: BattleContext = null
## 逐次账：每条规则实例每轮到一次一行（按原流程顺序）
var rows: Array[Dictionary] = []
## 每条规则实例上一次记下的蓄力、限次（键 "side:order"）：下一行的「前」
var _last: Dictionary = {}


## 挂上：[param switches] 里 [constant KEY] 关着就不挂、返回 null
static func attach(p_ctx: BattleContext, switches: Dictionary = {}) -> Mod246PayLedger:
	if p_ctx == null or not bool(switches.get(String(KEY), switches.get(KEY, true))):
		return null
	if p_ctx.trace is Mod246PayLedger:
		return p_ctx.trace as Mod246PayLedger
	var l := Mod246PayLedger.new()
	l.ctx = p_ctx
	l.inner = p_ctx.trace
	if l.inner != null:
		l.next_snapshot = l.inner.next_snapshot
		l.header = l.inner.header
	for side in p_ctx.sides:
		for rt in (side as CombatantRuntime).rules:
			l._last[_key(rt.owner_side, rt.order)] = _pay_state(rt)
	p_ctx.trace = l
	return l


## 摘下：战斗的内部日志口还给原来那份
func detach() -> void:
	if ctx != null and ctx.trace == self:
		ctx.trace = inner
		if inner != null:
			inner.next_snapshot = next_snapshot
	ctx = null


## 照 [method BattleSim.run] 开一场（同样的建场、加时），开打前挂账，打完摘下。返回 [code]{result, ledger}[/code]
static func run(a: CombatantSpec, b: CombatantSpec, rng: RandomNumberGenerator, switches: Dictionary = {},
		time_limit_sec: float = BattleSim.DEFAULT_TIME_LIMIT, overtime: OvertimeRules = null) -> Dictionary:
	var c := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)
	c.overtime = OvertimeRules.or_default(overtime)
	var l := attach(c, switches)
	var result := BattleSim.run_context(c, time_limit_sec)
	result.passives = [a.passives.duplicate(), b.passives.duplicate()]
	if l != null:
		l.detach()
	return {"result": result, "ledger": l}


static func _key(side: int, order: int) -> String:
	return "%d:%d" % [side, order]


static func _pay_state(rt: RuleRuntime) -> Dictionary:
	return {"charges": int(rt.state.get(ChargeCost.KEY, 0)), "uses": int(rt.state.get(UsesCost.KEY, 0))}


func _rule_at(side: int, order: int) -> RuleRuntime:
	if ctx == null or side < 0 or side >= ctx.sides.size():
		return null
	for rt in ctx.sides[side].rules:
		if rt.order == order:
			return rt
	return null


func record(t: int, side: int, kind: String, data: Dictionary = {}) -> void:
	if inner != null:
		inner.record(t, side, kind, data)
		inner.next_snapshot = next_snapshot
	if kind != BattleTrace.RULE_FIRE and kind != BattleTrace.RULE_SKIP:
		return
	var order := int(data.get("order", -1))
	var rt := _rule_at(side, order)
	var key := _key(side, order)
	var after := _pay_state(rt) if rt != null else {"charges": 0, "uses": 0}
	var before: Dictionary = _last.get(key, {"charges": 0, "uses": 0})
	_last[key] = after
	var result := REFUSED
	if kind == BattleTrace.RULE_FIRE:
		result = FREE if bool(data.get("free", false)) else FIRED
	elif String(data.get("reason", "")) == "cadence":
		result = CADENCE
	var costs: Array = data.get("costs", [])
	var n_charge := 0
	var charge_n := 0
	if rt != null and rt.rule != null:
		for c in rt.rule.effective_costs():
			if c is ChargeCost:
				n_charge += 1
				charge_n = maxi(charge_n, maxi(1, (c as ChargeCost).n))
	var have := {}
	if ctx != null and side >= 0 and side < ctx.sides.size():
		for res in [BattleStats.RES_STAMINA, BattleStats.RES_HP, BattleStats.RES_MANA]:
			if ctx.sides[side].resources.has(res):
				have[String(res)] = ctx.sides[side].resources.current(res)
	var spent: Dictionary = data.get("spent", {})
	rows.append({
		"i": rows.size(), "t": t, "event": ctx.event_seq if ctx != null else -1, "side": side,
		"uid": int(data.get("uid", 0)), "order": order, "buff": String(data.get("buff", "")),
		"kind": String(data.get("kind", "")), "parent": int(data.get("parent", -1)), "result": result,
		"short": (data.get("cost", {}) as Dictionary).duplicate() if data.get("cost", {}) is Dictionary else {},
		"charge_n": charge_n,
		"charges_before": int(before["charges"]), "charges_after": int(after["charges"]),
		# 蓄力：攒到多少才付（放了 = 前 + 这一下攒的；没放 = 后）
		"charges_at_pay": int(before["charges"]) + n_charge if result == FIRED else int(after["charges"]),
		"uses_before": int(before["uses"]), "uses_after": int(after["uses"]),
		"paid_costs": costs.map(func(c): return String((c as Dictionary).get("cost", ""))) if result == FIRED else [],
		"spent": spent.duplicate(), "have": have, "ready_at": int(data.get("ready_at", -1)),
	})


## 某一件（[param uid]）在 [param side] 上的逐次行
func of_item(side: int, uid: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in rows:
		if int(r["side"]) == side and int(r["uid"]) == uid:
			out.append(r)
	return out


## 合计：轮到几次、放了几次、付不起几次、没轮到几次、免费几次、实付的资源合计
func totals(side: int, uid: int) -> Dictionary:
	var out := {"rows": 0, FIRED: 0, REFUSED: 0, CADENCE: 0, FREE: 0, "spent": {}}
	for r in of_item(side, uid):
		out["rows"] = int(out["rows"]) + 1
		out[r["result"]] = int(out[r["result"]]) + 1
		var sp: Dictionary = out["spent"]
		for k in r["spent"]:
			sp[k] = int(sp.get(k, 0)) + int(r["spent"][k])
	return out


## 放了的那几次的时刻（和原日志里这件的出手事件对得上）
func fired_times(side: int, uid: int) -> Array[int]:
	var out: Array[int] = []
	for r in of_item(side, uid):
		if r["result"] == FIRED or r["result"] == FREE:
			out.append(int(r["t"]))
	return out
