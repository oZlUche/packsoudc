## MOD-95：进度提交回执一个稳定键（MOD-09 [Mod09Progress] 的 commit_battle / settle，原 [Mod09Ledger] 只留最近 512 个事件号）。
## progress.receipts = 每笔战斗、整趟结算另记一条不裁剪的提交回执（存档、趟、类型、事件号 → 载荷签名、进度版本、写了什么）；
## 关着 = 原 MOD-09（只靠 512 条事件号与 settled_runs）。七项进度开关仍是 MOD-09 的，原样交 [Mod09Config]。
class_name Mod95Keys
extends RefCounted

const RECEIPTS := &"progress.receipts"

const VERSION := 1
const ORDER: Array[StringName] = [RECEIPTS]

const M09 := "res://core/run/mod_09/mod09_progress.gd"

const TABLE := {
	RECEIPTS: {"default": true, "owner": "MOD-95", "dep": ["MOD-09"], "save": "mod95 (switch + receipts, never trimmed)"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(M09)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "owner": e["owner"], "default": e["default"], "dep": e["dep"], "save": e["save"], "present": present()})
	return out
