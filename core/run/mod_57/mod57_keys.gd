## MOD-57：本层不加新键。行动选单的 action.steal 归 MOD-30，偷取三键归 MOD-42（眼力、预告归 MOD-28，踩点归 MOD-39），
## 供选八键归 MOD-31。MOD-30 与原选单（P07ActionChoice）不在本支：按文件路径取，不在时选单操作拒（[constant WHY_ABSENT]）、
## 不写；原池的独立演练（[method Mod57Menu.practice]）照走，但仍认 action.steal 的原始值。
class_name Mod57Keys
extends RefCounted

const VERSION := 1
const M30_CHOICE := "res://core/run/mod_30/mod30_choice.gd"
const M30_CONFIG := "res://core/run/mod_30/mod30_config.gd"
const M30_KEYS := "res://core/run/mod_30/mod30_keys.gd"
const CHOICE := "res://core/run/faith/p07_action_choice.gd"
const STEAL_KEY := "action.steal"
const WHY_ABSENT := "mod57:mod30_absent"


static func get_script_at(path: String) -> Variant:
	return load(path) if ResourceLoader.exists(path) else null


## 行动选单（MOD-30 + 原选单）在
static func has30() -> bool:
	for p in [M30_CHOICE, M30_CONFIG, M30_KEYS, CHOICE]:
		if not ResourceLoader.exists(p):
			return false
	return true


## 偷取池与账本（MOD-50 的配套：账本、MOD-31、MOD-28）在
static func has50() -> bool:
	return Mod50Keys.present()


static func inventory() -> Array:
	return [
		{"part": "Mod30Choice / Mod30Config + P07ActionChoice", "owner": "MOD-30 (#1856)", "present": has30()},
		{"part": "Mod50Flow (+ ledger, MOD-31, MOD-28)", "owner": "MOD-50 (#1894)", "present": has50()},
	]
