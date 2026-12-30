class_name InvertedLibrary
extends RefCounted

## Q84。只替换商队标志，原节点的事件和掉落不动。
static func offer(run: RunState, learned: bool) -> Dictionary:
	if run.chapter == null or run.chapter.id != &"free_mode" or run.difficulty == null or run.difficulty.intel_range > 0:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("library:%d" % run.run_seed)
	if rng.randi_range(0, 99) >= 15:
		return {}
	var stop: MapNode = null
	var adj := {}
	var sites: Array[int] = []
	var exits: Array[int] = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.content.has("eve"):
			return {}
		if n.content.has("caravan_until"):
			if stop != null or not CaravanStop.ordinary(n):
				return {}
			stop = n
		if n.type == &"extract" and PaidExtracts.fee_of(n) == 0 and not run.hooks.extract_closed(n):
			exits.append(id)
		if _ordinary(n) and not n.is_visited() and id not in run.map.entry_ids and id not in run.map.goal_ids:
			sites.append(id)
	if stop == null or sites.size() < 5:
		return {}
	var pool := _materials(run)
	if pool.size() < 2:
		return {}
	for id in run.map.node_ids():
		adj[id] = {}
		if run.map.get_node(id).type == &"extract":
			continue
		for to in MapNavigator.available_moves(run.map, id):
			if run.map.get_node(to).type in [&"core", &"elite"]:
				continue
			var step := MapNavigator.resolve_step(run.map, id, to)
			if step != null and step.action_cost >= 0:
				adj[id][to] = step.action_cost * maxi(1, run.travel.action_cost_mult)
	var cd := CountdownModule.of(run)
	for exit_id in exits:
		var budget := 100000
		if cd != null and cd.has_countdown():
			var deadline := cd.limit() - maxi(0, PaidExtracts.closes_at(run.map.get_node(exit_id)))
			budget = cd.left()
			while budget > 0 and cd.spent_at(run.travel.clock.total + budget) >= deadline:
				budget -= 1
		var route := layout(adj, run.travel.current_id, sites, [exit_id], budget)
		if not route.is_empty():
			var left: String = pool.pop_at(rng.randi_range(0, pool.size() - 1))
			stop.content.erase("caravan_until")
			return {"nodes":route, "items":[left, pool[rng.randi_range(0, pool.size() - 1)]],
				"stage":1 if learned else 0, "side":-1}
	return {}


static func _ordinary(n: MapNode) -> bool:
	if NodeEvents.effective_type(n) != n.type:
		return false
	if n.type == &"shop":
		return n.content.is_empty()
	if n.type not in [&"search", &"rest"]:
		return false
	for key in n.content:
		if key not in ["event", "search_kind", "resource_kinds", "caravan_until"]:
			return false
	return n.content.get("event", "") in ["", String(n.type) + "_default"]


static func _materials(run: RunState) -> Array:
	var out := []
	if run.events.rules != null and run.events.rules.search != null and run.items != null:
		for id in SearchSession.candidates(run.events.rules.search, run.items, 1):
			if DisasterEve.allowed(id) and String(id) not in out:
				out.append(String(id))
	return out


static func read(run: RunState, raw: Variant) -> Dictionary:
	if run.chapter == null or run.chapter.id != &"free_mode" or run.map == null:
		return {}
	var eligible := []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.content.has("eve") or n.content.has("caravan_until"):
			return {}
		if n.type in [&"search", &"rest", &"shop"] and id not in run.map.entry_ids and id not in run.map.goal_ids:
			eligible.append(id)
	var state := restore(raw, eligible, _materials(run))
	# 锁定到交付同步完成，中间态不会落盘。已发现的入口必须实际完成过。
	if state.is_empty() or state.stage == 3:
		return {}
	if state.stage >= 2 and not run.map.get_node(state.nodes[1]).is_visited():
		return {}
	if state.stage == 4 and not run.map.get_node(state.nodes[2 + state.side]).is_visited():
		return {}
	return state


static func _whole(x: Variant, lo: int, hi: int) -> bool:
	return (x is int or x is float) and x >= lo and x <= hi and int(x) == x


