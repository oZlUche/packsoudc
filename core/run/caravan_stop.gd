class_name CaravanStop
extends RefCounted

## Q39 首轮试测。只用行动钟，停靠点和绝对期限随节点保存。
const GRACE := 2


static func ordinary(node: MapNode) -> bool:
	return node.type == &"rest" and NodeEvents.effective_type(node) == &"rest" \
		and node.content.get("event", "") in ["", "rest_default"] and not node.content.has(ShopSession.FIXED_KEY) and not node.content.has(WagonModule.KEY)


static func register(run: RunState) -> void:
	if run.chapter == null or run.chapter.id not in [&"free_mode", &"clockwork_hourglass"]:
		return
	var stops: Array[int] = []
	var exits: Array[int] = []
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if node.content.has("caravan_until"):
			return
		if node.type == &"extract" and NodeEvents.effective_type(node) == &"extract" and PaidExtracts.fee_of(node) == 0:
			exits.append(id)
		elif ordinary(node) and not node.is_visited() and (node.content.is_empty() or node.content.keys() == ["event"]):
			stops.append(id)
	var picked := choose(run.travel, stops, exits, hash("caravan:%d" % run.run_seed))
	if not picked.is_empty():
		var cd := CountdownModule.of(run)
		if cd != null and cd.has_countdown() and cd.spent_at(run.travel.clock.total + int(picked.cost)) >= cd.limit():
			return
		run.map.get_node(picked.id).content["caravan_until"] = run.travel.clock.total + picked.cost + GRACE


static func choose(travel: MapTravel, candidates: Array[int], exits: Array[int], seed_value: int) -> Dictionary:
	if travel == null or travel.graph == null:
		return {}
	var graph: MapGraph = travel.graph
	var start_id: int = travel.current_id
	if not graph.has_node(start_id):
		return {}
	var cost_mult: int = maxi(1, travel.action_cost_mult)
	var exits_set: Dictionary = {}
	for e in exits:
		if graph.has_node(e):
			exits_set[e] = true
	if exits_set.is_empty():
		return {}
	var candidate_set: Dictionary = {}
	for c in candidates:
		if graph.has_node(c) and not candidate_set.has(c):
			candidate_set[c] = true
	var eligible: Array[Dictionary] = []
	for candidate: int in candidate_set.keys():
		if candidate == start_id or exits_set.has(candidate):
			continue
		var raw_cost: int = _cost_to_stop(graph, start_id, candidate, exits_set)
		if raw_cost < 0:
			continue
		var final_cost: int = raw_cost * cost_mult
		if _can_bypass(graph, start_id, candidate, exits_set):
			eligible.append({"id": candidate, "cost": final_cost})
	if eligible.is_empty():
		return {}
	eligible.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["id"] < b["id"])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var picked_index: int = rng.randi_range(0, eligible.size() - 1)
	return eligible[picked_index]


static func _cost_to_stop(graph: MapGraph, start_id: int, target_id: int, forbidden_nodes: Dictionary) -> int:
	var dist: Dictionary = {}
	dist[start_id] = 0
	var pq: Array = [[0, start_id]]
	while pq.size() > 0:
		var min_idx: int = 0
		for i in range(pq.size()):
			if pq[i][0] < pq[min_idx][0]:
				min_idx = i
		var item: Array = pq.pop_at(min_idx)
		var cost: int = item[0]
		var u: int = item[1]
		if u == target_id:
			return cost
		if dist.has(u) and dist[u] < cost:
			continue
		var moves: Array[int] = MapNavigator.available_moves(graph, u)
		for v: int in moves:
			if forbidden_nodes.has(v) or graph.get_node(v).type in [&"core", &"extract"]:
				continue
			var intent = MapNavigator.resolve_step(graph, u, v)
			if intent == null or intent.action_cost < 0:
				continue
			var step_cost: int = intent.action_cost
			var new_cost: int = cost + step_cost
			if not dist.has(v) or new_cost < dist[v]:
				dist[v] = new_cost
				pq.append([new_cost, v])
	return -1


static func _can_bypass(graph: MapGraph, start_id: int, avoid_id: int, exits: Dictionary) -> bool:
	if exits.has(start_id):
		return true
	var visited: Dictionary = {}
	var queue: Array[int] = [start_id]
	visited[start_id] = true
	while queue.size() > 0:
		var u: int = queue.pop_front()
		var moves: Array[int] = MapNavigator.available_moves(graph, u)
		for v: int in moves:
			if v == avoid_id:
				continue
			if exits.has(v):
				return true
			if not visited.has(v) and graph.get_node(v).type not in [&"core", &"extract"]:
				visited[v] = true
				queue.append(v)
	return false


static func remaining(node: MapNode, travel: MapTravel) -> int:
	if node == null or travel == null:
		return 0
	if travel.clock == null or travel.graph == null:
		return 0
	var node_id: int = node.id
	if not travel.graph.has_node(node_id):
		return 0
	var live: MapNode = travel.graph.get_node(node_id)
	if live == null or live != node:
		return 0
	return time_left(node, travel.clock)


static func time_left(node: MapNode, clock: ActionClock) -> int:
	var content: Dictionary = node.content
	if not content.has("caravan_until"):
		return 0
	var raw: Variant = content["caravan_until"]
	var deadline: int = 0
	var raw_type: int = typeof(raw)
	if raw_type == TYPE_INT:
		deadline = raw as int
	elif raw_type == TYPE_FLOAT:
		var f: float = raw as float
		if is_nan(f) or is_inf(f):
			return 0
		if f != floorf(f):
			return 0
		if f < 0.0 or f > 9.0e18:
			return 0
		deadline = int(f)
	else:
		return 0
	if deadline < 0:
		return 0
	var now: int = clock.total
	if now < 0:
		return 0
	if deadline <= now:
		return 0
	return deadline - now


static func can_trade(ev: NodeEvents, node: MapNode) -> bool:
	if ev == null or node == null:
		return false
	if ev.over:
		return false
	var travel: MapTravel = ev.travel
	if travel == null:
		return false
	if ev.economy == null or ev.items == null or ev.wallet == null:
		return false
	var graph: MapGraph = ev.graph
	if graph == null or travel.graph == null:
		return false
	if travel.graph != graph:
		return false
	if travel.clock == null:
		return false
	if travel.is_holding():
		return false
	if travel.current_id != node.id or not ordinary(node):
		return false
	if not ev.pending.is_empty() or not ev.held_option.is_empty():
		return false
	if not ev.pending_battle.is_empty() or not ev.pending_ransom.is_empty():
		return false
	if ev.current_search != null or ev.current_shop != null:
		return false
	return remaining(node, travel) > 0
