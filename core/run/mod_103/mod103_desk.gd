## MOD-103：营地科技台。开关冻结在 [member snap]（[method Mod05CampKeys.snapshot]）；
## 效果走 [Mod103Effects]（独立副本推导，原等级不动）；研究提交与升级走 [Mod05CampHost] 原入口（先问开关，再交 GameFlow）。
## 升级成功后原入口会按真实等级写一次效果，这里随即按本趟开关重推一次，免得单关项被升级带回来。
class_name Mod103Desk
extends RefCounted

const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const E := preload("res://core/run/mod_103/mod103_effects.gd")

var flow: GameFlow = null
var snap: Dictionary = {}
var host: Mod05CampHost = null
var last: Dictionary = {}     # 最近一次推导
var log_rows: Array[Dictionary] = []


func _init(p_flow: GameFlow, p_snap: Dictionary) -> void:
	flow = p_flow
	snap = p_snap
	host = H.new(p_flow, p_snap)


## 只推导、不交给存档
func effects() -> Dictionary:
	var meta: MetaState = flow.meta if flow != null else null
	var defs: Array = flow.tech_defs if flow != null else []
	last = E.derive(meta, defs, snap)
	return last


## 推导并交给 meta 的派生字段。返回原因（空 = 已交）
func refresh() -> String:
	var got := effects()
	var why := E.apply(flow.meta if flow != null else null, got)
	log_rows.append({"action": "tech.derive", "why": why, "stamp": String(got.get("stamp", ""))})
	return why


## 交一份早先的推导（过期就拒）
func apply(got: Dictionary) -> String:
	var why := E.apply(flow.meta if flow != null else null, got)
	log_rows.append({"action": "tech.apply", "why": why, "stamp": String(got.get("stamp", ""))})
	return why


func level(id: StringName) -> int:
	return host.tech_level(id)


## 配方类科技的效果等级（单关 = 0）；宿主接线后铁匠铺按这个判配方
func recipe_level(id: StringName) -> int:
	if last.is_empty():
		effects()
	return int((last.get("recipe_levels", {}) as Dictionary).get(String(id), level(id)))


func submit(id: StringName, uid: int) -> bool:
	var ok := host.submit_tech(id, uid)
	log_rows.append({"action": "tech.submit", "ok": ok})
	return ok


func upgrade(id: StringName) -> bool:
	var ok := host.upgrade_tech(id)
	log_rows.append({"action": "tech.upgrade", "ok": ok})
	if ok:
		refresh()
	return ok
