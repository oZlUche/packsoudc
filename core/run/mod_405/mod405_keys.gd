## MOD-405：赐福派生明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只对照赐福模板的择取和派生字段的来源；不改模板、不写正式库。
class_name Mod405Keys
extends RefCounted

const KEY := "assist.blessing_fields"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
