## MOD-339：塔形层宽明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明塔形每层宽、居中列、塔顶核心与单向起始层；不重做断边和类型名额。
class_name Mod339Keys
extends RefCounted

const KEY := "assist.tower_floors"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
