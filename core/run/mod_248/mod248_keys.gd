## MOD-248：暴击明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管把一次出手的各段与暴击列出来；不掷骰、不加概率，战斗照旧。
class_name Mod248Keys
extends RefCounted

const KEY := "assist.crit_rows"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
