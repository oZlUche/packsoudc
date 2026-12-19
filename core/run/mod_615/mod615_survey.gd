## MOD-615：情形表。图 = 自由模式种子 31 的内存副本，另加一条跨过别的路的传送（只在副本上）。
## 目标点都按视图自己的命中找：普通路取「中点只压着它、不压点」的第一条；传送取它自己压着的一点；交叉处取传送与另一条路两根弦的交点。
## 每个情形先走「取消」那一串，再走一次「后续正常输入」，核：取消不删不连、拖过的视野弹回，后续只生效一次。
class_name Mod615Survey
extends RefCounted

const W := preload("res://core/run/mod_615/mod615_walk.gd")
const SLOP_IN := Vector2(3, 2)     # 不到拖动门槛
const SLOP_OUT := Vector2(60, 30)     # 过了门槛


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


## 目标点（画布坐标）：{normal, normal_edge, portal_at, cross_at, cross_with, a, b（Shift 用的两点：不相连的邻居的邻居）}
static func targets(view, g: MapGraph, pt: Dictionary) -> Dictionary:
	var pos: Dictionary = view.positions()
	var out := {}
	var list := g.edges.duplicate()
	for e in list:
		if e.kind == MapEdge.PORTAL:
			continue
		var mid: Vector2 = ((pos[e.from_id] as Vector2) + pos[e.to_id]) / 2.0
		if view.node_at(mid) < 0 and view.edge_at(mid) == e:
			out["normal"] = mid
			out["normal_edge"] = e
			break
	var pe: MapEdge = pt.portal
	for t in [0.5, 0.4, 0.6, 0.3, 0.7, 0.2, 0.8]:
		var p: Vector2 = (pos[pe.from_id] as Vector2).lerp(pos[pe.to_id], t)
		if view.node_at(p) < 0 and view.edge_at(p) == pe:
			out["portal_at"] = p
			break
	out["cross_at"] = pt.cross_at
	out["cross_with"] = pt.cross_with
	var ids := g.node_ids()
	ids.sort()
	for a in ids:
		for m in g.neighbors(a):
			for b in g.neighbors(m):
				if b != a and g.edge_between(a, b) == null and g.edge_between(b, a) == null and not out.has("a"):
					out["a"] = a
					out["b"] = b
	return out


## 情形：[名字, 目标, 取消那一串, 后续正常输入]；一串里每步 = [op, 目标（视图本地；省略 = 不动）, Shift]
static func plans(c: Vector2) -> Array:
	return [
		["普通路 · 直接右键", "normal", [], [["右↓"], ["右↑"]]],
		["普通路 · 阈值前取消", "normal", [["左↓"], ["移", c + SLOP_IN], ["右↓"], ["左↑"], ["右↑"]], [["移", c], ["右↓"], ["右↑"]]],
		["普通路 · 恰在阈值（6 像素）取消", "normal", [["左↓"], ["移", c + Vector2(6, 0)], ["右↓"], ["左↑"], ["右↑"]], [["移", c], ["右↓"], ["右↑"]]],
		["普通路 · 刚过阈值（7 像素）取消", "normal", [["左↓"], ["移", c + Vector2(7, 0)], ["右↓"], ["左↑"], ["右↑"]], [["移", c], ["右↓"], ["右↑"]]],
		["普通路 · 阈值后取消", "normal", [["左↓"], ["移", c + SLOP_OUT], ["右↓"], ["左↑"], ["右↑"]], [["移", c], ["右↓"], ["右↑"]]],
		["普通路 · 阈值后取消、先松右键", "normal", [["左↓"], ["移", c + SLOP_OUT], ["右↓"], ["右↑"], ["左↑"]], [["移", c], ["右↓"], ["右↑"]]],
		["普通路 · 阈值前取消、先松右键", "normal", [["左↓"], ["移", c + SLOP_IN], ["右↓"], ["右↑"], ["左↑"]], [["移", c], ["右↓"], ["右↑"]]],
		["普通路 · 按住左键右键两下", "normal", [["左↓"], ["移", c + SLOP_IN], ["右↓"], ["右↑"], ["右↓"], ["右↑"], ["左↑"]], [["移", c], ["右↓"], ["右↑"]]],
		["普通路 · 拖出视图再拖回后取消", "normal", [["左↓"], ["移", c + SLOP_OUT], ["移", Vector2(-120, c.y)], ["移", c + SLOP_OUT], ["右↓"], ["左↑"], ["右↑"]], [["移", c], ["右↓"], ["右↑"]]],
		["普通路 · 拖出视图在外面松开", "normal", [["左↓"], ["移", c + SLOP_OUT], ["移", Vector2(-120, c.y)], ["左↑"]], [["移", c], ["右↓"], ["右↑"]]],
		["Shift 选起点 · 阈值前取消", "shift", [["左↓", null, true], ["右↓", null, true], ["左↑", null, true], ["右↑", null, true]], [["左↓", null, true], ["左↑", null, true]]],
		["Shift 选起点 · 拖过阈值", "shift", [["左↓", null, true], ["移", c + SLOP_OUT, true], ["左↑", null, true]], [["移", c, true], ["左↓", null, true], ["左↑", null, true]]],
		["中键平移", "normal", [["中↓"], ["移", c + Vector2(80, 40)], ["中↑"]], [["移", c], ["右↓"], ["右↑"]]],
		["左键候选中按中键拖", "normal", [["左↓"], ["中↓"], ["移", c + Vector2(50, 20)], ["中↑"], ["左↑"]], [["移", c], ["右↓"], ["右↑"]]],
		["传送 · 阈值后取消", "portal", [["左↓"], ["移", c + SLOP_OUT], ["右↓"], ["左↑"], ["右↑"]], [["移", c], ["右↓"], ["右↑"]]],
		["交叉处 · 阈值前取消", "cross", [["左↓"], ["移", c + SLOP_IN], ["右↓"], ["左↑"], ["右↑"]], [["移", c], ["右↓"], ["右↑"]]],
	]


