## MOD-375：异形物品的形状读回与落地朝向。从实际占格独立算四向规范格集、包围盒、重心与「重心到底边的相对距离」，
## 按原规则（距离最小 → 并列取更宽 → 再并列留在当前朝向）独立挑落地朝向，与原 ItemShape 逐项对照；
## 四种初始方向各自导出 0/1 串再读回，核规范格集与落地结果；重复计算核稳定。只读形状定义。
class_name Mod375Shape
extends RefCounted

const K := preload("res://core/run/mod_375/mod375_keys.gd")
const EPS := 0.0001


## 平移到最小角为 (0, 0) 并排序
static func norm(cs: Array) -> Array:
	if cs.is_empty():
		return []
	var mn := Vector2i(cs[0])
	for c in cs:
		mn.x = mini(mn.x, c.x)
		mn.y = mini(mn.y, c.y)
	var out: Array = []
	for c in cs:
		out.append(Vector2i(c) - mn)
	out.sort()
	return out


## 顺时针转 k 次再规范化：(x, y) → (−y, x)
static func turn(cs: Array, k: int) -> Array:
	var cur: Array = cs.duplicate()
	for _i in posmod(k, 4):
		var nxt: Array = []
		for c in cur:
			nxt.append(Vector2i(-c.y, c.x))
		cur = nxt
	return norm(cur)


static func box(cs: Array) -> Vector2i:
	var mx := Vector2i(-1, -1)
	for c in cs:
		mx.x = maxi(mx.x, c.x)
		mx.y = maxi(mx.y, c.y)
	return mx + Vector2i.ONE if not cs.is_empty() else Vector2i.ZERO


static func com(cs: Array) -> Vector2:
	if cs.is_empty():
		return Vector2.ZERO
	var s := Vector2.ZERO
	for c in cs:
		s += Vector2(c) + Vector2(0.5, 0.5)
	return s / cs.size()


## 重心到底边的距离 ÷ 件高
static func score(cs: Array) -> float:
	var h := float(box(cs).y)
	if h <= 0.0:
		return 0.0
	return (h - com(cs).y) / h


## 四向明细与独立挑的落地朝向
static func rest(cs: Array, current: int) -> Dictionary:
	var rows: Array = []
	for r in 4:
		var c := turn(cs, r)
		rows.append({"rot": r, "cells": c, "box": box(c), "com": com(c), "score": score(c)})
	var best := posmod(current, 4)
	var why := "current"
	var ties: Array = [best]
	for i in range(1, 4):
		var r := posmod(current + i, 4)
		var a: Dictionary = rows[r]
		var b: Dictionary = rows[best]
		if float(a["score"]) < float(b["score"]) - EPS:
			best = r
			why = "lower"
			ties = [r]
		elif absf(float(a["score"]) - float(b["score"])) <= EPS:
			if int(a["box"].x) > int(b["box"].x):
				best = r
				why = "wider"
				ties = [r]
			elif int(a["box"].x) == int(b["box"].x):
				ties.append(r)
	return {"rows": rows, "rot": best, "why": why, "ties": ties, "cells": turn(cs, best)}


## 对照一个形状：四向格集、包围盒、重心、各初始方向的落地朝向；导出再读回；重复计算
static func check(shape: ItemShape, raw: Variant = null) -> Dictionary:
	var key := K.resolve(raw)
	if not key["on"]:
		return key
	var cs: Array = Array(shape.cells)
	var valid := shape.is_valid()
	var same_rot := true
	var same_com := true
	for r in 4:
		var mine := turn(cs, r)
		if mine != Array(shape.cells_rotated(r)):
			same_rot = false
		if not com(mine).is_equal_approx(shape.center_of_mass(r)):
			same_com = false
	var rests: Array = []
	var same_rest := true
	var stable := true
	var trip := true
	var finals := {}
	for cur in 4:
		var m := rest(cs, cur)
		var o := shape.rest_rotation(cur)
		if o != shape.rest_rotation(cur):
			stable = false
		if int(m["rot"]) != o:
			same_rest = false
		var bits := shape.to_bits(cur)
		var back := ItemShape.from_bits(bits) if bits != "" else ItemShape.new()
		var back_ok := bits == "" or Array(back.cells_rotated(0)) == Array(shape.cells_rotated(cur))
		if not back_ok:
			trip = false
		var land := Array(shape.cells_rotated(o)) if valid else []
		finals[_bits(land)] = true
		var back_rest: int = back.rest_rotation(0) if bits != "" else -1
		rests.append({"current": cur, "orig": o, "mine": m["rot"], "why": m["why"], "ties": m["ties"], "bits": bits, "back_ok": back_ok,
			"back_rest_cells": _bits(Array(back.cells_rotated(back_rest))) if back_rest >= 0 else "", "land": _bits(land)})
	return {"on": true, "valid": valid, "cells": norm(cs), "same_rot": same_rot, "same_com": same_com, "same_rest": same_rest, "stable": stable,
		"roundtrip": trip, "rests": rests, "land_shapes": finals.keys(), "distinct": shape.distinct_rotation_count()}


static func _bits(cs: Array) -> String:
	if cs.is_empty():
		return ""
	var b := box(cs)
	var lines: Array[String] = []
	for y in b.y:
		var row := ""
		for x in b.x:
			row += "1" if cs.has(Vector2i(x, y)) else "0"
		lines.append(row)
	return "\n".join(lines)
