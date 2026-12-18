## MOD-79：06S2「跨章作物移交」的新移交一个稳定键（L2-11 原演练 [P07GardenerSeedPractice] 的 hand_on_look / end_chapter，
## 原规则 [method P07GardenerSeed.hand_on_why]）。只管「本章末再交一件」：已经成功的移交照原期限（下一章）算，
## 不带件换章、06S3 借地、06S4 接枝都不归它管。资格 = 本键开 + 持 06S2；开着也不补牌。
class_name Mod79Keys
extends RefCounted

const HAND_ON := &"crop.hand_on"

const VERSION := 1
const ORDER: Array[StringName] = [HAND_ON]
const CARD := "06S2"

const FILE := "res://core/run/faith/p07_gardener_seed_practice.gd"

const TABLE := {
	HAND_ON: {"default": true, "owner": "MOD-79", "card": CARD, "dep": [], "save": "mod79 (switch + answered requests; the practice keeps s2)"},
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
		var e := entry(key)
		out.append({"key": String(key), "owner": e["owner"], "card": e["card"], "default": e["default"], "dep": e["dep"], "save": e["save"], "present": present()})
	return out