## 一步一步地跑（工具每帧调一次 [method next]，测试一口气调完）
class Runner:
	var w
	var view
	var base: Dictionary
	var tg: Dictionary
	var pos: Dictionary
	var todo: Array = []
	var out: Array = []
	var cur: Dictionary = {}
	var phase := ""
	var queue: Array = []

	func _init(p_w) -> void:
		w = p_w
		view = w.view
		var g0 := Mod615Survey.copy(Mod615Survey.base_graph())
		w.load_graph(g0)
		var pt := Mod615Survey.with_portal(view, g0)
		tg = Mod615Survey.targets(view, g0, pt)
		base = g0.to_dict()
		pos = view.positions()
		todo = range(Mod615Survey.plans(Vector2.ZERO).size())

	func aim_of(kind: String) -> Vector2:
		return {"normal": tg.get("normal", Vector2.ZERO), "portal": tg.get("portal_at", Vector2.ZERO), "cross": tg.cross_at,
			"shift": pos.get(tg.get("b", 0), Vector2.ZERO)}[kind]

	func _start(at: int) -> void:
		var plan: Array = Mod615Survey.plans(Vector2.ZERO)[at]
		var g := MapGraph.from_dict(base)
		var aim := aim_of(plan[1])
		if plan[1] == "shift":
			w.load_graph(g, pos[tg.a])
			w.play(plan[0] + "（选起点）", [["左↓"], ["左↑"]])
			w.rows.clear()
		else:
			w.load_graph(g, aim)
		_settle_and_aim(aim)
		plan = Mod615Survey.plans((view.size as Vector2) / 2.0)[at]     # 指针目标按排好后的视图正中算
		var host_pick = view.edge_at(aim)
		cur = {"plan": plan, "case": plan[0], "kind": plan[1], "aim": aim, "pan0": view.pan,
			"pick": Mod615Walk.ids(w.graph()).get(host_pick, "—") if host_pick != null else "—", "cancel": [], "follow": []}
		queue = (plan[2] as Array).duplicate()
		phase = "cancel"

	## 选中点一变，编辑器右栏重排、视图宽度跟着变（视图改尺寸时平移跟着挪）。先排好再对准，逐帧与同步两遍才比得上
	func _settle_and_aim(aim: Vector2) -> void:
		Mod615Walk.settle(w.ed)
		Mod615Walk.settle(w.ed)
		view.pan = (view.size as Vector2) / 2.0 - aim * float(view.zoom)
		w.at = (view.size as Vector2) / 2.0

	## 走一步；全部走完返回 false
	func next() -> bool:
		if cur.is_empty():
			if todo.is_empty():
				return false
			_start(todo.pop_front())
		if queue.is_empty() and phase == "cancel":
			cur["pan1"] = view.pan
			view.pan = (view.size as Vector2) / 2.0 - (cur.aim as Vector2) * float(view.zoom)     # 后续输入前把目标摆回正中（只为对准，不算输入）
			queue = (cur.plan[3] as Array).duplicate()
			phase = "follow"
		if queue.is_empty():
			cur["judge"] = Mod615Survey.judge(cur.case, cur.cancel, cur.follow, cur.pan0, cur.pan1)
			cur.erase("plan")
			out.append(cur)
			cur = {}
			return not todo.is_empty()
		var o: Array = queue.pop_front()
		w.shift = o.size() > 2 and bool(o[2])
		var row: Dictionary = w.step(cur.case if phase == "cancel" else cur.case + "（后续）", o[0], o[1] if o.size() > 1 and o[1] is Vector2 else Vector2.INF)
		w.shift = false
		(cur[phase] as Array).append(row)
		return true


