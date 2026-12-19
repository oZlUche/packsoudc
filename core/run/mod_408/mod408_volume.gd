## MOD-408：物品逐朝向的实际占格（自己转、自己去重）、外接矩形、体积档与中英称呼，对照 ItemVolume 与形状缓存；
## 另核体积筛选（格数下限 / 恰好某档）的实际判断与按下限写出的称呼是否说的是同一批东西。不计献祭分值。
class_name Mod408Volume
extends RefCounted

## 各档：[下限, 上限]（上限 -1 = 不封顶）
const BANDS := [[1, 1], [2, 4], [5, 8], [9, 12], [13, -1]]


static func grade(n: int) -> int:
	for i in range(BANDS.size() - 1, -1, -1):
		if n >= int(BANDS[i][0]):
			return i
	return 0


## 自己转 rot 次（(x, y) → (-y, x)），平移到原点、去重
static func occupy(cells: Array, rot: int) -> Dictionary:
	var cur: Array = []
	for c in cells:
		cur.append(Vector2i(c))
	for i in posmod(rot, 4):
		cur = cur.map(func(c: Vector2i) -> Vector2i: return Vector2i(-c.y, c.x))
	var seen := {}
	var mn := Vector2i(1 << 30, 1 << 30)
	for c in cur:
		mn = Vector2i(mini(mn.x, c.x), mini(mn.y, c.y))
	var mx := Vector2i(-1, -1)
	for c in cur:
		var p: Vector2i = c - mn
		seen[p] = true
		mx = Vector2i(maxi(mx.x, p.x), maxi(mx.y, p.y))
	var keys: Array = seen.keys()
	keys.sort()
	return {"cells": keys, "count": keys.size(), "bbox": (mx + Vector2i.ONE) if not keys.is_empty() else Vector2i.ZERO}


static func _names(g: int) -> Dictionary:
	var keep := UiText.lang
	var out := {}
	for l in ["zh", "en"]:
		UiText.lang = l
		out[l] = {"grade": ItemVolume.grade_name(g), "size": ItemVolume.size_label(g)}
	UiText.lang = keep
	return out


## 一件：逐朝向的独立占格与原缓存、原格数、档位与称呼；换向前后源形状是否原样
static func row(def: ItemDef) -> Dictionary:
	var src: Array = Array(def.shape.cells).duplicate() if def != null and def.shape != null else []
	var rots: Array = []
	var counts := {}
	for r in 4:
		var o := occupy(src, r)
		var host_cells: Array = Array(def.shape.cells_rotated(r)) if def != null and def.shape != null else []
		var host_set := {}
		for c in host_cells:
			host_set[c] = true
		var hk: Array = host_set.keys()
		hk.sort()
		rots.append({"rot": r, "count": o["count"], "bbox": o["bbox"], "host_bbox": def.shape.size_rotated(r) if def != null and def.shape != null else Vector2i.ZERO,
			"host_listed": host_cells.size(), "same_cells": hk == o["cells"]})
		counts[o["count"]] = true
	var after: Array = Array(def.shape.cells) if def != null and def.shape != null else []
	var real := int(rots[0]["count"])
	var host_n := ItemVolume.cells_of(def)
	var g := grade(real)
	return {"id": String(def.id) if def != null else "", "listed": src.size(), "real": real, "host_cells": host_n, "dup": src.size() - real,
		"grade": g, "host_grade": ItemVolume.grade_of_cells(host_n), "names": _names(ItemVolume.grade_of_cells(host_n)),
		"rots": rots, "rot_stable": counts.size() <= 1, "src_kept": after == src, "has_shape": def != null and def.shape != null}


## 按格数下限写的称呼与实际筛的是否同一批：下限不是某档的起点时，称呼说的档里有一部分其实筛不进
static func floor_label(min_cells: int) -> Dictionary:
	var g := ItemVolume.grade_of_cells(min_cells)
	var lo := int(BANDS[g][0])
	return {"min_cells": min_cells, "grade": g, "label_zh": _names(g)["zh"]["size"], "band_lo": lo, "on_floor": min_cells == lo or min_cells <= 0,
		"excluded_in_band": maxi(0, min_cells - lo) if min_cells > 0 else 0}


## 显示钳制与实际筛选：档号越界时称呼被钳到 0 / 4，但「恰好某档」的筛选按原数比，谁也筛不中
static func clamp_case(g: int, items: Array) -> Dictionary:
	var hits := 0
	for d in items:
		if FaithTags.item_matches(d, [] as Array[StringName], 0, g):
			hits += 1
	return {"grade": g, "label": _names(g), "hits": hits}


static func scan(db: ItemDatabase) -> Dictionary:
	var differ: Array = []
	var dup: Array = []
	var unstable: Array = []
	var bands := [0, 0, 0, 0, 0]
	for id in db.all_ids():
		var r := row(db.get_def(id))
		bands[int(r["host_grade"])] += 1
		if int(r["real"]) != int(r["host_cells"]) or int(r["grade"]) != int(r["host_grade"]) or not (r["rots"] as Array).all(func(x): return x["bbox"] == x["host_bbox"] and bool(x["same_cells"])):
			differ.append(r["id"])
		if int(r["dup"]) != 0:
			dup.append(r["id"])
		if not bool(r["rot_stable"]) or not bool(r["src_kept"]):
			unstable.append(r["id"])
	return {"n": db.all_ids().size(), "differ": differ, "dup": dup, "unstable": unstable, "bands": bands}


static func look(def: ItemDef, cfg: Variant = {}) -> Dictionary:
	var why := Mod408Config.from(cfg).why()
	if why != "":
		return {"why": why, "cells": ItemVolume.cells_of(def)}
	var r := row(def)
	r["why"] = ""
	return r
