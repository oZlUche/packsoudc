## MOD-360：报告一致性明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把同一份汇总印成的表格与报告逐格回读对照；不改报告。
class_name Mod360Keys
extends RefCounted

const KEY := "assist.report_agreement"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