## 全部情形 → [{case, kind, pick（视图此刻在目标点命中的边）, cancel: 步, follow: 步, pan0, pan1, judge}]
static func run_all(w) -> Array:
	var r := Runner.new(w)
	while r.next():
		pass
	return r.out


static func _changes(steps: Array) -> Array:
	var out: Array = []
	for s in steps:
		for r in s.removed:
			out.append("删 " + String(r))
		for a in s.added:
			out.append("连 " + String(a))
	return out


static func _hits(steps: Array) -> Array:
	var out: Array = []
	for s in steps:
		for x in s.signals:
			if String(x).begins_with("点") or String(x).begins_with("边"):
				out.append(x)
	return out


## 判：取消段不删不连、不发点 / 边信号；拖过门槛的取消后视野回到按下时；中键平移只动视野；后续只生效一次
static func judge(name: String, cancel: Array, follow: Array, pan0: Vector2, pan1: Vector2) -> Dictionary:
	var bad: Array = []
	var cc := _changes(cancel)
	if not cc.is_empty():
		bad.append("取消段改了路：" + "、".join(PackedStringArray(cc)))
	var ch := _hits(cancel)
	if not ch.is_empty():
		bad.append("取消段发了信号：" + "、".join(PackedStringArray(ch)))
	var undelivered := 0
	for s in cancel + follow:
		undelivered += 0 if bool(s.delivered) or bool(s.hover) else 1     # 不按键的移动是悬停：子视口不派发，不影响点击
	if undelivered > 0:
		bad.append("%d 步没投递进视图" % undelivered)
	var moved := pan1.distance_to(pan0)
	if name == "中键平移":
		if moved < 1.0:
			bad.append("中键没平移")
	elif name.contains("拖出视图在外面松开") or name.contains("拖过阈值") or name.contains("中键拖"):
		pass     # 正常拖动结束，视野留在拖到的地方
	elif moved > 0.5 and not cancel.is_empty():
		bad.append("取消后视野没弹回（差 %.1f）" % moved)
	var fc := _changes(follow)
	var fh := _hits(follow)
	if fc.size() != 1 or fh.size() != 1:
		bad.append("后续生效 %d 次改动、%d 个信号" % [fc.size(), fh.size()])
	return {"ok": bad.is_empty(), "bad": bad, "follow": fc, "moved": moved}


static func _v(v: Vector2) -> String:
	return "(%.0f, %.0f)" % [v.x, v.y]


static func _list(a: Array) -> String:
	return "—" if a.is_empty() else "、".join(PackedStringArray(a))


## 总表
static func table(res: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	out.append("| 情形 | 视图在目标点命中 | 取消段改动 | 取消后视野 | 后续生效 | 判定 |")
	out.append("|---|---|---|---|---|---|")
	for r in res:
		var j: Dictionary = r.judge
		out.append("| %s | %s | %s | %s | %s | %s |" % [r.case, r.pick, _list(_changes(r.cancel)),
			"差 %.1f" % float(j.moved), _list(j.follow), "对" if bool(j.ok) else "；".join(PackedStringArray(j.bad))])
	return out


## 逐步表（一步一个事件；工具里一步一帧）
static func step_table(res: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	out.append("| 情形 | # | 事件 | 指针（视图） | 指针（窗口） | 进视图 | 左键候选 / 拖动 | 平移变化 | 缩放 | 信号 | 道路改动（两头·种类·费用） | 选中 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r in res:
		var i := 0
		for s in (r.cancel as Array) + (r.follow as Array):
			i += 1
			var ch: Array = []
			for x in s.removed:
				ch.append("删 " + String(x))
			for x in s.added:
				ch.append("连 " + String(x))
			out.append("| %s | %d | %s | %s | %s | %s | %s / %s | %s | %.2f | %s | %s | %d |" % [s.case, i, s.op, _v(s.at), _v(s.window),
				"是" if bool(s.delivered) else ("悬停不派发" if bool(s.hover) else "否"), "是" if bool(s.left_down) else "否", "是" if bool(s.dragging) else "否",
				_v(s.pan_moved), s.zoom, _list(s.signals), _list(ch), s.selected])
	return out
