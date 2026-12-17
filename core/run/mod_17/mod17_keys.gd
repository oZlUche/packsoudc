## MOD-17：马库斯两项候选各自一个稳定键。服务按文件取（[method service]），不按类名引用另一版的类：
## L1-20 只有实战协防，L1-21 只有背包预测，同一份代码两版都能编。不在的一项一律关、原因 absent，另一项照常。
class_name Mod17Keys
extends RefCounted

const GUARD := &"combat.marcus_guard"
const HONOR := &"items.honor_preview"

const VERSION := 1

const ORDER: Array[StringName] = [GUARD, HONOR]

## 默认、旧设置键（未配置时沿用它的值，即各版原默认关）、服务文件、存档归属、硬依赖
const TABLE := {
	GUARD: {"default": false, "legacy": "marcus_guard", "file": "res://core/run/p07/p07_marcus_guard_run.gd",
		"owner": "P07MarcusGuardRun (L1-20)", "save": "run.marcus_guard (frozen at departure, old saves without it = off)",
		"needs": "character marcus, not a tutorial chapter", "card": "MOD-17 A1"},
	HONOR: {"default": false, "legacy": "honor_preview", "file": "res://core/run/p07/p07_marcus_honor_run.gd",
		"owner": "P07MarcusHonorRun (L1-21)", "save": "none (read only; Honor points stay on the pin)",
		"needs": "character marcus, the pin on the board", "card": "MOD-17 A2"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


## 本版有没有这一项的服务（按文件实查）
static func present(key: StringName) -> bool:
	var e := entry(key)
	return not e.is_empty() and ResourceLoader.exists(String(e["file"]))


## 服务脚本（不在 = null）
static func service(key: StringName) -> Script:
	if not present(key):
		return null
	return load(String(entry(key)["file"])) as Script


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "default": e["default"], "legacy": e["legacy"], "file": e["file"], "present": present(key),
			"owner": e["owner"], "save": e["save"], "needs": e["needs"], "card": e["card"]})
	return out
