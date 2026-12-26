extends RefCounted

const MAX_COST: int = 1 << 30
const MAX_EXPAND: int = 20000


static func plan(travel: MapTravel, kind: StringName, remaining: int, funds: int, delta: Callable, preferred: int = -1) -> Dictionary:
	if travel == null or travel.graph == null or not travel.graph.has_node(travel.current_id):
		return {}
	var graph: MapGraph = travel.graph
	var kind_str: String = String(kind)
	if kind_str != 'extract' and kind_str != 'core':
		return {}
	var target_type: StringName = StringName('extract') if kind_str == 'extract' else StringName('core')
	var targets: Array[int] = []
	for id in graph.node_ids():
		if id == travel.current_id:
			continue
		var node: MapNode = graph.get_node(id)
		if node.type == target_type:
			targets.append(id)
	if targets.is_empty():
		return {}
	var candidates: Array[Dictionary] = []
	for target in targets:
		var target_node: MapNode = graph.get_node(target)
		var fee: int = int(target_node.content.get('fee', 0))
		var shortfall: int = maxi(0, fee - funds) if funds >= 0 else 0
		var paths: Array[Dictionary] = _collect_paths(travel, travel.current_id, target, MAX_COST, 48, delta, remaining, target_node)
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


static func _collect_paths(travel: MapTravel, start: int, target: int, budget: int, max_paths: int, delta: Callable, remaining: int, target_node: MapNode) -> Array[Dictionary]:
	var graph: MapGraph = travel.graph
	var out: Array[Dictionary] = []
	var heap: Array[Dictionary] = []
	var bounds := _bounds(travel, target)
	if not bounds.has(start):
		return out
	heap.append({'estimate': 0, 'path': [start], 'visited': {start: true}, 'cost': 0, 'paid': travel.paid_steps, 'places': travel.new_places})
	var expansions: int = 0
	while not heap.is_empty() and out.size() < max_paths and expansions < MAX_EXPAND:
		var cur: Dictionary = heap.pop_back()
		var cur_path: Array = cur['path'] as Array
		var node: int = int(cur_path.back())
		if int(cur.estimate) > budget:
			break
		if node == target:
			var unvisited := _path_unvisited(graph, cur_path)
			if _arrival_feasible(travel, cur_path, int(cur['cost']), remaining, delta, target_node):
				budget = mini(budget, floori(float(cur.cost) * 1.3))
				out.append({'path': cur_path.duplicate(), 'cost': int(cur['cost']), 'unvisited': unvisited})
			else:
				break
			continue
		var cur_visited: Dictionary = cur['visited'] as Dictionary
		for next in _ordinary_neighbors(graph, node):
			if cur_visited.has(next):
				continue
			if _is_core_obstacle(graph, next, target):
				continue
			var intent: MoveIntent = MapNavigator.resolve_step(graph, node, next)
			if intent == null or intent.kind != MoveIntent.STEP:
				continue
			var quote: Dictionary = travel.quote(intent, int(cur['paid']), int(cur['places']), cur_visited, (travel.clock.total if travel.clock != null else 0) + int(cur['cost']), int(cur.get('cuts', 0)), int(cur.get('stars', 0)), cur_path.size() - 1, int(cur.get('backs', 0)))
			var actions: int = int(quote.get('actions', 0))
			var new_cost: int = int(cur['cost']) + actions
			if not bounds.has(next):
				continue
			var estimate := new_cost + int(bounds[next])
			if estimate > budget:
				continue
			var new_paid: int = int(quote.get('paid', 0))
			var new_visited: Dictionary = cur_visited.duplicate()
			new_visited[next] = true
			var new_path: Array = cur_path.duplicate()
			new_path.append(next)
			var entry := {'estimate': estimate, 'path': new_path, 'visited': new_visited, 'cost': new_cost, 'paid': new_paid, 'places': int(quote.get('new_places', 0)), 'cuts': int(cur.get('cuts', 0)) + int(quote.cut), 'stars': int(quote.stars), 'backs': int(quote.backs)}
			var slot := heap.bsearch_custom(entry, func(a: Dictionary, b: Dictionary) -> bool: return a.estimate > b.estimate)
			heap.insert(slot, entry)
		expansions += 1
	return out


# 反向计算到终点的下界，只按正向通行规则认边。有免费步时仅用可达性剪枝。

static func _bounds(travel: MapTravel, target: int) -> Dictionary:
	var graph := travel.graph
	var dist := {target: 0}
	var pending: Array[int] = [target]
	while not pending.is_empty():
		var node: int = pending.pop_back()
		for edge in graph.edges_of(node):
			var prev := edge.other(node)
			if prev != travel.current_id and _is_core_obstacle(graph, prev, target):
				continue
			var step := MapNavigator.resolve_step(graph, prev, node)
			if step == null or step.kind != MoveIntent.STEP:
				continue
			var cost := int(dist[node])
			if not travel.may_step_free():
				cost += travel.least_cost_of(step)
			if cost < int(dist.get(prev, MAX_COST)):
				dist[prev] = cost
				pending.append(prev)
	return dist


static func _ordinary_neighbors(graph: MapGraph, node: int) -> Array[int]:
	var out: Array[int] = []
	for next in graph.neighbors(node):
		var intent: MoveIntent = MapNavigator.resolve_step(graph, node, next)
		if intent != null and intent.kind == MoveIntent.STEP:
			out.append(next)
	out.sort()
	return out


static func _is_core_obstacle(graph: MapGraph, node: int, target: int) -> bool:
	if node == target:
		return false
	var n: MapNode = graph.get_node(node)
	return n != null and n.type == StringName('core')


static func _path_unvisited(graph: MapGraph, path: Array) -> int:
	var count: int = 0
	for i in range(1, path.size()):
		var node: MapNode = graph.get_node(int(path[i]))
		if node != null and node.state == MapNode.State.UNVISITED:
			count += 1
	return count


static func _arrival_feasible(travel: MapTravel, _path: Array, cost: int, remaining: int, delta: Callable, target_node: MapNode) -> bool:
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
		if close_at >= 0 and after <= close_at:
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
