## MOD-35：08P4 对搜索遇敌率的修正开关（L2-12 [P07AppraiserCheck] 的 p4_cut / chance，T29 试摆同源）。
## 只管「本章预查过的不同件是否压低后面的普通搜索遇敌率」；预查、鉴定资格、预查记录与余次一概不动。
## 新预查本身的资格归 MOD-22（这里只收一个输入 check，不引入它的分支）。
class_name Mod35Keys
extends RefCounted

const CUT := &"search.p4_cut"

const VERSION := 1
const ORDER: Array[StringName] = [CUT]

const FILE := "res://core/run/faith/p07_appraiser_check.gd"

const TABLE := {
	CUT: {"default": true, "card": "08P4", "save": "none; precheck records and chances left kept"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(FILE)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		out.append({"key": String(key), "default": entry(key)["default"], "card": entry(key)["card"], "save": entry(key)["save"], "present": present()})
	return out
