## MOD-188：战斗对白与对手记忆的两项候选开关。缺键 = 原样（开）；布尔照用；别的值只停那一项并说明原因。
## 对白（assist.battle_barks）只管本场回放里说不说；记忆（assist.bark_memory）只管战后写不写、本场读不读旧记忆。两项互不牵连，都不碰战果。
class_name Mod188Keys
extends RefCounted

const BARKS := "assist.battle_barks"
const MEMORY := "assist.bark_memory"


static func resolve(raw: Variant, key: String) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(key):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[key]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
