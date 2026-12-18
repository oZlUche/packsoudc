## MOD-190 本层开关：首领授券一项（只管之后的授券；已得的券、结算入券夹照旧）。缺省都开；非布尔值只停这一项（同关）并标 invalid。
class_name Mod190Config
extends RefCounted

const BOSS_TICKET := "loot.boss_ticket"     # 核心首领必掉的那张券（NodeEvents.boss_ticket → 局内计数）
const KEYS: Array[String] = [BOSS_TICKET]

var values: Dictionary = {}
var invalid: Array[String] = []


static func from(raw: Variant) -> Mod190Config:
	var c := Mod190Config.new()
	var d: Dictionary = raw if raw is Dictionary else {}
	for k in KEYS:
		c.values[k] = true
		if d.has(k):
			if d[k] is bool:
				c.values[k] = d[k]
			else:
				c.values[k] = false
				c.invalid.append(k)
	return c


func on(k: String) -> bool:
	return bool(values.get(k, true))


func state_of(k: String) -> String:
	if invalid.has(k):
		return "invalid"
	return "on" if on(k) else "off"


func to_dict() -> Dictionary:
	var out := {}
	for k in KEYS:
		out[k] = state_of(k)
	return out
