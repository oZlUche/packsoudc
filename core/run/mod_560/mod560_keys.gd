## MOD-560：事件挪人与普通步行准入对照明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只记同一地点、同一状态下 RunState.relocate 与 step_to 的准入与结果；不改门槛、不改意图。
class_name Mod560Keys
extends RefCounted

const KEY := "assist.relocate_gate_compare"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
