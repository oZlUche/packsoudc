## MOD-411：状态浮窗明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只对照状态浮窗的层数、时间行和效果段；不改倒数、不改到期。
class_name Mod411Keys
extends RefCounted

const KEY := "assist.buff_duration"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
