## MOD-535：初排的出口与休整点在后续各步之后的去留，与各路线、整图的最终结论。
## 实图：真实生成器（RingMapConfig.sample(N)）原样生成；拓扑齐了、类型分配开始前存下整张图与随机数状态（Mod535Gen），
## 用记录版类型分配（Mod535Typer）在这张图上以同一随机数状态重跑一遍 assign，逐步拍类型表；重跑的最终类型要与真实生成的一致。
## 构造图：按一张小表手搭（每点给环、类型、危险），写路线（成员、尽头、出口尾段）、换乘直连、预先锁定的点与配置，
## 宿主实例按 assign 开头摆好，只跑表里列的几步（照真实次序），再用 rules_from_config 的规矩跑 RingTypeAssigner.validate。
## 独立账只用边表、路线、换乘直连、配置与每一步的类型表：自己求每条路线沿路往前到最近休息点 / 商店的步数、
## 路线上需要补给的点到最近补给的步数（不分方向，同校验）、路线上最后一个出口与出口商店、相邻路线共用处的撤离点、
## 整图的覆盖、高危区里的喘气处、撤离环间的出口数与间距，推出校验该报哪几项，再逐步找结论第一次改变的那一步与节点。
class_name Mod535Bench
extends RefCounted

const INF := 1 << 20
const CODES: Array[String] = ["coverage", "haven", "extract_band", "extract_spacing"]

var cfg: Dictionary
var spec: Dictionary = {}
var real := false
var graph: MapGraph = null
var built: MapGraph = null
var typer: Mod535Typer = null
var conf: RingMapConfig = null
var gen: Mod535Gen = null


static func small(p: Dictionary, raw: Variant = {}) -> Mod535Bench:
	var b := Mod535Bench.new()
	b.cfg = Mod535Keys.resolve(raw)
	b.spec = p.duplicate(true)
	for k in ["edges", "routes", "links", "fixed", "stages", "no_adjacent"]:
		if not b.spec.has(k):
			b.spec[k] = []
	if not b.spec.has("rings"):
		b.spec.rings = 3
	if not b.spec.has("coverage"):
		b.spec.coverage = {"rest": 2}
	if not b.spec.has("threshold"):
		b.spec.threshold = 1
	if not b.spec.has("gap"):
		b.spec.gap = 2
	return b


static func real_map(p_seed: int, p_rings: int = 5, raw: Variant = {}) -> Mod535Bench:
	var b := Mod535Bench.new()
	b.cfg = Mod535Keys.resolve(raw)
	b.real = true
	b.spec = {"seed": p_seed, "rings": p_rings}
	return b


#region 宿主
func host() -> Dictionary:
	return _host_real() if real else _host_small()


