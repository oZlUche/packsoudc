extends RefCounted

const StarGuide = preload("res://core/run/star_guide.gd")
const RoleRules = preload("res://core/run/role_rules.gd")
const MapGraph = preload("res://core/map/map_graph.gd")
const MapNode = preload("res://core/map/map_node.gd")
const MapNavigator = preload("res://core/map/map_navigator.gd")
const MoveIntent = preload("res://core/run/move_intent.gd")

const STATE_KEY: String = "star_guide"
const KIND_EXTRACT: String = "extract"
const KIND_CORE: String = "core"


static func choices(run: RunState) -> Dictionary:
	var out: Dictionary = {}
	if not _eligible(run):
		return out
	var extract_plan: Dictionary = RoleRules.guide_plan(run, &"extract", -1)
	if not extract_plan.is_empty():
		out[KIND_EXTRACT] = extract_plan
	var core_plan: Dictionary = RoleRules.guide_plan(run, &"core", -1)
	if not core_plan.is_empty():
		out[KIND_CORE] = core_plan
	return out


static func choose(run: RunState, kind: String) -> bool:
	if kind != KIND_EXTRACT and kind != KIND_CORE:
		return false
	if not _eligible(run):
		return false
	var state: Dictionary = _state(run)
	if _terminal(state):
		return false
	var offers: Dictionary = choices(run)
	if not offers.has(kind):
		return false
	var plan: Dictionary = offers[kind] as Dictionary
	if plan.is_empty():
		return false
	if state.is_empty() or (not state.get("locked", false) and not state.get("switch_ready", false)):
		return _apply_plan(run, plan, state, false)
	var current_kind: String = String(state.get("kind", ""))
	var switch_ready: bool = bool(state.get("switch_ready", false))
	if switch_ready and kind != current_kind:
		return _apply_plan(run, plan, state, true)
	return false


static func refresh(run: RunState, forced: bool = false) -> bool:
	if not _eligible(run):
		return false
	var state: Dictionary = _state(run)
	if _terminal(state):
		return false
	if state.is_empty():
		return _auto_select(run)
	if not forced:
		if bool(state.get("deviation", false)):
			return true
		return _route_valid(run, state)
	return _replan(run, state)


## 仅在回到可操作的地图时调用。倒计时不足以走完全程不等于已关闭。
static func on_map(run: RunState) -> bool:
	if not _eligible(run):
		return false
	var state := _state(run)
	if state.is_empty():
		return _auto_select(run)
	if _terminal(state) or state.get("switch_ready", false):
		return false
	var target: int = int(state.get("target", -1))
	var closed: bool = run.map.has_node(target) and state.get("kind") == KIND_EXTRACT and run.hooks.extract_closed(run.map.get_node(target))
	if not closed and _route_valid(run, state):
		return false
	return refresh(run, true) or bool(state.get("switch_ready", false))


static func _eligible(run: RunState) -> bool:
	if run == null:
		return false
	if run.character_id != &"astrologer":
		return false
	if run.active_faith_id() != &"":
		return false
	if run.map == null:
		return false
	if run.travel == null or run.travel.is_holding():
		return false
	return true


static func _auto_select(run: RunState) -> bool:
	var offers: Dictionary = choices(run)
	if offers.size() != 1:
		return false
	var keys: Array = offers.keys()
	var kind: String = String(keys[0])
	return choose(run, kind)


static func _replan(run: RunState, state: Dictionary) -> bool:
	var kind: String = String(state.get("kind", ""))
	if kind != KIND_EXTRACT and kind != KIND_CORE:
		return false
	var preferred: int = int(state.get("target", -1))
	var preferred_plan: Dictionary = RoleRules.guide_plan(run, StringName(kind), preferred)
	if not preferred_plan.is_empty():
		if _apply_plan(run, preferred_plan, state, true):
			return true
	var alternative_plan: Dictionary = RoleRules.guide_plan(run, StringName(kind), -1)
	if not alternative_plan.is_empty():
		if _apply_plan(run, alternative_plan, state, true):
			return true
	state["switch_ready"] = true
	return false


static func _apply_plan(run: RunState, plan: Dictionary, old_state: Dictionary, keep_lock: bool) -> bool:
	var next_state: Dictionary = {}
	if not StarGuide.select_route(next_state, plan):
		return false
	next_state["stars"] = int(old_state.get("stars", 0))
	if keep_lock:
		next_state["locked"] = bool(old_state.get("locked", false))
	elif not next_state.has("locked"):
		next_state["locked"] = false
	var extras: Dictionary = {}
	for key_variant in old_state.keys():
		var key: String = String(key_variant)
		if not _is_route_key(key):
			extras[key] = old_state[key_variant]
	for key_variant in extras.keys():
		var key: String = String(key_variant)
		if not next_state.has(key):
			next_state[key] = extras[key_variant]
	run.map.layout_meta[STATE_KEY] = next_state
	return true


static func _state(run: RunState) -> Dictionary:
	var meta: Dictionary = run.map.layout_meta
	var raw: Variant = meta.get(STATE_KEY, {})
	if raw is Dictionary:
		return raw as Dictionary
	return {}


static func _route_valid(run: RunState, state: Dictionary) -> bool:
	var kind: String = String(state.get("kind", ""))
	if kind != KIND_EXTRACT and kind != KIND_CORE:
		return false
	var target: int = int(state.get("target", -1))
	var path_raw: Variant = state.get("path", [])
	if not path_raw is Array:
		return false
	var path: Array = path_raw as Array
	if path.size() < 2:
		return false
	if int(path.back()) != target:
		return false
	var graph: MapGraph = run.travel.graph
	if graph == null or not graph.has_node(target):
		return false
	var target_node: MapNode = graph.get_node(target)
	var expected: StringName = &"extract" if kind == KIND_EXTRACT else &"core"
	if target_node == null or target_node.type != expected:
		return false
	var lit: int = int(state.get("lit", 0))
	if lit < 0 or lit >= path.size():
		return false
	if lit >= path.size() - 1:
		return false
	for i in range(lit, path.size() - 1):
		var from_id: int = int(path[i])
		var to_id: int = int(path[i + 1])
		if not graph.has_node(from_id) or not graph.has_node(to_id):
			return false
		var intent: MoveIntent = MapNavigator.resolve_step(graph, from_id, to_id)
		if intent == null or intent.kind != MoveIntent.STEP:
			return false
		var node: MapNode = graph.get_node(to_id)
		if node != null and node.type == &"core" and to_id != target:
			return false
	return true


static func _terminal(state: Dictionary) -> bool:
	if bool(state.get("arrived", false)):
		return true
	var path_raw: Variant = state.get("path", [])
	if path_raw is Array:
		var path: Array = path_raw as Array
		var lit: int = int(state.get("lit", 0))
		if path.size() >= 2 and lit >= path.size() - 1:
			return true
	return bool(state.get("taken", false))


static func _is_route_key(key: String) -> bool:
	return key == "v" or key == "kind" or key == "target" or key == "path" or key == "fee" or key == "cost" or key == "lit" or key == "stars" or key == "locked" or key == "deviation" or key == "pos" or key == "next" or key == "arrived" or key == "fee_shortfall" or key == "switch_ready"
