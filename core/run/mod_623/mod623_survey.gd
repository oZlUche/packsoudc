## MOD-623：逐情形、连续缩放、连续平移、三种做法各拼一遍、量一遍。
## 量表逐点核：普通点圆心落进底色（误染）、底色压到普通点的圆（贴边）、虚线压过普通点的圆、危险点既不在底色里也没有提示（漏画）、
## 外缘自交、剖不开、分组（每块里的危险点集合）；相邻两档缩放之间分组变了算跳变；平移后形状挪回来与原来逐点比（同坐标对照）。
## 做法与原样同一格相比，原样没有、做法才有的问题记为新引入。
class_name Mod623Survey
extends RefCounted


static func measure(zs, graph: MapGraph, screen: Dictionary, built: Dictionary, node_r: float) -> Dictionary:
	var neutral := Mod623Trace.neutral_ids(zs, graph, screen)
	var shapes: Array = built["shapes"]
	var hit: Array = []
	var touch: Array = []
	var dash: Array = []
	for id in neutral:
		var p: Vector2 = screen[id]
		var best := INF
		var inside := false
		for s in shapes:
			var poly: PackedVector2Array = s["poly"]
			if Geometry2D.is_point_in_polygon(p, poly):
				inside = true
			best = minf(best, Mod623Fix._to_outline(poly, p))
		if inside:
			hit.append(id)
		elif best < node_r:
			touch.append(id)
		if best < node_r:
			dash.append(id)
	var hinted := {}
	for h in built["hints"]:
		hinted[int(h["id"])] = true
	var miss: Array = []
	var gid: Dictionary = Mod623Fix._group_ids(zs, graph, screen)
	for lv in [1, 2]:
		for id in gid[lv]:
			if hinted.has(id):
				continue
			var found := false
			for s in shapes:
				if int(s["level"]) == lv and Geometry2D.is_point_in_polygon(screen[id], s["poly"]):
					found = true
					break
			if not found:
				miss.append(id)
	miss.sort()
	var cross := 0
	var touch_pt := 0
	var unfill := 0
	var groups: Array = []
	var empty := 0
	for s in shapes:
		if (s["ids"] as Array).is_empty():
			empty += 1
		var kind := Mod623Trace.cross_kind(s["poly"])
		if kind == "交叉":
			cross += 1
		elif kind == "相切":
			touch_pt += 1
		if not zs.fillable(s["poly"]):
			unfill += 1
		groups.append(str(s["ids"]))
	groups.sort()
	return {"hit": hit, "touch": touch, "dash": dash, "miss": miss, "cross": cross, "touch_pt": touch_pt, "unfill": unfill, "empty": empty, "groups": groups,
		"blocks": shapes.size(), "hints": (built["hints"] as Array).size(), "unsafe": int(built.get("unsafe", 0))}


## 平移后的形状挪回 shift 与原来逐块比：两条外缘之间的最大距离（双向取最远点到另一条外缘的距离）；块数不同 → -1
static func drift(a: Dictionary, b: Dictionary, shift: Vector2) -> float:
	var sa: Array = a["shapes"]
	var sb: Array = b["shapes"]
	if sa.size() != sb.size():
		return -1.0
	var worst := 0.0
	for i in sa.size():
		var pa: PackedVector2Array = sa[i]["poly"]
		var pb := PackedVector2Array()
		for v in (sb[i]["poly"] as PackedVector2Array):
			pb.append(v - shift)
		for v in pa:
			worst = maxf(worst, Mod623Fix._to_outline(pb, v))
		for v in pb:
			worst = maxf(worst, Mod623Fix._to_outline(pa, v))
	return worst


## 原样有、做法没了的问题与做法才有的问题。→ {fixed: [..], new: [..]}
static func compare(base: Dictionary, m: Dictionary) -> Dictionary:
	var fixed: PackedStringArray = []
	var fresh: PackedStringArray = []
	for key in [["hit", "误染"], ["touch", "贴边"], ["dash", "虚线压点"], ["miss", "漏画"]]:
		for id in base[key[0]]:
			if not (m[key[0]] as Array).has(id):
				fixed.append("%s %d" % [key[1], id])
		for id in m[key[0]]:
			if not (base[key[0]] as Array).has(id):
				fresh.append("%s %d" % [key[1], id])
	for key in [["cross", "自交"], ["unfill", "剖不开"], ["empty", "无点碎块"]]:
		var d := int(m[key[0]]) - int(base[key[0]])
		if d < 0:
			fixed.append("%s %d" % [key[1], -d])
		elif d > 0:
			fresh.append("%s %d" % [key[1], d])
	return {"fixed": fixed, "new": fresh}


