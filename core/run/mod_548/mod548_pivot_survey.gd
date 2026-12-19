## MOD-548：拿 [Mod548PivotTrace] 跑一批种子，每一对相邻路线的每一次换乘、两个方向，分别在换道完成时与最终成图判可达，计数并留种子。
## 不走 generate（全失败时它 push_error），照它的种子派生法自己逐次 build。
class_name Mod548PivotSurvey
extends RefCounted

const GEN := preload("res://core/run/mod_548/mod548_pivot_trace.gd")
const BARE := preload("res://core/run/mod_548/mod548_unprotected.gd")

const KINDS := ["link", "merge", "exit", "arc", "no_slot", "same_cell", "fell_through"]
const VERDICTS := ["window", "outside", "portal", "none"]
## 有换乘标注的（直连、合流、出口弧、兜底弧）；其余是「无标注」，不能直接判不通
const MARKED := ["link", "merge", "exit", "arc"]


static func build_like_generate(cfg: RingMapConfig, s: int, attempts: int = MapGenerator.MAX_ATTEMPTS, bare := false) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	var gen = null
	var tries := 0
	for i in attempts:
		gen = BARE.new() if bare else GEN.new()
		rng.seed = MapGenerator.derive_seed(s, i)
		var g: MapGraph = gen.build(cfg, rng)
		tries += 1
		if g == null:
			continue
		var v := MapValidation.new()
		gen.validate(g, v)
		if v.ok():
			return {"gen": gen, "graph": g, "tries": tries}
	return {"gen": gen, "graph": null, "tries": tries}


## 一张图上每个换乘、每个方向的判定行
static func rows_of(gen, g: MapGraph) -> Array:
	var ring_of := GEN.rings_of(g)
	var out: Array = []
	var first: Dictionary = gen.stages[0]
	var last: Dictionary = gen.stages[-1]
	for p in gen.pivots:
		for dir in [1, -1]:
			var a := int(p.a) if dir > 0 else int(p.b)
			var b := int(p.b) if dir > 0 else int(p.a)
			var at_pivot := GEN.reach(first.edges, ring_of, a, b, int(p.ring), gen.window)
			var at_end := GEN.reach(last.edges, ring_of, a, b, int(p.ring), gen.window)
			var change := ""
			var change_steps := ""
			var steps0 := _steps(at_pivot)
			for st in gen.stages:
				var r := GEN.reach(st.edges, ring_of, a, b, int(p.ring), gen.window)
				if change == "" and r.verdict != at_pivot.verdict:
					change = st.stage
				if change_steps == "" and _steps(r) != steps0:
					change_steps = st.stage
			var path: Array = at_end.window.path if not (at_end.window.path as Array).is_empty() else (at_end.roads.path if not (at_end.roads.path as Array).is_empty() else at_end.all.path)
			var arc := GEN.arc_use(last.edges, p.arc, at_end.window.path)
			# 换道时那条路上、到最终没了的边
			var lost: Array = []
			var have := {}
			for e in last.edges:
				have["%d:%d" % [mini(int(e.a), int(e.b)), maxi(int(e.a), int(e.b))]] = true
			var p0: Array = at_pivot.window.path if not (at_pivot.window.path as Array).is_empty() else at_pivot.roads.path
			for n in range(1, p0.size()):
				var key := "%d:%d" % [mini(int(p0[n - 1]), int(p0[n])), maxi(int(p0[n - 1]), int(p0[n]))]
				if not have.has(key):
					lost.append(key)
			out.append({"pair": p.pair, "k": p.k, "ring": p.ring, "kind": p.kind, "dir": "i→j" if dir > 0 else "j→i",
				"a": a, "b": b, "before": at_pivot.verdict, "after": at_end.verdict, "change": change, "change_steps": change_steps,
				"steps_before": steps0, "steps_after": _steps(at_end),
				"path_before": p0, "path_after": path, "lost": lost, "arc_intact": arc.intact, "arc_used": arc.used,
				"nav_ok": GEN.navigator_ok(g, path) if not path.is_empty() else true, "edge_before": p.edge_before,
				"link_kept": g.edge_between(a, b) != null if p.kind == "link" else false})
	return out


## 按判定取步数：窗口内的、不借传送的、借传送的；不可达 -1
static func _steps(r: Dictionary) -> int:
	match str(r.verdict):
		"window":
			return int(r.window.dist)
		"outside":
			return int(r.roads.dist)
		"portal":
			return int(r.all.dist)
	return -1


