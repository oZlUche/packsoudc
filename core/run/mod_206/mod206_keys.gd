## MOD-206：撤离结算「带回来的东西去了哪」提示开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管提示；东西照样按原顺序保全，开关怎么拨都一样。
class_name Mod206Keys
extends RefCounted

const KEY := "assist.extract_dest"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
