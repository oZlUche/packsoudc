## MOD-520：相邻路线的共用撤离点与最少数量。台架按一张小表手搭环图（每点给环、类型、区），写路线成员、换乘直连与换乘弧，
## 配置只给环数、撤离间距与（可选）规模的撤离带数。宿主三份：一份整段跑 RingTypeAssigner._place_extracts；一份按宿主同样的次序
## 逐步问 _pair_has_extract、_shared_band_candidates、_distance_to_extracts 与 _farthest_from_extracts（逐步明细）；
## 独立账从自己的边表、成员表算共用池、候选、最近出口距离、挑点与兜底。打乱次序与平手挑点用同一个种子的随机数。
class_name Mod520Bench
extends RefCounted

const BIG := 1 << 20
const MIN := 2
## 兜底逐步最多走几步（宿主整段不设上限）
const CAP := 12

var cfg: Dictionary
var spec: Dictionary


## p：{rings, gap, seed, nodes: [[id, ring, type, zone]], edges: [[a, b]], routes: [[ids]], links: [[a, b, i, j]],
## arcs: [{routes, node_ids}], fixed: [ids], bands（可选：规模的撤离带数）, mandatory（可选）, coverage（可选）}
static func make(p: Dictionary, raw: Variant = {}) -> Mod520Bench:
	var b := Mod520Bench.new()
	b.cfg = Mod520Keys.resolve(raw)
	b.spec = p.duplicate(true)
	for k in ["edges", "routes", "links", "arcs", "fixed"]:
		if not b.spec.has(k):
			b.spec[k] = []
	return b


func _graph() -> MapGraph:
	var g := MapGraph.new()
	for row in spec.nodes:
		var n := MapNode.new()
		n.id = int(row[0])
		n.layout = {"ring": int(row[1])}
		n.type = StringName(row[2])
		n.zone = int(row[3]) if row.size() > 3 else 0
		g.add_node(n)
	for e in spec.edges:
		g.connect_nodes(int(e[0]), int(e[1]))
	for ids in spec.routes:
		g.routes.append({"node_ids": (ids as Array).duplicate(), "style": ""})
	g.layout_meta["pivot_links"] = (spec.links as Array).duplicate(true)
	g.layout_meta["pivot_arcs"] = (spec.arcs as Array).duplicate(true)
	return g


func _conf() -> RingMapConfig:
	var c := RingMapConfig.new()
	for i in int(spec.rings):
		c.rings.append(RingSpec.new())
	c.extract_min_distance = int(spec.gap)
	c.mandatory_types.assign(spec.get("mandatory", ["elite", "shop", "rest"]).map(func(x): return StringName(x)))
	c.coverage = (spec.get("coverage", {}) as Dictionary).duplicate()
	if spec.has("bands"):
		var p := MapScaleProfile.new()
		p.rings = Vector2i(int(spec.rings), int(spec.rings))
		p.extract_bands = int(spec.bands)
		c.scales.append(p)
	return c


## 按宿主 assign 的开头摆好实例（不跑别的步骤）
func _asg() -> RingTypeAssigner:
	var a := RingTypeAssigner.new()
	a._g = _graph()
	a._cfg = _conf()
	a._rng = RandomNumberGenerator.new()
	a._rng.seed = int(spec.seed)
	a._fixed = {}
	a._assigned = {}
	a._haven = RingTypeAssigner._sorted_keys(a._cfg.coverage)
	a._mandatory = []
	for t in a._cfg.mandatory_types:
		a._mandatory.append(String(t))
	a._index_routes()
	a._by_ring = {}
	a._counts = {}
	for id in a._g.node_ids():
		var r := a._ring(id)
		if not a._by_ring.has(r):
			a._by_ring[r] = [] as Array[int]
			a._counts[r] = {}
		(a._by_ring[r] as Array[int]).append(id)
		a._bump(r, String(a._g.get_node(id).type), 1)
	for id in spec.fixed:
		a._fixed[int(id)] = true
	return a