static func restore(raw: Variant, eligible: Array, materials: Array) -> Dictionary:
	if not raw is Dictionary or not raw.get("nodes") is Array or not raw.get("items") is Array:
		return {}
	if raw.nodes.size() != 5 or raw.items.size() != 2:
		return {}
	var nodes: Array[int] = []
	for x in raw.nodes:
		if not _whole(x, 0, 2147483647) or int(x) in nodes or int(x) not in eligible:
			return {}
		nodes.append(int(x))
	for item in raw.items:
		if not item is String or item.is_empty() or item not in materials:
			return {}
	if raw.items[0] == raw.items[1] or not _whole(raw.get("stage"), 0, 4) or not _whole(raw.get("side"), -1, 1):
		return {}
	if (raw.stage < 3) != (raw.side == -1):
		return {}
	return {"nodes":nodes, "items":raw.items.duplicate(), "stage":int(raw.stage), "side":int(raw.side)}


## 0 找断墙，1 认出入口，2 已发现，3 选定书架，4 已交付。
static func settle(state: Dictionary, id: int) -> void:
	var nodes: Array = state["nodes"]
	var stage: int = state["stage"]
	if stage == 0:
		if id == nodes[0]:
			state["stage"] = 1
	elif stage == 1:
		if id == nodes[1]:
			state["stage"] = 2
	elif stage == 2:
		if id == nodes[2]:
			state["side"] = 0
			state["stage"] = 3
		elif id == nodes[3]:
			state["side"] = 1
			state["stage"] = 3


static func reward(state: Dictionary) -> String:
	if state["stage"] != 3:
		return ""
	var side: int = state["side"]
	var items: Array = state["items"]
	return items[side] as String


## Planned "Inverted Library" layout: `[clue, entry, leftShelf, rightShelf, join]`
##
## Proves, using Dijkstra checks and a bounded path search:
## - Both routes `start -> clue -> entry -> shelf -> join -> exit` fit the budget.
## - The prefix never passes a later site.
## - Each branch (entry -> shelf -> join) is a simple path. It never touches the opposite
##   shelf, never reaches join early and never re-enters entry.
## - The suffix (join -> exit) avoids both shelves.
## - A bypass `start -> exit` that avoids all five sites fits the budget.
## - A direct `start -> entry` route (avoiding the other sites) plus either branch fits the budget.
## It is a heuristic, so false negatives are possible. Work is capped by the constants below.

const INF_COST: int = 1 << 60
const MAX_DEPTH: int = 14        ## Max vertices in one branch path.
const MAX_PATHS: int = 48        ## Branch paths kept per (entry, join) pair.
const MAX_STEPS: int = 4000      ## DFS expansions per (entry, join) pair.
const MAX_OPTS: int = 64         ## (shelf, path) options per pair.
const MAX_TRIALS: int = 4000     ## Global cap on full layout checks.


## Returns `[clue, entry, leftShelf, rightShelf, join]`, or `[]` if nothing is found.
static func layout(adj: Dictionary, start: int, candidates: Array[int], exits: Array[int], budget: int) -> Array:
	var sites: Array[int] = []
	for c: int in candidates:
		if c != start and not exits.has(c) and not sites.has(c):
			sites.append(c)
	var site_set: Dictionary = {}
	for s: int in sites:
		site_set[s] = true
	var cache: Dictionary = {}
	var trials: int = 0

	for e: int in sites:
		for j: int in sites:
			if j == e:
				continue
			var opts: Array = _shelf_options(_enum_paths(adj, e, j, budget), site_set, j)
			for ia: int in opts.size():
				for ib: int in range(ia + 1, opts.size()):
					var a: Dictionary = opts[ia]
					var b: Dictionary = opts[ib]
					var l: int = a["shelf"]
					var r: int = b["shelf"]
					var a_nodes: Dictionary = a["nodes"]
					var b_nodes: Dictionary = b["nodes"]
					if l == r or a_nodes.has(r) or b_nodes.has(l):
						continue
					var shelves: Array[int] = [l, r]
					var suffix: int = _min_to(_dist(adj, j, shelves, budget, cache), exits)
					var a_cost: int = a["cost"]
					var b_cost: int = b["cost"]
					var branch: int = maxi(a_cost, b_cost) + suffix
					if suffix >= INF_COST or branch > budget:
						continue
					for c: int in sites:
						if c == e or c == j or c == l or c == r:
							continue
						trials += 1
						if trials > MAX_TRIALS:
							return []
						if _fits(adj, start, c, e, l, r, j, exits, branch, budget, cache):
							return [c, e, l, r, j]
	return []


