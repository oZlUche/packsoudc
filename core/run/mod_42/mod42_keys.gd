## MOD-42：偷取一手的三个键（不新增键，只把两张卡的键并到同一次提交上）。
## [constant EYE] / [constant MARK] 归 MOD-28（Mod28TheftKeys），[constant CASE] 归 MOD-39（Mod39Keys）。
## MOD-28 不在本支：按文件路径取，不在时本层只拒不写（[constant WHY_ABSENT]）。
class_name Mod42Keys
extends RefCounted

const EYE := "theft.eye_choice"
const MARK := "theft.mark_preview"
const CASE := "steal.case_bonus"
const ORDER: Array[String] = [EYE, MARK, CASE]

const VERSION := 1
const M28_KEYS := "res://core/run/mod_28/mod28_theft_keys.gd"
const M28_RULES := "res://core/run/mod_28/mod28_theft_rules.gd"
const WHY_ABSENT := "mod42:mod28_absent"


static func m28_present() -> bool:
	return ResourceLoader.exists(M28_KEYS) and ResourceLoader.exists(M28_RULES)


## MOD-28 的键服务（不在 = null）
static func m28_keys() -> Variant:
	return load(M28_KEYS) if m28_present() else null


## MOD-28 的门控（不在 = null）
static func m28_rules() -> Variant:
	return load(M28_RULES) if m28_present() else null


static func inventory() -> Array:
	return [
		{"key": EYE, "owner": "MOD-28", "card": "01P5", "present": m28_present()},
		{"key": MARK, "owner": "MOD-28", "card": "mark", "present": m28_present()},
		{"key": CASE, "owner": "MOD-39", "card": "case_the_mark", "present": Mod39Keys.present()},
	]
