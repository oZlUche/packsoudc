## MOD-65：先手准备（01P1）与识破两个开关，套在 L2-17 [P07AndreusCombosDodge] 的 mine / foe / other_loss 上（T23 样例同源）。
## 关先手准备：自主命中不再加 3 × N，识破、洞察、持牌照原；关识破：来袭不再抵扣，先手准备照原（首次实际掉血才结束）。
## 键名：先手准备 combat.head_start；识破沿用 MOD-62 的 combat.see_through（不依赖其代码）。
class_name Mod65Keys
extends RefCounted

const HEAD := &"combat.head_start"
const SEE := &"combat.see_through"

const VERSION := 1
const ORDER: Array[StringName] = [HEAD, SEE]

const FILE := "res://core/run/faith/p07_andreus_combos_dodge.gd"
const SAMPLE := "res://core/run/faith/p07_trial_headstart.gd"

const TABLE := {
	HEAD: {"default": true, "card": "01P1", "dep": [], "save": "none; held card kept; a fight started keeps its snapshot"},
	SEE: {"default": true, "card": "see", "dep": [], "save": "none; copies held and insight kept; a fight started keeps its snapshot"},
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
		out.append({"key": String(key), "default": e["default"], "card": e["card"], "dep": e["dep"], "save": e["save"], "present": present()})
	return out
