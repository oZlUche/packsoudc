## MOD-327：格阵断边明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只复演格阵连边、断边与到终点的可达性；止于道路，不改类型配额与生成。
class_name Mod327Keys
extends RefCounted

const KEY := "assist.lattice_roads"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
