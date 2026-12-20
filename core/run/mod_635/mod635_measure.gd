## MOD-635：一帧的量表。逐点核：
##   误染   = 点的圆心落进不是它这一层的底色（普通点落进任何底色；中危点落进高危底色；高危点落进中危底色）
##   漏点   = 危险点既不在本层底色里、也没有本层的提示圈
##   虚线穿点 = 外缘离点的圆心不到节点半径（虚线压过节点圆）；其中离另一层级的点不到「两个节点半径 + 2」的单列为贴得太近
##            （两点的圈本就挨着或叠着，任何一条外缘都分不开它们）
##   交叉   = 外缘真的穿过自己；剖不开 = 引擎剖分失败
##   分组   = 每块的拓扑身份（层级 + 块内危险点）与画法（底色 / 提示）
## 两帧比：分组变了算切换；平移后挪回原坐标逐块（按拓扑身份配对）比两条外缘的最大距离 = 同坐标差值。
class_name Mod635Measure
extends RefCounted


static func identity_of(shape: Dictionary, by_level: Dictionary) -> String:
	if shape.has("identity"):
		return String(shape["identity"])
	var lv := int(shape["level"])
	var mine: Array = []
	for id in shape["ids"]:
		if (by_level.get(lv, []) as Array).has(int(id)):
			mine.append(int(id))
	mine.sort()
	return "%d:%s" % [lv, ",".join(PackedStringArray(mine.map(func(x: int) -> String: return str(x))))]


## 层级 → 危险点（只算视图给了坐标的点）
static func level_ids(zs, graph: MapGraph, screen: Dictionary) -> Dictionary:
	var out := {1: [], 2: []}
	for g in zs.groups(graph):
		for id in g["ids"]:
			if screen.has(id):
				(out[int(g["level"])] as Array).append(int(id))
	return out


## → {misdye, miss, dash, tight, cross, unfill, groups: [身份·画法], blocks, hints}
static func frame(zs, graph: MapGraph, screen: Dictionary, shapes: Array, node_r: float) -> Dictionary:
	var lid := level_ids(zs, graph, screen)
	var level_of := {}
	for lv in lid:
		for id in lid[lv]:
			level_of[id] = lv
	var misdye: Array = []
	var dash: Array = []
	var ids := screen.keys()
	ids.sort()
	for id in ids:
		var p: Vector2 = screen[id]
		var mine := int(level_of.get(id, 0))
		for s in shapes:
			var poly: PackedVector2Array = s["poly"]
			if int(s["level"]) != mine and Geometry2D.is_point_in_polygon(p, poly):
				if not misdye.has(id):
					misdye.append(id)
			if String(s.get("kind", "fill")) == "fill" and Mod635Zones.to_outline(poly, p) < node_r:
				if not dash.has(id):
					dash.append(id)
	var tight: Array = []
	for id in dash.duplicate():
		var mine := int(level_of.get(id, 0))
		for o in ids:
			if o != id and int(level_of.get(o, 0)) != mine and (screen[o] as Vector2).distance_to(screen[id]) < 2.0 * node_r + 2.0:
				dash.erase(id)
				tight.append(id)
				break
	var miss: Array = []
	for lv in lid:
		for id in lid[lv]:
			var found := false
			for s in shapes:
				if int(s["level"]) == lv and Geometry2D.is_point_in_polygon(screen[id], s["poly"]):
					found = true
					break
			if not found:
				miss.append(id)
	miss.sort()
	var cross := 0
	var unfill := 0
	var groups: Array = []
	var hints := 0
	var whys: Array = []
	for s in shapes:
		var kind := String(s.get("kind", "fill"))
		if kind == "hint":
			hints += 1
			var why := "%s：%s" % [identity_of(s, lid), String(s.get("why", ""))]
			if not whys.has(why):
				whys.append(why)
		if Mod635Zones.cross_kind(s["poly"]) == "交叉":
			cross += 1
		if not zs.fillable(s["poly"]):
			unfill += 1
		var g := "%s·%s" % [identity_of(s, lid), "提示" if kind == "hint" else "底色"]
		if not groups.has(g):
			groups.append(g)
	groups.sort()
	return {"misdye": misdye, "miss": miss, "dash": dash, "tight": tight, "cross": cross, "unfill": unfill, "groups": groups, "blocks": shapes.size() - hints, "hints": hints, "whys": whys}


## 两帧（后一帧平移了 [param shift]）挪回同坐标、按拓扑身份配对比外缘：→ 最大距离；配不上（身份或块数不同）→ -1
static func drift(zs, graph: MapGraph, screen_a: Dictionary, a: Array, b: Array, shift: Vector2) -> float:
	var lid := level_ids(zs, graph, screen_a)
	var by := {}
	for s in b:
		var key := identity_of(s, lid) + "|" + String(s.get("kind", "fill"))
		if not by.has(key):
			by[key] = []
		(by[key] as Array).append(s)
	var worst := 0.0
	var used := 0
	for s in a:
		var key := identity_of(s, lid) + "|" + String(s.get("kind", "fill"))
		var list: Array = by.get(key, [])
		if list.is_empty():
			return -1.0
		var pa: PackedVector2Array = s["poly"]
		var best := INF
		for o in list:
			var pb := PackedVector2Array()
			for v in (o["poly"] as PackedVector2Array):
				pb.append(v - shift)
			var d := 0.0
			for v in pa:
				d = maxf(d, Mod635Zones.to_outline(pb, v))
			for v in pb:
				d = maxf(d, Mod635Zones.to_outline(pa, v))
			best = minf(best, d)
		worst = maxf(worst, best)
		used += 1
	return worst if used == b.size() else -1.0
