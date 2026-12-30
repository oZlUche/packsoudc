extends RefCounted

const Roads := preload("res://core/run/guide_roads.gd")
const MAX_COST: int = 1 << 30
const MAX_EXPAND: int = 20000


static func plan(travel: MapTravel, kind: StringName, remaining: int, funds: int, delta: Callable, preferred: int = -1, roads: Roads = null, given: int = 0, shut: int = -1) -> Dictionary:
	if travel == null or travel.graph == null or not travel.graph.has_node(travel.current_id):
		return {}
	var graph: MapGraph = travel.graph
	var kind_str: String = String(kind)
	if kind_str != 'extract' and kind_str != 'core':
		return {}
	var target_type: StringName = StringName('extract') if kind_str == 'extract' else StringName('core')
	var targets: Array[int] = []
	for id in graph.node_ids():
		if id == travel.current_id or id == shut:     # 关了的撤离点不再当终点
			continue
		var node: MapNode = graph.get_node(id)
		if node.type == target_type:
			targets.append(id)
	if targets.is_empty():
		return {}
	var candidates: Array[Dictionary] = []
	if roads == null:
		roads = Roads.new(travel)
	for target in targets:
		var target_node: MapNode = graph.get_node(target)
		var fee: int = int(target_node.content.get('fee', 0))
		var shortfall: int = maxi(0, fee - funds) if funds >= 0 else 0
		var paths: Array[Dictionary] = _collect_paths(travel, target, 48, delta, remaining, target_node, roads, given)
		for p in paths:
			var cand: Dictionary = p.duplicate()
			cand['fee'] = fee
			cand['kind'] = kind_str
			cand['target'] = target
			cand['fee_shortfall'] = shortfall
			candidates.append(cand)
	if candidates.is_empty():
		return {}
	var affordable: Array[Dictionary] = []
	for cand in candidates:
		if int(cand.get('fee_shortfall', 0)) == 0:
			affordable.append(cand)
	var pool: Array[Dictionary] = affordable if not affordable.is_empty() else candidates
	# 关门或付不起的近路不能挤掉仍可使用的远路。被迫重排优先原终点。
	var same: Array[Dictionary] = []
	for route in pool:
		if route.target == preferred:
			same.append(route)
	if not same.is_empty():
		pool = same
	var minimum := MAX_COST
	for route in pool:
		minimum = mini(minimum, int(route.cost))
	pool = pool.filter(func(route: Dictionary) -> bool: return int(route.cost) * 10 <= minimum * 13)
	_sort_candidates(pool)
	return _public_route(pool[0])


static func _public_route(best: Dictionary) -> Dictionary:
	var result := {
		'path': (best.get('path', []) as Array).duplicate(),
		'fee': int(best.get('fee', 0)),
		'cost': int(best.get('cost', 0)),
		'kind': String(best.get('kind', '')),
		'target': int(best.get('target', -1)),
	}
	var shortfall: int = int(best.get('fee_shortfall', 0))
	if shortfall > 0:
		result['fee_shortfall'] = shortfall
	return result


## 从现在脚下到 [param target] 最省的几条路，花费不超过最省那条的 1.3 倍，照花费从少到多。
## 先只找最省的一条定下预算，再正式找；[param roads] 是几个终点共用的路网
static func _collect_paths(travel: MapTravel, target: int, max_paths: int, delta: Callable, remaining: int, target_node: MapNode, roads: Roads = null, given: int = 0) -> Array[Dictionary]:
	if roads == null:
		roads = Roads.new(travel)
	var lead := roads.lead(target)
	if lead[0] >= Roads.FAR:
		return []
	var best := _walk(roads, target, MAX_COST, lead, lead, 1)
	if best.is_empty() or not _arrival_feasible(travel, best[0]['path'], int(best[0]['cost']), remaining, delta, target_node, given):
		return []
	var out: Array[Dictionary] = []
	for found in _walk(roads, target, floori(float(best[0]['cost']) * 1.3), lead, _ranks(travel, roads, target), max_paths):
		if not _arrival_feasible(travel, found['path'], int(found['cost']), remaining, delta, target_node, given):
			break
		found['unvisited'] = _path_unvisited(travel.graph, found['path'])
		out.append(found)
	return out


