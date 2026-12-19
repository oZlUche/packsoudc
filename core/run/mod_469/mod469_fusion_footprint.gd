## MOD-469：合成产物在原占格内落位与向外延伸（只读几何核对，不改 [Fusion]，不执行合成、不选配方）。
##
## 给一块「材料已经拿掉」的盘和被拿掉的材料（带旧坐标与朝向），独立枚举：
##   inside：每个朝向下，成品所有格都落在材料旧格并集里、且盘上放得下的全部原点
##   cover：每个朝向下，成品至少盖住被压件（freed[0]）一格旧格、且放得下的全部原点（另记盖住几格、伸出去几格）
## 再和 [method Fusion.landing] / [method Fusion.covering] 的返回比：返回值必须在可行解里；朝向按「首件朝向优先，其余升序」；
## 同朝向里分开看两种首选 —— 原实现的格遍历次序给出的、和最左上（先行后列最小）原点 —— 是否一致。
## 拿返回值在另一块复制盘上实放，核放得下、格子一致；原盘前后快照不变
class_name Mod469FusionFootprint
extends RefCounted


static func union_of(freed: Array) -> Dictionary:
	var u := {}
	for it in freed:
		var inst := it as ItemInstance
		for c in inst.cells():
			u[inst.origin + c] = true
	return u


## 朝向试的先后：首件朝向，再其余升序
static func rot_order(first: int) -> Array[int]:
	var out: Array[int] = [first]
	for r in 4:
		if not out.has(r):
			out.append(r)
	return out


## 先行后列的大小
static func before(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)


## 盘上每格的占用 + 每件的原点朝向（核原盘不变）
static func snapshot(board: GridInventory) -> Array:
	var cells := []
	for y in board.size.y:
		for x in board.size.x:
			cells.append(board.cell_uid(Vector2i(x, y)))
	var its := []
	for it in board.items():
		var inst := it as ItemInstance
		its.append([inst.uid, inst.origin, inst.rotation])
	its.sort()
	return [cells, its]


## 在 [param board] 范围内暴力枚举一个朝向的全部原点（包围盒任意平移），满足 [param keep] 且放得下的留下
static func _scan(board: GridInventory, def: ItemDef, rot: int, keep: Callable) -> Array[Vector2i]:
	var shape := def.cells_rotated(rot)
	var out: Array[Vector2i] = []
	var sz := def.shape.size_rotated(rot)
	for y in range(-sz.y, board.size.y + 1):
		for x in range(-sz.x, board.size.x + 1):
			var o := Vector2i(x, y)
			if keep.call(shape, o) and board.can_place_def(def, o, rot):
				out.append(o)
	return out


## 全部「完全落在并集里」的解，按朝向先后、同朝向先行后列
static func inside_all(board: GridInventory, freed: Array, def: ItemDef) -> Array[Dictionary]:
	var u := union_of(freed)
	var out: Array[Dictionary] = []
	if u.is_empty():
		return out
	for rot in rot_order((freed[0] as ItemInstance).rotation):
		var keep := func(shape: Array[Vector2i], o: Vector2i) -> bool:
			for c in shape:
				if not u.has(o + c):
					return false
			return true
		for o in _scan(board, def, rot, keep):
			out.append({"rot": rot, "origin": o})
	return out


## 全部「至少盖住被压件一格旧格」的解，附盖住几格、伸出去几格
static func cover_all(board: GridInventory, inst: ItemInstance, def: ItemDef) -> Array[Dictionary]:
	var own := {}
	for c in inst.cells():
		own[inst.origin + c] = true
	var out: Array[Dictionary] = []
	for rot in rot_order(inst.rotation):
		var keep := func(shape: Array[Vector2i], o: Vector2i) -> bool:
			for c in shape:
				if own.has(o + c):
					return true
			return false
		for o in _scan(board, def, rot, keep):
			var hit := 0
			for c in def.cells_rotated(rot):
				if own.has(o + c):
					hit += 1
			out.append({"rot": rot, "origin": o, "overlap": hit, "outside": def.cell_count() - hit})
	return out


