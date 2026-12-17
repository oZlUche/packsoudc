## MOD-20：布鲁图斯负重五项各自一个稳定键（L2-10 原演练与原规则：[P07BrutusLoad]、[P07BrutusLoadPractice]、[P07BrutusLoadFight]）。
## 每项还要持有对应的牌（原资格；开着也不补牌）。基础负重、硬上限、原游戏的超载倍数不归开关管。
class_name Mod20Keys
extends RefCounted

const LIGHT := &"load.light"        # 03P2 轻装赶路：积次与兑现
const HAUL := &"load.haul"          # 03S1 扛过去：付费减超载时间
const DASH := &"load.dash"          # 03S2 疾走：付费减基础时间
const SHIELD := &"guard.shield"     # 03P1 以身护货：负重开场盾
const BALLAST := &"guard.ballast"   # 03P4 大件格挡：大件格挡

const VERSION := 1

const ORDER: Array[StringName] = [LIGHT, HAUL, DASH, SHIELD, BALLAST]

const FILE := "res://core/run/faith/p07_brutus_load_practice.gd"

const TABLE := {
	LIGHT: {"default": true, "card": "03P2", "part": "A1", "save": "practice record p2 (count / stored / cashed) kept as is; frozen while off"},
	HAUL: {"default": true, "card": "03S1", "part": "A1", "save": "none (asked per move)"},
	DASH: {"default": true, "card": "03S2", "part": "A1", "save": "none (asked per move)"},
	SHIELD: {"default": true, "card": "03P1", "part": "A2", "save": "none (read at a fight's start, locked per fight)"},
	BALLAST: {"default": true, "card": "03P4", "part": "A2", "save": "none (read at a fight's start, locked per fight)"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func card_of(key: StringName) -> String:
	return String(entry(key).get("card", ""))


static func present() -> bool:
	return ResourceLoader.exists(FILE)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "default": e["default"], "card": e["card"], "part": e["part"], "save": e["save"], "file": FILE, "present": present()})
	return out
