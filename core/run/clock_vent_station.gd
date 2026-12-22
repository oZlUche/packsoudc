class_name ClockVentStation
extends RefCounted

## Q115 大钟排汽点：正式首胜后的普通随机机关沙漏里，实际抽中中轴大钟且编译出有效蒸汽阀时，
## 在核心前既有主路节点提供一次排汽机会。排汽只把前两次暂存的灼伤提前为每次立即生效，不改变伤害、免疫或反应规则。
const USED_KEY: String = "clock_vent_station_used"


static func is_chapter(run: RunState) -> bool:
	if run == null or run.chapter == null or run.chapter.id != &"clockwork_hourglass" or run.chapter.profile != &"":
		return false
	if run.chapter.map_source == null or run.chapter.map_source.mode != MapSource.Mode.RANDOM or run.chapter.map_source.generator_id != &"hourglass":
		return false
	if run.difficulty_id != &"normal":
		return false
	return run.pool != null and run.pool.id == &"clockwork"


static func action_text() -> String:
	return UiText.pick({"zh": "排汽 · 灼伤改为每次生效", "en": "Vent · Scorch applies every hit"})


static func used_text() -> String:
	return UiText.pick({"zh": "已排汽 · 灼伤改为每次立即生效", "en": "Vented. Scorch now applies immediately every hit."})


static func choose(run: RunState) -> int:
	if run == null:
		return -1
	run.clock_vent_node = -1
	run.clock_vent_core = -1
	run.clock_vent_used = false
	run.clock_vent_reason = ""
	run.clock_vent_destination = false
	run.clock_vent_invalid_save = false
	if not is_chapter(run):
		return _no(run, "not_clockwork_hourglass")
	if run.core_reward.get("enemy") != "great_clock":
		return _no(run, "not_after_first_clear")
	if run.map == null or run.travel == null or run.travel.current_id < 0:
		return _no(run, "not_on_map")
	var core_id: int = _valid_core_id(run)
	if core_id < 0:
		return _no(run, "no_clock_vent_core")
	var spawn_id: int = run.travel.current_id
	var exits: Array[int] = _free_extract_ids(run)
	if exits.is_empty():
		return _no(run, "no_free_extract")
	var guards: Dictionary = _guard_ids(run)
	var library: Dictionary = _library_ids(run)
	var preferred: Array[int] = _generated_route_to_core(run, spawn_id, core_id)
	for raw_id in preferred:
		var id: int = int(raw_id)
		if _valid_station_id(run, id, spawn_id, core_id, exits, guards, library):
			return _assign_station(run, id, core_id)
	return _no(run, "no_legal_node")


static func visible_to_player(run: RunState) -> bool:
	if run == null or run.clock_vent_node < 0 or run.boss_cleared:
		return false
	if run.map == null or not run.map.has_node(run.clock_vent_node) or not run.map.has_node(run.clock_vent_core):
		return false
	return _identity_public(run, run.clock_vent_core)


static func _identity_public(run: RunState, core_id: int) -> bool:
	if run == null:
		return false
	if run.intel_seen.has(core_id):
		return true
	return run.sign_node == core_id and run.sign_enemy == "great_clock" and run.sign_shown >= 2


static func can_activate(run: RunState) -> bool:
	if run == null or run.phase != RunState.Phase.ON_MAP or run.is_over():
		return false
	if run.events == null or run.travel == null or not run.clock_vent_destination:
		return false
	if not visible_to_player(run) or run.clock_vent_used:
		return false
	var here: MapNode = run.current_node()
	if here == null or not here.is_visited() or not run.events.pending.is_empty():
		return false
	if here.id != run.clock_vent_node or bool(here.content.get("revisit_event", false)):
		return false
	if not run.events.pending_battle.is_empty() or not run.events.pending_ransom.is_empty():
		return false
	if run.has_pending_arrival() or run.has_held_after_hunter():
		return false
	if run.events.current_search != null or run.events.current_shop != null or run.pending_loot != null:
		return false
	return _valid_core_id(run) == run.clock_vent_core


static func activate(run: RunState) -> bool:
	if not can_activate(run):
		return false
	if run.clock_vent_core < 0 or not run.map.has_node(run.clock_vent_core):
		return false
	if run.clock_vent_node < 0 or not run.map.has_node(run.clock_vent_node):
		return false
	var core: MapNode = run.map.get_node(run.clock_vent_core)
	if not _has_valid_valves(run, core.content):
		return false
	run.clock_vent_used = true
	run.clock_vent_destination = true
	run.clock_vent_reason = ""
	core.content[ClockVent.CONTENT_VENTED_KEY] = true
	run.map.get_node(run.clock_vent_node).content[USED_KEY] = true
	return true


static func is_at_station(run: RunState) -> bool:
	if run == null or run.clock_vent_node < 0 or run.travel == null:
		return false
	var here: MapNode = run.current_node()
	return here != null and here.id == run.clock_vent_node and here.is_visited()


