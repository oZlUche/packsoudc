## MOD-526：环图孤点收留与断开分量回接。用真实生成器（RingMapConfig.sample(5)）跑一张图，在孤点收留之前按名字造一种情形：
## none 不动；strand 删掉一个区外点的全部边；full / join 删掉一个区外点的边并把它区外的近邻划进旁边那片区，规模上限收紧到正好满 / 还差一个；
## pair 把一条区外边的两端和别处的边都删掉（两点一组的岛）；two 两组这样的岛；cut 把一片区和区外之间的边全删掉。
## 宿主：记录版生成器（Mod526Gen）记下的每次连边尝试、三张快照与最终校验。独立账：只用收留前快照、各点的空间近邻表
## （宿主几何，作为输入）与每次连边的结果（交叉判定是几何，按宿主返回的新增边照抄），自己从核心遍历、分无邻边孤点与有边的岛，
## 逐个、逐轮决定该试哪一对、容量够不够、划进哪片区，再与宿主的尝试序列、加入的边和最终可达集合对照。
class_name Mod526Bench
extends RefCounted

const KINDS := ["none", "strand", "full", "join", "pair", "two", "cut"]

var cfg: Dictionary
var kind := "none"
var seed_ := 1
var k := 0
var gen: Mod526Gen = null
var graph: MapGraph = null


static func make(p_kind: String, p_seed: int, p_k: int = 0, raw: Variant = {}) -> Mod526Bench:
	var b := Mod526Bench.new()
	b.cfg = Mod526Keys.resolve(raw)
	b.kind = p_kind
	b.seed_ = p_seed
	b.k = p_k
	return b


## 跑一次真实生成（第一次尝试的种子），返回宿主看到的一切
func host() -> Dictionary:
	gen = Mod526Gen.new()
	gen.perturb = _perturb
	var rng := RandomNumberGenerator.new()
	rng.seed = MapGenerator.derive_seed(seed_, 0)
	graph = gen.build(RingMapConfig.sample(5), rng)
	var fails := {}
	var built := graph != null
	if built:
		var v := MapValidation.new()
		gen.validate(graph, v)
		fails = v.tally()
	var out := {"built": built, "note": gen.build_note, "touched": gen.touched, "attempts": gen.attempts, "fails": fails}
	if not gen.post.is_empty():
		out.reach_core = _bfs_keys(gen.post.edges, [0])
		out.reach_entries = _bfs_keys(gen.post.edges, gen.post.entries)
	return out


#region 改造
func _perturb(g: Mod526Gen) -> Dictionary:
	var m := g.graph_of()
	var free := _free_ids(g)
	match kind:
		"strand":
			var c: Array = free.filter(func(id): return _zone0_nbrs(g, id).size() >= 1)
			if k >= c.size():
				return {"none": true}
			return {"node": c[k], "dropped": g.drop_edges_of(int(c[k]))}
		"full", "join":
			var c: Array = []
			for id in free:
				var zs := _zones_near(g, id)
				if not zs.is_empty() and not g._spatial_neighbors(id).has(0):
					c.append(id)
			if k >= c.size():
				return {"none": true}
			var x := int(c[k])
			var z := int(_zones_near(g, x)[0])
			var dropped := g.drop_edges_of(x)
			var moved: Array = []
			for n in _zone0_nbrs(g, x):
				if m.entry_ids.has(n):
					continue
				m.get_node(n).zone = z
				m.get_node(n).danger = 2
				(m.zones[z]["node_ids"] as Array).append(n)
				moved.append(n)
			(m.zones[z]["node_ids"] as Array).sort()
			var size := (m.zones[z]["node_ids"] as Array).size()
			g.set_max(size if kind == "full" else size + 1)
			return {"node": x, "zone": z, "dropped": dropped, "moved": moved, "max": size if kind == "full" else size + 1}
		"pair", "two":
			var pairs := _pairs(g, free)
			if k >= pairs.size():
				return {"none": true}
			var chosen: Array = [pairs[k]]
			if kind == "two":
				var used := {}
				for id in pairs[k]:
					used[id] = true
					for n in m.neighbors(id):
						used[n] = true
				for p in pairs.slice(k + 1):
					if not used.has(p[0]) and not used.has(p[1]):
						chosen.append(p)
						break
				if chosen.size() < 2:
					return {"none": true}
			var dropped: Array = []
			for p in chosen:
				dropped.append_array(g.drop_edges_of(int(p[0]), [p[1]]))
				dropped.append_array(g.drop_edges_of(int(p[1]), [p[0]]))
			return {"pairs": chosen, "dropped": dropped}
		"cut":
			var zs: Array = m.zones.keys()
			zs.sort()
			if k >= zs.size():
				return {"none": true}
			var z := int(zs[k])
			var mem: Array = m.zones[z]["node_ids"]
			var dropped: Array = []
			for e in m.edges.duplicate():
				if (e as MapEdge).is_portal():
					continue
				if mem.has(e.from_id) != mem.has(e.to_id):
					dropped.append(MapJunctions.edge_key(e.from_id, e.to_id))
					m.remove_edge(e)
			return {"zone": z, "members": mem.duplicate(), "dropped": dropped}
	return {}


