## MOD-454：战斗节拍快照明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明节拍快照的记录时刻、内部状态时刻与最近已结算状态；不改模拟、不补跑效果。
class_name Mod454Keys
extends RefCounted

const KEY := "assist.trace_sample"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