static func intel_text(run: RunState, node: MapNode) -> String:
	if run == null or node == null or not _identity_public(run, node.id):
		return ""
	var parts: Dictionary = intel_parts(run, node)
	if parts.is_empty():
		return ""
	return String(UiText.pick(parts))


static func intel_parts(run: RunState, node: MapNode) -> Dictionary:
	if run == null or node == null or node.type != &"core":
		return {}
	if String(node.content.get("enemy", "")) != "great_clock":
		return {}
	if not _has_valid_valves(run, node.content):
		return {}
	var vented: bool = ClockVent.vented_in_content(node.content) or (run.clock_vent_used and run.clock_vent_core == node.id)
	if vented:
		return {
			"zh": "大钟蒸汽阀：本局已排汽，灼伤改为每次立即生效（仍照常结算伤害，不减免）。",
			"en": "Great Clock steam vents: vented this run; Scorch now applies immediately every hit (damage still resolves normally, not reduced).",
		}
	var zh: String = "大钟蒸汽阀：前两次灼伤暂存（合计最多 4 层），第 3 次合并送入；之后逐次生效。"
	var en: String = "Great Clock steam vents: first two Scorch applications are held (max 4 total), then combined on the 3rd hit; later hits apply normally."
	if run.clock_vent_node >= 0 and not run.clock_vent_used:
		zh += "到排汽点可改为每次立即生效。"
		en += " A vent point can make each application immediate."
	return {"zh": zh, "en": en}


static func sanitize(run: RunState, reward: Variant) -> void:
	if run == null or run.map == null:
		return
	var station: int = run.clock_vent_node
	var core: int = run.clock_vent_core
	var was_used: bool = run.clock_vent_used
	var valid: bool = false
	if station >= 0 and core >= 0 and is_chapter(run) and reward is Dictionary and CoreRewards.valid(run, reward) and reward.get("node") == core and _legal_saved_station(run, station, core):
		var station_node: MapNode = run.map.get_node(station)
		var core_node: MapNode = run.map.get_node(core)
		var used_value: Variant = station_node.content.get(USED_KEY, false)
		var vented_value: Variant = core_node.content.get(ClockVent.CONTENT_VENTED_KEY, false)
		valid = used_value is bool and vented_value is bool and bool(used_value) == was_used and bool(vented_value) == was_used
		if was_used:
			valid = valid and station_node.is_visited() and station in run.travel.history
	if not valid:
		var had_field: bool = run.clock_vent_invalid_save or station >= 0 or core >= 0
		_clear_all(run)
		run.clock_vent_node = -1
		run.clock_vent_core = -1
		run.clock_vent_used = false
		run.clock_vent_reason = "invalid_save" if had_field else ""
		run.clock_vent_invalid_save = false
		run.clock_vent_destination = false
		if had_field:
			push_warning("ClockVentStation: 读档排汽记录非法，已剔除伪造字段")
		return
	_clear_all(run)
	run.clock_vent_node = station
	run.clock_vent_core = core
	run.clock_vent_used = was_used
	run.clock_vent_reason = ""
	run.clock_vent_invalid_save = false
	if was_used:
		run.map.get_node(core).content[ClockVent.CONTENT_VENTED_KEY] = true
		run.map.get_node(station).content[USED_KEY] = true


static func sync_held_content(run: RunState, node_id: int, content: Dictionary) -> void:
	content.erase(ClockVent.CONTENT_VENTED_KEY)
	if run != null and run.clock_vent_used and node_id == run.clock_vent_core:
		content[ClockVent.CONTENT_VENTED_KEY] = true


static func _assign_station(run: RunState, node_id: int, core_id: int) -> int:
	run.clock_vent_node = node_id
	run.clock_vent_core = core_id
	run.clock_vent_used = false
	run.clock_vent_reason = ""
	run.clock_vent_destination = run.travel != null and run.travel.current_id == node_id
	return node_id


static func _no(run: RunState, reason: String) -> int:
	run.clock_vent_node = -1
	run.clock_vent_core = -1
	run.clock_vent_used = false
	run.clock_vent_reason = reason
	run.clock_vent_destination = false
	return -1


static func _valid_core_id(run: RunState) -> int:
	if run.map == null or run.enemies == null or run.pool == null or run.items == null:
		return -1
	for raw_id in run.map.node_ids():
		var id: int = int(raw_id)
		var n: MapNode = run.map.get_node(id)
		if n.type != &"core" or String(n.layout.get("fixed", "")) != "core" or not bool(n.layout.get("axis", false)):
			continue
		if n.content.has("event") or n.content.has("script"):
			continue
		if String(n.content.get("enemy", "")) != "great_clock":
			continue
		if not _has_valid_valves(run, n.content):
			continue
		return id
	return -1


