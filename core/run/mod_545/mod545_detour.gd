## MOD-545：成图之后，相邻两条路线从进入撤离带的首点出发，各自沿合法方向（单向路只顺着走）到各出口的步数。
## 独立账：自己按边表建有向邻接、自己 BFS（相同步数按编号小的先走，路径稳定）；
## 每对路线并列「各自最近的出口」与「两边都到得了的同一出口」，算共同选择要多走的最少步数（两侧增量取较大值，保留并列）。
## 路线标注里的共用处（两条路线都经过的点 + 换道连线与保护弧）与实际可达分开列。
## 算完再用原导航（available_moves / edge_for_step / distance_map）逐步验证路径与步数；只读，不寻路、不移动、不新增拒图条件。
class_name Mod545Detour
extends RefCounted

const NAV_PATH := "res://core/map/map_navigator.gd"
const EXTRACT := &"extract"


static func read(g: MapGraph, band: Array, raw: Variant = {}, nav_path: String = NAV_PATH) -> Dictionary:
	var cfg := Mod545Keys.resolve(raw)
	if not cfg.on:
		return {"own": "off", "why": cfg.why}
	var before := var_to_str(g.to_dict())
	var adj := _adjacency(g)
	var ring := {}
	for id in g.node_ids():
		ring[id] = int(g.get_node(id).layout.get("ring", 0))
	var extracts: Array = []
	for id in g.node_ids():
		if g.get_node(id).type == EXTRACT:
			extracts.append(id)
	var band_ids: Array = []
	for r in band:
		band_ids.append(int(r))
	var routes: Array = []
	for ri in g.routes.size():
		var r: Dictionary = g.routes[ri]
		var first := -1
		for id in r.get("node_ids", []):
			if band_ids.has(int(ring.get(int(id), -1))):
				first = int(id)
				break
		var row := {"route": ri, "first": first, "to": {}}
		if first >= 0:
			var walk := _bfs(adj, first)
			for x in extracts:
				if walk.dist.has(x):
					var path := _path(walk.parent, x)
					var outside: Array = path.filter(func(p): return not band_ids.has(int(ring[p])))
					var portals := 0
					for i in range(path.size() - 1):
						if _is_portal_step(g, int(path[i]), int(path[i + 1])):
							portals += 1
					row.to[x] = {"steps": int(walk.dist[x]), "path": path, "cross_band": outside, "portals": portals}
		routes.append(row)
	var pairs: Array = []
	var n := g.routes.size()
	var plist: Array = []
	if n == 2:
		plist.append([0, 1])
	elif n > 2:
		for i in n:
			plist.append([i, (i + 1) % n])
	for p in plist:
		pairs.append(_pair(g, routes, extracts, int(p[0]), int(p[1])))
	var check := _verify(g, routes, nav_path)
	return {"own": "on", "band": band_ids, "extracts": extracts, "routes": routes, "pairs": pairs,
		"check": check, "unchanged": var_to_str(g.to_dict()) == before}


## 一对路线：各自最近、共同可达、共同选择的额外步数、标注缺口与不可达原因
static func _pair(g: MapGraph, routes: Array, extracts: Array, a: int, b: int) -> Dictionary:
	var ra: Dictionary = routes[a]
	var rb: Dictionary = routes[b]
	var out := {"pair": [a, b], "first": [ra.first, rb.first], "near_a": _nearest(ra), "near_b": _nearest(rb),
		"common": [], "best": [], "extra": -1, "label": _labeled(g, extracts, a, b), "reason": ""}
	for x in extracts:
		if ra.to.has(x) and rb.to.has(x):
			var inc_a := int(ra.to[x].steps) - int(out.near_a.steps)
			var inc_b := int(rb.to[x].steps) - int(out.near_b.steps)
			(out.common as Array).append({"id": x, "a": int(ra.to[x].steps), "b": int(rb.to[x].steps), "inc_a": inc_a, "inc_b": inc_b, "extra": maxi(inc_a, inc_b)})
	for c in out.common:
		if int(out.extra) < 0 or int(c.extra) < int(out.extra):
			out.extra = int(c.extra)
	for c in out.common:
		if int(c.extra) == int(out.extra):
			(out.best as Array).append(c.id)
	if extracts.is_empty():
		out.reason = "no_extract"
	elif int(ra.first) < 0 or int(rb.first) < 0:
		out.reason = "no_band_point"
	elif (ra.to as Dictionary).is_empty() or (rb.to as Dictionary).is_empty():
		out.reason = "side_unreachable"
	elif (out.common as Array).is_empty():
		out.reason = "no_common"
	out.label_gap = (out.label as Array).is_empty()
	out.reach_gap = (out.common as Array).is_empty()
	return out


