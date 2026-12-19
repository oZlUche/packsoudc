## MOD-534：同环道路抽断明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明同环道路的抽中清单、逐条断边与复原、边序变化、随机数消耗与各入口可达性；不改路网、概率与随机数。
class_name Mod534Keys
extends RefCounted

const KEY := "assist.tangential_breaks"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
