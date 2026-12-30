class_name SupplyRace
extends RefCounted

## 466：废墟进阶三的事件；契约局里「猎手」至少 1 级就能出现，旧的进阶三存档照旧
static func eligible(r: RunState) -> bool:
	if r.difficulty_id == &"ascension_3":
		return true
	if r.difficulty_id != Pact.ID:
		return false
	var d := r.difficulty if r.difficulty != null else r.difficulty_from_snapshot()     # 读档时定义还没接上，看规则快照
	return d != null and int(d.pact.get("hunter", 0)) >= 1


static func offer(r: RunState) -> Dictionary:
	if r.chapter == null or r.chapter.id != &"free_mode" or r.difficulty == null or not eligible(r):
		return {}
	if not r.library.is_empty() or r.hunters == null or r.hunters.has_spawned:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("supply:%d" % r.run_seed)
	if rng.randi_range(0,99) >= 45:
		return {}
	var stop: MapNode = null
	var adj := {}
	var exits := []
	var homes := []
	var start := r.travel.current_id
	for id in r.map.node_ids():
		var n := r.map.get_node(id)
		if n.content.has("eve"):
			return {}
		if n.content.has("caravan_until"):
			if stop != null or not CaravanStop.ordinary(n):
				return {}
			stop = n
		adj[id] = {}
		if n.type == &"extract":
			if PaidExtracts.fee_of(n) == 0 and not r.hooks.extract_closed(n):
				exits.append(id)
			continue
		if n.type in [&"core",&"elite"]:
			continue
		if r.hunters.metric.distance(id,start) >= r.hunters.config.spawn_min_distance + 1:
			homes.append(id)
		for to in MapNavigator.available_moves(r.map,id):
			var step := MapNavigator.resolve_step(r.map,id,to)
			if step != null and step.action_cost > 0 and to in r.map.neighbors(id):
				adj[id][to] = step.action_cost * maxi(1,r.travel.action_cost_mult)
	if stop == null:
		return {}
	var pool := InvertedLibrary._materials(r).filter(func(k): return r.items.get_def(StringName(k)).rarity in [0,1])
	if pool.is_empty():
		return {}
	var cd := CountdownModule.of(r)
	for end in exits:
		var budget := 100000
		if cd != null and cd.has_countdown():
			var deadline := cd.limit() - maxi(0,PaidExtracts.closes_at(r.map.get_node(end)))
			budget = cd.left()
			while budget > 0 and cd.spent_at(r.travel.clock.total + budget) >= deadline:
				budget -= 1
		var s := plan(adj,start,stop.id,[end],homes,budget)
		if s.is_empty():
			continue
		stop.content.erase("caravan_until")
		s.merge({"item":pool[rng.randi_range(0,pool.size()-1)],"home":s.route.front(),"target":stop.id,"uid":0,
			"phase":"approach","owner":"ground","held":false,"pos":0,"next":4})
		return s
	return {}


# Preserve the original knockback, then reroute from the actual post-battle tile.
static func after_loss(r: RunState,h: Hunter,wounded: bool,now: int) -> void:
	var s := r.race
	if not wounded and h.node_id == location(s):
		return
	var leaving: bool = wounded or s.phase == "escape"
	var goal: int = s.escape.back() if leaving else s.target
	if r.map.get_node(h.node_id).type == &"extract":
		s.phase = "gone"
		s.held = false
		h.alive = false
		if s.owner == "carrier":
			s.owner = "lost"
		return
	if h.node_id == goal:
		s.pos = s.route.size()-1
	else:
		var adj := {}
		for id in r.map.node_ids():
			adj[id] = {}
			if r.map.get_node(id).type != &"extract":
				for to in r.map.neighbors(id):
					adj[id][to] = 1
		var result := _path_hops_to_node(adj,h.node_id,goal,[])
		if result.is_empty():
			r.race = {}
			return
		if leaving:
			s.phase = "escape"
			s.escape = result.path
		else:
			s.route = result.path
		s.pos = 0
	s.next = now+4
	s.held = false


