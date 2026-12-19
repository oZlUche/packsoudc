## MOD-519：修复提示合并明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明修复报告追加、读取、消费前后的条目、退款合计与提示标记；不改报告格式与读档。
class_name Mod519Keys
extends RefCounted

const KEY := "assist.repair_notice"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
