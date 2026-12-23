class_name GuardianRack
extends RefCounted

## Q115 废墟铆钉架：正式首胜后的普通随机废墟里，在核心前既有主路节点提供一次卸扣机会。
## 只把对应核心守卫的预留补甲从第 6 秒推迟到第 10 秒；不新建节点、不改路、不收费。
const USED_KEY := "guardian_rack_used"


static func is_chapter(run: RunState) -> bool:
	if run == null or run.chapter == null or run.chapter.id != &"free_mode" or run.chapter.profile != &"":
		return false
	if run.chapter.map_source == null or run.chapter.map_source.mode != MapSource.Mode.RANDOM or run.chapter.map_source.generator_id != &"ring":
		return false
	if run.difficulty_id != &"normal":
		return false
	return run.pool != null and run.pool.id == &"standard_ruins"


static func action_text() -> String:
	return UiText.pick({"zh": "卸扣 · 补甲从第 6 秒推迟到第 10 秒", "en": "Unlatch · Delay armor refill from second 6 to second 10"})


static func used_text() -> String:
	return UiText.pick({"zh": "已卸扣 · 补甲改在第 10 秒", "en": "Unlatched. Armor refill moved to second 10."})


static func choose(run: RunState) -> int:
	if not is_chapter(run):
		return -1
	run.guardian_rack_node = -1
	run.guardian_rack_core = -1
	run.guardian_rack_used = false
	run.guardian_rack_reason = ""
	run.rack_destination = false
	if run.map == null or run.travel == null or run.travel.current_id < 0:
		return _no(run, "not_on_map")
	var core_id: int = _valid_core_id(run)
	if core_id < 0:
		return _no(run, "no_reserved_guardian")
	# 同一独立种子预检战前红武换装，仅检查副本，不提前发放或改变原装备。
	var boss := run.map.get_node(core_id)
	var preview := boss.content.duplicate(true)
	var next_uid := ItemInstance._next_uid
	RedSources.arm(preview, run, run.events._rng_for(boss, "red_hold"))
	var spec := EnemyKit.spec_of(preview, run.enemies, run.pool, run.items, true)
	ItemInstance._next_uid = next_uid
	if not GuardianReserve.matches_spec(preview, spec):
		if not run.guardian_original.is_empty():
			boss.content = run.guardian_original
		boss.content.erase(GuardianReserve.CONTENT_KEY)
		return _no(run, "final_kit_changed")
	var spawn_id: int = run.travel.current_id
	var exits: Array[int] = _free_extract_ids(run)
	if exits.is_empty():
		return _no(run, "no_free_extract")
	var guards: Dictionary = _guard_ids(run)
	var library: Dictionary = _library_ids(run)
	var preferred: Array[int] = _generated_route_to_core(run, spawn_id, core_id)
	for id in preferred:
		if _valid_station_id(run, id, spawn_id, core_id, exits, guards, library):
			return _assign_station(run, id, core_id)
	return _no(run, "no_legal_node")


static func visible_to_player(run: RunState) -> bool:
	if run == null or run.guardian_rack_node < 0 or run.boss_cleared:
		return false
	if run.map == null or not run.map.has_node(run.guardian_rack_node) or not run.map.has_node(run.guardian_rack_core):
		return false
	return _identity_public(run, run.guardian_rack_core)


static func _identity_public(run: RunState, core_id: int) -> bool:
	if run == null:
		return false
	if run.intel_seen.has(core_id):
		return true
	return run.sign_node == core_id and run.sign_enemy == "core_guardian" and run.sign_shown >= 2


static func can_activate(run: RunState) -> bool:
	if run == null or run.phase != RunState.Phase.ON_MAP or run.is_over():
		return false
	if run.events == null or run.travel == null or not run.rack_destination:
		return false
	if not visible_to_player(run) or run.guardian_rack_used:
		return false
	var here: MapNode = run.current_node()
	if here == null or not here.is_visited() or not run.events.pending.is_empty():
		return false
	if here.id != run.guardian_rack_node or bool(here.content.get("revisit_event", false)):
		return false
	if not run.events.pending_battle.is_empty() or not run.events.pending_ransom.is_empty():
		return false
	if run.has_pending_arrival() or run.has_held_after_hunter():
		return false
	if run.events.current_search != null or run.events.current_shop != null or run.pending_loot != null:
		return false
	return true


