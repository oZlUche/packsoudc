## MOD-84：返程一批落地前的两个选择各一个稳定键（L2-08 原演练 [P07ScavengerReturnPractice] 的 swap_offer / swap_batch、
## split_offers / split_item、原规则 [method P07ScavengerReturn.swap_for] / [method P07ScavengerReturn.split_for]）。
## return.swap = 07S1 整批换一件本批最高档的普通工料；return.split = 07S3 一件绿色拆成同类两件白色（合计卖价不超原物）。
## 返程发现、命中、抽取、keep_batch 与落地都不归它们管。资格 = 本键开 + 持对应的牌；开着也不补牌。
class_name Mod84Keys
extends RefCounted

const SWAP := &"return.swap"
const SPLIT := &"return.split"

const VERSION := 1
const ORDER: Array[StringName] = [SWAP, SPLIT]

const FILE := "res://core/run/faith/p07_scavenger_return_practice.gd"
const M69 := "res://core/run/mod_69/mod69_gate.gd"

const TABLE := {
	SWAP: {"default": true, "owner": "MOD-84", "card": "07S1", "dep": ["MOD-19", "MOD-69"], "save": "mod84 (switches + receipts; the practice keeps the batch)"},
	SPLIT: {"default": true, "owner": "MOD-84", "card": "07S3", "dep": ["MOD-19", "MOD-69"], "save": "mod84 (switches + receipts; the practice keeps the batch)"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func card(key: StringName) -> String:
	return String(entry(key).get("card", ""))


static func present() -> bool:
	return ResourceLoader.exists(FILE) and ResourceLoader.exists(M69)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "owner": e["owner"], "card": e["card"], "default": e["default"], "dep": e["dep"], "save": e["save"], "present": present()})
	return out
