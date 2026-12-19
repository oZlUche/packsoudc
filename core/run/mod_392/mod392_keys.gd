## MOD-392：效果说明折行明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明折行后每行宽度、不可拆块与断行问题；模型宽度不当实屏像素。
class_name Mod392Keys
extends RefCounted

const KEY := "assist.clause_layout"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
