class_name MagusLamp
extends RefCounted

const USED_KEY := "magus_lamp_used"


static func is_chapter(run: RunState) -> bool:
	if run == null or run.chapter == null or run.chapter.id != &"free_mode" or run.chapter.profile != &"":
		return false
	if run.chapter.map_source == null or run.chapter.map_source.mode != MapSource.Mode.RANDOM or run.chapter.map_source.generator_id != &"ring":
		return false
	if run.difficulty_id != &"normal":
		return false
	return run.pool != null and run.pool.id == &"standard_ruins"


static func action_text() -> String:
	return UiText.pick({"zh": "改接光路 · 首幕从 2 秒缩至 0.5 秒", "en": "Patch beam · first mirror 2s → 0.5s"})


static func used_text() -> String:
	return UiText.pick({"zh": "已改接 · 首幕 0.5 秒", "en": "Patched. First mirror lasts 0.5s."})


static func visible_to_player(run: RunState) -> bool:
	if run == null or run.magus_lamp_node < 0 or run.boss_cleared:
		return false
	if run.map == null or not run.map.has_node(run.magus_lamp_node) or not run.map.has_node(run.magus_lamp_core):
		return false
	return _identity_public(run, run.magus_lamp_core)


static func _identity_public(run: RunState, core_id: int) -> bool:
	if run == null:
		return false
	if run.intel_seen.has(core_id):
		return true
	return run.sign_node == core_id and run.sign_enemy == "grand_magus" and run.sign_shown >= 2


static func choose(run: RunState) -> int:
	if not is_chapter(run):
		return -1
	run.magus_lamp_node = -1
	run.magus_lamp_core = -1
	run.magus_lamp_used = false
	run.magus_lamp_reason = ""
	run.magus_lamp_destination = false
	if run.map == null or run.travel == null or run.travel.current_id < 0:
		return _no(run, "not_on_map")
	var core_id: int = _valid_core_id(run)
	if core_id < 0:
		return _no(run, "no_reserved_magus")
	var spawn_id: int = run.travel.current_id
	var exits: Array[int] = GuardianRack._free_extract_ids(run)
	if exits.is_empty():
		return _no(run, "no_free_extract")
	var guards: Dictionary = GuardianRack._guard_ids(run)
	var library: Dictionary = GuardianRack._library_ids(run)
	for id in GuardianRack._generated_route_to_core(run, spawn_id, core_id):
		if GuardianRack._valid_station_id(run, id, spawn_id, core_id, exits, guards, library):
			return _assign_station(run, id, core_id)
	return _no(run, "no_legal_node")


static func can_activate(run: RunState) -> bool:
	if run == null or run.phase != RunState.Phase.ON_MAP or run.is_over():
		return false
	if run.events == null or run.travel == null or not run.magus_lamp_destination:
		return false
	if not visible_to_player(run) or run.magus_lamp_used:
		return false
	var here: MapNode = run.current_node()
	if here == null or not here.is_visited() or not run.events.pending.is_empty():
		return false
	if here.id != run.magus_lamp_node or bool(here.content.get("revisit_event", false)):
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
	if run.magus_lamp_core < 0 or not run.map.has_node(run.magus_lamp_core):
		return false
	if run.magus_lamp_node < 0 or not run.map.has_node(run.magus_lamp_node):
		return false
	var core: MapNode = run.map.get_node(run.magus_lamp_core)
	if _valid_core_id(run) != core.id or not active(core.content):
		return false
	run.magus_lamp_used = true
	run.magus_lamp_destination = true
	core.content["lamp_used"] = true
	run.map.get_node(run.magus_lamp_node).content[USED_KEY] = true
	return true


static func is_at_station(run: RunState) -> bool:
	if run == null or run.magus_lamp_node < 0 or run.travel == null:
		return false
	var here: MapNode = run.current_node()
	return here != null and here.id == run.magus_lamp_node and here.is_visited()


static func _assign_station(run: RunState, node_id: int, core_id: int) -> int:
	run.magus_lamp_node = node_id
	run.magus_lamp_core = core_id
	run.magus_lamp_used = false
	run.magus_lamp_reason = ""
	run.magus_lamp_destination = run.travel != null and run.travel.current_id == node_id
	return node_id


static func _no(run: RunState, reason: String) -> int:
	run.magus_lamp_node = -1
	run.magus_lamp_core = -1
	run.magus_lamp_used = false
	run.magus_lamp_reason = reason
	run.magus_lamp_destination = false
	return -1


static func _valid_core_id(run: RunState) -> int:
	if run.map == null:
		return -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"core" or String(n.layout.get("kind", "")) != "core":
			continue
		if n.content.has("event") or n.content.has("script"):
			continue
		if String(n.content.get("enemy", "")) != "grand_magus":
			continue
		if not active(n.content):
			continue
		return id
	return -1



static func active(content: Dictionary) -> bool:
	return content.get("mirror_active") is bool and content.mirror_active


static func sanitize(run: RunState, reward: Variant) -> void:
	var station := run.magus_lamp_node
	var core := run.magus_lamp_core
	var used := run.magus_lamp_used
	var valid: bool = station >= 0 and core >= 0 and is_chapter(run) and reward is Dictionary and CoreRewards.valid(run,reward) and reward.get("node") == core
	if valid:
		valid = run.map.entry_ids.size() == 1 and core == _valid_core_id(run)
	if valid:
		var start := run.map.entry_ids[0]
		valid = station in GuardianRack._generated_route_to_core(run,start,core) and GuardianRack._valid_station_id(run,station,start,core,GuardianRack._free_extract_ids(run),GuardianRack._guard_ids(run),GuardianRack._library_ids(run))
	if valid:
		var here := run.map.get_node(station)
		var flag: Variant = here.content.get(USED_KEY,false)
		var lamp: Variant = run.map.get_node(core).content.get("lamp_used",false)
		valid = flag is bool and lamp is bool and flag == used and lamp == used and (not used or (here.is_visited() and station in run.travel.history))
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if not valid or id != station:
			n.content.erase(USED_KEY)
		if not valid or id != core:
			n.content.erase("lamp_used")
	if not valid:
		_no(run,"invalid_save" if station >= 0 or run.magus_lamp_invalid_save else "")


static func sync_held_content(run: RunState, id: int, content: Dictionary) -> void:
	content.erase("lamp_used")
	if id == run.magus_lamp_core and run.magus_lamp_used and active(content):
		content.lamp_used = true


static func intel(spec: CombatantSpec) -> String:
	if not spec.magus_mirror:
		return ""
	var duration := "0.5" if spec.magus_short else "2"
	return UiText.pick({"zh":"每 10 次付费攻击预告，1 秒后镜幕使下一次非真实直击减半。首幕 %s 秒，第二幕 2 秒。", "en":"Every 10 paid attacks, 1s warning then halve the next non-true hit. First window %ss, second 2s."}) % duration
