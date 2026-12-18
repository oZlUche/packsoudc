## MOD-321：路线评分明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把原校准的路线风险收益分拆到节点；不调权重，不把风格偏差当拒绝出图的条件。
class_name Mod321Keys
extends RefCounted

const KEY := "assist.route_scores"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
