## MOD-50：本层不加新键。偷取三键归 MOD-42（眼力、预告归 MOD-28，踩点归 MOD-39），供选八键归 MOD-31。
## 共享账本（P07ActionLedger 与升级牌）、MOD-31、MOD-28 不在本支：一律按文件路径取，任一不在时本层只拒不写
## （[constant WHY_ABSENT]）。
class_name Mod50Keys
extends RefCounted

const VERSION := 1
const LEDGER := "res://core/run/faith/p07_action_ledger.gd"
const CARDS := "res://core/run/faith/p07_action_ledger_cards.gd"
const M31_LEDGER := "res://core/run/mod_31/mod31_ledger.gd"
const M31_CONFIG := "res://core/run/mod_31/mod31_config.gd"
const M31_KEYS := "res://core/run/mod_31/mod31_keys.gd"
const WHY_ABSENT := "mod50:companion_absent"


static func present() -> bool:
	for p in [LEDGER, CARDS, M31_LEDGER, M31_CONFIG, M31_KEYS]:
		if not ResourceLoader.exists(p):
			return false
	return Mod42Keys.m28_present()


static func ledger() -> Variant:
	return load(LEDGER) if ResourceLoader.exists(LEDGER) else null


static func cards() -> Variant:
	return load(CARDS) if ResourceLoader.exists(CARDS) else null


static func m31_ledger() -> Variant:
	return load(M31_LEDGER) if ResourceLoader.exists(M31_LEDGER) else null


static func m31_config() -> Variant:
	return load(M31_CONFIG) if ResourceLoader.exists(M31_CONFIG) else null


static func inventory() -> Array:
	return [
		{"part": "P07ActionLedger + cards", "owner": "L2-14 (#1859)", "present": ResourceLoader.exists(LEDGER) and ResourceLoader.exists(CARDS)},
		{"part": "Mod31Ledger / Mod31Config", "owner": "MOD-31 (#1859)", "present": ResourceLoader.exists(M31_LEDGER) and ResourceLoader.exists(M31_CONFIG)},
		{"part": "Mod28TheftKeys / Rules", "owner": "MOD-28 (#1866)", "present": Mod42Keys.m28_present()},
		{"part": "Mod42Turn", "owner": "MOD-42 (#1876)", "present": true},
	]
