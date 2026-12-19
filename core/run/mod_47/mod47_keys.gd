## MOD-47：行动选单与共享次数账本共用一份状态。不新增键：四个行动键（action.escape / steal / ambush / feint）归 MOD-30，
## 七张牌与休息补次（card.* / rest.refill）归 MOD-31。MOD-30 按文件路径载入，不在 = 选单与提交都拒（[constant WHY_ABSENT]），
## 账本一笔不写；升级、选牌、休息只归 MOD-31，照常。
class_name Mod47Keys
extends RefCounted

const VERSION := 1

const WHY_ABSENT := "mod47:mod30_absent"

const M30_KEYS := "res://core/run/mod_30/mod30_keys.gd"
const M30_CONFIG := "res://core/run/mod_30/mod30_config.gd"
const M30_CHOICE := "res://core/run/mod_30/mod30_choice.gd"
const CHOICE := "res://core/run/faith/p07_action_choice.gd"
const M30_FILES: Array[String] = [M30_KEYS, M30_CONFIG, M30_CHOICE, CHOICE]

const ESCAPE := &"action.escape"
const STEAL := &"action.steal"
const AMBUSH := &"action.ambush"
const FEINT := &"action.feint"
const ACT_KEYS: Array[StringName] = [ESCAPE, STEAL, AMBUSH, FEINT]

const ORDER: Array[StringName] = [ESCAPE, STEAL, AMBUSH, FEINT, Mod31Keys.KEEP, Mod31Keys.LIGHT, Mod31Keys.SCURRY,
	Mod31Keys.MOMENTUM, Mod31Keys.SEE, Mod31Keys.SEIZE, Mod31Keys.CASE, Mod31Keys.REST]


static func of30(key: StringName) -> bool:
	return key in ACT_KEYS


static func of31(key: StringName) -> bool:
	return Mod31Keys.has(key)


static func has(key: StringName) -> bool:
	return of30(key) or of31(key)


static func present30() -> bool:
	for f in M30_FILES:
		if not ResourceLoader.exists(f):
			return false
	return true


## MOD-30 的脚本（不在 = null）
static func m30(path: String) -> Variant:
	if not present30():
		return null
	return load(path)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		out.append({"key": String(key), "mod": "MOD-30" if of30(key) else "MOD-31",
			"present": present30() if of30(key) else Mod31Keys.present()})
	return out