## Checks the prefix, direct-entry and bypass requirements for one concrete site choice.
## `branch` is the worse branch cost plus the suffix cost.
static func _fits(adj: Dictionary, start: int, c: int, e: int, l: int, r: int, j: int,
		exits: Array[int], branch: int, budget: int, cache: Dictionary) -> bool:
	var to_clue_block: Array[int] = [e, l, r, j]
	var d1: int = int(_dist(adj, start, to_clue_block, budget, cache).get(c, INF_COST))
	if d1 + branch > budget:
		return false
	var to_entry_block: Array[int] = [l, r, j]
	var d2: int = int(_dist(adj, c, to_entry_block, budget, cache).get(e, INF_COST))
	if d1 + d2 + branch > budget:
		return false
	var direct_block: Array[int] = [c, l, r, j]
	var d0: int = int(_dist(adj, start, direct_block, budget, cache).get(e, INF_COST))
	if d0 + branch > budget:
		return false
	var all_sites: Array[int] = [c, e, l, r, j]
	return _min_to(_dist(adj, start, all_sites, budget, cache), exits) <= budget


## Expands branch paths into one option per candidate shelf on each path.
## Each option is a Dictionary: `{shelf, nodes (as a set), cost}`.
static func _shelf_options(paths: Array, site_set: Dictionary, j: int) -> Array:
	var opts: Array = []
	for p: Dictionary in paths:
		var nodes: Array[int] = p["nodes"]
		var node_set: Dictionary = {}
		for v: int in nodes:
			node_set[v] = true
		for i: int in range(1, nodes.size()):
			var v: int = nodes[i]
			if site_set.has(v) and v != j:
				opts.append({"shelf": v, "nodes": node_set, "cost": p["cost"]})
				if opts.size() >= MAX_OPTS:
					return opts
	return opts


## Lists bounded simple paths from `e` to `j`, ending as soon as `j` is reached.
## Each path is a Dictionary: `{nodes: Array[int] (e plus internals), cost}`.
static func _enum_paths(adj: Dictionary, e: int, j: int, budget: int) -> Array:
	var out: Array = []
	var path: Array[int] = [e]
	var on_path: Dictionary = {e: true}
	var steps: Array[int] = [0]
	_dfs(adj, e, j, 0, budget, path, on_path, out, steps)
	return out


## Recursive depth-first search used by `_enum_paths`.
## `steps` is a one-element array so the expansion counter is shared across calls.
static func _dfs(adj: Dictionary, node: int, j: int, cost: int, budget: int,
		path: Array[int], on_path: Dictionary, out: Array, steps: Array[int]) -> void:
	if out.size() >= MAX_PATHS or steps[0] >= MAX_STEPS:
		return
	steps[0] += 1
	var nbrs: Dictionary = adj.get(node, {})
	for nb: int in nbrs:
		var nc: int = cost + int(nbrs[nb])
		if nc > budget or on_path.has(nb):
			continue
		if nb == j:
			if path.size() >= 2:
				out.append({"nodes": path.duplicate(), "cost": nc})
			continue
		if path.size() >= MAX_DEPTH:
			continue
		path.append(nb)
		on_path[nb] = true
		_dfs(adj, nb, j, nc, budget, path, on_path, out, steps)
		path.pop_back()
		on_path.erase(nb)


## Cached Dijkstra from `src` that never enters `blocked` and prunes costs above `budget`.
## Returns a Dictionary mapping each reached vertex to its distance.
static func _dist(adj: Dictionary, src: int, blocked: Array[int], budget: int, cache: Dictionary) -> Dictionary:
	var sorted: Array[int] = blocked.duplicate()
	sorted.sort()
	var key: String = "%d|%s" % [src, str(sorted)]
	if cache.has(key):
		return cache[key]
	var block: Dictionary = {}
	for b: int in blocked:
		block[b] = true
	var dist: Dictionary = {src: 0}
	var open: Dictionary = {src: 0}
	while not open.is_empty():
		var u: int = -1
		var best: int = INF_COST
		for k: int in open:
			var d: int = open[k]
			if d < best:
				best = d
				u = k
		open.erase(u)
		var nbrs: Dictionary = adj.get(u, {})
		for nb: int in nbrs:
			if block.has(nb):
				continue
			var nd: int = best + int(nbrs[nb])
			if nd <= budget and nd < int(dist.get(nb, INF_COST)):
				dist[nb] = nd
				open[nb] = nd
	cache[key] = dist
	return dist


## Smallest distance to any target, or `INF_COST` if none is reachable.
static func _min_to(dist: Dictionary, targets: Array[int]) -> int:
	var best: int = INF_COST
	for t: int in targets:
		best = mini(best, int(dist.get(t, INF_COST)))
	return best
