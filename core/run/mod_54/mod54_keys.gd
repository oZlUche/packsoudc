## MOD-54：本层不加新键。card.scurry（游走进不进新供选）归 MOD-31，dodge.rat（计数补层）归 MOD-38。
## 共享账本与升级牌、MOD-31 不在本支：按文件路径取，不在时操作拒（[constant WHY_ABSENT]）、不写，不伪造升级。
class_name Mod54Keys
extends RefCounted

const VERSION := 1
const SCURRY := "scurry"
const LEDGER := "res://core/run/faith/p07_action_ledger.gd"
const CARDS := "res://core/run/faith/p07_action_ledger_cards.gd"
const M31_LEDGER := "res://core/run/mod_31/mod31_ledger.gd"
const M31_CONFIG := "res://core/run/mod_31/mod31_config.gd"
const WHY_ABSENT := "mod54:mod31_absent"


static func present() -> bool:
	for p in [LEDGER, CARDS, M31_LEDGER, M31_CONFIG]:
		if not ResourceLoader.exists(p):
			return false
	return true


static func get_script_at(path: String) -> Variant:
	return load(path) if ResourceLoader.exists(path) else null


static func inventory() -> Array:
	return [
		{"part": "P07ActionLedger + cards", "owner": "L2-14 (#1859)", "present": ResourceLoader.exists(LEDGER) and ResourceLoader.exists(CARDS)},
		{"part": "Mod31Ledger / Mod31Config", "owner": "MOD-31 (#1859)", "present": ResourceLoader.exists(M31_LEDGER)},
		{"part": "Mod38RatRules", "owner": "MOD-38 (#1892)", "present": true},
	]
