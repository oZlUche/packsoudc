## MOD-101：仓库卖出独立成一个稳定键（营地裁决 camp-map-progress 第 2 条：camp.sell，默认沿用现状）。
## 单件（仓库一件）、整包（包架一只）、批量（勾选几件）三种入口同判：先预览本次交易的 UID 集（所有权、容器、位置、数量、原估价），
## 确认时整单重核，过了才一次扣件、一次入账。关着 = 三种入口都拒；估价、购买、集市不受影响（关集市也照卖）。
## MOD-05 的 camp.* 键原样交 MOD-05 快照（本层卖出不再问 camp.market）。
class_name Mod101Keys
extends RefCounted

const SELL := &"camp.sell"

const VERSION := 1
const ORDER: Array[StringName] = [SELL]

const M05 := "res://core/meta/mod_05/mod05_camp_host.gd"

const TABLE := {
	SELL: {"default": true, "owner": "MOD-101", "dep": [], "save": "mod101 (switch + sale receipts by request id)"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(M05)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "owner": e["owner"], "default": e["default"], "dep": e["dep"], "save": e["save"], "present": present()})
	return out
