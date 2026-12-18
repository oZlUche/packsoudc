## MOD-189 本层开关：精英与首领额外掉落一项。缺省都开；非布尔值只停这一项（同关）并标 invalid。
class_name Mod189Config
extends RefCounted

const BOUNTY := "loot.bounty"     # 精英 / 首领多给的那一件（NodeEvents.bounty_drop）
const KEYS: Array[String] = [BOUNTY]

var values: Dictionary = {}
var invalid: Array[String] = []


static func from(raw: Variant) -> Mod189Config:
	var c := Mod189Config.new()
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
