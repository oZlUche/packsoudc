## MOD-191：历史记录「新收藏」的候选开关。缺键 = 原样（能收藏）；布尔照用；别的值只停这一项并说明原因。
## 只管新收藏；已收藏的标记、取消收藏、收藏的不被容量删除都不归它管。
class_name Mod191Keys
extends RefCounted

const KEY := "assist.history_pin"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
