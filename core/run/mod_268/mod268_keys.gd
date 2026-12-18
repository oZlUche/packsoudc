## MOD-268：稀有资源点留点明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只在地图副本上把原版留点过程列出来；不重掷、不改地图与搜索产物。
class_name Mod268Keys
extends RefCounted

const KEY := "assist.rare_nodes"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
