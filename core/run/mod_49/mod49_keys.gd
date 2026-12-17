## MOD-49：背包负重与假退共用一场闪避。不新增键：dodge.hide / dodge.light_step 归 MOD-33（[Mod33DodgeKeys]），
## action.feint / dodge.lean 归 MOD-34（按文件路径载入）。MOD-34 不在 = 固定方案与战中事件都拒（[constant WHY_ABSENT]），
## 什么都不写；开战数值（躲藏、轻步）照 MOD-33 读。
class_name Mod49Keys
extends RefCounted

const VERSION := 1

const WHY_ABSENT := "mod49:mod34_absent"

const M34_KEYS := "res://core/run/mod_34/mod34_feint_keys.gd"
const M34_RULES := "res://core/run/mod_34/mod34_feint_rules.gd"
const M34_FILES: Array[String] = [M34_KEYS, M34_RULES]

const FEINT := "action.feint"
const LEAN := "dodge.lean"
const HIDE := "dodge.hide"
const LIGHT := "dodge.light_step"
const ORDER: Array[String] = [FEINT, LEAN, HIDE, LIGHT]


static func of33(key: String) -> bool:
	return key in Mod33DodgeKeys.KEYS


static func of34(key: String) -> bool:
	return key == FEINT or key == LEAN


static func present34() -> bool:
	for f in M34_FILES:
		if not ResourceLoader.exists(f):
			return false
	return true


static func m34(path: String) -> Variant:
	if not present34():
		return null
	return load(path)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		out.append({"key": key, "mod": "MOD-33" if of33(key) else "MOD-34", "present": true if of33(key) else present34()})
	return out
