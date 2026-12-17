## MOD-40：预查过的装备在战斗里的两项加成（L2-12 [P07AppraiserCheckPractice] 的 plan / fight，T32 试摆同源）。
## gear.shield = 08P1 开场盾；gear.hit = 08P3 武器直伤增幅。发起预查与鉴定归 MOD-22，搜索修正归 MOD-35，这里不碰资格。
class_name Mod40Keys
extends RefCounted

const SHIELD := &"gear.shield"
const HIT := &"gear.hit"

const VERSION := 1
const ORDER: Array[StringName] = [SHIELD, HIT]

const FILE := "res://core/run/faith/p07_appraiser_check_practice.gd"

const TABLE := {
	SHIELD: {"default": true, "card": "08P1", "save": "none; prechecks, items and history kept"},
	HIT: {"default": true, "card": "08P3", "save": "none; prechecks, items and history kept"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(FILE)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		out.append({"key": String(key), "default": entry(key)["default"], "card": entry(key)["card"], "save": entry(key)["save"], "present": present()})
	return out
