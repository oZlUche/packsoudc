## MOD-413：效果牌词源明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只对照效果牌悬浮说明的词从哪来、同名谁先占、缓存会不会残留；不改词表、不改缓存。
class_name Mod413Keys
extends RefCounted

const KEY := "assist.card_dictionary"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
