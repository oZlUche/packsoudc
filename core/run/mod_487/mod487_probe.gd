## MOD-487：可记录的通用条件与后果。条件按设定过 / 不过，说明可空；后果按设定阻止（说明可空）与执行。
## 每次被查（check / describe / blocked_reason / apply）都按先后记进共享日志，用来看宿主查询到哪里停下。
class_name Mod487Probe
extends RefCounted


class Cond extends EventCondition:
	var tag := ""
	var pass_ := true
	var desc := ""
	var trail: Array = []

	func check(_ctx: EventContext) -> bool:
		trail.append("check:" + tag)
		return pass_

	func describe() -> String:
		trail.append("describe:" + tag)
		return desc


class Out extends EventOutcome:
	var tag := ""
	var block := ""
	var trail: Array = []

	func blocked_reason(_ctx: EventContext) -> String:
		trail.append("blocked:" + tag)
		return block

	func apply(_ctx: EventContext) -> void:
		trail.append("apply:" + tag)


## spec：{"c": [[tag, pass, desc], ...], "o": [[tag, block], ...]}；null 位用 null 占（空槽）
static func option(spec: Dictionary, trail: Array) -> EventOption:
	var opt := EventOption.new()
	opt.label = "o"
	for c in spec.get("c", []):
		if c == null:
			opt.requires.append(null)
			continue
		var x := Cond.new()
		x.tag = String(c[0])
		x.pass_ = bool(c[1])
		x.desc = String(c[2])
		x.trail = trail
		opt.requires.append(x)
	for o in spec.get("o", []):
		if o == null:
			opt.outcomes.append(null)
			continue
		var y := Out.new()
		y.tag = String(o[0])
		y.block = String(o[1])
		y.trail = trail
		opt.outcomes.append(y)
	return opt


## 独立判定：资格 = 条件全过且后果都不阻止；首条原因与应被查到的先后（宿主应在首个失败处停）
static func expect(spec: Dictionary) -> Dictionary:
	var order: Array = []
	for c in spec.get("c", []):
		if c == null:
			continue
		order.append("check:" + String(c[0]))
		if not bool(c[1]):
			order.append("describe:" + String(c[0]))
			return {"eligible": false, "why": String(c[2]), "stage": "cond", "order": order}
	for o in spec.get("o", []):
		if o == null:
			continue
		order.append("blocked:" + String(o[0]))
		if String(o[1]) != "":
			return {"eligible": false, "why": String(o[1]), "stage": "outcome", "order": order}
	return {"eligible": true, "why": "", "stage": "none", "order": order}
