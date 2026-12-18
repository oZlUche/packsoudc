## MOD-253：资源阈值与实际响应。对照 [method OnResourceBelow.matches] / [method RuleEngine.dispatch]：
## 资源一变就发 resource_changed（事件里带变化当时的值），但事件排队、派发时才求值，扳机读的是**求值那一刻**的资源，
## 同一刻连着几次变化时，前面那条事件求值时看到的已经是后面的值。阈值是「低于（含）/ 高于（含）/ 回满」的状态判定，
## 不是越线判定：留在阈值同一侧再变一次也照样匹配，挡不挡住全看冷却和消耗。原日志不记扳机没匹配的那些次，
## 也不记匹配后被冷却挡了还是付不起。
## 这里：一份只看不改的逐次账。挂上时把双方每条资源阈值规则换成照抄设定的旁听件（[Mod253ThresholdProbe]，
## 判定仍走原扳机、只调一次），每次派发求值记一行：时刻、事件号、哪一方哪种资源、变化量和原因、事件里的值、
## 求值时读到的值、上限、阈值、方向、是否匹配；匹配后接原流程的冷却 / 消耗结果（放了 / 冷却挡 / 付不起）。
## 原内部日志照转（类名写回原扳机）；摘下时规则还原。开关 [constant KEY]（共享设置，没写 = 开）。
class_name Mod253ThresholdLedger
extends BattleTrace

const KEY := &"battle.threshold_ledger"
const FIRED := "fired"
const CADENCE := "cadence"
const REFUSED := "refused"
const NO_MATCH := "no_match"
const OTHER_SIDE := "other_side"

var inner: BattleTrace = null
var ctx: BattleContext = null
## 每次求值一行（按派发顺序）
var rows: Array[Dictionary] = []
## 每一方每种资源的 resource_changed 条数（键 "side:key"）
var events: Dictionary = {}
## 换下来的规则：[规则实例, 原规则]
var _swapped: Array = []
## 每条实例最后一行匹配了、还没等到结果的行号（键 "side:order"）
var _open: Dictionary = {}


static func attach(p_ctx: BattleContext, switches: Dictionary = {}) -> Mod253ThresholdLedger:
	if p_ctx == null or not bool(switches.get(String(KEY), switches.get(KEY, true))):
		return null
	if p_ctx.trace is Mod253ThresholdLedger:
		return p_ctx.trace as Mod253ThresholdLedger
	var l := Mod253ThresholdLedger.new()
	l.ctx = p_ctx
	l.inner = p_ctx.trace
	if l.inner != null:
		l.next_snapshot = l.inner.next_snapshot
		l.header = l.inner.header
	l._wrap_all()
	p_ctx.trace = l
	return l


## 摘下：规则还原、内部日志口还给原来那份
func detach() -> void:
	for pair in _swapped:
		var rt := pair[0] as RuleRuntime
		if rt.rule != null and rt.rule.trigger is Mod253ThresholdProbe:
			rt.rule = pair[1] as AbilityRule
	_swapped.clear()
	if ctx != null and ctx.trace == self:
		ctx.trace = inner
		if inner != null:
			inner.next_snapshot = next_snapshot
	ctx = null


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


## 双方现有的资源阈值规则都换成旁听件（战斗中途挂上的 buff 规则在下一条日志时补换，派发总在那之后）
func _wrap_all() -> void:
	if ctx == null:
		return
	for side in ctx.sides:
		for rt in (side as CombatantRuntime).rules:
			var rule := rt.rule
			if rule == null or not (rule.trigger is OnResourceBelow) or rule.trigger is Mod253ThresholdProbe:
				continue
			if rt.buff != null and rt.buff.def != null and rule == rt.buff.def.decay_rule():
				continue
			var copy := rule.duplicate(false) as AbilityRule
			copy.trigger = Mod253ThresholdProbe.wrap(rule.trigger as OnResourceBelow, self, rt)
			_swapped.append([rt, rule])
			rt.rule = copy


