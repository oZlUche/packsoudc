## MOD-508：多源扩散。台架手搭有向小图（点 1..n，路表行 [a, b, 单行]），宿主调 MapGraph.spread，入参先复制一份，记下返回值、
## 入参字典 / 队列被改成什么、返回的是不是同一个字典。独立账按层构造：只从入队的点出发，按「初值 + 层数」取最小，
## 单行只顺着走，范围外的点不进，距离到截止的不再往外走，源点保持给定的初值；预填但没入队的点单列（宿主把它们当已知、从不展开）。
class_name Mod508Bench
extends RefCounted

var cfg: Dictionary
var graph: MapGraph = null
var rows: Array = []
var n_nodes := 0


static func make(p_nodes: int, p_rows: Array, raw: Variant = {}) -> Mod508Bench:
	var b := Mod508Bench.new()
	b.cfg = Mod508Keys.resolve(raw)
	b.n_nodes = p_nodes
	b.rows = p_rows.duplicate(true)
	b.graph = MapGraph.new()
	for i in range(1, p_nodes + 1):
		var n := MapNode.new()
		n.id = i
		b.graph.add_node(n)
	for r in p_rows:
		var e := MapEdge.new()
		e.from_id = int(r[0])
		e.to_id = int(r[1])
		e.directed = bool(r[2])
		b.graph.add_edge(e)
	return b


## 宿主：dist0 / queue0 / inside / limit（limit < 0 = 用默认）
func host(dist0: Dictionary, queue0: Array, inside: Dictionary = {}, limit: int = -1) -> Dictionary:
	var dist := dist0.duplicate()
	var queue: Array[int] = []
	for q in queue0:
		queue.append(int(q))
	var out: Dictionary = graph.spread(dist, queue, inside) if limit < 0 else graph.spread(dist, queue, inside, limit)
	return {"dist": _sorted(out), "same_obj": is_same(out, dist), "queue": Array(queue), "arg_dist": _sorted(dist), "raw": out, "q": queue}


## 二次续跑：拿上一次的字典与队列（已被改过）再调一次
func again(prev: Dictionary, inside: Dictionary = {}, limit: int = -1) -> Dictionary:
	var dist: Dictionary = prev.raw
	var queue: Array[int] = prev.q
	var out: Dictionary = graph.spread(dist, queue, inside) if limit < 0 else graph.spread(dist, queue, inside, limit)
	return {"dist": _sorted(out), "queue": Array(queue)}


## 独立账：按层构造
func own(dist0: Dictionary, queue0: Array, inside: Dictionary = {}, limit: int = -1) -> Dictionary:
	if not bool(cfg.on):
		return {}
	var cap := limit if limit >= 0 else (1 << 30)
	var out := {}
	var frozen := {}
	for k in dist0:
		if not queue0.has(k):
			frozen[int(k)] = int(dist0[k])
	for k in frozen:
		out[k] = frozen[k]
	var layer := {}
	for q in queue0:
		var d := int(dist0.get(q, 0))
		if not layer.has(int(q)) or d < int(layer[int(q)]):
			layer[int(q)] = d
	for k in layer:
		if not frozen.has(k):
			out[k] = layer[k]
	# 按距离从小到大逐层：一个点的最终值 = 能到它的（源初值 + 步数）最小
	var settled := {}
	while true:
		var best := -1
		for k in out:
			if settled.has(k) or frozen.has(k):
				continue
			if best < 0 or int(out[k]) < int(out[best]) or (int(out[k]) == int(out[best]) and k < best):
				best = k
		if best < 0:
			break
		settled[best] = true
		if int(out[best]) >= cap:
			continue
		for nb in _next(best):
			if not inside.is_empty() and not inside.has(nb):
				continue
			if frozen.has(nb) or settled.has(nb) or layer.has(nb):     # 源点的值是给定的，不被改小
				continue
			if not out.has(nb) or int(out[best]) + 1 < int(out[nb]):
				out[nb] = int(out[best]) + 1
	return {"dist": _sorted(out), "frozen": _sorted(frozen)}


func _next(id: int) -> Array:
	var out: Array = []
	for r in rows:
		if int(r[0]) == id and not out.has(int(r[1])):
			out.append(int(r[1]))
		elif int(r[1]) == id and not bool(r[2]) and not out.has(int(r[0])):
			out.append(int(r[0]))
	return out


## 宿主与独立账的差异点：{id: [宿主, 独立账]}
static func gap(h: Dictionary, o: Dictionary) -> Dictionary:
	var out := {}
	for k in h.keys() + o.keys():
		if h.get(k) != o.get(k):
			out[k] = [h.get(k), o.get(k)]
	return _sorted(out)


static func _sorted(d: Dictionary) -> Dictionary:
	var keys: Array = d.keys()
	keys.sort()
	var out := {}
	for k in keys:
		out[int(k)] = d[k]
	return out


## 真实调用处：一张真实环图上各调用的结果与独立账（全部按调用处的初值：起点都是 0、队列 = 起点）
static func real(seed_: int) -> Dictionary:
	var g: MapGraph = RingMapGenerator.new().generate(RingMapConfig.sample(5), seed_)
	var rows_: Array = []
	for e in g.edges:
		rows_.append([e.from_id, e.to_id, e.directed])
	var b := Mod508Bench.new()
	b.cfg = Mod508Keys.resolve({})
	b.graph = g
	b.rows = rows_
	var entry: int = g.entry_ids[0]
	var ex: Array = g.node_ids().filter(func(id: int) -> bool: return g.get_node(id).type == &"extract")
	var ex0 := {}
	for id in ex:
		ex0[id] = 0
	var en0 := {}
	for id in g.entry_ids:
		en0[id] = 0
	return {
		"distance_map": gap(_sorted(MapNavigator.distance_map(g, entry)), b.own({entry: 0}, [entry]).dist),
		"distances_to_type": gap(_sorted(MapNavigator.distances_to_type(g, &"extract")), b.own(ex0, ex).dist),
		"within_steps": gap(_sorted(MapNavigator.within_steps(g, entry, 3)), b.own({entry: 0}, [entry], {}, 3).dist),
		"reachable_from": gap(_sorted(MapGenerator.reachable_from(g, g.entry_ids)), b.own(en0, Array(g.entry_ids)).dist),
		"nodes": g.node_ids().size(), "extracts": ex.size(), "entries": g.entry_ids.size(),
	}
