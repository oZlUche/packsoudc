## MOD-222：局内服务接入层的报告开关（每次调用是哪种状态、为什么回默认值）。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管报告；接、撤、调照做，开关怎么拨都一样。
class_name Mod222Keys
extends RefCounted

const KEY := "assist.hook_report"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
