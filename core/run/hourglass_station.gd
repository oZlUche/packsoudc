class_name HourglassStation
extends RefCounted

## Q115 沙漏校时台（地图模块）：只在正式准备页首胜后新开的普通机关沙漏里，选一个核心前可达的现有节点作为一次性校时点。
## 地图模块只负责在玩家点下后，给对应核心节点内容写 pendulum_reverse = true；战斗与核心提示由另一模块读这份状态。
const REVERSE_KEY := "pendulum_reverse"
const USED_KEY := "hourglass_station_used"


static func is_chapter(run: RunState) -> bool:
	if run == null or run.chapter == null or run.chapter.id != &"clockwork_hourglass" or run.chapter.profile != &"":
		return false
	if run.chapter.map_source == null or run.chapter.map_source.mode != MapSource.Mode.RANDOM or run.chapter.map_source.generator_id != &"hourglass":
		return false
	return run.pool != null and run.pool.id == &"clockwork"


static func action_text() -> String:
	return UiText.pick({"zh": "校时 · 让监工先反摆", "en": "Adjust · Make the foreman open reversed"})


static func used_text() -> String:
	return UiText.pick({"zh": "已校时，开场反摆，第 4 秒转正摆", "en": "Set. Opens reversed and swings normal at 4s."})


static func choose(run: RunState) -> int:
	if not is_chapter(run):
		return -1
	run.hourglass_station_node = -1
	run.hourglass_station_core = -1
	run.hourglass_station_used = false
	run.hourglass_station_reason = ""
	if run.map == null or run.travel == null or run.travel.current_id < 0:
		return _no(run, "not_on_map")
	var core_id := _valid_core_id(run)
	if core_id < 0:
		return _no(run, "no_foreman_core")
	var spawn_id := run.travel.current_id
	var exits := _free_extract_ids(run)
	if exits.is_empty():
		return _no(run, "no_free_extract")
	var guards := _guard_ids(run)
	# 优先沿已生成的通往核心路线选；没有合法点再按离出生点由近到远选。
	var preferred := _generated_route_to_core(run, spawn_id, core_id)
	var seen := {}
	for id in preferred:
		if not seen.has(id):
			seen[id] = true
			if _valid_station_id(run, id, spawn_id, core_id, exits, guards):
				return _assign_station(run, id, core_id)
	var rank := _distance_rank(run.map, spawn_id)
	var depth: Dictionary = EnemyPlacer.depths_of(run.map)
	var order: Array = []
	for id in run.map.node_ids():
		if seen.has(id):
			continue
		if not _valid_station_id(run, id, spawn_id, core_id, exits, guards):
			continue
		order.append([float(depth.get(id, int(rank.get(id, 1 << 30)))), int(rank.get(id, 1 << 30)), id])
	order.sort_custom(func(a, b) -> bool:
		if float(a[0]) != float(b[0]):
			return float(a[0]) < float(b[0])
		if int(a[1]) != int(b[1]):
			return int(a[1]) < int(b[1])
		return int(a[2]) < int(b[2]))
	for row in order:
		return _assign_station(run, int(row[2]), core_id)
	return _no(run, "no_legal_node")


static func visible_to_player(run: RunState) -> bool:
	if run == null or run.hourglass_station_node < 0 or run.boss_cleared:
		return false
	return run.sign_node == run.hourglass_station_core or run.intel_seen.has(run.hourglass_station_core)


static func can_activate(run: RunState) -> bool:
	if run == null or run.phase != RunState.Phase.ON_MAP or run.is_over():
		return false
	if run.events == null or run.travel == null or not run.station_destination:
		return false
	if not visible_to_player(run) or run.hourglass_station_used:
		return false
	if run.current_node() == null or not run.current_node().is_visited() or not run.events.pending.is_empty():
		return false
	if run.current_node().id != run.hourglass_station_node:
		return false
	if not run.events.pending_battle.is_empty() or not run.events.pending_ransom.is_empty():
		return false
	if run.has_held_after_hunter():
		return false
	if run.events.current_search != null or run.events.current_shop != null or run.pending_loot != null:
		return false
	return true


static func activate(run: RunState) -> bool:
	if not can_activate(run):
		return false
	if run.hourglass_station_core < 0 or not run.map.has_node(run.hourglass_station_core):
		return false
	if not run.map.has_node(run.hourglass_station_node):
		return false
	var core := run.map.get_node(run.hourglass_station_core)
	if _valid_core_id(run) != core.id:
		return false
	run.hourglass_station_used = true
	core.content[REVERSE_KEY] = true
	run.map.get_node(run.hourglass_station_node).content[USED_KEY] = true
	return true


static func sanitize(run: RunState) -> void:
	if run == null or run.map == null:
		return
	var station := run.hourglass_station_node
	var core := run.hourglass_station_core
	var was_used := run.hourglass_station_used
	var valid := false
	if is_chapter(run) and station >= 0 and core >= 0 and _legal_saved_station(run, station, core):
		var station_node := run.map.get_node(station)
		var marker: Variant = station_node.content.get(USED_KEY, false)
		valid = marker is bool and marker == was_used
		if was_used:
			valid = valid and station_node.is_visited() and station in run.travel.history
	if not valid:
		var had_field := run.hourglass_station_invalid_save or station >= 0 or core >= 0
		_clear_all(run)
		run.hourglass_station_node = -1
		run.hourglass_station_core = -1
		run.hourglass_station_used = false
		run.hourglass_station_reason = "invalid_save" if had_field else ""
		run.hourglass_station_invalid_save = false
		if had_field:
			push_warning("HourglassStation: 读档校时记录非法，已剔除伪造字段")
		return
	_clear_all(run)
	run.hourglass_station_node = station
	run.hourglass_station_core = core
	run.hourglass_station_used = was_used
	run.hourglass_station_reason = ""
	run.hourglass_station_invalid_save = false
	if was_used:
		run.map.get_node(core).content[REVERSE_KEY] = true
		run.map.get_node(station).content[USED_KEY] = true


