## MOD-203：局终「这一局新认识了什么」辅助提示开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管提示；学到的东西照样并进局外，开关怎么拨都一样。
class_name Mod203Keys
extends RefCounted

const KEY := "assist.lore_notice"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
