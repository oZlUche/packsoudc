## MOD-400：实例名称明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只对照一件物品显示名的各段来源；不改名字、不改实例与定义。
class_name Mod400Keys
extends RefCounted

const KEY := "assist.instance_names"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
