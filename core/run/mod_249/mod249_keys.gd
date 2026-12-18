## MOD-249：庇护来源查询开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管「这一下是哪层庇护 / 格挡在减」；防御值、伤害管线与战果照旧。
class_name Mod249Keys
extends RefCounted

const KEY := "assist.aegis_source"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
