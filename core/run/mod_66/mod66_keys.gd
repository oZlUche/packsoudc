## MOD-66：原地再挑战（溜走或脱身后留在战点，与同一敌人开新遭遇）的开关，套在 L2-13 演练 [P07ActionChoicePractice] 的
## rechallenge 上（T28 恢复页同源）。移动、留在原地的状态与基础迎战不归本键。
## 新遭遇的可选行动由 MOD-30（Mod30Choice）过滤；MOD-30 不在本支：按文件路径取，不在时照原选单，原因 [constant WHY_ABSENT]。
class_name Mod66Keys
extends RefCounted

const AGAIN := &"action.rechallenge"

const VERSION := 1
const ORDER: Array[StringName] = [AGAIN]

const FILE := "res://core/run/faith/p07_action_choice_practice.gd"
const M30_KEYS := "res://core/run/mod_30/mod30_keys.gd"
const M30_CONFIG := "res://core/run/mod_30/mod30_config.gd"
const M30_CHOICE := "res://core/run/mod_30/mod30_choice.gd"
const WHY_ABSENT := "mod66:mod30_absent"
## MOD-30 的键（本层不解析，原样交给它）
const M30_ORDER: Array[String] = ["action.escape", "action.steal", "action.ambush", "action.feint"]

const TABLE := {
	AGAIN: {"default": true, "card": "", "dep": ["MOD-30 filters the new encounter's actions"],
		"save": "none; a paid slip, the enemy's hand count, carried items and chances are never touched"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(FILE)


static func m30_present() -> bool:
	return ResourceLoader.exists(M30_KEYS) and ResourceLoader.exists(M30_CONFIG) and ResourceLoader.exists(M30_CHOICE)


## MOD-30 的配置脚本（不在 = null）
static func m30_config() -> Variant:
	return load(M30_CONFIG) if m30_present() else null


## MOD-30 的选单层（不在 = null）
static func m30_choice() -> Variant:
	return load(M30_CHOICE) if m30_present() else null


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "owner": "MOD-66", "default": e["default"], "dep": e["dep"], "save": e["save"], "present": present()})
	for k in M30_ORDER:
		out.append({"key": k, "owner": "MOD-30", "default": true, "dep": [], "save": "MOD-30", "present": m30_present()})
	return out
