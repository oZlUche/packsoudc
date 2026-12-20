## MOD-633：情形表与判定。图 = 自由模式种子 31 的内存副本，另加一条跨过别的路的传送（只在副本上）。
## 目标点都按视图自己的命中找：普通路取「中点只压着它、不压点」的第一条；传送取它自己压着的一点；交叉处取传送与另一条路两根弦的交点。
## 每个情形先走「取消」那一串（取消、取消后的各种干扰、恢复），再走一次「后续正常输入」；
## 判：取消那一串不删不连；后续恰好删一条（目标那条）或恰好连一条。原入口与副本吃同一串输入，分开判。
class_name Mod633Survey
extends RefCounted

const DRAG := Vector2(60, 30)     # 过了拖动门槛
const OUT := Vector2(-120, 0)     # 视图左边外（侧栏上）

## 只观察、不要求副本判对的情形（本卡的挡管不到）
const WATCH := ["普通路 · 中键先清候选再右键", "普通路 · 重开时左键仍按着"]


static func base_graph() -> MapGraph:
	var src: MapSource = (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source
	return src.resolve(31)


static func copy(g: MapGraph) -> MapGraph:
	return MapGraph.from_dict(g.to_dict())


## 加一条传送（副本上）：照点号找第一对「不相连、弦长 300～700、弦和至少一条别的路的弦相交」的两点
static func with_portal(view, g: MapGraph) -> Dictionary:
	var pos: Dictionary = view.positions()
	var ids := g.node_ids()
	ids.sort()
	for a in ids:
		for b in ids:
			if b <= a or g.edge_between(a, b) != null or g.edge_between(b, a) != null:
				continue
			var d := (pos[a] as Vector2).distance_to(pos[b])
			if d < 300.0 or d > 700.0:
				continue
			for e in g.edges:
				if e.from_id in [a, b] or e.to_id in [a, b]:
					continue
				var x = Geometry2D.segment_intersects_segment(pos[a], pos[b], pos[e.from_id], pos[e.to_id])
				if x != null and view.node_at(x) < 0:
					var p := g.connect_nodes(a, b, MapEdge.PORTAL, 2)
					return {"portal": p, "cross_with": e, "cross_at": x}
	return {}


## 目标点（画布坐标）：normal / portal_at / cross_at，各带它命中的那条边；a、b = Shift 连线用的两点（不相连的邻居的邻居）
static func targets(view, g: MapGraph, pt: Dictionary) -> Dictionary:
	var pos: Dictionary = view.positions()
	var out := {}
	for e in g.edges:
		if e.kind == MapEdge.PORTAL:
			continue
		var mid: Vector2 = ((pos[e.from_id] as Vector2) + pos[e.to_id]) / 2.0
		if view.node_at(mid) < 0 and view.edge_at(mid) == e:
			out["normal"] = mid
			break
	var pe: MapEdge = pt.portal
	for t in [0.5, 0.45, 0.55, 0.4, 0.6, 0.35, 0.65, 0.3, 0.7, 0.25, 0.75, 0.2, 0.8, 0.15, 0.85]:
		var p: Vector2 = (pos[pe.from_id] as Vector2).lerp(pos[pe.to_id], t)
		if view.node_at(p) < 0 and view.edge_at(p) == pe:
			out["portal"] = p
			break
	out["cross"] = pt.cross_at
	var ids := g.node_ids()
	ids.sort()
	for a in ids:
		for m in g.neighbors(a):
			for b in g.neighbors(m):
				if b != a and g.edge_between(a, b) == null and g.edge_between(b, a) == null and not out.has("a") \
						and (pos[a] as Vector2).distance_to(pos[b]) < 400.0:
					out["a"] = pos[a]
					out["b"] = pos[b]
					out["ab"] = ((pos[a] as Vector2) + pos[b]) / 2.0
	return out


## 情形：[名字, 目标键, 取消那一串, 后续正常输入, 后续要的（"删" / "连"）]；c = 视图正中（目标就摆在这里）
static func plans(c: Vector2, va: Vector2, vb: Vector2) -> Array:
	var cancel := [["左↓"], ["右↓"], ["右↑"]]
	var again := [["右↓"], ["右↑"]]
	var right := [["移", c], ["右↓"], ["右↑"]]
	var out: Array = []
	for t in [["普通路", "normal"], ["传送", "portal"], ["交叉处", "cross"]]:
		out.append(["%s · 直接右键" % t[0], t[1], [], [["右↓"], ["右↑"]], "删"])
		out.append(["%s · 取消后第二下右键" % t[0], t[1], cancel + again + [["左↑"]], right, "删"])
		out.append(["%s · 拖动后取消再右键" % t[0], t[1], [["左↓"], ["移", c + DRAG], ["右↓"], ["右↑"]] + again + [["左↑"]], right, "删"])
	var n := "普通路 · "
	out.append([n + "右键按着不放再松左键", "normal", [["左↓"], ["右↓"], ["左↑"], ["右↑"]], right, "删"])
	out.append([n + "视图外松开", "normal", cancel + [["移", c + OUT]] + again + [["左↑"], ["移", c]], again, "删"])
	out.append([n + "松开丢了", "normal", cancel + [["丢左↑"], ["移", c + Vector2(1, 0)]], again, "删"])
	out.append([n + "松开丢了、下一下直接右键", "normal", cancel + [["丢左↑"]], again, "删"])
	out.append([n + "失焦切回仍按着", "normal", cancel + [["失焦"], ["回焦"]] + again + [["左↑"]], right, "删"])
	out.append([n + "失焦时松开丢了再切回", "normal", cancel + [["失焦"], ["丢左↑"], ["回焦"]], again, "删"])
	out.append([n + "失焦后不回焦就点", "normal", cancel + [["失焦"], ["丢左↑"]], again, "删"])
	out.append([n + "中键介入", "normal", cancel + [["中↓"], ["移", c + DRAG], ["移", c], ["中↑"]] + again + [["左↑"]], right, "删"])
	out.append([n + "中键先清候选再右键", "normal", [["左↓"], ["中↓"], ["中↑"]] + again + [["左↑"]], right, "删"])
	out.append([n + "编辑器藏起、松开丢了、再显示", "normal", cancel + [["藏"], ["丢左↑"], ["显"]], again, "删"])
	out.append([n + "重开编辑器（关时松开丢了）", "normal", cancel + [["丢左↑"], ["重开"]], again, "删"])
	out.append([n + "重开时左键仍按着", "normal", cancel + [["重开"]] + again + [["左↑"]], right, "删"])
	var at_a := [["移", va], ["左↓"], ["右↓"], ["右↑"]]
	out.append(["连线 · 取消后第二下右键", "ab", at_a + again + [["左↑"]], [["左↓"], ["左↑"], ["移", vb], ["左↓", null, true], ["左↑", null, true]], "连"])
	out.append(["连线 · Shift 终点取消", "ab", [["移", va], ["左↓"], ["左↑"], ["移", vb], ["左↓", null, true], ["右↓"], ["右↑"]] + again + [["左↑", null, true]], [["左↓", null, true], ["左↑", null, true]], "连"])
	return out


## 跑全部情形（同步）：返回逐步行
static func run_all(w) -> Array:
	var r := Runner.new(w)
	while r.next():
		pass
	return r.out


## 一步一调：工具里每帧调一次 next()，同步跑就连着调
class Runner:
	var w
	var out: Array = []
	var tg := {}
	var _plans: Array = []
	var _pi := -1
	var _ops: Array = []
	var _oi := 0
	var _base: MapGraph
	var _c := Vector2.ZERO

	func _init(p_w) -> void:
		w = p_w
		_base = Mod633Survey.base_graph()
		w.load_graph(Mod633Survey.copy(_base))
		var pt := Mod633Survey.with_portal(w.view, w.graph())
		_base = Mod633Survey.copy(w.graph())
		tg = Mod633Survey.targets(w.view, w.graph(), pt)
		tg["cross_with"] = pt.cross_with
		w.load_graph(Mod633Survey.copy(_base), tg.normal)
		_c = ((w.view.size as Vector2) / 2.0).floor()
		var half: Vector2 = ((tg.b as Vector2) - tg.a) / 2.0 * float(w.view.zoom)
		_plans = Mod633Survey.plans(_c, _c - half, _c + half)

	## 走一步；全走完返回 false
	func next() -> bool:
		while _oi >= _ops.size():
			_pi += 1
			if _pi >= _plans.size():
				return false
			var p: Array = _plans[_pi]
			w.load_graph(Mod633Survey.copy(_base), tg[p[1]])
			_ops = []
			for o in p[2]:
				_ops.append([o, "取消"])
			for o in p[3]:
				_ops.append([o, "后续"])
			_oi = 0
		var o: Array = _ops[_oi][0]
		w.shift = o.size() > 2 and bool(o[2])
		var to: Vector2 = o[1] if o.size() > 1 and o[1] is Vector2 else Vector2.INF
		var row: Dictionary = w.step(_plans[_pi][0], o[0], to)
		w.shift = false
		row["phase"] = _ops[_oi][1]
		row["want"] = _plans[_pi][4]
		out.append(row)
		_oi += 1
		return true


## 按情形判：{case, cancel_changes, follow_removed, follow_added, ok}
static func judge(rows: Array) -> Array:
	var by := {}
	var order_: Array = []
	for r in rows:
		if not by.has(r.case):
			by[r.case] = {"case": r.case, "want": r.want, "cancel": [], "removed": [], "added": [], "swallowed": 0, "lock": false}
			order_.append(r.case)
		var j: Dictionary = by[r.case]
		if r.phase == "取消":
			for x in r.removed:
				j.cancel.append("删 " + x)
			for x in r.added:
				j.cancel.append("连 " + x)
		else:
			j.removed.append_array(r.removed)
			j.added.append_array(r.added)
		if r.swallow != "":
			j.swallowed += 1
			if r.phase == "后续":
				j.lock = true
	var out: Array = []
	for k in order_:
		var j: Dictionary = by[k]
		var once: bool = (j.removed.size() == 1 and j.added.is_empty()) if j.want == "删" else (j.added.size() == 1 and j.removed.is_empty())
		j["ok"] = j.cancel.is_empty() and once and not j.lock
		out.append(j)
	return out
