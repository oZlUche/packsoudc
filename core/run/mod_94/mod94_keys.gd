## MOD-94：借包准备页的「推荐初摆」一个稳定键（L2-18 [P07LoanLayout] / [P07LoanLayoutTrip]，MOD-32 之上）。
## loan.plan = 开页时三只借包按推荐位摆好；关着借包仍借（在「卸下」栏里，可放回），只是不替玩家摆。
## 借包本身（loan.new）与恢复推荐按钮（loan.restore）是 MOD-32 的两键，原样交 [Mod32Config]。
## 新借关着时开页不造任何借件（空布局），自有包与自有物按 UID 和位置直接摆（[Mod94Layout]）。
class_name Mod94Keys
extends RefCounted

const PLAN := &"loan.plan"

const VERSION := 1
const ORDER: Array[StringName] = [PLAN]

const LAYOUT := "res://core/run/faith/p07_loan_layout.gd"
const TRIP := "res://core/run/faith/p07_loan_layout_trip.gd"
const M32 := "res://core/run/mod_32/mod32_loan.gd"

const TABLE := {
	PLAN: {"default": true, "owner": "MOD-94", "dep": ["MOD-32"], "save": "mod94 (switch + receipts); a trip already set out keeps its issue record"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(LAYOUT) and ResourceLoader.exists(TRIP) and ResourceLoader.exists(M32)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "owner": e["owner"], "default": e["default"], "dep": e["dep"], "save": e["save"], "present": present()})
	return out
