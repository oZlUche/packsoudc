## MOD-39：踩点对第二手成功率的修正开关（L2-15 [P07TheftPoolHand] 的 pct / request / snapshot，T27 试摆同源）。
## 只管「已持踩点是否抬高第二手」；洞察事实、份数、首手 100%、第三手起的成功率、选件与公开信息（MOD-28）一概不动。
class_name Mod39Keys
extends RefCounted

const CASE := &"steal.case_bonus"

const VERSION := 1
const ORDER: Array[StringName] = [CASE]

const FILE := "res://core/run/faith/p07_theft_pool_hand.gd"

const TABLE := {
	CASE: {"default": true, "card": "case_the_mark", "save": "none; copies held and hands already judged kept"},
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
