## MOD-37：败后求饶的两张牌（L2-16 [P07EscapeOddsRansom] 的 plan / deal，T20 试摆同源）。
## ransom.neg = 01P2 谈判（托盘上原估价最高的一件多抵一半）；ransom.haggle = 01S2 讨个价（成交时用 1 次随机应变抵原价 40%）。
## 基础求饶、实物估价和原支付资格照原；逃跑概率与共用余次归 MOD-26，这里不碰。
class_name Mod37Keys
extends RefCounted

const NEG := &"ransom.neg"
const HAGGLE := &"ransom.haggle"

const VERSION := 1
const ORDER: Array[StringName] = [NEG, HAGGLE]

const FILE := "res://core/run/faith/p07_escape_odds_ransom.gd"

const TABLE := {
	NEG: {"default": true, "card": "01P2", "save": "none; deals done keep their receipt"},
	HAGGLE: {"default": true, "card": "01S2", "save": "none; wits spent by a done deal stay spent"},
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
