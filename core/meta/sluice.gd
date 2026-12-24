## SLUICE-01 水闸所（docs/plans/2026-12-23-camp-facilities-2.md 第一节，地图协会 75 声望）：出发前花 40 金开一道闸，
## 图上多一条近路、淹掉一条旧路。
##
## 只在地图生成好以后改路，点和内容都不动。一道闸 = `{"open": [a, b], "flood": [c, d]}`（点号，小的在前）。
## 给哪两道只由那张图本身决定，所以同一张图反复看都一样，预览和进图后也一样。
class_name Sluice
extends RefCounted

const EFFECT := &"sluice"
const PRICE := 40
## 能开闸的图。废墟一圈一圈、山径只能往上、渡口隔着冰河，都不改
const CHAPTERS: Array[StringName] = [&"clockwork_hourglass", &"sunken_mine", &"tangled_wood"]
## 这一局开了哪道闸（[member RunState.module_inputs]）
const INPUT := &"sluice"
const COUNT := 2

## 近路两头原来隔几步
const NEAR := 3
const FAR := 5
## 开闸后去首领、去最近的撤离点，步数最多变多少
const DRIFT := 2
## 被淹的那段两头，绕过去至少几步（两步就等于没淹）
const DETOUR := 3
## 近路离别的点至少多远（一格 = 1），免得线从别的点上穿过去
const CLEAR := 0.3
## 林中空地没有格子，按画出来的位置算：这么远当一格
const GLADE_CELL := 100.0


static func has(meta: MetaState) -> bool:
	return AtlasPerks.has(meta, EFFECT)


## 这张图能不能开闸
static func fits(chapter: ChapterDef) -> bool:
	return chapter != null and CHAPTERS.has(chapter.id) and chapter.map_source != null and chapter.map_source.mode == MapSource.Mode.RANDOM


## 这张图的闸（最多 [constant COUNT] 道）。只读 [param graph]
static func gates(graph: MapGraph) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if graph == null or graph.entry_ids.is_empty():
		return out
	var roads := _roads(graph)     # 首领挡着路：隔几步、绕多远都按不穿过首领算
	var pairs := _pairs(graph, roads)
	# 先要两道不共用点的；小图凑不齐就许共用，再不行绕两步也算
	for rule: Array in [[true, DETOUR], [false, DETOUR], [false, 2]]:
		for pair: Array in pairs:
			var used := {}
			for gate in out if rule[0] else [] as Array[Dictionary]:
				for id in (gate["open"] as Array) + (gate["flood"] as Array):
					used[id] = true
			if used.has(pair[0]) or used.has(pair[1]):
				continue
			var flood := _flood_for(graph, roads, pair, used, rule[1])
			if flood.is_empty() or out.any(func(g: Dictionary) -> bool: return g["flood"] == flood or g["open"] == pair):
				continue
			out.append({"open": pair, "flood": flood})
			if out.size() >= COUNT:
				return out
	return out


## 开 [param gate]：直接改 [param graph] 的路。两头对不上返回 false、什么都不改
static func apply(graph: MapGraph, gate: Dictionary) -> bool:
	var open: Array = gate.get("open", [])
	var flood: Array = gate.get("flood", [])
	if graph == null or open.size() != 2 or flood.size() != 2:
		return false
	var old := graph.edge_between(int(flood[0]), int(flood[1]))
	if old == null or not graph.has_node(int(open[0])) or not graph.has_node(int(open[1])) or graph.edge_between(int(open[0]), int(open[1])) != null:
		return false
	graph.remove_edge(old)
	graph.connect_nodes(int(open[0]), int(open[1]), &"forward")
	return true


## 开了闸的那一份（原图不动）；开不成返回 null
static func opened(graph: MapGraph, gate: Dictionary) -> MapGraph:
	var out := MapGraph.from_dict(graph.to_dict())
	return out if apply(out, gate) else null


#region 挑闸
## 点号 → 走得过去的点号。[param through] = false：走到首领那里为止，不从那里穿过去
static func _roads(graph: MapGraph, through := false) -> Dictionary:
	var out := {}
	for id in graph.node_ids():
		out[id] = graph.neighbors(id) if through or graph.get_node(id).type != &"core" else [] as Array[int]
	return out


## 从 [param from] 走到每个点的步数。[param open] 当它通了，[param flood] 当它断了
static func _walk(roads: Dictionary, from: int, open: Array = [], flood: Array = []) -> Dictionary:
	var dist := {from: 0}
	var queue: Array[int] = [from]
	var head := 0
	while head < queue.size():
		var at := queue[head]
		head += 1
		var next: Array = roads[at]
		if open.has(at):
			next = next + [open[1] if open[0] == at else open[0]]
		for to: int in next:
			if not dist.has(to) and not (flood.has(at) and flood.has(to)):
				dist[to] = int(dist[at]) + 1
				queue.append(to)
	return dist


