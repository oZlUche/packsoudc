## MOD-467：容器准入明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明容器标签与临时准入回调的执行先后、调用次数与拒绝原因；不改准入规则。
class_name Mod467Keys
extends RefCounted

const KEY := "assist.admission_filter"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
