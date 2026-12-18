## MOD-220：参战标记的回执开关（这一下改了什么、冻结时谁不参战）。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管回执；标记、冻结和编译照做，开关怎么拨都一样。
class_name Mod220Keys
extends RefCounted

const KEY := "assist.bench_receipt"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