func _host_small() -> Dictionary:
	graph = MapGraph.new()
	for row in spec.nodes:
		var n := MapNode.new()
		n.id = int(row[0])
		n.layout = {"ring": int(row[1])}
		n.type = StringName(row[2])
		n.danger = int(row[3]) if row.size() > 3 else 0
		graph.add_node(n)
	for e in spec.edges:
		graph.connect_nodes(int(e[0]), int(e[1]))
	for r in spec.routes:
		graph.routes.append({"node_ids": (r.ids as Array).duplicate(), "style": "", "ends_at": String(r.get("ends", "core")),
			"exit_ids": (r.get("exit", []) as Array).duplicate()})
	graph.layout_meta["pivot_links"] = (spec.links as Array).duplicate(true)
	graph.layout_meta["pivot_arcs"] = []
	conf = RingMapConfig.new()
	for i in int(spec.rings):
		conf.rings.append(RingSpec.new())
	conf.coverage = (spec.coverage as Dictionary).duplicate()
	conf.no_haven_in_danger_above = int(spec.threshold)
	conf.no_adjacent = (spec.no_adjacent as Array).duplicate(true)
	conf.extract_min_distance = int(spec.gap)
	typer = Mod535Typer.new()
	typer._g = graph
	typer._cfg = conf
	typer._rng = RandomNumberGenerator.new()
	typer._rng.seed = int(spec.get("seed", 1))
	typer._fixed = {}
	typer._assigned = {}
	typer._haven = RingTypeAssigner._sorted_keys(conf.coverage)
	typer._mandatory = []
	for t in conf.mandatory_types:
		typer._mandatory.append(String(t))
	typer._index_routes()
	typer._by_ring = {}
	typer._counts = {}
	for id in graph.node_ids():
		var r := typer._ring(id)
		if not typer._by_ring.has(r):
			typer._by_ring[r] = [] as Array[int]
			typer._counts[r] = {}
		(typer._by_ring[r] as Array[int]).append(id)
		typer._bump(r, String(graph.get_node(id).type), 1)
	for id in spec.fixed:
		typer._fixed[int(id)] = true
	typer.snap("start")
	for st in spec.stages:
		match String(st):
			"exit_shops":
				typer._place_exit_shops()
			"havens":
				typer._place_route_havens()
			"coverage":
				typer._enforce_coverage()
			"adjacency":
				typer._enforce_adjacency()
			"extracts":
				typer._place_extracts()
	graph.layout_meta["type_rules"] = RingTypeAssigner.rules_from_config(conf)
	var v := MapValidation.new()
	RingTypeAssigner.validate(graph, v)
	return {"snaps": typer.snaps, "final": _types_of(graph), "fails": v.tally(), "text": v.to_text()}


func _host_real() -> Dictionary:
	gen = Mod535Gen.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = MapGenerator.derive_seed(int(spec.seed), 0)
	conf = RingMapConfig.sample(int(spec.rings))
	built = gen.build(conf, rng)
	if built == null:
		return {"built": false, "note": gen.build_note}
	graph = MapGraph.from_dict(gen.pre)
	typer = Mod535Typer.new()
	var r2 := RandomNumberGenerator.new()
	r2.state = gen.pre_state
	typer.assign(graph, conf, r2)
	var final := _types_of(graph)
	var v := MapValidation.new()
	RingTypeAssigner.validate(graph, v)
	var v2 := MapValidation.new()
	gen.validate(built, v2)
	var scores_same := true
	for i in graph.routes.size():
		if int(graph.routes[i].get("risk_x100", 0)) != int(built.routes[i].get("risk_x100", 0)) \
				or int(graph.routes[i].get("reward_x100", 0)) != int(built.routes[i].get("reward_x100", 0)):
			scores_same = false
	return {"built": true, "snaps": typer.snaps, "final": final, "same": final == _types_of(built) and scores_same,
		"fails": v.tally(), "gen_fails": v2.tally(), "text": v.to_text()}


