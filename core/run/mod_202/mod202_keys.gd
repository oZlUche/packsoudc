## MOD-202：开局选图的「为什么不能选」辅助说明开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管说明；哪些章能选（准入）不归它管，开关怎么拨都一样。
class_name Mod202Keys
extends RefCounted

const KEY := "assist.chapter_reasons"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
