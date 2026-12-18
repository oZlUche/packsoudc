## MOD-261：估值明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把撤离估值拆开给人看；不发钱、不改结算战利分与余额。
class_name Mod261Keys
extends RefCounted

const KEY := "assist.loot_value"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
