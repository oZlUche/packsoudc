## MOD-607：把手摆四例与自由模式 7、11 号图，在缩放 1 与 1.6、平移前后，四种做法各拼一遍、量一遍。
## 绘制脚本与节点半径由调用方给；自由模式的画布坐标、起始缩放与平移由调用方的 [param place] 给（core 不认识布局）。
class_name Mod607Survey
extends RefCounted

const ZOOMS := [1.0, 1.6]
const PAN_SHIFT := Vector2(137.3, 59.7)
const HAND_PAN := Vector2(80, 60)


## → [{name, graph, pos（画布坐标）, zoom, pan}]；[param place] = func(graph) -> {pos, zoom, pan}
static func cases(place: Callable) -> Array:
	var out: Array = []
	for c in Mod607Cases.hand():
		out.append({"name": c[0], "graph": c[1]["graph"], "pos": c[1]["at"], "zoom": 1.0, "pan": HAND_PAN})
	for s in Mod607Cases.FREE_SEEDS:
		var g := Mod607Cases.free_map(s)
		var pl: Dictionary = place.call(g)
		out.append({"name": "自由模式 %d" % s, "graph": g, "pos": pl["pos"], "zoom": pl["zoom"], "pan": pl["pan"]})
	return out


## 画布坐标 → 屏幕坐标（缩放后照屏幕中心 [param mid] 不动地放大，像滚轮那样）
static func screen_of(c: Dictionary, zoom: float, shift := Vector2.ZERO, mid := Vector2(800, 500)) -> Dictionary:
	var z := float(c["zoom"]) * zoom
	var pan: Vector2 = mid - (mid - (c["pan"] as Vector2)) * zoom + shift
	var out := {}
	for id in c["pos"]:
		out[id] = (c["pos"][id] as Vector2) * z + pan
	return out


## 全部情形 → [{case, zoom, method, m（量表）, drift（平移偏差）, lost_same（平移前后保不住的点一致）}]
static func run_all(zs, node_r: float, place: Callable) -> Array:
	var rows: Array = []
	for c in cases(place):
		for zoom in ZOOMS:
			var sc := screen_of(c, zoom)
			var sc2 := screen_of(c, zoom, PAN_SHIFT)
			for method in Mod607Build.METHODS:
				var b := Mod607Build.build(zs, c["graph"], sc, node_r, method)
				var b2 := Mod607Build.build(zs, c["graph"], sc2, node_r, method)
				rows.append({"case": c["name"], "zoom": zoom, "method": method, "m": Mod607Measure.measure(zs, b),
					"drift": Mod607Measure.pan_drift(b, b2, PAN_SHIFT), "lost_same": _ids(b["lost"]) == _ids(b2["lost"])})
	return rows


static func _ids(lost: Array) -> Array:
	var out: Array = []
	for r in lost:
		out.append(r["id"])
	return out


static func _num(v: float) -> String:
	if v == -1.0:
		return "—"
	if v == INF:
		return "无另一级"
	return "%.1f" % v


static func lost_text(lost: Array) -> String:
	if lost.is_empty():
		return "—"
	var parts: PackedStringArray = []
	for r in lost:
		parts.append("%d %s" % [r["id"], r["why"]])
	return "、".join(parts)


## 量表（markdown）
static func table(rows: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	out.append("| 情形 | 缩放 | 做法 | 块（中/高） | 交叠：并块 / 磨圆 / 抖动 / 内圈 / 虚线 | 最窄间距 | 虚线外缘间距 | 保不住的点 | 盖住的普通点 | 自交 / 剖不开 | 挖洞 | 提示圈交叠 | 平移偏差 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r in rows:
		var m: Dictionary = r["m"]
		var ov: PackedStringArray = []
		for st in Mod607Measure.STAGES:
			ov.append(_num(float(m["overlap"][st])))
		var gap := float(m["gap"])
		var plain: Array = m["plain"]
		out.append("| %s | %.1f | %s | %s | %s | %s | %s | %s | %s | %d / %d | %d | %s | %s |" % [r["case"], r["zoom"], r["method"], m["blocks"],
			" / ".join(ov), _num(gap) if gap > 0.0 else "相交", _num(float(m["stroke_gap"])) if gap > 0.0 else "相交",
			lost_text(m["lost"]), "—" if plain.is_empty() else "、".join(plain.map(func(x: Variant) -> String: return str(x))), m["cross"], m["unfill"], m["holes"], _num(float(m["hint_overlap"])),
			("%.2f" % float(r["drift"])) + ("" if bool(r["lost_same"]) else "（点不同）") if float(r["drift"]) >= 0.0 else "块数不同"])
	return out
