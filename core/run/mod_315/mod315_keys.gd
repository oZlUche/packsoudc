## MOD-315：掉落预估明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只复演地图预览的掉落均值，拆开每轮持有物与珍宝件数；不改掉落规则与真掉落。
class_name Mod315Keys
extends RefCounted

const KEY := "assist.drop_expectation"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