## 一条条往外走，先走「已花 + [param rank]」少的，同样多的先到先走。[param lead] = 至少还要花几点，超出预算的不走
static func _walk(roads: Roads, target: int, budget: int, lead: PackedInt32Array, rank: PackedInt32Array, max_paths: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var queues := {rank[0]: [[PackedInt32Array([roads.nodes[0]]), 0, 0]]}
	var now := rank[0]
	var expansions := 0
	while not queues.is_empty() and expansions < MAX_EXPAND:
		if not queues.has(now):
			now = int(queues.keys().min())
		var queue: Array = queues[now]
		for cur: Array in queue:     # 走着走着同一档又添了，接着往后轮
			var path: PackedInt32Array = cur[0]
			var at: int = cur[1]
			var spent: int = cur[2]
			if roads.nodes[at] == target:
				out.append({'path': Array(path), 'cost': spent})
				if out.size() >= max_paths:
					return out
				continue
			for way: Array in roads.ways[at]:
				var to: int = way[1]
				if lead[to] >= Roads.FAR or path.has(way[0]) or roads.blocks(way[0], target):
					continue
				var sum := spent + roads.cost_of(at, way, spent)
				if sum + lead[to] > budget:
					continue
				var further := path.duplicate()
				further.append(way[0])
				var key := sum + rank[to]
				if not queues.has(key):
					queues[key] = []
				queues[key].append([further, to, sum])
			expansions += 1
			if expansions >= MAX_EXPAND:
				break
		queues.erase(now)
	return out


## 先走哪条：没有免费步时加上照现在的收法到终点还要几点，有免费步时只看已经花的。
## 48 条满了就停，所以这个先后会影响指哪条路，不能拿 lead 代替
static func _ranks(travel: MapTravel, roads: Roads, target: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(roads.nodes.size())
	if travel.may_step_free():
		return out
	var dist := {target: 0}
	var back := {}
	for node in travel.graph.node_ids():
		for intent: MoveIntent in roads.steps_from(node):
			if not back.has(intent.to_id):
				back[intent.to_id] = []
			back[intent.to_id].append([node, roads.least_cost_of(intent)])
	var pending: Array[int] = [target]
	while not pending.is_empty():
		var node: int = pending.pop_front()
		for road: Array in back.get(node, []):
			if road[0] != travel.current_id and roads.blocks(road[0], target):
				continue
			var cost := int(dist[node]) + int(road[1])
			if cost < int(dist.get(road[0], MAX_COST)):
				dist[road[0]] = cost
				pending.append(road[0])
	for i in out.size():
		out[i] = int(dist.get(roads.nodes[i], MAX_COST))
	return out


static func _path_unvisited(graph: MapGraph, path: Array) -> int:
	var count: int = 0
	for i in range(1, path.size()):
		var node: MapNode = graph.get_node(int(path[i]))
		if node != null and node.state == MapNode.State.UNVISITED:
			count += 1
	return count


static func _arrival_feasible(travel: MapTravel, _path: Array, cost: int, remaining: int, delta: Callable, target_node: MapNode, given: int = 0) -> bool:
	if remaining < 0:
		return true
	var start_total: int = 0
	if travel.clock != null:
		start_total = int(travel.clock.total)
	var end_total: int = start_total + cost
	var consumed: int = cost
	if delta.is_valid():
		consumed = int(delta.call(start_total, end_total))
	var after: int = remaining - consumed
	if after <= 0:
		return false
	if target_node != null and target_node.type == StringName('extract'):
		var close_at: int = PaidExtracts.closes_at(target_node)
		if close_at >= 0 and after <= close_at + given:     # 半路多给的钟不推迟关门
			return false
	return true


static func select_route(state: Dictionary, plan_data: Dictionary) -> bool:
	if plan_data.is_empty() or not plan_data.has('path'):
		return false
	var path_raw: Variant = plan_data.get('path', [])
	if not path_raw is Array:
		return false
	var path: Array = path_raw as Array
	if path.size() < 2:
		return false
	if bool(state.get('locked', false)):
		return false
	var old_stars: int = int(state.get('stars', 0))
	state.clear()
	state['v'] = 1
	state['kind'] = String(plan_data.get('kind', ''))
	state['target'] = int(plan_data.get('target', -1))
	state['path'] = path.duplicate()
	state['fee'] = int(plan_data.get('fee', 0))
	state['cost'] = int(plan_data.get('cost', 0))
	state['lit'] = 0
	state['stars'] = old_stars
	state['locked'] = false
	state['deviation'] = false
	state['pos'] = int(path[0])
	state['arrived'] = false
	return true


static func arrive(state: Dictionary, intent: MoveIntent) -> Dictionary:
	if state.is_empty() or not state.has('path') or intent == null:
		return {}
	var path: Array = state['path'] as Array
	if path.size() < 2:
		return {}
	var to: int = intent.to_id
	var from: int = intent.from_id
	state['pos'] = to
	var lit: int = int(state.get('lit', 0))
	var stars: int = int(state.get('stars', 0))
	var gained: int = 0
	var deviation: bool = bool(state.get('deviation', false))
	var reached: bool = false
	var milestone: int = 0
	if intent.kind == MoveIntent.STEP and lit + 1 < path.size() and not bool(state.get('arrived', false)):
		var expected_from: int = int(path[lit])
		var expected_to: int = int(path[lit + 1])
		if to == expected_to and from == expected_from:
			lit += 1
			stars += 1
			gained = 1
			if stars == 3 or stars == 6:
				milestone = stars
			deviation = false
			state['lit'] = lit
			state['stars'] = stars
			state['locked'] = true
			state['deviation'] = false
			if lit == path.size() - 1:
				reached = true
				state['arrived'] = true
		elif to == expected_from:
			state['deviation'] = false
			deviation = false
		else:
			state['deviation'] = true
			deviation = true
	elif intent.kind == MoveIntent.TELEPORT:
		state['deviation'] = true
		deviation = true
	elif intent.kind == MoveIntent.STEP:
		deviation = to != int(path.back())
		state['deviation'] = deviation
	var lit_after: int = int(state.get('lit', 0))
	var break_node: int = int(path[lit_after]) if lit_after < path.size() else int(path.back())
	var next_node: int = -1
	if lit_after + 1 < path.size():
		next_node = int(path[lit_after + 1])
	return {
		'gained': gained,
		'stars': int(state.get('stars', 0)),
		'total_stars': int(state.get('stars', 0)),
		'target': int(state.get('target', -1)),
		'lit': lit_after,
		'lock': bool(state.get('locked', false)),
		'locked': bool(state.get('locked', false)),
		'reached': reached,
		'deviation': deviation,
		'milestone': milestone,
		'next': next_node,
		'break': break_node,
	}


static func hint(state: Dictionary) -> String:
	if state.is_empty() or not state.has('path'):
		return UiText.t("role.road_none")
	var path: Array = state['path'] as Array
	if path.size() < 2:
		return UiText.t("role.road_broken")
	var lit: int = int(state.get('lit', 0))
	var stars: int = int(state.get('stars', 0))
	var break_node: int = int(path[lit]) if lit < path.size() else int(path.back())
	var kind: String = String(state.get('kind', ''))
	var kind_name: String = UiText.t("role.guide_core" if kind == "core" else "role.guide_home")
	var locked: bool = bool(state.get('locked', false))
	var prefix: String = '' if locked else UiText.t("role.road_free")
	var pos: int = int(state.get('pos', break_node))
	if lit + 1 < path.size():
		var next_node: int = int(path[lit + 1])
		if pos == break_node:
			return UiText.t("role.road_on") % [prefix, next_node, break_node, stars, kind_name]
		return UiText.t("role.road_off") % [break_node, next_node, stars, kind_name]
	if state.get('deviation', false):
		return UiText.t("role.road_left") % break_node
	return UiText.t("role.road_end") % [break_node, stars, kind_name]


static func _sort_candidates(cands: Array) -> void:
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ashort: int = int(a.get('fee_shortfall', 0))
		var bshort: int = int(b.get('fee_shortfall', 0))
		if ashort != bshort:
			return ashort < bshort
		var au: int = int(a['unvisited'])
		var bu: int = int(b['unvisited'])
		if au != bu:
			return au > bu
		var ac: int = int(a['cost'])
		var bc: int = int(b['cost'])
		if ac != bc:
			return ac < bc
		var ap: Array = a['path']
		var bp: Array = b['path']
		for i in mini(ap.size(), bp.size()):
			var an: int = int(ap[i])
			var bn: int = int(bp[i])
			if an != bn:
				return an < bn
		return ap.size() < bp.size()
	)
