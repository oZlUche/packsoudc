## MOD-552：地图预览路径代价明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明悬停与点击用的那条路、只穿走过的点的全部简单路径、按路费折算的最短、直达优先与实际行动点；不改寻路、不扣费、不移动。
class_name Mod552Keys
extends RefCounted

const KEY := "assist.path_preview_cost"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
