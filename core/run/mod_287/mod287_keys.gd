## MOD-287：猎手感知明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 关了只给开关结果；猎手照旧按 HunterSystem 自己的度量感知与选点。
class_name Mod287Keys
extends RefCounted

const KEY := "assist.hunter_metric"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
