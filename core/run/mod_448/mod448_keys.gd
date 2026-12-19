## MOD-448：受伤前嵌套伤害包隔离明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明同步受伤前派发的嵌套层数、当前包、恢复与溢出位置；不改伤害管线与嵌套上限。
class_name Mod448Keys
extends RefCounted

const KEY := "assist.nested_packets"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