static func run(cfg: RingMapConfig, seed0: int, seeds: int, attempts: int = MapGenerator.MAX_ATTEMPTS, bare := false) -> Dictionary:
	var counts := {"portal_edges": 0, "maps": 0, "rows": 0, "changed": 0, "worse": 0, "better": 0, "nav_bad": 0, "link_lost": 0,
		"link_existing": 0, "arc_broken": 0, "arc_used": 0, "lost_edges": 0, "unmarked_none": 0, "marked_none": 0, "longer": 0, "shorter": 0}
	for k in KINDS:
		for v in VERDICTS:
			counts["%s/%s" % [k, v]] = 0
	var first := {}
	var stages := {}
	var step_stages := {}
	for s in range(seed0, seed0 + seeds):
		var made := build_like_generate(cfg, s, attempts, bare)
		var g: MapGraph = made.graph
		if g == null:
			continue
		_hit(counts, first, "maps", s)
		for e in g.edges:
			if e.is_portal():
				_hit(counts, first, "portal_edges", s)
		for row in rows_of(made.gen, g):
			_hit(counts, first, "rows", s)
			_hit(counts, first, "%s/%s" % [row.kind, row.after], s)
			if row.change != "":
				_hit(counts, first, "changed", s)
				stages[row.change] = int(stages.get(row.change, 0)) + 1
				if VERDICTS.find(row.after) > VERDICTS.find(row.before):
					_hit(counts, first, "worse", s)
				else:
					_hit(counts, first, "better", s)
			if row.change_steps != "":
				_hit(counts, first, "longer" if int(row.steps_after) > int(row.steps_before) or int(row.steps_after) < 0 else "shorter", s)
				step_stages[row.change_steps] = int(step_stages.get(row.change_steps, 0)) + 1
			if not row.nav_ok:
				_hit(counts, first, "nav_bad", s)
			if row.kind == "link":
				if not row.link_kept:
					_hit(counts, first, "link_lost", s)
				if row.edge_before:
					_hit(counts, first, "link_existing", s)
			if (row.kind == "arc" or row.kind == "exit"):
				if not row.arc_intact:
					_hit(counts, first, "arc_broken", s)
				if row.arc_used:
					_hit(counts, first, "arc_used", s)
			if not (row.lost as Array).is_empty():
				_hit(counts, first, "lost_edges", s)
			if row.after == "none":
				_hit(counts, first, "marked_none" if MARKED.has(row.kind) else "unmarked_none", s)
	return {"counts": counts, "seeds": first, "stages": stages, "step_stages": step_stages}


static func _hit(counts: Dictionary, first: Dictionary, key: String, s: int) -> void:
	counts[key] = int(counts.get(key, 0)) + 1
	if not first.has(key):
		first[key] = s


## 一个种子的明细
static func detail(cfg: RingMapConfig, s: int, attempts: int = MapGenerator.MAX_ATTEMPTS, bare := false, only_changed := false) -> Array[String]:
	var out: Array[String] = []
	var made := build_like_generate(cfg, s, attempts, bare)
	var g: MapGraph = made.graph
	if g == null:
		out.append("种子 %d：%d 次都没成图" % [s, int(made.tries)])
		return out
	out.append("种子 %d（第 %d 次成图），窗口 ±%d，工序 %s" % [s, int(made.tries), made.gen.window,
		" → ".join(PackedStringArray(made.gen.stages.map(func(x): return str(x.stage))))])
	for row in rows_of(made.gen, g):
		if only_changed and row.change == "":
			continue
		out.append("  路线 %s 第 %d 次（第 %d 环，%s）%s %d→%d：换道时 %s %d 步 → 成图 %s %d 步%s%s%s%s" % [row.pair, row.k, row.ring,
			row.kind, row.dir, row.a, row.b, row.before, row.steps_before, row.after, row.steps_after,
			("，判定首变于 %s" % row.change if row.change != "" else "") + ("，步数首变于 %s" % row.change_steps if row.change_steps != "" else ""),
			"，原路断了 %s" % [row.lost] if not (row.lost as Array).is_empty() else "",
			"，用了原保护弧" if row.arc_used else "", "，边原来就有" if row.edge_before else ""])
	return out


