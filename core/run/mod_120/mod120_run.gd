## MOD-120 入口：冻结本趟配置，给散货摊锁台（看 / 设锁态 / 换货预演 / 事后对照）
class_name Mod120Run
extends RefCounted

const L := preload("res://core/run/mod_120/mod120_lock.gd")

const ID := "mod120"
const HOST_POINTS := [
	{"at": "loose stall lock button", "use": "Mod120Run.set_lock(slot, want, ticket_of(slot) taken when the row was drawn)"},
	{"at": "paid refresh confirm / after-run restock", "use": "Mod120Run.keep_plan shown before; Mod120Run.check_after after"},
]

var flow: GameFlow = null
var raw: Dictionary = {}


static func open(p_flow: GameFlow, cfg: Variant = {}) -> Mod120Run:
	var r := Mod120Run.new()
	r.flow = p_flow
	r.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	return r


func look() -> Dictionary:
	return L.look(flow.meta)


func ticket_of(slot: int) -> Dictionary:
	return L.ticket_of(flow.meta, slot)


func set_lock(slot: int, want: bool, ticket: Dictionary) -> Dictionary:
	return L.set_lock(flow, raw, slot, want, ticket)


func keep_plan(lv: int = -1) -> Dictionary:
	return L.keep_plan(flow.meta, flow.market(), lv)


func check_after(plan: Dictionary) -> String:
	return L.check_after(flow.meta, plan)
