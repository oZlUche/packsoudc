## MOD-63：本卡不加新开关。card.keep（留一手进不进新供选）与 rest.refill（休息补次）归 MOD-31，偷取 / 行动键归 MOD-57、
## MOD-30、MOD-50。选单与真实偷取（MOD-57 的配套）不在时操作拒，原因照 MOD-57 / MOD-50。
class_name Mod63Keys
extends RefCounted

const VERSION := 1
const M31_LEDGER := "res://core/run/mod_31/mod31_ledger.gd"
const KEEP := "card.keep"
const REST := "rest.refill"


static func present() -> bool:
	return Mod57Keys.has30() and Mod57Keys.has50() and ResourceLoader.exists(M31_LEDGER)


static func m31() -> Variant:
	return load(M31_LEDGER) if ResourceLoader.exists(M31_LEDGER) else null


static func inventory() -> Array:
	var out: Array = Mod57Keys.inventory()
	out.append({"part": "Mod31Ledger (upgrades / rest on the same ledger)", "owner": "MOD-31 (#1859)", "present": ResourceLoader.exists(M31_LEDGER)})
	return out
