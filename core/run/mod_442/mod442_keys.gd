## MOD-442：派发队列明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明一轮排空的处理顺序、处理数、丢弃项与溢出标记；不改上限，不改派发。
class_name Mod442Keys
extends RefCounted

const KEY := "assist.dispatch_limit"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
