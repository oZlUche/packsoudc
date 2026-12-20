extends RefCounted

# 顺时针旋转 rot 个四分之一圈，再按最小 xy 归一化
static func _rot(cells: Array, rot: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var r: int = posmod(rot, 4)
	for c: Variant in cells:
		var v: Vector2i = c
		for i: int in r:
			v = Vector2i(-v.y, v.x)
		out.append(v)
	if out.is_empty():
		return out
	var mn: Vector2i = out[0]
	for v: Vector2i in out:
		mn = Vector2i(mini(mn.x, v.x), mini(mn.y, v.y))
	for i: int in out.size():
		out[i] = out[i] - mn
	return out

static func plan(items: Array, lead: int, grab: Vector2i, cursor: Vector2i, size: Vector2i, blocked: Array, denied: Array) -> Dictionary:
	var reason: String = ""
	var offset: Vector2i = Vector2i.ZERO
	var lead_item: Dictionary = {}
	for it: Variant in items:
		var d: Dictionary = it
		if int(d["uid"]) == lead:
			lead_item = d
			break
	if lead_item.is_empty():
		reason = "lead"
	else:
		var lo: Vector2i = lead_item["origin"]
		var lc: Array[Vector2i] = _rot(lead_item["cells"] as Array, int(lead_item["rot"]))
		offset = cursor - grab - lo
		if not lc.has(grab):
			reason = "grab"
	# 先收集各类失败标记，再按固定顺序取首个
	var deny: bool = false
	var oob: bool = false
	var occ: bool = false
	var ovl: bool = false
	var seen: Dictionary = {}
	var cells: Array[Vector2i] = []
	var selected: Array[int] = []
	for it: Variant in items:
		var d: Dictionary = it
		var uid: int = int(d["uid"])
		var base: Vector2i = d["origin"]
		selected.append(uid)
		if denied.has(uid):
			deny = true
		for c: Vector2i in _rot(d["cells"] as Array, int(d["rot"])):
			var p: Vector2i = base + offset + c
			if p.x < 0 or p.y < 0 or p.x >= size.x or p.y >= size.y:
				oob = true
			if blocked.has(p):
				occ = true
			if seen.has(p):
				ovl = true
			else:
				seen[p] = true
				cells.append(p)
	if reason == "":
		if deny: reason = "denied"
		elif oob: reason = "bounds"
		elif occ: reason = "occupied"
		elif ovl: reason = "overlap"
	var ok: bool = reason == ""
	# 失败时保留全部原始位置
	var origins: Dictionary = {}
	for it: Variant in items:
		var d: Dictionary = it
		var o: Vector2i = d["origin"]
		origins[int(d["uid"])] = o + offset if ok else o
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	selected.sort()
	return {"ok": ok, "reason": reason, "cells": cells, "origins": origins, "selected": selected}
