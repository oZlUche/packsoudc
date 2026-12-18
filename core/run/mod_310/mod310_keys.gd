## MOD-310：猎手追步明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只列行动机会、追击积累与多走一步；不重判领地、遭遇或感知。
class_name Mod310Keys
extends RefCounted

const KEY := "assist.hunter_chase"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
