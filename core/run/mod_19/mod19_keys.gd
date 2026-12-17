## MOD-19：拾荒返程五项各自一个稳定键。服务按文件取（L2-08 的回头捡演练），不按类名引用。
## 发现（返程新判定）是底；预备（07S4）、再试（07S2）、减重（07P3）、返程盾（07P4）还要持有各自的牌（原资格，开着也不补）。
class_name Mod19Keys
extends RefCounted

const JUDGE := &"return.judge"
const POCKET := &"return.pocket"
const AGAIN := &"return.again"
const LIGHT := &"return.light"
const SHIELD := &"return.shield"

const VERSION := 1

const ORDER: Array[StringName] = [JUDGE, POCKET, AGAIN, LIGHT, SHIELD]

const FILE := "res://core/run/faith/p07_scavenger_return_practice.gd"

## 默认（未设置 = 原版，全开）、要持的牌（"" = 不看牌）、存档归属、卡上段落
const TABLE := {
	JUDGE: {"default": true, "card": "", "save": "practice record (judged / hits / batches), unchanged", "part": "A1"},
	POCKET: {"default": true, "card": "07S4", "save": "practice record pocket flag, disarmed when off", "part": "A1"},
	AGAIN: {"default": true, "card": "07S2", "save": "practice record pending again, given up when off", "part": "A1"},
	LIGHT: {"default": true, "card": "07P3", "save": "none (a view of the bag)", "part": "A2"},
	SHIELD: {"default": true, "card": "07P4", "save": "practice record p4 points kept; only the shield read is off", "part": "A2"},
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
		var e := entry(key)
		out.append({"key": String(key), "default": e["default"], "card": e["card"], "file": FILE, "present": present(), "save": e["save"], "part": e["part"]})
	return out
