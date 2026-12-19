## MOD-449：状态条件的取反与实际出手资格（只读核对，不改 [StatusCondition] / [RuleEngine]）。
##
## 每次尝试出手（[Mod449ProbeCondition] 记下的那一刻双方层数）独立复算门槛：
##   ID 为空 → 永不放行；对手不在场 → 未达标；门槛 = max(1, 层数)；达标 = 看的那一侧层数 ≥ 门槛；放行 = 达标与取反相异
## 再和三样东西对照：原实现的 can_pay、内部日志里这一下是出手还是跳过（跳过时卡在哪条消耗、冷却就绪时刻）、说明文字字面意思。
## 分四类：fired 出手 / cond_fail 条件没过 / other_fail 条件过了别的消耗没过 / not_reached 前面的消耗先没过、条件没被问到
class_name Mod449StatusGate
extends RefCounted

const KEYS := {
	"cost.status_self_none": "none", "cost.status_opp_none": "none",
	"cost.status_self_below": "below", "cost.status_opp_below": "below",
	"cost.status_self_has": "has", "cost.status_opp_has": "has",
	"cost.status_self_min": "min", "cost.status_opp_min": "min",
}


## 独立复算一次门槛
static func judge(id: StringName, on_self: bool, stacks: int, negate: bool, self_n: int, opp_n: int, has_opp: bool = true) -> Dictionary:
	var need := maxi(1, stacks)
	var have := self_n if on_self else opp_n
	var out := {"need": need, "have": have, "zero_need": stacks <= 0, "met": false, "pass": false, "why": ""}
	if id == &"":
		out["why"] = "empty_id"
		return out
	if not on_self and not has_opp:
		out["why"] = "no_side"
		out["pass"] = negate
		return out
	var met := have >= need
	out["met"] = met
	out["pass"] = met != negate
	out["why"] = "met" if met else "below"
	return out


## 说明文字是哪条模板、字面上要求什么：none 没有 / below 不到 n 层 / has 有 / min 至少 n 层
static func text_rule(cond: StatusCondition) -> Dictionary:
	var text := cond.describe()
	var s := Glossary.status_name(cond.buff_id)
	for key in KEYS:
		var tpl := UiText.t(key)
		var kind: String = KEYS[key]
		var self_key := String(key).begins_with("cost.status_self")
		var rendered := tpl % s if kind in ["none", "has"] else tpl % [s, cond.stacks]
		if rendered == text:
			return {"key": key, "kind": kind, "n": cond.stacks, "self": self_key, "text": text}
	return {"key": "", "kind": "", "n": cond.stacks, "self": cond.on_self, "text": text}


## 照说明文字字面，有 [param have] 层时该不该放行
static func text_says(rule: Dictionary, have: int) -> bool:
	match String(rule.get("kind", "")):
		"none":
			return have < 1
		"below":
			return have < int(rule["n"])
		"has":
			return have >= 1
		"min":
			return have >= int(rule["n"])
	return false


## 内部日志里这一下的结局：从尝试时的位置往后找同侧、同件、同规则的第一条出手 / 消耗跳过
static func outcome(trace: BattleTrace, a: Dictionary, probe: StatusCondition) -> Dictionary:
	if trace == null or int(a["mark"]) < 0:
		return {"kind": "no_trace"}
	var mine := RegistryLookup.class_of(probe)
	for i in range(int(a["mark"]), trace.entries.size()):
		var e: Dictionary = trace.entries[i]
		var k := String(e["kind"])
		if k != BattleTrace.RULE_FIRE and k != BattleTrace.RULE_SKIP:
			continue
		var d: Dictionary = e["data"]
		if int(e["side"]) != int(a["side"]) or int(d.get("uid", 0)) != int(a["uid"]) or int(d.get("order", -1)) != int(a["order"]):
			continue
		if k == BattleTrace.RULE_SKIP and String(d.get("reason", "")) != "cost":
			continue
		var ready := int(d.get("ready_at", -1))
		if k == BattleTrace.RULE_FIRE:
			return {"kind": "fired", "ready_at": ready, "seq": int(e["seq"])}
		var by := String((d.get("cost", {}) as Dictionary).get("cost", ""))
		return {"kind": "cond_skip" if by == mine else "other_skip", "by": by, "ready_at": ready, "seq": int(e["seq"])}
	return {"kind": "none"}


## 核一次尝试
static func check(probe: Mod449ProbeCondition, a: Dictionary, trace: BattleTrace) -> Dictionary:
	var j := judge(probe.buff_id, probe.on_self, probe.stacks, probe.negate, int(a["self_stacks"]), int(a["opp_stacks"]), bool(a["has_opp"]))
	var o := outcome(trace, a, probe)
	var tr_rule := text_rule(probe)
	var said := text_says(tr_rule, int(j["have"]))
	var reached := bool(a["reached"])
	var cls := ""
	match String(o["kind"]):
		"fired":
			cls = "fired"
		"cond_skip":
			cls = "cond_fail"
		"other_skip":
			cls = "other_fail" if reached else "not_reached"
	var probs: Array[String] = []
	if reached and bool(a["actual"]) != bool(j["pass"]):
		probs.append("actual")
	if cls == "cond_fail" and (not reached or bool(a["actual"]) or bool(j["pass"])):
		probs.append("cond_fail")
	if cls == "fired" and not bool(j["pass"]):
		probs.append("fired_without_pass")
	if cls == "other_fail" and not bool(j["pass"]):
		probs.append("other_fail_without_pass")
	if bool(a["paid"]) and a["before"] != a["after"]:
		probs.append("stacks_paid")
	if o["kind"] in ["none", "no_trace"]:
		probs.append("no_outcome")
	var text_ok := said == bool(j["pass"])
	return {
		"t": int(a["t"]), "side": int(a["side"]), "uid": int(a["uid"]), "order": int(a["order"]),
		"buff": String(probe.buff_id), "on_self": probe.on_self, "stacks": probe.stacks, "negate": probe.negate,
		"self_stacks": int(a["self_stacks"]), "opp_stacks": int(a["opp_stacks"]),
		"judge": j, "reached": reached, "actual": bool(a["actual"]), "class": cls, "outcome": o,
		"text": tr_rule["text"], "text_kind": tr_rule["kind"], "text_says": said, "text_ok": text_ok,
		"paid": bool(a["paid"]), "before": a["before"], "after": a["after"],
		"problems": probs, "ok": probs.is_empty(),
	}


## 一个探针的全部尝试
static func check_all(probe: Mod449ProbeCondition, trace: BattleTrace) -> Dictionary:
	var rows: Array[Dictionary] = []
	var bad := 0
	var text_bad := 0
	var counts := {"fired": 0, "cond_fail": 0, "other_fail": 0, "not_reached": 0, "": 0}
	for a in probe.attempts:
		var r := check(probe, a, trace)
		rows.append(r)
		if not bool(r["ok"]):
			bad += 1
		if not bool(r["text_ok"]):
			text_bad += 1
		counts[String(r["class"])] = int(counts.get(String(r["class"]), 0)) + 1
	return {"rows": rows, "bad": bad, "text_bad": text_bad, "counts": counts, "stray": probe.stray.size()}