static func _free_ids(g: Mod526Gen) -> Array:
	var m := g.graph_of()
	var out: Array = []
	for id in m.node_ids():
		if id != 0 and not m.entry_ids.has(id) and m.get_node(id).zone == 0 and not m.edges_of(id).is_empty():
			out.append(id)
	return out


static func _zone0_nbrs(g: Mod526Gen, id: int) -> Array:
	return Array(g._spatial_neighbors(id)).filter(func(n): return g.graph_of().get_node(int(n)).zone == 0)


static func _zones_near(g: Mod526Gen, id: int) -> Array:
	var out: Array = []
	for n in g._spatial_neighbors(id):
		var z := g.graph_of().get_node(n).zone
		if z != 0 and g.graph_of().zones.has(z) and not out.has(z):
			out.append(z)
	return out


static func _pairs(g: Mod526Gen, free: Array) -> Array:
	var m := g.graph_of()
	var out: Array = []
	for e in m.edges:
		if (e as MapEdge).is_portal():
			continue
		var a := mini(e.from_id, e.to_id)
		var b := maxi(e.from_id, e.to_id)
		if free.has(a) and free.has(b):
			out.append([a, b])
	out.sort()
	return out
#endregion


#region 独立账
var _adj := {}
var _zone := {}
var _members := {}
var _log: Array = []
var _mismatch: Array = []


