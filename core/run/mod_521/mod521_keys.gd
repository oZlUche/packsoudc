## MOD-521：路线休整点占位明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明生成期出口商店与路线休息、购物点的首选格、撞位查找、跳过原因与最终可用点；不改生成、不含进货。
class_name Mod521Keys
extends RefCounted

const KEY := "assist.route_havens"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
