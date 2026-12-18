## MOD-320：环图传送边明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只复演生成时每次连传送边的尝试与道路校验副本；不改生成、事件传送或实局的图。
class_name Mod320Keys
extends RefCounted

const KEY := "assist.ring_portals"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
