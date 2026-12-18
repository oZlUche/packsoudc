## MOD-330 缺格棋盘边框与对角接触校验。只读原 BoardContour.pieces / pinch_points、ContentImporter._check_character_board 与 GridInventory 取格；
## 只做几何核对，不改贴图、界面或导入器。
##
## 原规则：直边 = 每个可用格的每条外露边（邻格不可用或在盘外）一段 60 × 20，贴在格外侧；顶点四周（左上 / 右上 / 左下 / 右下）可用格
## 只有一个 = 凸角、三个 = 凹角（缺的那一格那一角）、两个对角 = 两个凸角（拼不出框，导入器按 pinch_points 拦）；绘制顺序直边 → 凹角 → 凸角。
## 这里不照抄原循环，按「外露边」独立还原：顶点上碰到的外露边条数 0 / 2 直 / 2 折 / 4 —— 折角看可用格数分凸凹，4 条就是对角相接。
class_name Mod330Contour
extends RefCounted

const CELL := BoardContour.CELL
const THICK := BoardContour.THICK
## 四个角：名字 → 顶点旁那一格的偏移
const QUAD := {"tl": Vector2i(-1, -1), "tr": Vector2i(0, -1), "bl": Vector2i(-1, 0), "br": Vector2i(0, 0)}
const FLIP := {"tl": "br", "tr": "bl", "bl": "tr", "br": "tl"}


## 同一份可用格快照：盘内可用格的集合（按行排）
static func snapshot(size: Vector2i, usable: Callable) -> Dictionary:
	var cells := {}
	for y in size.y:
		for x in size.x:
			if bool(usable.call(Vector2i(x, y))):
				cells[Vector2i(x, y)] = true
	return cells


static func _on(cells: Dictionary, c: Vector2i) -> bool:
	return cells.has(c)


## 横线 y 上 x 那一段（格 (x, y-1) 与 (x, y) 之间）外露：两边一可用一不可用
static func _h_exposed(cells: Dictionary, x: int, y: int) -> bool:
	return _on(cells, Vector2i(x, y - 1)) != _on(cells, Vector2i(x, y))


static func _v_exposed(cells: Dictionary, x: int, y: int) -> bool:
	return _on(cells, Vector2i(x - 1, y)) != _on(cells, Vector2i(x, y))


static func _quad_rect(v: Vector2i, k: String, scale: float = 1.0) -> Rect2:
	var t := THICK * scale
	var p := Vector2(v) * CELL * scale
	return Rect2(p + Vector2(-t if k.ends_with("l") else 0.0, -t if k.begins_with("t") else 0.0), Vector2(t, t))


