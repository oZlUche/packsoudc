## MOD-115：仓库扩页效果关闭后的物品保全。
## 目标页数取 [method Mod103Effects.derive] 推导出的 warehouse_pages（只读副本，原等级不动）；
## 实际要留的页 = max(目标, 最后一个有东西的页 + 1)。中间空页不收（只能收空尾页），不移物、不改真实科技等级。
## 预览逐页只读；调整前重算预览、核对凭据（布局 + 等级 + 目标 + 页数），对不上什么也不动；
## 再按实时占用算一次要留几页，才调原规则 [method Warehouse.set_page_count]；之后逐件核 UID、页号、原点、朝向。
class_name Mod115Pages
extends RefCounted

const E := preload("res://core/run/mod_103/mod103_effects.gd")

const WHY_NO_META := "no_meta"
const WHY_NO_WAREHOUSE := "no_warehouse"
const WHY_STALE := "stale"          # 预览之后布局、等级、目标或页数变了：重新预览
const WHY_BAD_TICKET := "bad_ticket"
const WHY_MOVED := "moved"          # 兜底：调整后布局对不上（不该出现）
const WHY_LEVELS := "levels_changed"

## 页的去留
const KEEP := "keep"                     # 目标页数以内
const KEEP_OCCUPIED := "keep_occupied"   # 超出目标，但页上有东西
const KEEP_GAP := "keep_gap"             # 超出目标、本页空，但后面还有有东西的页（只收空尾页）
const DROP := "drop"                     # 超出目标的空尾页：会收掉
const ADD := "add"                       # 目标比现在多：会在后面加空页


## 布局快照：uid → "页@x,y@朝向@占格"，按 uid 排序的数组
static func layout(w: Warehouse) -> Array:
	var out: Array = []
	if w == null:
		return out
	for i in w.page_count():
		for inst in w.page(i).items():
			var it := inst as ItemInstance
			var cells: Array = []
			for c in it.cells():
				cells.append("%d,%d" % [c.x, c.y])
			cells.sort()
			out.append([it.uid, "%d@%d,%d@%d@%s" % [i, it.origin.x, it.origin.y, it.rotation, ";".join(cells)]])
	out.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
	return out


## 最后一个有东西的页（全空 -1）
static func last_used(w: Warehouse) -> int:
	if w == null:
		return -1
	for i in range(w.page_count() - 1, -1, -1):
		if w.page(i).item_count() > 0:
			return i
	return -1


static func capacity(w: Warehouse) -> int:
	if w == null:
		return 0
	return w.page_count() * w.page_size.x * w.page_size.y


## 逐页只读预览。返回 {why, target, now, needed, last_used, pages[{page, uids, cells, state}], capacity_now, capacity_after,
## levels_seen, layout, stamp, effects}。[param snap] 同 [method Mod05CampKeys.snapshot]
static func preview(meta: MetaState, defs: Array, snap: Dictionary) -> Dictionary:
	if meta == null:
		return {"why": WHY_NO_META, "stamp": ""}
	var w := meta.warehouse
	if w == null:
		return {"why": WHY_NO_WAREHOUSE, "stamp": ""}
	var got := E.derive(meta, defs, snap)
	if String(got["why"]) != "":
		return {"why": String(got["why"]), "stamp": ""}
	var target := maxi(1, int((got["effects"] as Dictionary)["warehouse_pages"]))
	var now := w.page_count()
	var top := last_used(w)
	var needed := maxi(target, top + 1)
	var rows: Array = []
	for i in maxi(now, needed):
		var uids: Array = []
		var cells := 0
		if i < now:
			for inst in w.page(i).items():
				uids.append((inst as ItemInstance).uid)
				cells += (inst as ItemInstance).cells().size()
			uids.sort()
		var state := KEEP
		if i >= now:
			state = ADD
		elif i >= needed:
			state = DROP
		elif i >= target:
			state = KEEP_OCCUPIED if not uids.is_empty() else KEEP_GAP
		rows.append({"page": i, "uids": uids, "cells": cells, "state": state})
	var lay := layout(w)
	var seen: Dictionary = got["levels_seen"]
	var size := w.page_size.x * w.page_size.y
	return {"why": "", "target": target, "now": now, "needed": needed, "last_used": top, "pages": rows,
		"capacity_now": now * size, "capacity_after": needed * size, "levels_seen": seen, "layout": lay,
		"effects": got["effects"], "stamp": stamp_of(seen, target, now, w.page_size, lay)}


static func stamp_of(levels: Dictionary, target: int, now: int, page_size: Vector2i, lay: Array) -> String:
	return "%s|t%d|n%d|%dx%d|%s" % [E.stamp_of(levels, {}), target, now, page_size.x, page_size.y, JSON.stringify(lay)]


## 按 [param ticket]（[method preview] 的结果）调整页数。返回 {why, before, after, dropped, added, layout_same}
static func adjust(meta: MetaState, defs: Array, snap: Dictionary, ticket: Dictionary) -> Dictionary:
	if meta == null:
		return {"why": WHY_NO_META}
	if meta.warehouse == null:
		return {"why": WHY_NO_WAREHOUSE}
	if not ticket is Dictionary or String(ticket.get("why", "x")) != "" or String(ticket.get("stamp", "")) == "":
		return {"why": WHY_BAD_TICKET}
	var live := preview(meta, defs, snap)
	if String(live["why"]) != "":
		return {"why": String(live["why"])}
	if String(live["stamp"]) != String(ticket["stamp"]):
		return {"why": WHY_STALE, "before": meta.warehouse.page_count(), "after": meta.warehouse.page_count()}
	return _resize(meta, int(live["target"]))


## 安全版的 [method Mod103Effects.apply]：其余派生值照交，仓库页数改成 max(推导目标, 最后有物页 + 1)，不触发原规则的「有东西缩不动」告警
static func apply_effects(meta: MetaState, got: Dictionary) -> Dictionary:
	if meta == null:
		return {"why": WHY_NO_META}
	if String(got.get("why", "x")) != "":
		return {"why": String(got.get("why", "x"))}
	var safe := got.duplicate(true)
	var target := maxi(1, int((got["effects"] as Dictionary)["warehouse_pages"]))
	if meta.warehouse != null:
		(safe["effects"] as Dictionary)["warehouse_pages"] = maxi(target, last_used(meta.warehouse) + 1)
	var levels: Dictionary = E._plain(meta.tech_levels)
	var before := layout(meta.warehouse)
	var why := E.apply(meta, safe)
	if why != "":
		return {"why": why}
	if E._plain(meta.tech_levels) != levels:
		return {"why": WHY_LEVELS}
	if layout(meta.warehouse) != before:
		return {"why": WHY_MOVED}
	return {"why": "", "target": target, "after": meta.warehouse.page_count() if meta.warehouse != null else 0}


static func _resize(meta: MetaState, target: int) -> Dictionary:
	var w := meta.warehouse
	var levels: Dictionary = E._plain(meta.tech_levels)
	var before_lay := layout(w)
	var before := w.page_count()
	var needed := maxi(target, last_used(w) + 1)     # 调原规则前按实时占用再算一次
	var after := w.set_page_count(needed)
	var out := {"why": "", "before": before, "after": after, "needed": needed,
		"dropped": maxi(0, before - after), "added": maxi(0, after - before)}
	if E._plain(meta.tech_levels) != levels:
		out["why"] = WHY_LEVELS
	elif layout(w) != before_lay or after != needed:
		out["why"] = WHY_MOVED
	return out
