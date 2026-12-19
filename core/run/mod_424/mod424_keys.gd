## MOD-424：伤害前后监听明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明每条受伤前后事件上谁订阅、谁命中、谁发动；不重算伤害、不接管派发。
class_name Mod424Keys
extends RefCounted

const KEY := "assist.damage_listeners"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
