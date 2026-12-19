## MOD-607：量一组区块。异级交叠面积分五步（并块、磨圆、抖动、内圈、虚线）各量一次，与画的先后无关；
## 另量两级外缘的最窄间距、虚线外缘间距、漏点、落在异级里的点、自交、剖不开、挖洞。
class_name Mod607Measure
extends RefCounted

const STAGES := ["并块", "磨圆", "抖动", "内圈", "虚线"]


static func area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in poly.size():
		s += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(s) * 0.5


## 一块在某一步占的地方：[[多边形, 正负]]（挖了洞的块 = 实心外缘为正、洞为负；开缝前的实心外缘见建块那边的 solid）
static func parts(zs, s: Dictionary, stage: String) -> Array:
	var half := float((zs.get_script_constant_map() as Dictionary)["EDGE_WIDTH"]) * 0.5
	var solid: PackedVector2Array = s.get("solid", s["poly"])
	var holes: Array = []
	for h in s["holes"]:
		var hp: PackedVector2Array = (h as PackedVector2Array).duplicate()
		if Geometry2D.is_polygon_clockwise(hp):
			hp.reverse()
		holes.append(hp)
	var out: Array = []
	match stage:
		"并块":
			if (s["raw"] as PackedVector2Array).size() >= 3:
				out.append([s["raw"], 1.0])
		"磨圆":
			if (s["smooth"] as PackedVector2Array).size() >= 3:
				out.append([s["smooth"], 1.0])
		"内圈":
			for ip in s["inner"]:
				out.append([ip, 1.0])
		"虚线":
			for g in Geometry2D.offset_polygon(solid, half, Geometry2D.JOIN_ROUND):
				if not Geometry2D.is_polygon_clockwise(g):
					out.append([g, 1.0])
			for h in holes:
				for g in Geometry2D.offset_polygon(h, -half, Geometry2D.JOIN_ROUND):
					if not Geometry2D.is_polygon_clockwise(g):
						out.append([g, -1.0])
		_:
			out.append([solid, 1.0])
			for h in holes:
				out.append([h, -1.0])
	return out


## 中危、高危两级在某一步交叠的面积（屏幕平方像素）。「内圈」一步量的是一级的内圈压进另一级底色里的面积；没有这一步的数据 → -1
static func overlap(zs, shapes: Array, stage: String) -> float:
	var total := 0.0
	var has := false
	for a in shapes:
		var pa: Array = parts(zs, a, stage)
		has = has or not pa.is_empty()
		for b in shapes:
			if int(a["level"]) == int(b["level"]):
				continue
			if stage != "内圈" and int(a["level"]) > int(b["level"]):
				continue
			for x in pa:
				for y in parts(zs, b, "抖动" if stage == "内圈" else stage):
					for z in Geometry2D.intersect_polygons(x[0], y[0]):
						total += area(z) * float(x[1]) * float(y[1]) * (-1.0 if Geometry2D.is_polygon_clockwise(z) else 1.0)
	return total if has else -1.0


static func _box(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		r = r.expand(p)
	return r


## 两级外缘之间最窄处（相交 → 0）；没有另一级 → INF
static func gap(shapes: Array) -> float:
	var best := INF
	for a in shapes:
		if int(a["level"]) != 1:
			continue
		for b in shapes:
			if int(b["level"]) != 2:
				continue
			var pa: PackedVector2Array = a["poly"]
			var pb: PackedVector2Array = b["poly"]
			if not _box(pa).grow(minf(best, 400.0)).intersects(_box(pb)):
				continue
			if not Geometry2D.intersect_polygons(pa, pb).is_empty():
				return 0.0
			best = minf(best, minf(_one_way(pa, pb), _one_way(pb, pa)))
	return best


static func _one_way(pa: PackedVector2Array, pb: PackedVector2Array) -> float:
	var best := INF
	var bb := _box(pb)
	for p in pa:
		if bb.grow(best).has_point(p) or best == INF:
			for i in pb.size():
				best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pb[i], pb[(i + 1) % pb.size()])))
	return best


static func self_cross(poly: PackedVector2Array) -> bool:
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		for j in range(i + 2, n):
			if i == 0 and j == n - 1:
				continue
			if Geometry2D.segment_intersects_segment(a, b, poly[j], poly[(j + 1) % n]) != null:
				return true
	return false


## 一组区块的整张量表
static func measure(zs, built: Dictionary) -> Dictionary:
	var shapes: Array = built["shapes"]
	var ov := {}
	for st in STAGES:
		ov[st] = overlap(zs, shapes, st)
	var cross := 0
	var unfill := 0
	var holes := 0
	var slits := 0
	for s in shapes:
		if self_cross(s["poly"]):
			cross += 1
		for ip in s["inner"]:
			if self_cross(ip):
				cross += 1
		if Geometry2D.triangulate_polygon(s["poly"]).is_empty():
			unfill += 1
		holes += (s["holes"] as Array).size()
		slits += 1 if bool(s["slit"]) else 0
	var ew := float((zs.get_script_constant_map() as Dictionary)["EDGE_WIDTH"])
	var g := gap(shapes)
	var lost: Array = built["lost"]
	var miss: Array = []
	var foe: Array = []
	for row in lost:
		if row["why"] == "漏画":
			miss.append(row["id"])
		elif row["why"] == "落在异级里":
			foe.append(row["id"])
	return {"plain": built.get("plain", []), "blocks": _count(shapes), "overlap": ov, "gap": g, "stroke_gap": g - ew if g > 0.0 and g < INF else (g if g == INF else -ew),
		"lost": lost, "miss": miss, "foe": foe, "cross": cross, "unfill": unfill, "holes": holes, "slits": slits,
		"hint_overlap": hint_overlap(built)}


static func _count(shapes: Array) -> String:
	var n := {1: 0, 2: 0}
	for s in shapes:
		n[int(s["level"])] += 1
	return "%d/%d" % [n[1], n[2]]


## 退回的逐点提示圈压进异级底色、或压到异级提示圈的面积
static func hint_overlap(built: Dictionary) -> float:
	var total := 0.0
	var hints: Array = built["hints"]
	for h in hints:
		for s in built["shapes"]:
			if int(s["level"]) == int(h["level"]):
				continue
			for z in Geometry2D.intersect_polygons(h["ring"], s["poly"]):
				total += area(z)
		for o in hints:
			if int(o["level"]) > int(h["level"]):
				for z in Geometry2D.intersect_polygons(h["ring"], o["ring"]):
					total += area(z)
	return total


## 平移前后：把平移后的每块挪回来和平移前比。块数不同记 -1；点数相同逐点比，不同就量挪回来的每点到原外缘的距离。→ 最大偏差（像素）
static func pan_drift(a: Dictionary, b: Dictionary, d: Vector2) -> float:
	var sa: Array = a["shapes"]
	var sb: Array = b["shapes"]
	if sa.size() != sb.size():
		return -1.0
	var worst := 0.0
	for i in sa.size():
		var pa: PackedVector2Array = sa[i]["poly"]
		var pb: PackedVector2Array = sb[i]["poly"]
		if pa.size() == pb.size():
			for j in pa.size():
				worst = maxf(worst, pa[j].distance_to(pb[j] - d))
			continue
		for q in pb:
			var p := q - d
			var best := INF
			for j in pa.size():
				best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pa[j], pa[(j + 1) % pa.size()])))
			worst = maxf(worst, best)
	return worst
