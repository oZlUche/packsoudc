extends RefCounted

## 占星师「换命」的地图配对计算（04S4）。
## 只读，不修改图，不产生随机结果。主程序负责消耗次数、回滚、界面与锁定。

const COMMON_TYPES := [&"battle", &"search", &"rest", &"shop", &"event"]
const SPECIAL_CONTENT_KEYS := ["recharted", "outcome", "fixed", "resolved_type", "locked", "quest", "task"]
const SUPPLY_TYPES := [&"shop", &"rest"]

## 返回 {第一目标 id: [第二目标 id, ...]}，只有存在合法配对才非空。
## 第一目标：从 start 沿可通行方向不走传送，最短距离在 [1, reach] 内。
## 第二目标：从 start 可达即可，不从第一点算；普通未访节点。
static func pairs(graph: MapGraph, start: int, reach: int, excluded: Dictionary) -> Dictionary:
	if graph == null or not graph.has_node(start) or reach < 1:
		return {}
	var result := {}
	var first_dist := _distances(graph, start, reach)
	var reachable_from_start := _distances(graph, start, 1 << 30)
	for id in graph.node_ids():
		if id == start or not first_dist.has(id):
			continue
		var d := int(first_dist[id])
		if d < 1 or d > reach:
			continue
		if not _is_candidate(graph, id, excluded):
			continue
		var first_node := graph.get_node(id)
		var seconds: Array[int] = []
		for other_id in graph.node_ids():
			if other_id == start or other_id == id:
				continue
			if not reachable_from_start.has(other_id):
				continue
			var second_node := graph.get_node(other_id)
			if not _is_candidate(graph, other_id, excluded):
				continue
			if second_node.type == first_node.type:
				continue
			if second_node.tier != first_node.tier or second_node.danger != first_node.danger:
				continue
			seconds.append(other_id)
		if not seconds.is_empty():
			seconds.sort()
			result[id] = seconds
	return result

## 返回从 start 到 dest 的实际可达路径（含起终）。不可达返回空数组。
static func path(graph: MapGraph, start: int, dest: int) -> Array[int]:
	if graph == null or not graph.has_node(start) or not graph.has_node(dest):
		return []
	if start == dest:
		return [start]
	var parent := {}
	var queue: Array[int] = [start]
	var head := 0
	var seen := {start: true}
	while head < queue.size():
		var id := queue[head]
		head += 1
		for edge in graph.edges_of(id):
			if edge.is_portal() or not edge.passable_from(id):
				continue
			var to := edge.other(id)
			if seen.has(to):
				continue
			seen[to] = true
			parent[to] = id
			queue.append(to)
			if to == dest:
				var out: Array[int] = [dest]
				var cur := dest
				while cur != start:
					cur = int(parent[cur])
					out.append(cur)
				out.reverse()
				return out
	return []

static func _distances(graph: MapGraph, start: int, limit: int) -> Dictionary:
	var dist := {start: 0}
	var queue: Array[int] = [start]
	var head := 0
	while head < queue.size():
		var id := queue[head]
		head += 1
		if int(dist[id]) >= limit:
			continue
		for edge in graph.edges_of(id):
			if edge.is_portal() or not edge.passable_from(id):
				continue
			var to := edge.other(id)
			if not dist.has(to):
				dist[to] = int(dist[id]) + 1
				queue.append(to)
	return dist

static func _is_candidate(graph: MapGraph, id: int, excluded: Dictionary) -> bool:
	if excluded.has(id):
		return false
	var node := graph.get_node(id)
	if node == null:
		return false
	if node.state != MapNode.State.UNVISITED:
		return false
	if node.type not in COMMON_TYPES:
		return false
	for key in SPECIAL_CONTENT_KEYS:
		if node.content.has(key):
			return false
	if node.type in SUPPLY_TYPES:
		var count := 0
		for other_id in graph.node_ids():
			var other := graph.get_node(other_id)
			if other.type == node.type and _is_basic_candidate(graph, other_id, excluded):
				count += 1
		if count <= 1:
			return false
	return true

static func _is_basic_candidate(graph: MapGraph, id: int, excluded: Dictionary) -> bool:
	if excluded.has(id):
		return false
	var node := graph.get_node(id)
	if node == null:
		return false
	if node.state != MapNode.State.UNVISITED:
		return false
	if node.type not in COMMON_TYPES:
		return false
	for key in SPECIAL_CONTENT_KEYS:
		if node.content.has(key):
			return false
	return true
