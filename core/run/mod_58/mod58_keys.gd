## MOD-58：本层不加新键。游走补层 dodge.rat 归 MOD-38，游走 / 借势供选 card.* 归 MOD-31，假退 action.feint 与借势回耐
## dodge.lean 归 MOD-34。MOD-34（及其 T22 演练）不在本支：按文件路径取，不在时假退明确不可用（[constant WHY_NO34]），
## 普通开战照走；账本与 MOD-31 不在时一切操作拒（MOD-54 的原因），不写。
class_name Mod58Keys
extends RefCounted

const VERSION := 1
const M34_KEYS := "res://core/run/mod_34/mod34_feint_keys.gd"
const M34_RULES := "res://core/run/mod_34/mod34_feint_rules.gd"
const LEAN := "momentum"
const WHY_NO34 := "mod58:mod34_absent"


static func get_script_at(path: String) -> Variant:
	return load(path) if ResourceLoader.exists(path) else null


static func has34() -> bool:
	return ResourceLoader.exists(M34_KEYS) and ResourceLoader.exists(M34_RULES)


static func has54() -> bool:
	return Mod54Keys.present()


static func inventory() -> Array:
	return [
		{"part": "Mod34FeintKeys / Rules", "owner": "MOD-34 (#1885)", "present": has34()},
		{"part": "Mod54Growth (+ ledger, MOD-31)", "owner": "MOD-54 (#1902) / MOD-31 (#1859)", "present": has54()},
	]
