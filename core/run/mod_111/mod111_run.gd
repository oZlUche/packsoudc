## MOD-111 入口：按配置冻结本趟营地开关（同 [method Mod05CampKeys.snapshot]），给配方资格查询。
class_name Mod111Run
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const A := preload("res://core/run/mod_111/mod111_access.gd")

const ID := "mod111"

const HOST_POINTS := [
	{"at": "smithy recipe list", "use": "Mod111Access.catalog(flow, snap)"},
	{"at": "recipe detail", "use": "Mod111Access.check(flow, snap, id, dust)"},
	{"at": "before GameFlow.forge (MOD-104 keeps inputs, fees, forging)", "use": "Mod111Access.confirm(flow, snap, quote)"},
]


static func snap_of(cfg: Variant = {}, legacy: Variant = {}) -> Dictionary:
	return K.snapshot(cfg, legacy)