static func _has_valid_valves(run: RunState, content: Dictionary) -> bool:
	if run == null or run.enemies == null or run.pool == null or run.items == null:
		return false
	var spec: CombatantSpec = EnemyKit.spec_of(content, run.enemies, run.pool, run.items, true)
	if spec == null:
		return false
	return not spec.clock_vent_valves.is_empty()


static func _free_extract_ids(run: RunState) -> Array[int]:
	var out: Array[int] = []
	if run.map == null:
		return out
	for raw_id in run.map.node_ids():
		var id: int = int(raw_id)
		var n: MapNode = run.map.get_node(id)
		if NodeEvents.effective_type(n) != &"extract":
			continue
		if PaidExtracts.fee_of(n) > 0:
			continue
		out.append(id)
	return out


static func _guard_ids(run: RunState) -> Dictionary:
	var out: Dictionary = {}
	if run.map == null:
		return out
	for raw_id in run.map.node_ids():
		var id: int = int(raw_id)
		var c: Dictionary = run.map.get_node(id).content
		if DifficultyMap.reinforced(run.map, c):
			var info: Dictionary = c[DifficultyMap.REINFORCE_KEY]
			out[int(info.get("guard", -1))] = true
	return out


static func _library_ids(run: RunState) -> Dictionary:
	var out: Dictionary = {}
	if run == null or run.library.is_empty():
		return out
	var raw: Variant = run.library.get("nodes", null)
	if raw is Array:
		for value in raw as Array:
			out[int(value)] = true
	elif raw is Dictionary:
		for key in raw as Dictionary:
			out[int(key)] = true
	return out


## 沙漏的生成路线可以绕开中轴。按现有非出口道路反查从出生点到核心的最短主路。
static func _generated_route_to_core(run: RunState, spawn_id: int, core_id: int) -> Array[int]:
	var out: Array[int] = []
	var toward := {core_id: core_id}
	var queue: Array[int] = [core_id]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		for nb in run.map.neighbors(at):
			if not toward.has(nb) and run.map.get_node(nb).type != &"extract":
				toward[nb] = at
				queue.append(nb)
	var node := spawn_id
	while toward.has(node) and node != core_id:
		node = toward[node]
		out.append(node)
	return out


static func _valid_station_id(
	run: RunState, id: int, spawn_id: int, core_id: int, exits: Array[int], guards: Dictionary, library: Dictionary
) -> bool:
	if id == spawn_id or id == core_id or not run.map.has_node(id):
		return false
	if run.map.entry_ids.has(id) or run.map.goal_ids.has(id):
		return false
	if id == run.hourglass_station_node or id == run.guardian_rack_node:
		return false
	var n: MapNode = run.map.get_node(id)
	if n.type == &"core" or n.type == &"extract":
		return false
	if n.content.has("script") or n.content.has("caravan_until") or n.content.has("eve"):
		return false
	if n.zone != 0 or id == int(run.race.get("target", -1)):
		return false
	if guards.has(id) or bool(n.content.get("guard", false)) or library.has(id):
		return false
	if not _reachable(run.map, spawn_id, [id], {core_id: true}):
		return false
	if not _reachable(run.map, id, [core_id]):
		return false
	for raw_exit in exits:
		var exit_id: int = int(raw_exit)
		if _reachable(run.map, id, [exit_id], {core_id: true}):
			return true
	return false


static func _reachable(map: MapGraph, from: int, targets: Array, avoid: Dictionary = {}) -> bool:
	if targets.has(from):
		return true
	var seen: Dictionary = {from: true}
	for id in avoid:
		seen[id] = true
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		for raw_nb in map.neighbors(at):
			var nb: int = int(raw_nb)
			if seen.has(nb):
				continue
			var intent: MoveIntent = MapNavigator.resolve_step(map, at, nb)
			if intent == null:
				continue
			if targets.has(nb):
				return true
			if map.get_node(nb).type in [&"core", &"extract"]:
				continue
			seen[nb] = true
			queue.append(nb)
	return false


static func _legal_saved_station(run: RunState, station: int, core: int) -> bool:
	if not run.map.has_node(station) or not run.map.has_node(core):
		return false
	if run.map.entry_ids.size() != 1 or _valid_core_id(run) != core:
		return false
	if station not in _generated_route_to_core(run, run.map.entry_ids[0], core):
		return false
	return _valid_station_id(run, station, run.map.entry_ids[0], core, _free_extract_ids(run), _guard_ids(run), _library_ids(run))


static func _clear_all(run: RunState) -> void:
	if run == null or run.map == null:
		return
	for raw_id in run.map.node_ids():
		var id: int = int(raw_id)
		var n: MapNode = run.map.get_node(id)
		if n == null:
			continue
		n.content.erase(USED_KEY)
		n.content.erase(ClockVent.CONTENT_VENTED_KEY)
