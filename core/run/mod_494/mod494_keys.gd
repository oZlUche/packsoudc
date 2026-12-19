## MOD-494：铺子门槛明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明铺子的基础级、科技派生级与事件门槛的比较；不改科技树、商品与派生。
class_name Mod494Keys
extends RefCounted

const KEY := "assist.facility_threshold"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
