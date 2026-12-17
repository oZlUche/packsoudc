## MOD-25：安德烈乌斯侦察三项各自一个稳定键（L2-17 原侦察状态与原规则：[P07AndreusCombosScout]、[P07AndreusCombos]）。
## 每项还要持有对应的牌（原资格；开着也不补牌）。偷取、支付、正式地图、战斗与 T08 不归开关管。
class_name Mod25Keys
extends RefCounted

const MARK := &"scout.mark"       # 01P4 暗记：首达目标相邻的不同非战普通点各一层，至多两处
const PROBE := &"scout.probe"     # 01S3 探头：行动前一次付 1 / 2 / 3 点
const RUSH := &"opening.rush"     # 01S1 抢先一步：偷袭改比例、己方首动提前

const VERSION := 1

const ORDER: Array[StringName] = [MARK, PROBE, RUSH]
const A1: Array[StringName] = [MARK, PROBE]
const A2: Array[StringName] = [RUSH]

const FILE := "res://core/run/faith/p07_andreus_combos_scout.gd"
const RULES := "res://core/run/faith/p07_andreus_combos.gd"

const TABLE := {
	MARK: {"default": true, "card": "01P4", "part": "A1", "save": "scout record marks / visited kept; while off a first arrival is visited but gives no mark (never made up)"},
	PROBE: {"default": true, "card": "01S3", "part": "A1", "save": "scout record probe / paid kept (the paid receipt stays, insight settles as it was)"},
	RUSH: {"default": true, "card": "01S1", "part": "A2", "save": "none (read once into the fight's opening snapshot)"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func card_of(key: StringName) -> String:
	return String(entry(key).get("card", ""))


static func present() -> bool:
	return ResourceLoader.exists(FILE) and ResourceLoader.exists(RULES)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "default": e["default"], "card": e["card"], "part": e["part"], "save": e["save"],
			"file": FILE, "present": present()})
	return out