static func _final(g: MapGraph, fixed: Dictionary, band: Array) -> Dictionary:
	var ex: Array = []
	var locked: Array = []
	var inb := 0
	for id in g.node_ids():
		if g.get_node(id).type == &"extract":
			ex.append(id)
			if band.has(int(g.get_node(id).layout.ring)):
				inb += 1
			if fixed.has(id):
				locked.append(id)
	return {"extracts": ex, "locked": locked, "in_band": inb}


## 宿主整段
func host() -> Dictionary:
	var a := _asg()
	var before := _final(a._g, a._fixed, a._cfg.extract_band())
	a._place_extracts()
	var out := _final(a._g, a._fixed, a._cfg.extract_band())
	out.added = out.extracts.size() - before.extracts.size()
	out.band = Array(a._cfg.extract_band())
	return out


## 宿主逐步：同样的次序问宿主的小函数
func host_steps() -> Dictionary:
	var a := _asg()
	var band := a._cfg.extract_band()
	var gap := a._cfg.effective_extract_gap()
	var steps: Array = []
	if band.is_empty():
		return {"steps": steps, "final": _final(a._g, a._fixed, [])}
	var pairs := RingSpec.route_pairs(a._g.routes.size())
	for pi in MapRng.shuffled_range(pairs.size(), a._rng):
		var pair: Array = pairs[pi]
		var st := {"pair": [int(pair[0]), int(pair[1])]}
		if a._pair_has_extract(int(pair[0]), int(pair[1]), band):
			st.act = "has"
		else:
			var c := a._shared_band_candidates(int(pair[0]), int(pair[1]), band, gap)
			_fill(st, a, Array(c))
		steps.append(st)
	while a._count_extracts_in(band) < MIN:
		var any: Array[int] = []
		for id in a._g.node_ids():
			if band.has(a._ring(id)) and a._can_become(id, &"extract") and a._far_from_extracts(id, gap):
				any.append(id)
		var st := {"pair": "fill"}
		_fill(st, a, Array(any))
		steps.append(st)
		if any.is_empty():
			break
		if steps.size() >= CAP:
			return {"steps": steps, "final": _final(a._g, a._fixed, band), "stuck": true}
	return {"steps": steps, "final": _final(a._g, a._fixed, band)}


static func _fill(st: Dictionary, a: RingTypeAssigner, c: Array) -> void:
	st.cands = c.duplicate()
	if c.is_empty():
		st.act = "none"
		return
	var d := {}
	for id in c:
		d[int(id)] = a._distance_to_extracts(int(id))
	st.dist = d
	var typed: Array[int] = []
	typed.assign(c)
	st.pick = a._farthest_from_extracts(typed)
	st.act = "put"
	a._put_type(int(st.pick), &"extract", true)


#region 独立账
var _adj := {}
var _type := {}
var _ring := {}
var _zone := {}
var _member := {}
var _locked := {}


func own() -> Dictionary:
	if not bool(cfg.on):
		return {}
	_adj = {}
	_type = {}
	_ring = {}
	_zone = {}
	_member = {}
	_locked = {}
	var ids: Array = []
	for row in spec.nodes:
		var id := int(row[0])
		ids.append(id)
		_ring[id] = int(row[1])
		_type[id] = String(row[2])
		_zone[id] = int(row[3]) if row.size() > 3 else 0
		_adj[id] = []
	ids.sort()
	for e in spec.edges:
		(_adj[int(e[0])] as Array).append(int(e[1]))
		(_adj[int(e[1])] as Array).append(int(e[0]))
	for ri in (spec.routes as Array).size():
		for id in spec.routes[ri]:
			(_member.get_or_add(int(id), []) as Array).append(ri)
	for id in spec.fixed:
		_locked[int(id)] = true
	var band: Array = []
	var rc := int(spec.rings)
	if not spec.has("bands") or int(spec.bands) == 1:
		if rc % 2 == 1:
			@warning_ignore("integer_division")
			var m := (rc + 1) / 2
			band = [m]
		elif rc > 0:
			@warning_ignore("integer_division")
			var h := rc / 2
			band = [h, h + 1]
	var steps: Array = []
	if band.is_empty():
		return {"steps": steps, "final": _own_final(ids, band, 0)}
	var gap := int(spec.gap)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.seed)
	var n := (spec.routes as Array).size()
	var pairs: Array = []
	if n == 2:
		pairs = [[0, 1]]
	elif n > 2:
		for i in n:
			pairs.append([i, (i + 1) % n])
	var start := _own_count(ids, band)
	for pi in MapRng.shuffled_range(pairs.size(), rng):
		var i := int(pairs[pi][0])
		var j := int(pairs[pi][1])
		var st := {"pair": [i, j]}
		var pool := _pool(i, j)
		var has := false
		for id in pool:
			if band.has(_ring[id]) and _type[id] == "extract":
				has = true
		if has:
			st.act = "has"
		else:
			var c: Array = []
			for id in pool:
				if band.has(_ring[id]) and _can(id) and _far(id, gap):
					c.append(id)
			_own_pick(st, c, rng)
		steps.append(st)
	while _own_count(ids, band) < MIN:
		var c: Array = []
		for id in ids:
			if band.has(_ring[id]) and _can(id) and _far(id, gap):
				c.append(id)
		var st := {"pair": "fill"}
		_own_pick(st, c, rng)
		steps.append(st)
		if c.is_empty():
			break
		if steps.size() >= CAP:
			return {"steps": steps, "final": _own_final(ids, band, start), "stuck": true}
	return {"steps": steps, "final": _own_final(ids, band, start)}


