## MOD-83：07P2「记路」返程失手存份与命中兑现一个稳定键（L2-08 原演练 [P07ScavengerReturnPractice] 的 _miss / _hit，
## 原数字 [constant P07ScavengerReturn.NUMBERS] p2_misses / p2_store / p2_redeem）。只管「两个不同点最终落空存一份、
## 下次成功多给一件白色工料」这一项：返程发现本身（MOD-19 / MOD-69 的 return.judge）、命中掷骰、原抽取、07P1 偏好、
## 07S4 翻口袋、07P3 携带减重都不归它管。资格 = 本键开 + 持 07P2；开着也不补牌。
class_name Mod83Keys
extends RefCounted

const RESERVE := &"return.reserve"

const VERSION := 1
const ORDER: Array[StringName] = [RESERVE]
const CARD := "07P2"

const FILE := "res://core/run/faith/p07_scavenger_return_practice.gd"
const M69 := "res://core/run/mod_69/mod69_gate.gd"

const TABLE := {
	RESERVE: {"default": true, "owner": "MOD-83", "card": CARD, "dep": ["MOD-19", "MOD-69"], "save": "mod83 (switch + own ledger; the practice keeps its p2 counts)"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(FILE) and ResourceLoader.exists(M69)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "owner": e["owner"], "card": e["card"], "default": e["default"], "dep": e["dep"], "save": e["save"], "present": present()})
	return out
