## MOD-96：战后耐久、破损与军功一致提交一个稳定键（MOD-08 [Mod08ItemHost] 的 apply_battle 原是逐件边算边写）。
## items.gear_commit = 按开战快照（实际 UID、定义、耐久、军功）先把整场全部物品预演并核对，全部过了才一次写入；
## 破损通知按「战斗@实例」去重，写完才发，发失败只重发通知。关着 = 原 MOD-08 逐件写。
## 耐久、军功两项仍是 MOD-08 的 items.wear / items.honor，原样交 MOD-08 的快照。
class_name Mod96Keys
extends RefCounted

const COMMIT := &"items.gear_commit"

const VERSION := 1
const ORDER: Array[StringName] = [COMMIT]

const M08 := "res://core/inventory/mod_08/mod08_item_host.gd"

const TABLE := {
	COMMIT: {"default": true, "owner": "MOD-96", "dep": ["MOD-08"], "save": "mod96 (switch + battle receipts + notices)"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(M08)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "owner": e["owner"], "default": e["default"], "dep": e["dep"], "save": e["save"], "present": present()})
	return out
