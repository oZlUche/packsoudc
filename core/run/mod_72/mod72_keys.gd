## MOD-72：马库斯阵型的背包预设（[Mod72Bag] [Mod72Preset] [Mod72Flow]）一个稳定键。预设绑定角色、趟、布局修订、
## 目标 UID 与槽位（02S1 / 02S2 / 02S3 / 02S4 的 s1..s4）；计划与自动开场读同一份有效预设。八张牌各自的开关仍归
## MOD-23（[Mod23Config]），本键只管「出战目标从预设来」。关着 = 原演练（目标照场景行的件名给）。
class_name Mod72Keys
extends RefCounted

const PRESET := &"formation.preset"

const VERSION := 1
const ORDER: Array[StringName] = [PRESET]

const FILE := "res://core/run/faith/p07_marcus_formation_practice.gd"
const M23 := "res://core/run/mod_23/mod23_fight.gd"

## 预设能指向的槽位（牌 → 槽）
const SLOTS := {"02S1": "s1", "02S2": "s2", "02S3": "s3", "02S4": "s4"}
const SLOT_ORDER: Array[String] = ["s1", "s2", "s3", "s4"]

const TABLE := {
	PRESET: {"default": true, "owner": "MOD-72", "dep": ["MOD-23"], "save": "mod72 (preset + switch)"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(FILE) and ResourceLoader.exists(M23)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "owner": e["owner"], "default": e["default"], "dep": e["dep"], "save": e["save"], "present": present()})
	return out
