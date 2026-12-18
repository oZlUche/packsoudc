## MOD-293：格阵覆盖明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只列格阵图逐层配额、覆盖、禁放与禁止相邻的实际节点；不补点、不改边、不重抽。
class_name Mod293Keys
extends RefCounted

const KEY := "assist.lattice_coverage"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
