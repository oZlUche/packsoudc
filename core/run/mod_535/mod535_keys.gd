## MOD-535：出口与休整点去留明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明初排的休息点、出口商店与共用撤离点在后续各步之后的去留、各路线的补给步数与出口，以及最终校验；不改路网、类型与随机数。
class_name Mod535Keys
extends RefCounted

const KEY := "assist.route_service"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