static func _key(side: int, x: Variant) -> String:
	return "%d:%s" % [side, str(x)]


## 旁听件求值时调：记一行
func note(rt: RuleRuntime, event: BattleEvent, on_side: bool, who: int, cur: int, top: int, threshold: int, ok: bool) -> void:
	var trig := rt.rule.trigger as OnResourceBelow
	var row := {
		"i": rows.size(), "t": ctx.now if ctx != null else event.time, "event": event.seq, "event_t": event.time,
		"side": rt.owner_side, "uid": rt.source_uid, "order": rt.order, "watch": who,
		"key": String(trig.resource_key), "delta": event.get_int(&"delta"), "reason": String(event.payload.get("reason", "")),
		"event_current": event.get_int(&"current"), "eval_current": cur, "max": top, "threshold": threshold,
		"mode": "full" if trig.full else ("above" if trig.direction == OnResourceBelow.Direction.ABOVE else "below"),
		"percent": trig.percent, "absolute": StatMath.from_float(trig.absolute),
		"matched": ok, "result": (OTHER_SIDE if not on_side else (NO_MATCH if not ok else "")),
	}
	rows.append(row)
	if ok:
		_open[_key(rt.owner_side, rt.order)] = row["i"]


func record(t: int, side: int, kind: String, data: Dictionary = {}) -> void:
	var fwd := data
	if (kind == BattleTrace.RULE_FIRE or kind == BattleTrace.RULE_SKIP) and String(data.get("trigger", "")) == "Mod253ThresholdProbe":
		fwd = data.duplicate()
		fwd["trigger"] = "OnResourceBelow"
	if inner != null:
		inner.record(t, side, kind, fwd)
		inner.next_snapshot = next_snapshot
	if kind == BattleTrace.EVENT:
		if String(data.get("name", "")) == String(BattleEvent.RESOURCE_CHANGED):
			var k := _key(side, (data.get("payload", {}) as Dictionary).get("key", ""))
			events[k] = int(events.get(k, 0)) + 1
		_wrap_all()
		return
	if kind != BattleTrace.RULE_FIRE and kind != BattleTrace.RULE_SKIP:
		return
	var k2 := _key(side, int(data.get("order", -1)))
	if not _open.has(k2):
		return
	var row: Dictionary = rows[int(_open[k2])]
	_open.erase(k2)
	if kind == BattleTrace.RULE_FIRE:
		row["result"] = FIRED
	else:
		row["result"] = CADENCE if String(data.get("reason", "")) == "cadence" else REFUSED
		if row["result"] == REFUSED:
			row["short"] = (data.get("cost", {}) as Dictionary).duplicate() if data.get("cost", {}) is Dictionary else {}


## 一条规则实例的行（按 uid；uid 为 0 的 buff / 套装规则用 order）
func of_rule(side: int, uid: int, order: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in rows:
		if int(r["side"]) == side and int(r["uid"]) == uid and (order < 0 or int(r["order"]) == order):
			out.append(r)
	return out


## 某方某种资源的变化事件条数、该规则求值次数、匹配次数、实发次数
func counts(side: int, uid: int, watch: int = -1, key: String = "") -> Dictionary:
	var rs := of_rule(side, uid)
	var out := {"events": 0, "evals": 0, "matched": 0, FIRED: 0, CADENCE: 0, REFUSED: 0}
	if not rs.is_empty():
		var w := watch if watch >= 0 else int(rs[0]["watch"])
		var kk := key if key != "" else String(rs[0]["key"])
		out["events"] = int(events.get(_key(w, kk), 0))
	for r in rs:
		if r["result"] == OTHER_SIDE:
			continue
		out["evals"] = int(out["evals"]) + 1
		if bool(r["matched"]):
			out["matched"] = int(out["matched"]) + 1
		if out.has(r["result"]):
			out[r["result"]] = int(out[r["result"]]) + 1
	return out