static func advance(s: Dictionary, now: int, tie: bool) -> void:
	var phase: String = s["phase"]
	if phase != "approach" and phase != "escape":
		return
	var next: int = s["next"]
	while next <= now:
		phase = s["phase"]
		var pos: int = s["pos"]
		if phase == "approach":
			var route: Array = s["route"]
			if pos < route.size() - 1:
				s["pos"] = pos + 1
			else:
				if next == now and tie and s.owner == "ground":
					s["held"] = true
					return
				s["held"] = false
				var owner: String = s["owner"]
				if owner == "ground":
					s["owner"] = "carrier"
				s["phase"] = "escape"
				s["pos"] = 0
			next += 4
			s["next"] = next
		elif phase == "escape":
			var esc: Array = s["escape"]
			pos += 1
			s["pos"] = pos
			next += 4
			s["next"] = next
			if pos >= esc.size() - 1:
				s["phase"] = "gone"
				s["held"] = false
				var o: String = s["owner"]
				if o == "carrier":
					s["owner"] = "lost"
				return
		else:
			return


static func claim(s: Dictionary) -> bool:
	var owner: String = s["owner"]
	if owner != "ground":
		return false
	s["owner"] = "player"
	s["held"] = false
	return true


static func defeat(s: Dictionary) -> bool:
	var phase: String = s["phase"]
	if phase != "approach" and phase != "escape":
		return false
	s["phase"] = "dead"
	s["held"] = false
	var owner: String = s["owner"]
	if owner == "carrier":
		s["owner"] = "player"
		return true
	return false


static func location(s: Dictionary) -> int:
	var phase: String = s["phase"]
	var pos: int = s["pos"]
	if phase == "approach":
		var route: Array = s["route"]
		var n: int = route[pos]
		return n
	if phase == "escape":
		var esc: Array = s["escape"]
		var m: int = esc[pos]
		return m
	return -1


static func remaining(s: Dictionary, now: int) -> int:
	var phase: String = s["phase"]
	var owner: String = s["owner"]
	if phase != "approach" or owner != "ground":
		return -1
	var route: Array = s["route"]
	var pos: int = s["pos"]
	var next: int = s["next"]
	var pickup: int = next + 4 * (route.size() - 1 - pos)
	return maxi(0, pickup - now)
static func plan(adj: Dictionary, start: int, target: int, exits: Array, homes: Array, budget: int) -> Dictionary:
	if start == target:
		return {}
	for e in exits:
		if e == start or e == target:
			return {}

	var player_res := _path_weighted_to_node(adj, start, target, exits)
	if player_res.is_empty():
		return {}
	var player_path: Array = player_res["path"]
	var player_ap: int = player_res["dist"]

	var out_res := _path_weighted_to_goal(adj, target, exits, [])
	if out_res.is_empty():
		return {}
	var out_path: Array = out_res["path"]
	var out_ap: int = out_res["dist"]
	if player_ap + out_ap > budget:
		return {}

	var bypass_res := _path_weighted_to_goal(adj, start, exits, [target])
	if bypass_res.is_empty():
		return {}
	var bypass_path: Array = bypass_res["path"]
	var bypass_ap: int = bypass_res["dist"]
	if bypass_ap > budget:
		return {}

	for home in homes:
		if home == start or home == target or home in exits:
			continue
		var blocked_approach: Array = [start]
		blocked_approach.append_array(exits)
		var route_res := _path_hops_to_node(adj, home, target, blocked_approach)
		if route_res.is_empty():
			continue
		var route_path: Array = route_res["path"]
		var hop_count: int = route_res["hops"]
		if player_ap >= 4 * (hop_count + 1):
			continue
		var escape_res := _path_hops_to_goal(adj, target, exits, [start])
		if escape_res.is_empty():
			continue
		var escape_path: Array = escape_res["path"]
		return {
			"route": route_path,
			"escape": escape_path,
			"player": player_path,
			"out": out_path,
			"bypass": bypass_path
		}
	return {}