## 全部情形 → rows: [{case, zoom, shift, method, m, cmp, drift, jump}]；trace: [{case, zoom, shift, tr}]（原样逐段）
static func run_all(zs, node_r: float, place: Callable, cases: Array = []) -> Dictionary:
	if cases.is_empty():
		cases = Mod623Cases.all(place)
	var rows: Array = []
	var traces: Array = []
	for c in cases:
		var prev := {}
		for zoom in Mod623Cases.ZOOMS:
			var base0 := {}
			for shift in Mod623Cases.SHIFTS:
				var sc := Mod623Cases.screen_of(c, zoom, shift)
				if shift == Vector2.ZERO:
					traces.append({"case": c["name"], "zoom": zoom, "tr": Mod623Trace.trace(zs, c["graph"], sc, node_r), "screen": sc})
				var base_m := {}
				for method in Mod623Fix.METHODS:
					var b := Mod623Fix.build(zs, c["graph"], sc, node_r, method)
					var m := measure(zs, c["graph"], sc, b, node_r)
					if method == "原样":
						base_m = m
					var row := {"case": c["name"], "zoom": zoom, "shift": shift, "method": method, "m": m,
						"cmp": compare(base_m, m), "drift": 0.0, "jump": false}
					if shift == Vector2.ZERO:
						base0[method] = b
						if prev.has(method):
							row["jump"] = prev[method] != m["groups"]
						prev[method] = m["groups"]
					else:
						row["drift"] = drift(base0[method], b, shift)
					rows.append(row)
	return {"rows": rows, "traces": traces}


static func ids_text(a: Array) -> String:
	if a.is_empty():
		return "—"
	return "、".join(PackedStringArray(a.map(func(x: Variant) -> String: return str(x))))


## 逐段首因表（原样，平移 0）
static func trace_table(traces: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	out.append("| 情形 | 缩放 | 重放与 shapes() 一致 | 被染的普通点：首段 · 首因 | 外缘自交：块 · 首段 |")
	out.append("|---|---:|---|---|---|")
	for t in traces:
		var rec: Dictionary = t["tr"]
		var hits: PackedStringArray = []
		var ids: Array = (rec["nodes"] as Dictionary).keys()
		ids.sort()
		for id in ids:
			var r: Dictionary = rec["nodes"][id]
			if String(r["stage"]) != "":
				hits.append("%d：%s · %s" % [id, r["stage"], r["cause"]])
		var cr: PackedStringArray = []
		for x in rec["cross"]:
			cr.append("块 %d · %s" % [int(x["block"]) + 1, x["stage"]])
		out.append("| %s | %.1f | %s | %s | %s |" % [t["case"], t["zoom"], "是" if bool(rec["must_match"]) else "否",
			"—" if hits.is_empty() else "<br>".join(hits), "—" if cr.is_empty() else "、".join(cr)])
	return out


## 总表
static func table(rows: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	out.append("| 情形 | 缩放 | 平移 | 做法 | 块 / 提示 | 误染 | 贴边 | 虚线压点 | 漏画 | 自交（另有相切） / 剖不开 | 无点碎块 | 分组跳变 | 同坐标偏差 | 修好的 | 新引入 |")
	out.append("|---|---:|---|---|---|---|---|---|---|---|---:|---|---|---|---|")
	for r in rows:
		var m: Dictionary = r["m"]
		var sh: Vector2 = r["shift"]
		var d := float(r["drift"])
		out.append("| %s | %.1f | %s | %s | %d / %d | %s | %s | %s | %s | %d（相切 %d） / %d | %d | %s | %s | %s | %s |" % [r["case"], r["zoom"],
			"—" if sh == Vector2.ZERO else "(%.0f, %.0f)" % [sh.x, sh.y], r["method"], m["blocks"], m["hints"],
			ids_text(m["hit"]), ids_text(m["touch"]), ids_text(m["dash"]), ids_text(m["miss"]), m["cross"], m["touch_pt"], m["unfill"], m["empty"],
			"跳变" if bool(r["jump"]) else "—", ("块数不同" if d < 0.0 else "%.2f" % d) if sh != Vector2.ZERO else "—",
			"—" if (r["cmp"]["fixed"] as PackedStringArray).is_empty() else "、".join(r["cmp"]["fixed"]),
			"—" if (r["cmp"]["new"] as PackedStringArray).is_empty() else "、".join(r["cmp"]["new"])])
	return out


## 每种做法的合计：各项问题出现的格数（平移 0 与平移后都算）
static func totals(rows: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	out.append("| 做法 | 格数 | 有误染 | 有贴边 | 有虚线压点 | 有漏画 | 有自交 | 有剖不开 | 有无点碎块 | 分组跳变 | 同坐标偏差 > 0.5 像素或块数不同 | 有新引入 |")
	out.append("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
	for method in Mod623Fix.METHODS:
		var n := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
		for r in rows:
			if r["method"] != method:
				continue
			var m: Dictionary = r["m"]
			n[0] += 1
			n[1] += int(not (m["hit"] as Array).is_empty())
			n[2] += int(not (m["touch"] as Array).is_empty())
			n[3] += int(not (m["dash"] as Array).is_empty())
			n[4] += int(not (m["miss"] as Array).is_empty())
			n[5] += int(int(m["cross"]) > 0)
			n[6] += int(int(m["unfill"]) > 0)
			n[7] += int(bool(r["jump"]))
			n[8] += int(r["shift"] != Vector2.ZERO and (float(r["drift"]) < 0.0 or float(r["drift"]) > 0.5))
			n[9] += int(not (r["cmp"]["new"] as PackedStringArray).is_empty())
			n[10] += int(int(m["empty"]) > 0)
		out.append("| %s | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d | %d |" % [method, n[0], n[1], n[2], n[3], n[4], n[5], n[6], n[10], n[7], n[8], n[9]])
	return out
