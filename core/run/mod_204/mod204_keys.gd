## MOD-204：结算时「领了几点见识、离下一档还差多少」的提示开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管提示；积分、最佳一局、见识照样入账，开关怎么拨都一样。
class_name Mod204Keys
extends RefCounted

const KEY := "assist.insight_notice"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
