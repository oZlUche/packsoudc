extends RefCounted

const LETTERS: String = "ABCD"

var size: Vector2i = Vector2i.ZERO
var _lines: Array[Array] = []
var _items: Dictionary = {}
var _grid: Dictionary = {}


func _init(model: String = "cross") -> void:
	match model:
		"ruler":
			size = Vector2i(4, 2)
			_lines.append(_run(Vector2i(0, 0), Vector2i(1, 0), 4))
		"fork":
			size = Vector2i(4, 4)
			_lines.append(_run(Vector2i(0, 1), Vector2i(1, 0), 4))
			_lines.append(_run(Vector2i(1, 0), Vector2i(0, 1), 4))
			_lines.append(_run(Vector2i(0, 0), Vector2i(1, 1), 4))
		_:
			size = Vector2i(3, 3)
			_lines.append(_run(Vector2i(0, 1), Vector2i(1, 0), 3))
			_lines.append(_run(Vector2i(1, 0), Vector2i(0, 1), 3))


func _run(start: Vector2i, step: Vector2i, n: int) -> Array:
	var cells: Array = []
	for i: int in n:
		cells.append(start + step * i)
	return cells


func _footprint(origin: Vector2i, shape: Array[Vector2i], turns: int) -> Array[Vector2i]:
	var rotated: Array[Vector2i] = []
	var lo: Vector2i = Vector2i(1 << 30, 1 << 30)
	for o: Vector2i in shape:
		var r: Vector2i = o
		for i: int in turns:
			r = Vector2i(-r.y, r.x)
		rotated.append(r)
		lo = Vector2i(mini(lo.x, r.x), mini(lo.y, r.y))
	var cells: Array[Vector2i] = []
	for r: Vector2i in rotated:
		cells.append(r - lo + origin)
	return cells


func place(uid: int, origin: Vector2i, shape: Array, elements: String, turns: int = 0, active: bool = true) -> bool:
	if uid <= 0 or shape.is_empty() or elements.length() > 2:
		return false
	for i: int in elements.length():
		if LETTERS.find(elements[i]) < 0:
			return false
	var seen: Dictionary = {}
	var copy: Array[Vector2i] = []
	for v: Variant in shape:
		if not (v is Vector2i):
			return false
		var o: Vector2i = v
		if seen.has(o):
			return false
		seen[o] = true
		copy.append(o)
	var t: int = posmod(turns, 4)
	var cells: Array[Vector2i] = _footprint(origin, copy, t)
	for c: Vector2i in cells:
		if c.x < 0 or c.y < 0 or c.x >= size.x or c.y >= size.y:
			return false
		var other: int = _grid.get(c, 0)
		if other != 0 and other != uid:
			return false
	remove(uid)
	for c: Vector2i in cells:
		_grid[c] = uid
	_items[uid] = {"origin": origin, "shape": copy, "elements": elements, "turns": t, "active": active, "cells": cells}
	return true


func rotate(uid: int) -> bool:
	if not _items.has(uid):
		return false
	var it: Dictionary = _items[uid]
	var origin: Vector2i = it["origin"]
	var shape: Array = it["shape"]
	var elements: String = it["elements"]
	var turns: int = it["turns"]
	var active: bool = it["active"]
	return place(uid, origin, shape, elements, turns + 1, active)


func remove(uid: int) -> void:
	if not _items.has(uid):
		return
	var it: Dictionary = _items[uid]
	var cells: Array = it["cells"]
	for c: Vector2i in cells:
		_grid.erase(c)
	_items.erase(uid)


func uid_at(cell: Vector2i) -> int:
	var u: int = _grid.get(cell, 0)
	return u


func symbol(uid: int) -> String:
	if not _items.has(uid):
		return ""
	var it: Dictionary = _items[uid]
	var active: bool = it["active"]
	if not active:
		return ""
	var e: String = it["elements"]
	var t: int = it["turns"]
	if t % 2 == 1 and e.length() >= 2:
		return e[1]
	return e[0] if e.length() > 0 else ""


func lines() -> Array:
	var out: Array = []
	for line: Array in _lines:
		var text: String = ""
		var uids: Array = []
		for c: Vector2i in line:
			var u: int = _grid.get(c, 0)
			if u == 0 or uids.has(u):
				continue
			var s: String = symbol(u)
			if s.is_empty():
				continue
			text += s
			uids.append(u)
		out.append({"text": text, "uids": uids})
	return out