static func _assign_station(run: RunState, node_id: int, core_id: int) -> int:
	run.hourglass_station_node = node_id
	run.hourglass_station_core = core_id
	run.hourglass_station_used = false
	run.hourglass_station_reason = ""
	return node_id


static func _no(run: RunState, reason: String) -> int:
	run.hourglass_station_node = -1
	run.hourglass_station_core = -1
	run.hourglass_station_used = false
	run.hourglass_station_reason = reason
	return -1


static func _valid_core_id(run: RunState) -> int:
	if run.map == null or run.enemies == null or run.pool == null or run.items == null:
		return -1
	var next_uid := ItemInstance._next_uid
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"core":
			continue
		if String(n.layout.get("fixed", "")) != "core" or not bool(n.layout.get("axis", false)):
			continue
		if n.content.has("event") or n.content.has("script"):
			continue
		if String(n.content.get("enemy", "")) != "pendulum_foreman":
			continue
		var cut: Variant = n.content.get("pendulum_cut", 0)
		if typeof(cut) not in [TYPE_INT, TYPE_FLOAT] or cut not in [2, 3, 4]:
			continue
		if not HourglassCore.valid(run, n.content):
			ItemInstance._next_uid = next_uid
			continue
		ItemInstance._next_uid = next_uid
		return id
	ItemInstance._next_uid = next_uid
	return -1


static func _free_extract_ids(run: RunState) -> Array[int]:
	var out: Array[int] = []
	if run.map == null:
		return out
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if NodeEvents.effective_type(n) != &"extract":
			continue
		if PaidExtracts.fee_of(n) > 0:
			continue
		out.append(id)
	return out


static func _guard_ids(run: RunState) -> Dictionary:
	var out := {}
	if run.map == null:
		return out
	for id in run.map.node_ids():
		var c := run.map.get_node(id).content
		if DifficultyMap.reinforced(run.map, c):
			var info: Dictionary = c[DifficultyMap.REINFORCE_KEY]
			out[int(info.get("guard", -1))] = true
	return out


static func _generated_route_to_core(run: RunState, spawn_id: int, core_id: int) -> Array[int]:
	var out: Array[int] = []
	if run.map == null:
		return out
	for route in run.map.routes:
		if int(route.get("entry_id", -1)) != spawn_id:
			continue
		for raw in route.get("node_ids", []):
			var id := int(raw)
			out.append(id)
			if id == core_id:
				return out
		out.clear()
	return out


static func _valid_station_id(run: RunState, id: int, spawn_id: int, core_id: int, exits: Array[int], guards: Dictionary) -> bool:
	if id == spawn_id or id == core_id or not run.map.has_node(id):
		return false
	if run.map.entry_ids.has(id) or run.map.goal_ids.has(id):
		return false
	var n := run.map.get_node(id)
	if n.type == &"core" or n.type == &"extract":
		return false
	if n.content.has("script") or n.content.has("caravan_until") or n.content.has("eve"):
		return false
	if guards.has(id) or bool(n.content.get("guard", false)):
		return false
	if not _reachable(run.map, spawn_id, [id], {core_id: true}):
		return false
	if not _reachable(run.map, id, [core_id]):
		return false
	for exit_id in exits:
		if _reachable(run.map, id, [exit_id], {core_id: true}):
			return true
	return false


static func _reachable(map: MapGraph, from: int, targets: Array, avoid: Dictionary = {}) -> bool:
	if targets.has(from):
		return true
	var seen := {from: true}
	for id in avoid:
		seen[id] = true
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		for nb in map.neighbors(at):
			if seen.has(nb):
				continue
			var intent := MapNavigator.resolve_step(map, at, nb)
			if intent == null:
				continue
			if targets.has(nb):
				return true
			if map.get_node(nb).type in [&"core", &"extract"]:
				continue
			seen[nb] = true
			queue.append(nb)
	return false


static func _distance_rank(map: MapGraph, from: int) -> Dictionary:
	var dist := {from: 0}
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		for nb in map.neighbors(at):
			if dist.has(nb):
				continue
			var intent := MapNavigator.resolve_step(map, at, nb)
			if intent == null:
				continue
			dist[nb] = int(dist[at]) + maxi(1, intent.action_cost)
			queue.append(nb)
	return dist


static func _legal_saved_station(run: RunState, station: int, core: int) -> bool:
	if not run.map.has_node(station) or not run.map.has_node(core):
		return false
	if run.map.entry_ids.size() != 1 or _valid_core_id(run) != core:
		return false
	return _valid_station_id(run, station, run.map.entry_ids[0], core, _free_extract_ids(run), _guard_ids(run))


static func _clear_all(run: RunState) -> void:
	if run == null or run.map == null:
		return
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n != null:
			n.content.erase(REVERSE_KEY)
			n.content.erase(USED_KEY)


static func sync_held_content(run: RunState, node_id: int, content: Dictionary) -> void:
	content.erase(REVERSE_KEY)
	if run.hourglass_station_used and node_id == run.hourglass_station_core and content.get("enemy") == "pendulum_foreman":
		content[REVERSE_KEY] = true
