## MOD-380：固定摊货单明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明货单每件为什么在、排第几、补位从哪来；不刷新、不买卖。
class_name Mod380Keys
extends RefCounted

const KEY := "assist.stall_catalogue"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
