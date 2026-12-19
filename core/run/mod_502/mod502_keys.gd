## MOD-502：地图读回数值类型明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明地图节点读写往返前后的值、类型与字段有无；不改地图存档格式与归整规则。
class_name Mod502Keys
extends RefCounted

const KEY := "assist.map_roundtrip"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
