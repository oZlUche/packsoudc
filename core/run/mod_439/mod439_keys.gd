## MOD-439：出手资源界明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明出手条件四个界各自是否满足、交集、取反后的放行与之后的实扣；不改条件本身，不处理资源变化监听。
class_name Mod439Keys
extends RefCounted

const KEY := "assist.resource_bounds"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