## 第一个有解的朝向里最左上的那个
static func top_left(sols: Array[Dictionary]) -> Dictionary:
	if sols.is_empty():
		return {}
	var rot := int(sols[0]["rot"])
	var best: Dictionary = sols[0]
	for s in sols:
		if int(s["rot"]) != rot:
			break
		if before(s["origin"], best["origin"]):
			best = s
	return best


static func _has(sols: Array[Dictionary], pick: Dictionary) -> bool:
	for s in sols:
		if int(s["rot"]) == int(pick["rot"]) and s["origin"] == pick["origin"]:
			return true
	return false


## 拿 [param pick] 在复制盘上实放：同尺寸新盘，照原盘每件复制落位后放成品，核放得下、成品格子 = 原点 + 该朝向形状
static func replay(board: GridInventory, def: ItemDef, pick: Dictionary) -> Dictionary:
	var copy := GridInventory.new(board.size, 999, board.requires_bag)
	for it in board.items():
		var inst := it as ItemInstance
		var twin := ItemInstance.create(inst.def, inst.rotation)
		copy.place(twin, inst.origin, inst.rotation)
	var out := ItemInstance.create(def, int(pick["rot"]))
	var ok := copy.place(out, pick["origin"], int(pick["rot"]))
	var want := []
	for c in def.cells_rotated(int(pick["rot"])):
		want.append(Vector2i(pick["origin"]) + c)
	var got := []
	if ok:
		for c in out.cells():
			got.append(out.origin + c)
	want.sort()
	got.sort()
	return {"placed": ok, "cells": got, "same": ok and want == got}


## 核一次落位：[param board] 是材料已经拿掉的盘，[param freed] 被拿掉的材料（[code]freed[0][/code] = 被压的那件）
static func check(board: GridInventory, freed: Array, def: ItemDef) -> Dictionary:
	var before_snap := snapshot(board)
	var ins := inside_all(board, freed, def)
	var cov := cover_all(board, freed[0] as ItemInstance, def)
	var land := Fusion.landing(board, freed, def)
	var cover := Fusion.covering(board, freed[0] as ItemInstance, def)
	var after_snap := snapshot(board)
	var kind := "inside" if not land.is_empty() else ("cover" if not cover.is_empty() else "none")
	var pick := land if kind == "inside" else cover
	var probs: Array[String] = []
	if not land.is_empty() and not _has(ins, land):
		probs.append("landing_not_feasible")
	if land.is_empty() != ins.is_empty():
		probs.append("landing_missed" if land.is_empty() else "landing_extra")
	if not land.is_empty() and int(land["rot"]) != int(ins[0]["rot"]):
		probs.append("landing_rot_order")
	if not cover.is_empty() and not _has(cov, cover):
		probs.append("cover_not_feasible")
	if cover.is_empty() != cov.is_empty():
		probs.append("cover_missed" if cover.is_empty() else "cover_extra")
	if not cover.is_empty() and int(cover["rot"]) != int(cov[0]["rot"]):
		probs.append("cover_rot_order")
	if before_snap != after_snap:
		probs.append("board_changed")
	var rp := {}
	if not pick.is_empty():
		rp = replay(board, def, pick)
		if not bool(rp["same"]):
			probs.append("replay")
	var tl_in := top_left(ins)
	var tl_cov := top_left(cov)
	return {
		"kind": kind, "landing": land, "covering": cover, "inside": ins, "cover": cov,
		"inside_top_left": tl_in, "cover_top_left": tl_cov,
		"landing_is_top_left": land.is_empty() or (not tl_in.is_empty() and land["origin"] == tl_in["origin"] and int(land["rot"]) == int(tl_in["rot"])),
		"covering_is_top_left": cover.is_empty() or (not tl_cov.is_empty() and cover["origin"] == tl_cov["origin"] and int(cover["rot"]) == int(tl_cov["rot"])),
		"replay": rp, "problems": probs, "ok": probs.is_empty(),
	}
