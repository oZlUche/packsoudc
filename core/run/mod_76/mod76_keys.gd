## MOD-76：06P1 百草囊「首笔有效治疗加成」一个稳定键（L2-11 原演练、原战斗：[P07GardenerSeedPractice]、
## [P07GardenerSeedFight]、[P07GardenerSeedEffect]）。只管加成这一项：基础种类盾（每种 3）、06S1 汤、MOD-36 的扣料、
## 留籽与战斗次数都不归它管。资格 = 本键开 + 持 06P1；开着也不补牌。
class_name Mod76Keys
extends RefCounted

const MIX := &"pouch.mix_heal"

const VERSION := 1
const ORDER: Array[StringName] = [MIX]
const CARD := "06P1"

const FILE := "res://core/run/faith/p07_gardener_seed_practice.gd"
const FIGHT := "res://core/run/faith/p07_gardener_seed_fight.gd"
const M36 := "res://core/run/mod_36/mod36_soup.gd"

const TABLE := {
	MIX: {"default": true, "owner": "MOD-76", "card": CARD, "dep": ["MOD-36"], "save": "mod76 (switch only; the practice keeps its own record)"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(FILE) and ResourceLoader.exists(FIGHT) and ResourceLoader.exists(M36)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "owner": e["owner"], "card": e["card"], "default": e["default"], "dep": e["dep"], "save": e["save"], "present": present()})
	return out
