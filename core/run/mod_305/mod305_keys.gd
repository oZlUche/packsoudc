## MOD-305：猎手家点与领地明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只列出生点、领地与可走集合；不重生、不选路、不重算感知。
class_name Mod305Keys
extends RefCounted

const KEY := "assist.hunter_homes"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
