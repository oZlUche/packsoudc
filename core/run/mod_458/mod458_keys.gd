## MOD-458：耐力计价明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明一笔资源消耗的基础价、来源、折扣与麻痹乘区和实扣；不改计价与付款。
class_name Mod458Keys
extends RefCounted

const KEY := "assist.stamina_price"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