func _own_count(ids: Array, band: Array) -> int:
	var k := 0
	for id in ids:
		if _type[id] == "extract" and band.has(_ring[id]):
			k += 1
	return k


func _own_final(ids: Array, band: Array, _start: int) -> Dictionary:
	var ex: Array = []
	var locked: Array = []
	for id in ids:
		if _type[id] == "extract":
			ex.append(id)
			if _locked.has(id):
				locked.append(id)
	return {"extracts": ex, "locked": locked, "in_band": _own_count(ids, band) if not band.is_empty() else 0}


func _pool(i: int, j: int) -> Array:
	var p := {}
	for id in _member:
		if (_member[id] as Array).has(i) and (_member[id] as Array).has(j):
			p[id] = true
	for l in spec.links:
		if (int(l[2]) == i and int(l[3]) == j) or (int(l[2]) == j and int(l[3]) == i):
			p[int(l[0])] = true
			p[int(l[1])] = true
	for arc in spec.arcs:
		var rs: Array = arc.routes
		if (int(rs[0]) == i and int(rs[1]) == j) or (int(rs[0]) == j and int(rs[1]) == i):
			for id in arc.node_ids:
				p[int(id)] = true
	var out: Array = p.keys()
	out.sort()
	return out


func _can(id: int) -> bool:
	if _locked.has(id):
		return false
	if _type[id] == "extract":
		return true
	var mand: Array = spec.get("mandatory", ["elite", "shop", "rest"])
	if mand.has(_type[id]) or (spec.get("coverage", {}) as Dictionary).has(_type[id]):
		return false
	return _zone[id] == 0


func _dist_from(src: Array) -> Dictionary:
	var d := {}
	var q: Array = []
	for s in src:
		d[s] = 0
		q.append(s)
	var h := 0
	while h < q.size():
		var cur: int = q[h]
		h += 1
		for nb in _adj[cur]:
			if not d.has(nb):
				d[nb] = int(d[cur]) + 1
				q.append(nb)
	return d


func _exits() -> Array:
	var out: Array = []
	for id in _type:
		if _type[id] == "extract":
			out.append(id)
	return out


func _far(id: int, gap: int) -> bool:
	if gap <= 1:
		return true
	var d := _dist_from([id])
	for e in _exits():
		if e != id and d.has(e) and int(d[e]) < gap:
			return false
	return true


func _own_pick(st: Dictionary, c: Array, rng: RandomNumberGenerator) -> void:
	st.cands = c.duplicate()
	if c.is_empty():
		st.act = "none"
		return
	var dd := _dist_from(_exits())
	var d := {}
	var best := -1
	var picks: Array = []
	for id in c:
		d[id] = int(dd.get(id, BIG))
		if d[id] > best:
			best = d[id]
			picks = [id]
		elif d[id] == best:
			picks.append(id)
	st.dist = d
	st.pick = picks[rng.randi_range(0, picks.size() - 1)]
	st.ties = picks
	st.act = "put"
	_type[st.pick] = "extract"
	_locked[st.pick] = true