static func _types_of(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		out[id] = String(g.get_node(id).type)
	return out
#endregion


#region 独立账
func own(h: Dictionary) -> Dictionary:
	if not bool(cfg.on):
		return {}
	if graph == null or not h.has("snaps"):
		return {"none": true}
	var ctx := _context()
	var snaps: Array = h.snaps
	var evals: Array = []
	for s in snaps:
		evals.append(eval_types(ctx, s.types))
	var last: Dictionary = evals[-1]
	# 放下的出口与喘气处：某一步把它改成了出口 / 休息点 / 商店，之后哪一步又改走了
	var placed: Array = []
	var watch: Array = ["extract"] + (ctx.kinds as Array)
	for i in snaps.size():
		var cur: Dictionary = snaps[i].types
		for id in _ids_sorted(cur):
			var ty := String(cur[id])
			if not watch.has(ty):
				continue
			if i > 0 and String(snaps[i - 1].types[id]) == ty:
				continue
			var item := {"id": id, "type": ty, "at": String(snaps[i].stage), "lost": null, "final": String(snaps[-1].types[id])}
			for j in range(i + 1, snaps.size()):
				if String(snaps[j].types[id]) != ty:
					item.lost = [String(snaps[j].stage), String(snaps[j].types[id])]
					break
			placed.append(item)
	# 结论逐步变化：整图该报的几项、每条路线、每对相邻路线
	var turns: Array = []
	for i in range(1, evals.size()):
		var changed: Array = []
		for id in _ids_sorted(snaps[i].types):
			if String(snaps[i].types[id]) != String(snaps[i - 1].types[id]):
				changed.append(id)
		var a: Dictionary = evals[i - 1]
		var b: Dictionary = evals[i]
		var what: Array = []
		if a.expect != b.expect:
			what.append(["expect", a.expect, b.expect])
		for ri in b.routes.size():
			if _verdict(a.routes[ri]) != _verdict(b.routes[ri]):
				what.append(["route", ri, _verdict(a.routes[ri]), _verdict(b.routes[ri])])
		for pi in b.pairs.size():
			if (a.pairs[pi].shared as Array).is_empty() != (b.pairs[pi].shared as Array).is_empty():
				what.append(["pair", b.pairs[pi].pair, not (b.pairs[pi].shared as Array).is_empty()])
		if not what.is_empty():
			turns.append({"stage": String(snaps[i].stage), "nodes": changed, "what": what})
	# 校验放行但偏好没满足：路线沿路往前超步、相邻路线没有共用撤离点、放下的又被改走
	var pref: Array = []
	for ri in last.routes.size():
		var r: Dictionary = last.routes[ri]
		for t in ctx.kinds:
			if int(r.dir[t]) > int(ctx.k[t]):
				pref.append(["route_dir", ri, t, r.dir[t]])
	for p in last.pairs:
		if (p.shared as Array).is_empty():
			pref.append(["pair_no_shared", p.pair])
	for it in placed:
		if it.lost != null:
			pref.append(["lost", it.id, it.type, it.lost])
	return {"evals": evals, "final": last, "placed": placed, "turns": turns, "pref": pref,
		"pass": (last.expect as Array).is_empty(), "first": turns[0] if not turns.is_empty() else null}


func _context() -> Dictionary:
	var adj := {}
	for id in graph.node_ids():
		adj[id] = []
	for e in graph.edges:
		if (e as MapEdge).is_portal():
			continue
		(adj[e.from_id] as Array).append(e.to_id)
		(adj[e.to_id] as Array).append(e.from_id)
	var ring := {}
	var danger := {}
	for id in graph.node_ids():
		ring[id] = int(graph.get_node(id).layout.get("ring", 0))
		danger[id] = graph.get_node(id).danger
	var routes: Array = []
	for r in graph.routes:
		var ids: Array = []
		for id in r["node_ids"]:
			ids.append(int(id))
		var tail: Array = []
		for id in r.get("exit_ids", []):
			tail.append(int(id))
		routes.append({"ids": ids, "tail": tail})
	var n := routes.size()
	var pairs: Array = []
	if n == 2:
		pairs.append([0, 1])
	elif n > 2:
		for i in n:
			pairs.append([i, (i + 1) % n])
	var shared: Array = []
	for p in pairs:
		var pool := {}
		for id in routes[p[0]].ids:
			if (routes[p[1]].ids as Array).has(id):
				pool[id] = true
		for link in (graph.layout_meta.get("pivot_links", []) as Array):
			if link.size() >= 4 and [int(link[2]), int(link[3])] in [p, [p[1], p[0]]]:
				pool[int(link[0])] = true
				pool[int(link[1])] = true
		for arc in (graph.layout_meta.get("pivot_arcs", []) as Array):
			var rs: Array = arc.get("routes", [])
			if rs.size() >= 2 and [int(rs[0]), int(rs[1])] in [p, [p[1], p[0]]]:
				for id in arc.get("node_ids", []):
					pool[int(id)] = true
		var ids: Array = pool.keys()
		ids.sort()
		shared.append(ids)
	var kinds: Array = conf.coverage.keys().map(func(x): return String(x))
	kinds.sort()
	var k := {}
	for t in kinds:
		k[t] = int(conf.coverage[t])
	var band: Array = []
	for r in conf.extract_band():
		band.append(r)
	return {"adj": adj, "ring": ring, "danger": danger, "routes": routes, "pairs": pairs, "shared": shared, "kinds": kinds, "k": k,
		"threshold": conf.no_haven_in_danger_above, "band": band, "gap": conf.effective_extract_gap()}


## 一张类型表下的结论
func eval_types(ctx: Dictionary, types: Dictionary) -> Dictionary:
	var th := int(ctx.threshold)
	var dist := {}
	for t in ctx.kinds:
		dist[t] = _bfs(ctx.adj, _ids_sorted(types).filter(func(x): return String(types[x]) == t))
	var routes: Array = []
	for r in ctx.routes:
		var seq: Array = (r.ids as Array) + (r.tail as Array)
		var out := {"last_extract": -1, "exit_shop": false, "dir": {}, "reach": {}}
		for id in seq:
			if String(types[id]) == "extract":
				out.last_extract = id
		if not (r.tail as Array).is_empty():
			out.exit_shop = String(types[r.tail[0]]) == "shop"
		out.tail = {}
		for t in ctx.kinds:
			# 沿路往前：前方有这种补给的点数到它的步数；最后一个补给之后的点只记个数（tail），整条路一个都没有记 INF
			var worst_dir := 0
			var tail := 0
			var any := false
			var worst := 0
			for i in seq.size():
				var id: int = seq[i]
				if String(types[id]) == t:
					any = true
				if int(ctx.danger[id]) > th:
					continue
				var step := -1
				for j in range(i, seq.size()):
					if String(types[seq[j]]) == t:
						step = j - i
						break
				if step < 0:
					tail += 1
				else:
					worst_dir = maxi(worst_dir, step)
				worst = maxi(worst, int(dist[t].get(id, INF)))
			out.dir[t] = worst_dir if any else INF
			out.tail[t] = tail
			out.reach[t] = worst
		routes.append(out)
	var pairs: Array = []
	for pi in ctx.pairs.size():
		var got: Array = (ctx.shared[pi] as Array).filter(func(x): return (ctx.band as Array).has(int(ctx.ring[x])) and String(types[x]) == "extract")
		pairs.append({"pair": ctx.pairs[pi], "shared": got})
	var expect: Array = []
	var cov := {}
	for t in ctx.kinds:
		var over := 0
		var worst := 0
		for id in types:
			var d := int(dist[t].get(id, INF))
			if d > int(ctx.k[t]) and int(ctx.danger[id]) <= th:
				over += 1
				worst = maxi(worst, d)
		cov[t] = [over, worst]
		if over > 0 and not expect.has("coverage"):
			expect.append("coverage")
	for id in types:
		if int(ctx.danger[id]) > th and (ctx.kinds as Array).has(String(types[id])):
			if not expect.has("haven"):
				expect.append("haven")
	var extracts: Array = _ids_sorted(types).filter(func(x): return String(types[x]) == "extract")
	var in_band := 0
	var outside: Array = []
	for id in extracts:
		if (ctx.band as Array).has(int(ctx.ring[id])):
			in_band += 1
		else:
			outside.append(id)
	if not (ctx.band as Array).is_empty() and (not outside.is_empty() or in_band < RingTypeAssigner.MIN_EXTRACTS):
		expect.append("extract_band")
	var close: Array = []
	if int(ctx.gap) > 1:
		for i in extracts.size():
			var d := _bfs(ctx.adj, [extracts[i]])
			for j in range(i + 1, extracts.size()):
				if int(d.get(extracts[j], INF)) <= int(ctx.gap) - 1:
					close.append([extracts[i], extracts[j], d[extracts[j]]])
	if not close.is_empty():
		expect.append("extract_spacing")
	expect.sort()
	return {"routes": routes, "pairs": pairs, "cov": cov, "in_band": in_band, "outside": outside, "close": close, "expect": expect}


## 路线的结论：每种补给不分方向够不够、沿路往前够不够，有没有出口，出口商店在不在
func _verdict(r: Dictionary) -> Array:
	var out: Array = []
	for t in _ids_sorted(r.reach):
		out.append([t, int(r.reach[t]) <= int(spec_k(t)), int(r.dir[t]) <= int(spec_k(t))])
	out.append(int(r.last_extract) >= 0)
	out.append(bool(r.exit_shop))
	return out


func spec_k(t: String) -> int:
	return int(conf.coverage.get(t, conf.coverage.get(StringName(t), 0)))


static func _bfs(adj: Dictionary, src: Array) -> Dictionary:
	var d := {}
	var q: Array = []
	for s in src:
		d[s] = 0
		q.append(s)
	var head := 0
	while head < q.size():
		var u: int = q[head]
		head += 1
		for w in adj[u]:
			if not d.has(w):
				d[w] = int(d[u]) + 1
				q.append(w)
	return d


static func _ids_sorted(d: Dictionary) -> Array:
	var ids: Array = d.keys()
	ids.sort()
	return ids
#endregion


## 宿主校验里与本卡相关的几项（覆盖、高危区喘气处、撤离环间、撤离间距）
static func host_codes(fails: Dictionary) -> Array:
	var out: Array = []
	for c in fails:
		if CODES.has(String(c)):
			out.append(String(c))
	out.sort()
	return out


## 构造图（与测试同形）。三环，撤离环间 = 第 2 环，撤离间距 2，休息点覆盖 2 步。
## 路线 0：1-2-3-4，路线 1：5-6-7-8；3、7 是两条路线的换乘直连（共用处）；第 2 环另有 9（接 2、6）、11（接 2）、12（接 6），4-8 相连。
static func preset(name: String, p_seed: int = 1) -> Dictionary:
	var p := {"seed": p_seed,
		"nodes": [[1, 3, "battle"], [2, 2, "battle"], [3, 2, "battle"], [4, 1, "battle"], [5, 3, "battle"], [6, 2, "battle"], [7, 2, "battle"], [8, 1, "battle"],
			[9, 2, "battle"], [11, 2, "battle"], [12, 2, "battle"]],
		"edges": [[1, 2], [2, 3], [3, 4], [5, 6], [6, 7], [7, 8], [3, 7], [4, 8], [2, 9], [9, 6], [2, 11], [6, 12]],
		"routes": [{"ids": [1, 2, 3, 4]}, {"ids": [5, 6, 7, 8]}],
		"links": [[3, 7, 0, 1]]}
	var put := func(id: int, ty: String, danger: int = -1) -> void:
		for row in p.nodes:
			if int(row[0]) == id:
				row[2] = ty
				if danger >= 0:
					while row.size() < 4:
						row.append(0)
					row[3] = danger
	match name:
		"shared_ok":
			put.call(2, "rest")
			put.call(6, "rest")
			p.stages = ["extracts"]
		"shared_missing":
			put.call(3, "rest")
			put.call(7, "rest")
			p.fixed = [3, 7]
			p.stages = ["extracts"]
		"retype_ok", "retype_fail":
			put.call(3, "rest")
			put.call(7, "rest")
			put.call(9, "extract")
			put.call(11, "extract")
			if name == "retype_ok":
				put.call(12, "rest")
			p.no_adjacent = [["rest", "rest"]]
			p.fixed = [9, 11]
			p.stages = ["adjacency"]
		"danger_hi", "danger_lo", "danger_rest":
			put.call(3, "rest")
			put.call(7, "rest")
			put.call(9, "extract")
			put.call(11, "extract")
			p.nodes.append([13, 3, "rest" if name == "danger_rest" else "battle", 1 if name == "danger_lo" else 2])
			p.edges.append([13, 5])
			p.routes[1].ids = [13, 5, 6, 7, 8]
		"no_supply":
			put.call(9, "extract")
			put.call(11, "extract")
			p.fixed = [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12]
			p.stages = ["coverage"]
		"off_route":
			put.call(9, "rest")
			put.call(11, "extract")
			put.call(12, "extract")
			p.edges.append([4, 9])
		_:
			return {}
	return p