static func activate(run: RunState) -> bool:
	if not can_activate(run):
		return false
	if run.guardian_rack_core < 0 or not run.map.has_node(run.guardian_rack_core):
		return false
	if run.guardian_rack_node < 0 or not run.map.has_node(run.guardian_rack_node):
		return false
	var core: MapNode = run.map.get_node(run.guardian_rack_core)
	if _valid_core_id(run) != core.id or not GuardianReserve.has_plan(core.content):
		return false
	run.guardian_rack_used = true
	run.rack_destination = true
	var raw_plan: Variant = core.content.get(GuardianReserve.CONTENT_KEY, null)
	if raw_plan is Dictionary:
		var plan: Dictionary = raw_plan as Dictionary
		plan[GuardianReserve.DUE_KEY] = GuardianReserve.DELAYED_DUE_SEC
		core.content[GuardianReserve.CONTENT_KEY] = plan
	run.map.get_node(run.guardian_rack_node).content[USED_KEY] = true
	return true


static func is_at_station(run: RunState) -> bool:
	if run == null or run.guardian_rack_node < 0 or run.travel == null:
		return false
	var here: MapNode = run.current_node()
	return here != null and here.id == run.guardian_rack_node and here.is_visited()


static func marker_text(run: RunState) -> String:
	if run == null or run.guardian_rack_core < 0 or run.map == null or not run.map.has_node(run.guardian_rack_core):
		return ""
	var core: MapNode = run.map.get_node(run.guardian_rack_core)
	return GuardianReserve.marker_text(core.content, run.guardian_rack_used)


static func sanitize(run: RunState) -> void:
	if run == null or run.map == null:
		return
	var station: int = run.guardian_rack_node
	var core: int = run.guardian_rack_core
	var was_used: bool = run.guardian_rack_used
	var valid: bool = false
	if is_chapter(run) and station >= 0 and core >= 0 and _legal_saved_station(run, station, core):
		var station_node: MapNode = run.map.get_node(station)
		var core_node: MapNode = run.map.get_node(core)
		var spec: CombatantSpec = EnemyKit.spec_of(core_node.content, run.enemies, run.pool, run.items, true)
		var marker: Variant = station_node.content.get(USED_KEY, false)
		valid = GuardianReserve.matches_spec(core_node.content, spec)
		valid = valid and marker is bool and bool(marker) == was_used
		valid = valid and GuardianReserve.due_sec(core_node.content) == (GuardianReserve.DELAYED_DUE_SEC if was_used else GuardianReserve.DEFAULT_DUE_SEC)
		if was_used:
			valid = valid and station_node.is_visited() and station in run.travel.history
	if not valid:
		var had_field: bool = run.guardian_rack_invalid_save or station >= 0 or core >= 0
		_clear_all(run)
		run.guardian_rack_node = -1
		run.guardian_rack_core = -1
		run.guardian_rack_used = false
		run.guardian_rack_reason = "invalid_save" if had_field else ""
		run.guardian_rack_invalid_save = false
		run.rack_destination = false
		if is_chapter(run):
			_restore_existing_plans(run, GuardianReserve.DEFAULT_DUE_SEC)
		else:
			_remove_all_plans(run)
		if had_field:
			push_warning("GuardianRack: 读档铆钉架记录非法，已剔除伪造字段")
		return
	_clear_all(run)
	run.guardian_rack_node = station
	run.guardian_rack_core = core
	run.guardian_rack_used = was_used
	run.guardian_rack_reason = ""
	run.guardian_rack_invalid_save = false
	_restore_existing_plans(run, GuardianReserve.DELAYED_DUE_SEC if was_used else GuardianReserve.DEFAULT_DUE_SEC)
	if was_used:
		run.map.get_node(station).content[USED_KEY] = true


static func _restore_existing_plans(run: RunState, due_sec_: int) -> void:
	if run == null or run.map == null or run.enemies == null or run.pool == null or run.items == null:
		return
	var core := _valid_core_id(run)
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if id != core:
			n.content.erase(GuardianReserve.CONTENT_KEY)
			continue
		var spec := EnemyKit.spec_of(n.content, run.enemies, run.pool, run.items, true)
		if not GuardianReserve.restore_plan(n.content, spec, due_sec_):
			n.content.erase(GuardianReserve.CONTENT_KEY)


