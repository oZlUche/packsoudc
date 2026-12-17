## MOD-32：借包两个开关（L2-18 [P07LoanLayout] / [P07LoanLayoutTrip]）。
## loan.new = 新借资格：关着准备页不发新借件（三只借包不上板），自有包照用；restore = 恢复推荐布局按钮。
## 已出发的借件按本趟凭据走到底，不读本表；真实出发、配置与写盘归 MOD-16 / 27。
class_name Mod32Keys
extends RefCounted

const NEW := &"loan.new"
const RESTORE := &"loan.restore"

const VERSION := 1
const ORDER: Array[StringName] = [NEW, RESTORE]

const LAYOUT := "res://core/run/faith/p07_loan_layout.gd"
const TRIP := "res://core/run/faith/p07_loan_layout_trip.gd"

const TABLE := {
	NEW: {"default": true, "save": "none; a trip already set out keeps its issue record"},
	RESTORE: {"default": true, "save": "none"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(LAYOUT) and ResourceLoader.exists(TRIP)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		out.append({"key": String(key), "default": entry(key)["default"], "save": entry(key)["save"], "present": present()})
	return out
