## MOD-78：布鲁图斯 03S4 卸货单独一个稳定键（L2-10 原规则与原演练：[P07BrutusLoad]、[P07BrutusLoadFight]、[P07BrutusLoadPractice]）。
## 开着也要持有 03S4（原资格，不补牌）；关着或失效只跳过卸货这一项，照常开战。别的负重牌归 MOD-20 的五个键。
class_name Mod78Keys
extends RefCounted

const UNLOAD := &"guard.unload"     # 03S4 卸货：开场额外格挡 2，4 秒整消失

const VERSION := 1

const ORDER: Array[StringName] = [UNLOAD]

const FILES: Array[String] = [
	"res://core/run/faith/p07_brutus_load.gd",
	"res://core/run/faith/p07_brutus_load_fight.gd",
	"res://core/run/faith/p07_brutus_load_practice.gd",
]

const TABLE := {
	UNLOAD: {"default": true, "card": "03S4", "part": "A2",
		"save": "mod78.bind {trip, key, id, rev, layout} (chosen before a fight); rechecked at each fight's start, never rebound"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func card_of(key: StringName) -> String:
	return String(entry(key).get("card", ""))


static func present() -> bool:
	for f in FILES:
		if not ResourceLoader.exists(f):
			return false
	return true


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "default": e["default"], "card": e["card"], "part": e["part"], "save": e["save"],
			"files": FILES, "present": present()})
	return out
