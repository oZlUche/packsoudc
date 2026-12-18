## MOD-342：可搜材料明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只数地图搜索机会的上限；不推算玩家实际带回量，不写正式配置。
class_name Mod342Keys
extends RefCounted

const KEY := "assist.search_supply"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
