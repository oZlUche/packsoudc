## MOD-31：安德烈乌斯七张普通角色牌各自的升级供选开关（原 ID 见 [P07ActionLedgerCards]）与休息补次开关。
## 只管「普通升级里能不能选到」与「休息给不给回 1 次」；已持份数、已加上限、共享账本、请求历史一概不动。
class_name Mod31Keys
extends RefCounted

const KEEP := &"card.keep"
const LIGHT := &"card.light_step"
const SCURRY := &"card.scurry"
const MOMENTUM := &"card.momentum"
const SEE := &"card.see_through"
const SEIZE := &"card.seize"
const CASE := &"card.case_mark"
const REST := &"rest.refill"

const VERSION := 1

const CARD_KEYS: Array[StringName] = [KEEP, LIGHT, SCURRY, MOMENTUM, SEE, SEIZE, CASE]
const ORDER: Array[StringName] = [KEEP, LIGHT, SCURRY, MOMENTUM, SEE, SEIZE, CASE, REST]

const LEDGER := "res://core/run/faith/p07_action_ledger.gd"
const CARDS := "res://core/run/faith/p07_action_ledger_cards.gd"

const TABLE := {
	KEEP: {"default": true, "card": "keep"},
	LIGHT: {"default": true, "card": "light_step"},
	SCURRY: {"default": true, "card": "scurry"},
	MOMENTUM: {"default": true, "card": "momentum"},
	SEE: {"default": true, "card": "see_through"},
	SEIZE: {"default": true, "card": "seize"},
	CASE: {"default": true, "card": "case_mark"},
	REST: {"default": true, "card": ""},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func card_of(key: StringName) -> String:
	return String(entry(key).get("card", ""))


## 原牌 ID 归哪个键（通用牌等不归本表 = &""）
static func key_of(card: String) -> StringName:
	for key in CARD_KEYS:
		if card_of(key) == card:
			return key
	return &""


static func present() -> bool:
	return ResourceLoader.exists(LEDGER) and ResourceLoader.exists(CARDS)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		out.append({"key": String(key), "default": entry(key)["default"], "card": card_of(key), "present": present()})
	return out