static func _nearest(r: Dictionary) -> Dictionary:
	var best := -1
	for x in r.to:
		if best < 0 or int(r.to[x].steps) < best:
			best = int(r.to[x].steps)
	var ids: Array = []
	for x in r.to:
		if int(r.to[x].steps) == best:
			ids.append(x)
	ids.sort()
	return {"steps": best, "ids": ids}


## 路线标注里的共用撤离点：两条路线都经过的点、换道连线与保护弧里的点，只取撤离点
static func _labeled(g: MapGraph, extracts: Array, a: int, b: int) -> Array:
	var pool := {}
	var ids_a: Array = (g.routes[a].get("node_ids", []) as Array) + (g.routes[a].get("exit_ids", []) as Array)
	var ids_b: Array = (g.routes[b].get("node_ids", []) as Array) + (g.routes[b].get("exit_ids", []) as Array)
	for id in ids_a:
		if ids_b.has(id):
			pool[int(id)] = true
	for link in (g.layout_meta.get("pivot_links", []) as Array):
		if link.size() >= 4 and [int(link[2]), int(link[3])] in [[a, b], [b, a]]:
			pool[int(link[0])] = true
			pool[int(link[1])] = true
	for arc in (g.layout_meta.get("pivot_arcs", []) as Array):
		var rs: Array = arc.get("routes", [])
		if rs.size() >= 2 and [int(rs[0]), int(rs[1])] in [[a, b], [b, a]]:
			for id in arc.get("node_ids", []):
				pool[int(id)] = true
	var out: Array = extracts.filter(func(x): return pool.has(x))
	out.sort()
	return out


## 原导航逐步验证：每一步都在 available_moves 里、edge_for_step 有路；步数 = distance_map
static func _verify(g: MapGraph, routes: Array, nav_path: String) -> Dictionary:
	if not ResourceLoader.exists(nav_path):
		return {"service": "missing", "path": nav_path}
	var nav: Script = load(nav_path)
	var bad: Array = []
	var walked := 0
	for r in routes:
		if int(r.first) < 0:
			continue
		var host_dist: Dictionary = nav.call("distance_map", g, int(r.first))
		for x in r.to:
			var path: Array = r.to[x].path
			for i in range(path.size() - 1):
				var moves: Array = nav.call("available_moves", g, int(path[i]))
				var e: Variant = nav.call("edge_for_step", g, int(path[i]), int(path[i + 1]))
				walked += 1
				if not moves.has(int(path[i + 1])) or e == null:
					bad.append(["step", r.route, x, path[i], path[i + 1]])
			if int(host_dist.get(x, -1)) != int(r.to[x].steps):
				bad.append(["steps", r.route, x, int(r.to[x].steps), int(host_dist.get(x, -1))])
		for x in host_dist:
			if g.get_node(int(x)).type == EXTRACT and not (r.to as Dictionary).has(int(x)):
				bad.append(["host_only", r.route, x])
	return {"service": "ok", "walked": walked, "bad": bad}


static func _adjacency(g: MapGraph) -> Dictionary:
	var adj := {}
	for id in g.node_ids():
		adj[id] = []
	for e in g.edges:
		var me := e as MapEdge
		if not (adj[me.from_id] as Array).has(me.to_id):
			(adj[me.from_id] as Array).append(me.to_id)
		if not me.directed and not (adj[me.to_id] as Array).has(me.from_id):
			(adj[me.to_id] as Array).append(me.from_id)
	for id in adj:
		(adj[id] as Array).sort()
	return adj


static func _bfs(adj: Dictionary, src: int) -> Dictionary:
	var dist := {src: 0}
	var parent := {src: -1}
	var queue: Array = [src]
	var head := 0
	while head < queue.size():
		var id: int = queue[head]
		head += 1
		for nb in adj.get(id, []):
			if not dist.has(nb):
				dist[nb] = int(dist[id]) + 1
				parent[nb] = id
				queue.append(nb)
	return {"dist": dist, "parent": parent}


static func _path(parent: Dictionary, x: int) -> Array:
	var out: Array = []
	var cur := x
	while cur >= 0:
		out.push_front(cur)
		cur = int(parent[cur])
	return out


static func _is_portal_step(g: MapGraph, a: int, b: int) -> bool:
	for e in g.edges_of(a):
		if e.other(a) == b and e.passable_from(a) and e.is_portal():
			return true
	return false


## 实图：真实生成器原样 generate（固定原上限），返回 {graph, band, attempts}
static func real_map(p_seed: int, rings: int = 5) -> Dictionary:
	var conf := RingMapConfig.sample(rings)
	var gen := RingMapGenerator.new()
	var g := gen.generate(conf, p_seed)
	var band: Array = []
	for r in conf.extract_band():
		band.append(r)
	return {"graph": g, "band": band, "attempts": gen.attempts_used}