static func _path_weighted_to_node(adj: Dictionary, start: int, target: int, blocked: Array) -> Dictionary:
	if start in blocked:
		return {}
	var nodes: Array = adj.keys()
	nodes.sort()
	var dist: Dictionary = {}
	var prev: Dictionary = {}
	var unvisited: Array = []
	for n in nodes:
		var id: int = n
		dist[id] = 0x7fffffff
		unvisited.append(id)
	dist[start] = 0
	while not unvisited.is_empty():
		var u: int = -1
		var min_dist: int = 0x7fffffff
		for n in unvisited:
			var id: int = n
			var d: int = dist[id]
			if d < min_dist:
				min_dist = d
				u = id
		if u == -1:
			break
		if u == target:
			break
		unvisited.erase(u)
		var neighbors: Dictionary = adj.get(u, {})
		var keys: Array = neighbors.keys()
		keys.sort()
		for k in keys:
			var v: int = k
			if v in blocked:
				continue
			if v in unvisited:
				var w: int = neighbors[v]
				var new_dist: int = dist[u] + w
				if new_dist < dist[v]:
					dist[v] = new_dist
					prev[v] = u
	if not prev.has(target) and start != target:
		return {}
	var path: Array = [target]
	var cur: int = target
	while cur != start:
		if not prev.has(cur):
			return {}
		cur = prev[cur]
		path.append(cur)
	path.reverse()
	return {"path": path, "dist": dist[target]}

static func _path_weighted_to_goal(adj: Dictionary, start: int, goals: Array, blocked: Array) -> Dictionary:
	if start in blocked:
		return {}
	var nodes: Array = adj.keys()
	nodes.sort()
	var dist: Dictionary = {}
	var prev: Dictionary = {}
	var unvisited: Array = []
	for n in nodes:
		var id: int = n
		dist[id] = 0x7fffffff
		unvisited.append(id)
	dist[start] = 0
	var reached_goal: int = -1
	while not unvisited.is_empty():
		var u: int = -1
		var min_dist: int = 0x7fffffff
		for n in unvisited:
			var id: int = n
			var d: int = dist[id]
			if d < min_dist:
				min_dist = d
				u = id
		if u == -1:
			break
		if u in goals:
			reached_goal = u
			break
		unvisited.erase(u)
		var neighbors: Dictionary = adj.get(u, {})
		var keys: Array = neighbors.keys()
		keys.sort()
		for k in keys:
			var v: int = k
			if v in blocked:
				continue
			if v in unvisited:
				var w: int = neighbors[v]
				var new_dist: int = dist[u] + w
				if new_dist < dist[v]:
					dist[v] = new_dist
					prev[v] = u
	if reached_goal == -1:
		return {}
	var path: Array = [reached_goal]
	var cur: int = reached_goal
	while cur != start:
		if not prev.has(cur):
			return {}
		cur = prev[cur]
		path.append(cur)
	path.reverse()
	return {"path": path, "dist": dist[reached_goal], "goal": reached_goal}

static func _path_hops_to_node(adj: Dictionary, start: int, target: int, blocked: Array) -> Dictionary:
	if start in blocked:
		return {}
	var visited: Dictionary = {}
	var parent: Dictionary = {}
	var queue: Array = [start]
	visited[start] = true
	while not queue.is_empty():
		var u: int = queue.pop_front()
		if u == target:
			break
		var neighbors: Dictionary = adj.get(u, {})
		var keys: Array = neighbors.keys()
		keys.sort()
		for k in keys:
			var v: int = k
			if v in blocked:
				continue
			if not visited.has(v):
				visited[v] = true
				parent[v] = u
				queue.append(v)
	if not visited.has(target):
		return {}
	var path: Array = [target]
	var cur: int = target
	while cur != start:
		if not parent.has(cur):
			return {}
		cur = parent[cur]
		path.append(cur)
	path.reverse()
	return {"path": path, "hops": path.size() - 1}

