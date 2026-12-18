## MOD-82：07P1「挑拣」返程发现的类别偏好一个稳定键（L2-08 原演练 [P07ScavengerReturnPractice]、原规则
## [method P07ScavengerReturn.class_weights] / [method P07ScavengerReturn.draw_batch]）。只管「选定类别权重 ×2」这一项：
## 返程发现本身（MOD-19 / MOD-69 的 return.judge）、命中掷骰、数量、品质、07P2 兑换都不归它管；已选的类别照留。
## 资格 = 本键开 + 持 07P1 且选了合法类别；开着也不补牌。
class_name Mod82Keys
extends RefCounted

const PREFER := &"return.prefer"

const VERSION := 1
const ORDER: Array[StringName] = [PREFER]
const CARD := "07P1"

const FILE := "res://core/run/faith/p07_scavenger_return_practice.gd"
const M69 := "res://core/run/mod_69/mod69_gate.gd"

const TABLE := {
	PREFER: {"default": true, "owner": "MOD-82", "card": CARD, "dep": ["MOD-19", "MOD-69"], "save": "mod82 (switch only; the practice keeps the chosen class)"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(FILE) and ResourceLoader.exists(M69)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "owner": e["owner"], "card": e["card"], "default": e["default"], "dep": e["dep"], "save": e["save"], "present": present()})
	return out