## 独立还原：{"pieces": [{name, rect, at}], "pinch": [Vector2i], "vertices": {v: {exposed, usable, kind}}}
static func rebuild(size: Vector2i, cells: Dictionary, scale: float = 1.0) -> Dictionary:
	var cs := CELL * scale
	var t := THICK * scale
	var edges: Array = []
	for y in range(0, size.y + 1):
		for x in size.x:
			if _h_exposed(cells, x, y):
				var below := _on(cells, Vector2i(x, y))     # 可用格在线下面 = 它的上边外露（框贴在线上方）
				edges.append({"name": "edge_t" if below else "edge_b", "at": Vector2i(x, y if below else y - 1),
					"rect": Rect2(Vector2(x * cs, y * cs - (t if below else 0.0)), Vector2(cs, t))})
	for x in range(0, size.x + 1):
		for y in size.y:
			if _v_exposed(cells, x, y):
				var right := _on(cells, Vector2i(x, y))
				edges.append({"name": "edge_l" if right else "edge_r", "at": Vector2i(x if right else x - 1, y),
					"rect": Rect2(Vector2(x * cs - (t if right else 0.0), y * cs), Vector2(t, cs))})
	var inners: Array = []
	var outers: Array = []
	var pinch: Array = []
	var verts := {}
	for vy in size.y + 1:
		for vx in size.x + 1:
			var v := Vector2i(vx, vy)
			var hl := _h_exposed(cells, vx - 1, vy) if vx - 1 >= 0 else false
			var hr := _h_exposed(cells, vx, vy) if vx < size.x else false
			var vu := _v_exposed(cells, vx, vy - 1) if vy - 1 >= 0 else false
			var vd := _v_exposed(cells, vx, vy) if vy < size.y else false
			var n := int(hl) + int(hr) + int(vu) + int(vd)
			var around: Array = []
			for k in QUAD:
				if _on(cells, v + QUAD[k]):
					around.append(k)
			var kind := "none"
			if n == 2 and (hl or hr) and (vu or vd):
				kind = "outer" if around.size() == 1 else "inner"
			elif n == 2:
				kind = "straight"
			elif n == 4:
				kind = "pinch"
			verts[v] = {"exposed": n, "usable": around.size(), "kind": kind}
			match kind:
				"outer":
					outers.append({"name": "outer_" + FLIP[around[0]], "at": v, "rect": _quad_rect(v, FLIP[around[0]], scale)})
				"inner":
					for k in QUAD:
						if not around.has(k):
							inners.append({"name": "inner_" + k, "at": v, "rect": _quad_rect(v, k, scale)})
				"pinch":
					pinch.append(v)
					for k in around:
						outers.append({"name": "outer_" + FLIP[k], "at": v, "rect": _quad_rect(v, FLIP[k], scale)})
	var pieces: Array = []
	pieces.append_array(edges)
	pieces.append_array(inners)
	pieces.append_array(outers)
	return {"pieces": pieces, "pinch": pinch, "vertices": verts}


static func _key(p: Dictionary) -> String:
	var r: Rect2 = p["rect"]
	return "%s@%.3f,%.3f,%.3f,%.3f" % [String(p["name"]), r.position.x, r.position.y, r.size.x, r.size.y]


## 原拼件与独立还原对照，外加几何自检：{same, first, missing, extra, pinch_same, order_ok, overlap, gaps, bounds, asked_out, stable}
static func check(size: Vector2i, usable: Callable) -> Dictionary:
	var asked: Array = []
	var spy := func(c: Vector2i) -> bool:
		if c.x < 0 or c.y < 0 or c.x >= size.x or c.y >= size.y:
			asked.append(c)
		return bool(usable.call(c))
	var orig := BoardContour.pieces(size, spy)
	var again := BoardContour.pieces(size, spy)
	var opinch := BoardContour.pinch_points(size, spy)
	var cells := snapshot(size, usable)
	var mine := rebuild(size, cells)
	var ok_keys := {}
	for p in orig:
		ok_keys[_key(p)] = int(ok_keys.get(_key(p), 0)) + 1
	var my_keys := {}
	for p in mine["pieces"]:
		my_keys[_key(p)] = int(my_keys.get(_key(p), 0)) + 1
	var missing: Array = []
	var extra: Array = []
	for k in my_keys:
		if int(ok_keys.get(k, 0)) < int(my_keys[k]):
			missing.append(k)
	for k in ok_keys:
		if int(my_keys.get(k, 0)) < int(ok_keys[k]):
			extra.append(k)
	var first := ""
	for p in mine["pieces"]:
		if missing.has(_key(p)):
			first = "%s %s（原拼件里没有）" % [str(p["at"]), _key(p)]
			break
	if first == "" and not extra.is_empty():
		first = "原多出 %s" % extra[0]
	# 顺序：原拼件名前缀在 ORDER 里不降
	var order_ok := true
	var last := -1
	for p in orig:
		var i := BoardContour.ORDER.find(String(p["name"]).get_slice("_", 0))
		order_ok = order_ok and i >= last
		last = maxi(last, i)
	# 几何：拼件压到可用格里（对角相接以外不该有）、外框范围、每条外露边恰一段
	var overlap: Array = []
	for p in orig:
		var r: Rect2 = p["rect"]
		for c in cells:
			var cr := Rect2(Vector2(c) * CELL, Vector2(CELL, CELL))
			var inter := r.intersection(cr)
			if inter.size.x > 0.001 and inter.size.y > 0.001:
				overlap.append("%s 压到格 %s" % [String(p["name"]), str(c)])
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in orig:
		var r: Rect2 = p["rect"]
		lo = Vector2(minf(lo.x, r.position.x), minf(lo.y, r.position.y))
		hi = Vector2(maxf(hi.x, r.end.x), maxf(hi.y, r.end.y))
	var stable := orig.size() == again.size()
	for i in mini(orig.size(), again.size()):
		stable = stable and orig[i] == again[i]
	var mp: Array = mine["pinch"]
	var op: Array = []
	for v in opinch:
		op.append(v)
	return {"same": missing.is_empty() and extra.is_empty(), "first": first, "missing": missing, "extra": extra, "pieces": orig.size(),
		"counts": _counts(orig), "pinch": op, "pinch_same": op == mp, "order_ok": order_ok, "overlap": overlap,
		"bounds": [lo, hi] if not orig.is_empty() else [], "asked_out": asked, "stable": stable, "cells": cells.size(), "vertices": mine["vertices"]}


