## MOD-302：战利品容器扩高与未装入清单，只读明细。
##
## 沿原 LootPacker.add 的走法（每轮把待放的依次 try_add、放不下的进下一轮；没放完且没到 base_height 的两倍就换一块高一格的、
## 旧物原位搬过去），在隔离副本上还原一次：每个输入序号的结果（no_def / placed：第几轮、落点、朝向 / left）、每轮的高度、
## 旧物的原位与朝向、最后的大小、是否换成了新容器（原版只有加高过才返回新容器，否则返回传进来的那块）。
## 副本由 to_dict / from_dict 读出；新件用预览编号（ItemInstance.create_preview），全局正式编号不动。
## [method capacity] 读回后重算一块容器的格数与占用，不重发任何实例。不接管 MOD-168 的并箱或拾取。
class_name Mod302Pack
extends RefCounted

const K := preload("res://core/run/mod_302/mod302_keys.gd")


static func copy_of(board: GridInventory, items: ItemDatabase) -> GridInventory:
	return GridInventory.from_dict(board.to_dict(), items)


## 旧物：[{uid, id, at, rot}]，uid 升序
static func snapshot(board: GridInventory) -> Array:
	var out: Array = []
	for raw in board.items():
		var inst := raw as ItemInstance
		out.append({"uid": inst.uid, "id": String(inst.def.id), "at": [inst.origin.x, inst.origin.y], "rot": inst.rotation})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["uid"]) < int(b["uid"]))
	return out


## 一块容器的格数与已占格数（读回后重算，只读）
static func capacity(board: GridInventory) -> Dictionary:
	var used := 0
	for raw in board.items():
		used += (raw as ItemInstance).def.cell_count()
	return {"size": [board.size.x, board.size.y], "cells": board.size.x * board.size.y, "used": used, "count": board.item_count()}


## 还原一次 add：{on, why, rows, rounds, heights, old_before, old_after, size, grew, new_board, left, uid_next_same}
static func plan(board: GridInventory, ids: Array[StringName], items: ItemDatabase, base_height: int = -1, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	if board == null:
		return {"on": true, "why": "no_board"}
	var uid_before := ItemInstance._next_uid
	var current := copy_of(board, items)
	var old_before := snapshot(current)
	var base_h := base_height if base_height > 0 else current.size.y
	var rows: Array = []
	var pending: Array = []     # [行下标, 实例]
	var insts := {}     # 行下标 -> 实例
	var n := 0
	for i in ids.size():
		var def := items.get_def(ids[i]) if items != null else null
		var row := {"index": i, "id": String(ids[i])}
		if def == null:
			row["why"] = "no_def"
		else:
			n += 1
			var inst := ItemInstance.create_preview(def, 0, n)
			insts[rows.size()] = inst
			pending.append([rows.size(), inst])
		rows.append(row)
	var heights: Array = [current.size.y]
	var round_no := 0
	while true:
		round_no += 1
		var left: Array = []
		current.begin_batch()
		for p in pending:
			var inst: ItemInstance = p[1]
			if current.try_add(inst, true):
				(rows[p[0]] as Dictionary).merge({"why": "placed", "round": round_no}, true)
			else:
				left.append(p)
		current.end_batch()
		if left.is_empty() or current.size.y >= base_h * 2:
			for p in left:
				(rows[p[0]] as Dictionary)["why"] = "left"
			break
		var bigger := GridInventory.new(current.size + Vector2i(0, 1), current.id, false)
		bigger.begin_batch()
		for raw in current.items():
			var item := raw as ItemInstance
			bigger.place(item, item.origin, item.rotation)
		bigger.end_batch()
		current = bigger
		heights.append(current.size.y)
		pending = left
	for i in insts:
		var inst: ItemInstance = insts[i]
		var row: Dictionary = rows[i]
		if row["why"] == "placed":
			row.merge({"uid": inst.uid, "at": [inst.origin.x, inst.origin.y], "rot": inst.rotation})
	var left_ids: Array = []
	for row in rows:
		if row.get("why", "") == "left":
			left_ids.append(row["id"])
	var old_after: Array = snapshot(current).filter(func(r: Dictionary) -> bool: return not ItemInstance.is_preview_uid(int(r["uid"])))
	return {"on": true, "why": "ok", "rows": rows, "rounds": round_no, "heights": heights, "base_height": base_h,
		"old_before": old_before, "old_after": old_after, "old_kept": old_before == old_after,
		"size": [current.size.x, current.size.y], "grew": heights.size() - 1, "new_board": heights.size() > 1,
		"left": left_ids, "board_id": current.id, "uid_next_same": ItemInstance._next_uid == uid_before, "copy": current}


## 原 pack 的明细：空板起步（大小夹到至少 1×1，base_height = 起始高度）
static func plan_pack(ids: Array[StringName], size: Vector2i, items: ItemDatabase, cfg: Variant = {}) -> Dictionary:
	var base := Vector2i(maxi(1, size.x), maxi(1, size.y))
	return plan(GridInventory.new(base, 0, false), ids, items, base.y, cfg)