## 能修近路的两头，按这张图自己的随机顺序：普通点、原来隔 3～5 步、线不从别的点上过、两头的类型许挨着
static func _pairs(graph: MapGraph, roads: Dictionary) -> Array:
	var ends: Array[int] = []
	var seeds: Array[int] = []
	for id in graph.node_ids():
		var n := graph.get_node(id)
		seeds.append(n.content_seed)
		if not (n.type in [&"core", &"extract"] or n.layout.has("fixed") or graph.entry_ids.has(id)):
			ends.append(id)
	var apart: Array = (graph.layout_meta.get("type_rules", {}) as Dictionary).get("no_adjacent", [])
	var spots := _spots(graph)
	var out: Array = []
	for a in ends:
		var dist := _walk(roads, a)
		for b in ends:
			if b > a and int(dist.get(b, 0)) >= NEAR and int(dist[b]) <= FAR and _may_touch(graph, a, b, apart) and _clear_line(spots, a, b):
				out.append([a, b])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seeds, "sluice"])
	return MapRng.shuffled(out, rng)


static func _may_touch(graph: MapGraph, a: int, b: int, apart: Array) -> bool:
	var ta := String(graph.get_node(a).type)
	var tb := String(graph.get_node(b).type)
	for pair: Array in apart:
		if (String(pair[0]) == ta and String(pair[1]) == tb) or (String(pair[0]) == tb and String(pair[1]) == ta):
			return false
	return true


## 点号 → 位置（一格 = 1）
static func _spots(graph: MapGraph) -> Dictionary:
	var glade := graph.layout_kind == GladeMapGenerator.ID
	var out := GladeSpots.positions(graph) if glade else {}
	for id in graph.node_ids():
		var lay := graph.get_node(id).layout
		out[id] = out[id] / GLADE_CELL if glade else Vector2(float(lay.get("row", 0)), float(lay.get("col", 0)))
	return out


static func _clear_line(spots: Dictionary, a: int, b: int) -> bool:
	for id: int in spots:
		if id != a and id != b:
			var at: Vector2 = spots[id]
			if at.distance_to(Geometry2D.get_closest_point_to_segment(at, spots[a], spots[b])) < CLEAR:
				return false
	return true


## 修了 [param open] 以后淹哪一段：在两头原来的最短路上找，淹了以后仍然处处走得到、撤离点都不更远。没有合适的返回空
static func _flood_for(graph: MapGraph, roads: Dictionary, open: Array, used: Dictionary, detour: int) -> Array:
	var here := _walk(roads, open[0])
	var there := _walk(roads, open[1])
	var length := int(here[open[1]])
	for a: int in roads:
		for b: int in roads[a]:
			if int(here.get(a, FAR)) + 1 + int(there.get(b, FAR)) != length or used.has(a) or used.has(b):
				continue
			var edge := graph.edge_between(a, b)
			if edge.is_portal() or edge.directed or graph.get_node(b).type == &"core":
				continue
			var flood := [mini(a, b), maxi(a, b)]
			if int(_walk(roads, a, open, flood).get(b, 0)) >= detour and _fair(graph, roads, open, flood) and _fair(graph, _roads(graph, true), open, flood):
				return flood
	return []


## 从每个出生点走：处处走得到，每个撤离点都不比原来远，去首领和最近撤离点的步数变化不超过 [constant DRIFT]
static func _fair(graph: MapGraph, roads: Dictionary, open: Array, flood: Array) -> bool:
	for entry in graph.entry_ids:
		var was := _walk(roads, entry)
		var now := _walk(roads, entry, open, flood)
		if now.size() != was.size():
			return false
		var near_was := 1 << 30
		var near_now := 1 << 30
		for id in graph.goal_ids:
			if graph.get_node(id).type == &"core" and was.has(id) and absi(int(now[id]) - int(was[id])) > DRIFT:
				return false
		for id in exits(graph, entry):
			if not was.has(id):
				continue
			if int(now[id]) > int(was[id]):
				return false
			near_was = mini(near_was, int(was[id]))
			near_now = mini(near_now, int(now[id]))
		if near_was - near_now > DRIFT:
			return false
	return true


## 从 [param entry] 出发能用的撤离点：两头出生的图，出生那一头的会变成普通点
static func exits(graph: MapGraph, entry: int) -> Array[int]:
	var out: Array[int] = []
	var side := int(graph.get_node(entry).layout.get("row", 0)) if bool(graph.layout_meta.get("two_sided", false)) else -1
	for id in graph.node_ids():
		var n := graph.get_node(id)
		if n.type == &"extract" and int(n.layout.get("row", 0)) != side:
			out.append(id)
	return out
#endregion