static func _counts(ps: Array) -> Dictionary:
	var out := {"edge": 0, "inner": 0, "outer": 0}
	for p in ps:
		var k := String(p["name"]).get_slice("_", 0)
		out[k] = int(out.get(k, 0)) + 1
	return out


## 缩放后接缝：照界面（ui/widgets/board_frame.gd 的 _draw）把原拼件按 [param k] 缩放平移，与按缩放直接还原的比，给最大坐标差；同时查每个折角块与它两头直边首尾相接
static func seams(size: Vector2i, usable: Callable, k: float, offset: Vector2 = Vector2.ZERO) -> Dictionary:
	var orig := BoardContour.pieces(size, usable)
	var scaled: Array = []
	for p in orig:
		var r: Rect2 = p["rect"]
		scaled.append({"name": p["name"], "rect": Rect2(offset + r.position * k, r.size * k)})
	var mine: Array = rebuild(size, snapshot(size, usable), k)["pieces"]
	var worst := 0.0
	var by := {}
	for p in mine:
		by[String(p["name"]) + str((p["rect"] as Rect2).position.snapped(Vector2(0.5, 0.5) * k))] = p
	var unmatched := 0
	for i in scaled.size():
		var r: Rect2 = (scaled[i] as Dictionary)["rect"]
		var best := INF
		for p in mine:
			if String(p["name"]) != String(scaled[i]["name"]):
				continue
			var m: Rect2 = p["rect"]
			var d := maxf((m.position + offset - r.position).abs().x, (m.position + offset - r.position).abs().y)
			d = maxf(d, maxf(absf(m.size.x - r.size.x), absf(m.size.y - r.size.y)))
			best = minf(best, d)
		if best == INF:
			unmatched += 1
		else:
			worst = maxf(worst, best)
	return {"k": k, "worst": worst, "unmatched": unmatched, "pieces": scaled.size()}


## 角色棋盘照原 shape_board 挖缺格后：GridInventory 能放东西的格 = 框认的可用格；导入器按 pinch_points 报的条数
static func board_cells(def: CharacterDef, items: ItemDatabase) -> Dictionary:
	var board := GridInventory.new(def.board_size, 1, false)
	def.shape_board(board, items)
	var usable := func(c: Vector2i) -> bool: return not board.is_blocked(c)
	var placeable := 0
	var frame := 0
	for y in def.board_size.y:
		for x in def.board_size.x:
			var c := Vector2i(x, y)
			if usable.call(c):
				frame += 1
			if board.in_bounds(c) and not board.is_blocked(c):
				placeable += 1
	var report := ImportReport.new()
	ContentImporter._check_character_board(def, ContentImporter.Context.new(), report)
	var pinch_err := 0
	for e in report.errors:
		if String(e.get("message", "")).contains("对角"):
			pinch_err += 1
	return {"id": String(def.id), "size": def.board_size, "mask": def.board_mask.size(), "frame_cells": frame, "placeable": placeable,
		"pinch_errors": pinch_err, "check": check(def.board_size, usable)}