func own() -> Dictionary:
	if not bool(cfg.on):
		return {}
	if gen == null or gen.pre.is_empty():
		return {"none": true}
	_adj = {}
	_zone = (gen.pre.zone as Dictionary).duplicate()
	_members = (gen.pre.members as Dictionary).duplicate(true)
	_log = (gen.attempts as Array).duplicate(true)
	_mismatch = []
	for id in _zone:
		_adj[id] = {}
	for key in gen.pre.edges:
		_add(key)
	var ids: Array = _zone.keys()
	ids.sort()
	# 收留：逐个看收留前就没有边的点（前面的点连上了，后面的点照样按当时有没有边判断）
	var rescue: Array = []
	var start := _classify(ids)
	for id in ids:
		if id == 0 or not (_adj[id] as Dictionary).is_empty():
			continue
		var row := {"node": id, "tried": [], "join": -1, "full": []}
		var joined := false
		for n in gen.nbrs[id]:
			if _zone[n] == 0:
				var ok := _try("rescue", id, n)
				(row.tried as Array).append([n, ok])
				if ok:
					joined = true
					break
		if not joined and _zone[id] == 0:
			for n in gen.nbrs[id]:
				var z: int = _zone[n]
				if z == 0 or not _members.has(z):
					continue
				if (_members[z] as Array).size() >= gen.max_size:
					(row.full as Array).append([z, (_members[z] as Array).size()])
					continue
				_zone[id] = z
				(_members[z] as Array).append(id)
				(_members[z] as Array).sort()
				row.join = z
				var ok := _try("rescue", id, n)
				(row.tried as Array).append([n, ok])
				break
		row.edges = (_adj[id] as Dictionary).size()
		rescue.append(row)
	# 回接：每轮从核心遍历，找第一个能接上的点（同区、已可达的近邻）
	var rounds: Array = []
	while true:
		var reached := _bfs([0])
		var lost: Array = ids.filter(func(x): return not reached.has(x))
		var rd := {"reached": reached.size(), "lost": lost, "tried": [], "linked": []}
		rounds.append(rd)
		var progressed := false
		for id in lost:
			for n in gen.nbrs[id]:
				if reached.has(n) and _zone[n] == _zone[id]:
					var ok := _try("reconnect", id, n)
					(rd.tried as Array).append([id, n, ok])
					if ok:
						rd.linked = [id, n]
						progressed = true
						break
			if progressed:
				break
		if not progressed:
			break
	var keys: Array = []
	for a in _adj:
		for b in _adj[a]:
			if int(a) < int(b):
				keys.append(MapJunctions.edge_key(int(a), int(b)))
	keys.sort()
	var final_reach := _bfs([0])
	return {"start": start, "rescue": rescue, "rounds": rounds, "edges": keys, "zone": _zone, "members": _members,
		"reach_core": _sorted(final_reach), "left_attempts": _log.size(), "mismatch": _mismatch, "end": _classify(ids)}


## 从核心走不到的点，分无邻边孤点与有边的岛（岛按连通片列）
func _classify(ids: Array) -> Dictionary:
	var reached := _bfs([0])
	var lone: Array = []
	var islands: Array = []
	var seen := {}
	for id in ids:
		if reached.has(id) or seen.has(id):
			continue
		if (_adj[id] as Dictionary).is_empty():
			lone.append(id)
			continue
		var part := _sorted(_bfs([id]))
		for x in part:
			seen[x] = true
		islands.append(part)
	return {"lone": lone, "islands": islands}


func _try(phase: String, p: int, t: int) -> bool:
	if _log.is_empty():
		_mismatch.append({"want": [phase, p, t], "got": "none"})
		return false
	var row: Dictionary = _log.pop_front()
	if row.phase != phase or int(row.p) != p or int(row.t) != t:
		_mismatch.append({"want": [phase, p, t], "got": [row.phase, row.p, row.t]})
	for key in row.added:
		_add(key)
	return not (row.path as Array).is_empty()


func _add(key: String) -> void:
	var parts := key.split(":")
	var a := int(parts[0])
	var b := int(parts[1])
	(_adj[a] as Dictionary)[b] = true
	(_adj[b] as Dictionary)[a] = true


func _bfs(src: Array) -> Dictionary:
	var d := {}
	var q: Array = []
	for s in src:
		d[s] = true
		q.append(s)
	var h := 0
	while h < q.size():
		var cur: int = q[h]
		h += 1
		for n in _adj[cur]:
			if not d.has(n):
				d[n] = true
				q.append(n)
	return d
#endregion


static func _sorted(d: Dictionary) -> Array:
	var out: Array = d.keys()
	out.sort()
	return out


static func _bfs_keys(keys: Array, src: Array) -> Array:
	var adj := {}
	for key in keys:
		var parts := String(key).split(":")
		(adj.get_or_add(int(parts[0]), []) as Array).append(int(parts[1]))
		(adj.get_or_add(int(parts[1]), []) as Array).append(int(parts[0]))
	var d := {}
	var q: Array = []
	for s in src:
		d[int(s)] = true
		q.append(int(s))
	var h := 0
	while h < q.size():
		var cur: int = q[h]
		h += 1
		for n in adj.get(cur, []):
			if not d.has(n):
				d[n] = true
				q.append(n)
	return _sorted(d)