## 本卡配置：三套正式规模（小型样例、自由模式真实配置只读、大型样例）与两套本卡变体（传送 4 条；断边概率 0.9）
static func configs() -> Array:
	var real: RingMapConfig = (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source.generator_config
	var portals := RingMapConfig.sample(5)
	portals.portal_count = 4
	var breaks := RingMapConfig.sample(5)
	breaks.tangential_break_chance = 0.9
	return [
		["小型样例 5 环", RingMapConfig.sample(5), true],
		["自由模式真实配置 6 环", real, true],
		["大型样例 9 环", RingMapConfig.sample(9), true],
		["变体：传送 4 条", portals, false],
		["变体：断边概率 0.9", breaks, false],
	]


## 单向反例：在最终图的副本上，把一条判定路径上的第一条边改成只能从远端走回来，再判两个方向（不动原图）
static func one_way(cfg: RingMapConfig, s: int) -> Dictionary:
	var made := build_like_generate(cfg, s)
	var g: MapGraph = made.graph
	if g == null:
		return {}
	var gen = made.gen
	var ring_of := GEN.rings_of(g)
	for p in gen.pivots:
		if int(p.a) == int(p.b):
			continue
		var edges: Array = (gen.stages[-1].edges as Array).duplicate(true)
		var fwd := GEN.reach(edges, ring_of, int(p.a), int(p.b), int(p.ring), gen.window)
		var path: Array = fwd.window.path
		if path.size() < 2:
			continue
		var x := int(path[0])
		var y := int(path[1])
		for e in edges:
			if (int(e.a) == x and int(e.b) == y) or (int(e.a) == y and int(e.b) == x):
				e.a = y
				e.b = x
				e.directed = true
		var f2 := GEN.reach(edges, ring_of, int(p.a), int(p.b), int(p.ring), gen.window)
		var b2 := GEN.reach(edges, ring_of, int(p.b), int(p.a), int(p.ring), gen.window)
		return {"seed": s, "pair": p.pair, "kind": p.kind, "a": p.a, "b": p.b, "edge": [y, x], "before": fwd.verdict,
			"fwd": f2.verdict, "fwd_steps": int(f2.window.dist) if f2.verdict == "window" else int(f2.roads.dist),
			"back": b2.verdict, "back_steps": int(b2.window.dist)}
	return {}


static func _in(ring_of: Dictionary, id: int, lo: int, hi: int) -> bool:
	return int(ring_of[id]) >= lo and int(ring_of[id]) <= hi


## 构造破坏（都在最终图边表的副本上，不动原图）：对一张图的第一个非合流换乘，分别
## A 摘掉两端之间的直连 / 弧上第一条边；B 摘掉起点、终点在窗口里的全部道路；C 摘掉终点的全部道路、另加一条两端之间的传送；D 摘掉终点的全部边。
## 每种判两个方向。返回 [{case, dir, verdict, steps}]
static func damage(cfg: RingMapConfig, s: int) -> Array:
	var out: Array = []
	var made := build_like_generate(cfg, s)
	var g: MapGraph = made.graph
	if g == null:
		return out
	var gen = made.gen
	var ring_of := GEN.rings_of(g)
	var p: Dictionary = {}
	for x in gen.pivots:
		if int(x.a) != int(x.b) and MARKED.has(str(x.kind)):
			p = x
			break
	if p.is_empty():
		return out
	var a := int(p.a)
	var b := int(p.b)
	var first_edge: Array = [a, b] if p.kind == "link" else [int(p.arc[0]), int(p.arc[1])]
	var lo := int(p.ring) - int(gen.window)
	var hi := int(p.ring) + int(gen.window)
	var base: Array = gen.stages[-1].edges
	var cases := {
		"A 摘直连或弧首边": func(e) -> bool: return (int(e.a) == first_edge[0] and int(e.b) == first_edge[1]) or (int(e.a) == first_edge[1] and int(e.b) == first_edge[0]),
		"B 摘起终点在窗口里的路": func(e) -> bool: return (int(e.a) == a or int(e.b) == a or int(e.a) == b or int(e.b) == b) \
			and _in(ring_of, int(e.a), lo, hi) and _in(ring_of, int(e.b), lo, hi),
		"C 终点只剩传送": func(e) -> bool: return int(e.a) == b or int(e.b) == b,
		"D 终点全断": func(e) -> bool: return int(e.a) == b or int(e.b) == b,
	}
	for name in cases:
		var edges: Array = []
		for e in base:
			if not (cases[name] as Callable).call(e):
				edges.append(e)
		if str(name).begins_with("C"):
			edges.append({"a": a, "b": b, "kind": "portal", "directed": false})
		for dir in [1, -1]:
			var r := GEN.reach(edges, ring_of, a if dir > 0 else b, b if dir > 0 else a, int(p.ring), gen.window)
			var steps := _steps(r)
			out.append({"case": name, "dir": "i→j" if dir > 0 else "j→i", "verdict": r.verdict, "steps": steps,
				"pair": p.pair, "kind": p.kind, "a": a, "b": b})
	return out
