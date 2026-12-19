## MOD-373：回售标价明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把商店买价、卖价、回售标价的每一步摆出来；不改交易和找零。
class_name Mod373Keys
extends RefCounted

const KEY := "assist.resale_price"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
