## MOD-517：局档退回上一份报告明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明主档与上一份之间最终采用哪一局、报告里留下谁的记录；不改读档、对账与打捞。
class_name Mod517Keys
extends RefCounted

const KEY := "assist.run_prev_report"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
