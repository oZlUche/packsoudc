## MOD-41：乘机（本场第一次自主命中的额外伤害）开关（L2-17 [P07AndreusCombosDodge] 的 mine / foe，T26 试摆同源）。
## 关着：首次自主命中不加；偷袭削血、双方首动时刻、闪避与其他效果照原。抢先资格归 MOD-25（这里只收一个 rush 输入）。
class_name Mod41Keys
extends RefCounted

const WAIT := &"combat.wait_hit"

const VERSION := 1
const ORDER: Array[StringName] = [WAIT]

const FILE := "res://core/run/faith/p07_andreus_combos_dodge.gd"

const TABLE := {
	WAIT: {"default": true, "card": "wait", "save": "none; copies held kept; a fight started keeps its snapshot"},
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