static func _remove_all_plans(run: RunState) -> void:
	if run == null or run.map == null:
		return
	for raw_id in run.map.node_ids():
		var id: int = int(raw_id)
		var n: MapNode = run.map.get_node(id)
		if n == null:
			continue
		n.content.erase(GuardianReserve.CONTENT_KEY)
		n.content.erase(USED_KEY)


static func sync_held_content(run: RunState, node_id: int, content: Dictionary) -> void:
	if not content.has(GuardianReserve.CONTENT_KEY):
		return
	if not is_chapter(run) or node_id < 0 or node_id != _valid_core_id(run) or String(content.get("enemy", "")) != "core_guardian":
		content.erase(GuardianReserve.CONTENT_KEY)
		return
	var plan := run.map.get_node(node_id).content
	content[GuardianReserve.CONTENT_KEY] = plan[GuardianReserve.CONTENT_KEY].duplicate(true)


static func _assign_station(run: RunState, node_id: int, core_id: int) -> int:
	run.guardian_rack_node = node_id
	run.guardian_rack_core = core_id
	run.guardian_rack_used = false
	run.guardian_rack_reason = ""
	run.rack_destination = run.travel != null and run.travel.current_id == node_id
	return node_id


static func _no(run: RunState, reason: String) -> int:
	run.guardian_rack_node = -1
	run.guardian_rack_core = -1
	run.guardian_rack_used = false
	run.guardian_rack_reason = reason
	run.rack_destination = false
	return -1


static func _valid_core_id(run: RunState) -> int:
	if run.map == null or run.enemies == null or run.pool == null or run.items == null:
		return -1
	for raw_id in run.map.node_ids():
		var id: int = int(raw_id)
		var n: MapNode = run.map.get_node(id)
		if n.type != &"core" or String(n.layout.get("kind", "")) != "core":
			continue
		if n.content.has("event") or n.content.has("script"):
			continue
		if String(n.content.get("enemy", "")) != "core_guardian":
			continue
		if not GuardianReserve.has_plan(n.content):
			continue
		return id
	return -1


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


static func _generated_route_to_core(run: RunState, spawn_id: int, core_id: int) -> Array[int]:
	var out: Array[int] = []
	if run.map == null:
		return out
	for raw_route in run.map.routes:
		var route: Dictionary = raw_route as Dictionary
		if int(route.get("entry_id", -1)) != spawn_id:
			continue
		for raw_id in route.get("node_ids", []):
			var id: int = int(raw_id)
			out.append(id)
			if id == core_id:
				return out
		out.clear()
	return out


static func _valid_station_id(
	run: RunState, id: int, spawn_id: int, core_id: int, exits: Array[int], guards: Dictionary, library: Dictionary
) -> bool:
	if id == spawn_id or id == core_id or not run.map.has_node(id):
		return false
	if run.map.entry_ids.has(id) or run.map.goal_ids.has(id):
		return false
	var n: MapNode = run.map.get_node(id)
	if n.type == &"core" or n.type == &"extract":
		return false
	if n.content.has("script") or n.content.has("caravan_until") or n.content.has("eve"):
		return false
	if n.zone != 0 or id == run.race.get("target", -1):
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
	var exits: Array[int] = _free_extract_ids(run)
	return _valid_station_id(run, station, run.map.entry_ids[0], core, exits, _guard_ids(run), _library_ids(run))


static func _clear_all(run: RunState) -> void:
	if run == null or run.map == null:
		return
	for raw_id in run.map.node_ids():
		var id: int = int(raw_id)
		var n: MapNode = run.map.get_node(id)
		if n == null:
			continue
		n.content.erase(USED_KEY)
		var raw_plan: Variant = n.content.get(GuardianReserve.CONTENT_KEY, null)
		if raw_plan is Dictionary:
			var plan: Dictionary = raw_plan as Dictionary
			plan[GuardianReserve.DUE_KEY] = GuardianReserve.DEFAULT_DUE_SEC
			n.content[GuardianReserve.CONTENT_KEY] = plan
