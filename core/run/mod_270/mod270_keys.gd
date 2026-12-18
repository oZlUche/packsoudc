## MOD-270：开局改图明细的两个开关（休息点 / 撤离点各一项）。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只在新图副本上把原版两步改图列出来；关掉其中一项不影响另一项，也不改原版改图与到点收费。
class_name Mod270Keys
extends RefCounted

const RESTS := "assist.thin_rests"
const EXTRACT := "assist.thin_extract"


static func resolve(raw: Variant, key: String) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(key):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[key]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