static func _path_hops_to_goal(adj: Dictionary, start: int, goals: Array, blocked: Array) -> Dictionary:
	if start in blocked:
		return {}
	var visited: Dictionary = {}
	var parent: Dictionary = {}
	var queue: Array = [start]
	visited[start] = true
	var reached_goal: int = -1
	while not queue.is_empty():
		var u: int = queue.pop_front()
		if u in goals:
			reached_goal = u
			break
		var neighbors: Dictionary = adj.get(u, {})
		var keys: Array = neighbors.keys()
		keys.sort()
		for k in keys:
			var v: int = k
			if v in blocked:
				continue
			if not visited.has(v):
				visited[v] = true
				parent[v] = u
				queue.append(v)
	if reached_goal == -1:
		return {}
	var path: Array = [reached_goal]
	var cur: int = reached_goal
	while cur != start:
		if not parent.has(cur):
			return {}
		cur = parent[cur]
		path.append(cur)
	path.reverse()
	return {"path": path, "hops": path.size() - 1, "goal": reached_goal}


static func add_to(box: GridInventory, db: ItemDatabase, s: Dictionary) -> void:
	var item := ItemInstance.create(db.get_def(StringName(s.item)),0)
	if not box.try_add(item,true):
		box.grow_rows(2)
		box.try_add(item,true)


static func read(r: RunState, d: Dictionary) -> Dictionary:
	if not d.supply is Dictionary or d.has("library") or not eligible(r) or r.chapter == null or r.chapter.id != &"free_mode":
		return {}
	var s: Dictionary = d.supply.duplicate(true)
	if JSON.stringify(JSON.parse_string(JSON.stringify(s))).sha256_text() != d.get("supply_check",""):
		return {}
	for key in ["home","target","uid","next","pos","destination"]:
		if not (s.get(key) is int or s.get(key) is float) or int(s[key]) != s[key]:
			return {}
		s[key] = int(s[key])
	if s.get("item") not in InvertedLibrary._materials(r) or not s.get("held") is bool:
		return {}
	if s.get("phase") not in ["approach","escape","gone","dead"] or s.get("owner") not in ["ground","carrier","lost","player"]:
		return {}
	for key in ["route","escape"]:
		if not s.get(key) is Array or s[key].size()<2:
			return {}
		var prev := -1
		for i in s[key].size():
			var v: Variant = s[key][i]
			if not (v is int or v is float) or int(v)!=v or not r.map.has_node(int(v)):
				return {}
			if prev >= 0 and MapNavigator.resolve_step(r.map,prev,int(v)) == null:
				return {}
			prev = int(v)
			s[key][i] = prev
	for id in r.map.node_ids():
		var n := r.map.get_node(id)
		if n.content.has("eve") or n.content.has("caravan_until"):
			return {}
	if s.target != s.route.back() or not CaravanStop.ordinary(r.map.get_node(s.target)) or r.map.get_node(s.escape.back()).type != &"extract":
		return {}
	if s.destination != -1 and (s.destination != s.target or s.target != r.travel.current_id):
		return {}
	if s.uid == 0:
		return s if not r.hunters_saved.get("spawned",false) and s.pos == 0 and s.phase == "approach" and s.owner == "ground" else {}
	# Difficulty mechanics attach after RunState.from_dict.
	var h: Hunter = null
	for row in r.hunters_saved.get("hunters",[]):
		if row is Dictionary and row.get("uid") == s.uid:
			if h != null:
				return {}
			h = Hunter.from_dict(row)
	if h == null or h.home_id != s.home or h.def_id != &"hunter_1" or h.alive != (s.phase in ["approach","escape"]):
		return {}
	if (s.owner == "carrier" and s.phase != "escape") or (s.owner == "lost" and s.phase != "gone"):
		return {}
	if h.alive:
		var path: Array = s.route if s.phase == "approach" else s.escape
		var left: int = s.next-r.module_actions(&"hunters",r.travel.clock.total)
		if s.pos < 0 or s.pos >= path.size() or h.node_id != location(s) or left < 0 or left > 4:
			return {}
		if s.phase == "escape" and s.pos == path.size()-1:
			return {}
		if s.held != (left == 0) or (s.held and s.destination != s.target):
			return {}
	return s
