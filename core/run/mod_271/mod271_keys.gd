## MOD-271：包准入明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明一个落点上每个接触包收不收；不接管替换、顶出或整包移动。
class_name Mod271Keys
extends RefCounted

const KEY := "assist.bag_admission"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
