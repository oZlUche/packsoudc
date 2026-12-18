## MOD-213：销毁实物的可选记录开关（哪件、从哪、为什么）。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管记录；item_destroyed 信号与订阅它的规则照常，开关怎么拨都一样。
class_name Mod213Keys
extends RefCounted

const KEY := "assist.destroy_log"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