#endregion


## 去掉独立账多记的平手表再比
static func trim(o: Dictionary) -> Dictionary:
	var c := o.duplicate(true)
	for st in c.get("steps", []):
		(st as Dictionary).erase("ties")
	return c


## 独立进程用的几张图（与测试同形）
static func preset(name: String, seed_: int) -> Dictionary:
	match name:
		"share":
			return {"rings": 3, "gap": 2, "seed": seed_, "fixed": [2],
				"nodes": [[1, 1, "battle"], [2, 2, "extract"], [3, 3, "battle"], [4, 1, "battle"], [5, 3, "battle"], [6, 2, "battle"], [7, 2, "battle"], [8, 2, "battle"]],
				"edges": [[1, 2], [2, 3], [4, 2], [2, 5], [3, 6], [6, 7], [7, 8], [5, 8]],
				"routes": [[1, 2, 3], [4, 2, 5]]}
		"ring3":
			return {"rings": 3, "gap": 3, "seed": seed_,
				"nodes": [[1, 1, "battle"], [2, 2, "battle"], [3, 1, "battle"], [4, 2, "battle"], [5, 2, "battle"], [6, 1, "battle"], [7, 2, "battle"], [8, 2, "battle"], [9, 2, "battle"], [10, 3, "battle"]],
				"edges": [[1, 2], [3, 2], [3, 4], [4, 5], [6, 5], [6, 7], [7, 8], [8, 9], [9, 1], [2, 10], [5, 10], [8, 10]],
				"routes": [[1, 2, 10], [3, 2, 4], [6, 5, 7]],
				"links": [[4, 5, 1, 2]],
				"arcs": [{"routes": [2, 0], "node_ids": [8, 9]}]}
		"one_side", "one_link":
			var p := {"rings": 3, "gap": 2, "seed": seed_,
				"nodes": [[1, 1, "battle"], [2, 2, "battle"], [3, 1, "battle"], [4, 2, "battle"], [5, 3, "battle"]],
				"edges": [[1, 2], [3, 4], [2, 4], [2, 5], [4, 5]],
				"routes": [[1, 2, 5], [3, 4, 5]]}
			if name == "one_link":
				p.links = [[2, 4, 0, 1]]
			return p
		"gap3", "gap4":
			return {"rings": 3, "gap": 3 if name == "gap3" else 4, "seed": seed_, "fixed": [1],
				"nodes": [[1, 2, "extract"], [2, 2, "battle"], [3, 2, "battle"], [4, 2, "battle"], [5, 1, "battle"], [6, 1, "battle"]],
				"edges": [[1, 2], [2, 3], [3, 4], [5, 3], [6, 4], [5, 4]],
				"routes": [[5, 3], [6, 4]],
				"arcs": [{"routes": [0, 1], "node_ids": [3, 4]}]}
		"tie":
			return {"rings": 3, "gap": 2, "seed": seed_, "fixed": [1],
				"nodes": [[1, 2, "extract"], [2, 2, "battle"], [3, 2, "battle"], [4, 1, "battle"], [5, 1, "battle"], [6, 3, "battle"]],
				"edges": [[1, 6], [6, 2], [6, 3], [4, 2], [5, 3], [4, 3]],
				"routes": [[4, 2], [5, 3]],
				"arcs": [{"routes": [0, 1], "node_ids": [2, 3]}]}
		"empty", "bands2":
			var p := {"rings": 3, "gap": 2, "seed": seed_, "fixed": [3],
				"nodes": [[1, 1, "battle"], [2, 2, "rest"], [3, 2, "battle"], [4, 2, "battle", 1], [5, 2, "elite"], [6, 3, "battle"]],
				"edges": [[1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [1, 6]],
				"routes": [[1, 2, 3, 6], [1, 4, 5, 6]]}
			if name == "bands2":
				p.bands = 2
			return p
		"unlocked":
			return {"rings": 3, "gap": 2, "seed": seed_,
				"nodes": [[1, 1, "battle"], [2, 2, "extract"], [3, 3, "battle"]],
				"edges": [[1, 2], [2, 3]],
				"routes": [[1, 2, 3]]}
	return {}
