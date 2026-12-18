## MOD-263：词条读回明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明原版读档会怎么处理每份词条；不改原版清理，不生成、不重掷。
class_name Mod263Keys
extends RefCounted

const KEY := "assist.affix_restore"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
