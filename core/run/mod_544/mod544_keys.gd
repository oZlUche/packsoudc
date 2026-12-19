## MOD-544：删点再添点后的路线引用明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明路线标注里每个点与每段路在编辑前后的状态、同号新点、区门变化与两类校验；不改图、路线与校验。
class_name Mod544Keys
extends RefCounted

const KEY := "assist.route_reuse"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
