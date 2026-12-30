## 占星师的星盘：改星、星移、连星、应验、引星报价（报告 478 从 role_rules 搬来，规则不变）。
## 什么时候叫它们见 [AstrologerRun]；星图的界面直接问这里
class_name AstrologerChart
extends RefCounted

const Roles := preload("res://core/run/role_rules.gd")
const Echo := preload("res://core/run/star_echo.gd")
const Redraw := preload("res://core/run/star_redraw.gd")

const COMMON := [&"battle", &"search", &"event", &"shop", &"rest"]
## 【三联】翻开的那一排记在 layout_meta 的这个键里
const REVEALED := "triad_revealed"


#region 走到一个点
static func route_arrive(run: RunState, intent: MoveIntent) -> void:
	if run == null or intent == null or run.character_id != &"astrologer" or run.map == null:
		return
	if intent.kind != MoveIntent.STEP or intent.to_id in run.map.goal_ids:
		return
	var node := run.map.get_node(intent.to_id)
	if node == null:
		return
	var kind := NodeEvents.effective_type(node)
	_sequence_arrive(run, intent, node, kind)
	if kind not in COMMON + [&"chest"]:
		return
	if Roles.rank(run, "route") <= 0:
		return
	var meta := run.map.layout_meta
	if bool(meta.get("route_earned", false)):
		return
	var current := String(kind)
	var previous := String(meta.get("route_last_type", ""))
	if previous != "" and previous == current:
		meta["route_ready"] = true
		meta["route_earned"] = true
		meta.erase("route_last_type")
	else:
		meta["route_last_type"] = current


static func _sequence_arrive(run: RunState, intent: MoveIntent, node: MapNode, kind: StringName) -> void:
	if intent.from_id == intent.to_id:
		return
	var seq := _sequence_state(run, true)
	var seen: Dictionary = seq["seen"]
	var id := str(node.id)
	if seen.has(id):
		return
	seen[id] = true
	if kind not in COMMON + [&"chest"] or Roles.rank(run, "sequence") <= 0:
		return
	var visits: Array = seq["visits"]
	visits.append(String(kind))
	if visits.size() < 3:
		return
	var first := String(visits[0])
	var second := String(visits[1])
	var third := String(visits[2])
	visits.clear()
	var reward := ""
	if first == second and second == third:
		reward = "orion"
	elif first == second or first == third or second == third:
		reward = "libra"
	else:
		reward = "traveler"
	Echo.award(seq, reward, Roles.rank(run, "echo"))


static func first_step(run: RunState, intent: MoveIntent) -> void:
	if run.character_id != &"astrologer" or intent.kind != MoveIntent.STEP or intent.to_id in run.map.goal_ids:
		return
	var level := Roles.rank(run, "fulfill")
	var node := run.map.get_node(intent.to_id)
	if level == 0 or NodeEvents.effective_type(node) not in COMMON + [&"chest"]:
		return
	var meta := run.map.layout_meta
	var visits := int(meta.get("star_visits", 0)) + 1
	if visits >= 9 - level:
		visits -= 9 - level
		var used := int(meta.get("stars_used", 0))
		if used > 0:
			meta["stars_used"] = used - 1
		else:
			meta["star_credit"] = true
	meta["star_visits"] = visits
#endregion


#region 连星
static func _sequence_state(run: RunState, create: bool) -> Dictionary:
	if run == null or run.map == null:
		return {}
	var meta := run.map.layout_meta
	var value: Variant = meta.get("sequence", null)
	var state: Dictionary
	if value is Dictionary:
		state = value
	else:
		if not create:
			return {}
		state = {"visits": [], "ready": {}, "seen": {}}
		meta["sequence"] = state
	if not (state.get("visits") is Array):
		state["visits"] = []
	if not (state.get("ready") is Dictionary):
		state["ready"] = {}
	if not (state.get("seen") is Dictionary):
		state["seen"] = {}
	return state


static func sequence_ready(run: RunState, key: String) -> bool:
	if run == null or run.character_id != &"astrologer" or run.map == null:
		return false
	if key not in ["orion", "libra", "traveler"]:
		return false
	if Roles.rank(run, "sequence") <= 0:
		return false
	var seq := _sequence_state(run, false)
	if seq.is_empty():
		return false
	return Echo.remaining(seq, key) > 0


static func sequence_spend(run: RunState, key: String) -> bool:
	if not sequence_ready(run, key):
		return false
	var seq := _sequence_state(run, false)
	return Echo.spend(seq, key)


static func sequence_hint(run: RunState) -> String:
	if run == null or run.character_id != &"astrologer" or run.map == null:
		return ""
	var enabled := Roles.rank(run, "sequence") > 0
	var seq := _sequence_state(run, false)
	var visits: Array = []
	if not seq.is_empty():
		visits = seq["visits"]
	var pending := ""
	for key in ["orion", "libra", "traveler"]:
		var remaining := Echo.remaining(seq, key)
		if remaining > 0:
			if pending != "":
				pending += UiText.t("role.worth_join")
			pending += UiText.t("role." + key)
			if remaining > 1:
				pending += "×%d" % remaining
	if not enabled and visits.is_empty() and pending == "":
		return ""
	var progress := "0/3"
	if not visits.is_empty():
		var path := ""
		for raw in visits:
			var type_key := String(raw)
			var label := NodeText.label_of(StringName(type_key))
			if path != "":
				path += "→"
			path += label
		progress = path + UiText.t("role.sequence_count") % visits.size()
	var result := UiText.t("role.sequence" if enabled else "role.sequence_off") + progress
	if pending != "":
		result += UiText.t("role.sequence_ready") + pending
	return result
#endregion


#region 改星
static func route_free(run: RunState) -> bool:
	return run != null and run.character_id == &"astrologer" and run.map != null and Roles.rank(run, "route") > 0 and bool(run.map.layout_meta.get("route_ready", false))


static func stars(run: RunState) -> int:
	return maxi(0, 2 + Roles.rank(run, "renew") + RoleEvents.extra_stars(run) - int(run.map.layout_meta.get("stars_used", 0)))


static func targets(run: RunState, preview := false) -> Array[int]:
	var out: Array[int] = []
	if run.character_id != &"astrologer" or run.phase != RunState.Phase.ON_MAP or run.map == null or run.chapter == null or run.chapter.map_source == null or (stars(run) <= 0 and not route_free(run) and not (preview and Roles.rank(run, "oracle") > 0)) or run.chapter.map_source.mode == MapSource.Mode.PRESET:
		return out
	var queue := [run.travel.current_id]
	var seen := {run.travel.current_id: true}
	var stored := NodeStorageModule.of(run)
	for depth in 2 + Roles.rank(run, "reach"):
		var layer := []
		for id in queue:
			for edge in run.map.edges_of(id):
				var to := edge.other(id)
				if seen.has(to) or not edge.passable_from(id) or edge.is_portal():
					continue
				seen[to] = true
				layer.append(to)
				var node := run.map.get_node(to)
				if node.state != MapNode.State.UNVISITED or node.type not in COMMON or node.id in run.map.goal_ids:
					continue
				if node.content.has("recharted") or node.content.has("outcome") or node.content.has("fixed") or node.content.has("resolved_type"):
					continue
				if stored != null and not stored.stored_at(to).is_empty():
					continue
				if node.type in [&"shop", &"rest"] and run.map.nodes.values().filter(func(n: MapNode) -> bool: return NodeEvents.effective_type(n) == node.type).size() <= 1:
					continue
				if not options(run, node).is_empty():
					out.append(to)
		queue = layer
	return out


static func options(run: RunState, node: MapNode) -> Array[StringName]:
	return star_pool(run, node).slice(0, 3 if Roles.rank(run, "triad") > 0 else 1)


static func star_pool(run: RunState, node: MapNode) -> Array[StringName]:
	var out: Array[StringName] = []
	var excluded := run.events._reveal_exclude(node)
	excluded.append(node.type)
	var rng := run.events._rng_for(node, "rechart")
	var weights := {}
	for key in run.events.rules.random_weights:
		var kind := StringName(key)
		if kind in excluded or kind not in COMMON + [&"chest"]:
			continue
		var weight := float(run.events.rules.random_weights[key])
		if weight > 0:
			weights[kind] = weight
	while not weights.is_empty():
		var next := NodeRules._weighted(weights, rng, &"")
		if not weights.erase(next):
			break
		if next == &"battle" and not EnemyKit.has_enemy(run.events._enemy_for(node, next, run.events._rng_for(node, "retype"))):
			continue
		out.append(next)
	return out


static func rechart(run: RunState, id: int, index: int) -> bool:
	if id not in targets(run):
		return false
	var node := run.map.get_node(id)
	var choices := options(run, node)
	var pending: Dictionary = run.map.layout_meta.get(REVEALED, {})
	if not pending.is_empty():
		if int(pending.id) != id or not Redraw.valid(star_pool(run, node), pending.row, Roles.rank(run, "avoid")):
			return false
		choices.clear()
		for kind in pending.row.cards:
			choices.append(StringName(kind))
	if index < 0 or index >= choices.size():
		return false
	var old := node.content.duplicate(true)
	run.events.retype(node, choices[index])
	if choices[index] == &"battle" and not EnemyKit.has_enemy(node.content):
		node.content = old
		return false
	if choices[index] == &"chest":
		ChestPlacer.roll_one(node, run.events.chest_rules(), run.events.chest_skin)
	run.map.layout_meta.erase(REVEALED)
	node.content["recharted"] = true
	if route_free(run):
		run.map.layout_meta["route_ready"] = false
		node.content["route_free"] = true
	elif not run.map.layout_meta.erase("star_credit"):
		run.map.layout_meta["stars_used"] = int(run.map.layout_meta.get("stars_used", 0)) + 1
	return true
#endregion


#region 星移、引星
static func swap_pairs(run: RunState) -> Dictionary:
	if run != null and run.map != null and run.map.layout_meta.has(REVEALED):
		return {}
	if run == null or run.character_id != &"astrologer" or run.phase != RunState.Phase.ON_MAP or Roles.rank(run, "swap") <= 0:
		return {}
	if run.map == null or run.travel == null or run.chapter == null or run.chapter.map_source == null or run.chapter.map_source.mode == MapSource.Mode.PRESET:
		return {}
	if stars(run) <= 0 and not route_free(run):
		return {}
	var excluded := {}
	var stored := NodeStorageModule.of(run)
	for node: MapNode in run.map.nodes.values():
		if node.id in run.map.entry_ids or node.id in run.map.goal_ids or (stored != null and not stored.stored_at(node.id).is_empty()):
			excluded[node.id] = true
		for key in ["task", "quest", "mission", "fixed", "resolved_type", "outcome", "recharted"]:
			if node.content.has(key):
				excluded[node.id] = true
	return preload("res://core/run/star_pair_graph.gd").pairs(run.map, run.travel.current_id, 2 + Roles.rank(run, "reach"), excluded)


static func swap_sites(run: RunState, first: int, second: int, save: Callable) -> bool:
	if second not in swap_pairs(run).get(first, []) or not save.is_valid():
		return false
	var a := run.map.get_node(first)
	var b := run.map.get_node(second)
	var meta := run.map.layout_meta
	var prior := [a.type, b.type, a.content_seed, b.content_seed, a.content.duplicate(true), b.content.duplicate(true)]
	var charges := {}
	for key in ["stars_used", "route_ready", "star_credit"]:
		if meta.has(key):
			charges[key] = meta[key]
	if not preload("res://core/run/star_swap.gd").exchange(a, b, meta, route_free(run), stars(run)):
		return false
	if save.call():
		return true
	a.type = prior[0]
	b.type = prior[1]
	a.content_seed = prior[2]
	b.content_seed = prior[3]
	a.content = prior[4]
	b.content = prior[5]
	for key in ["stars_used", "route_ready", "star_credit"]:
		meta.erase(key)
	meta.merge(charges)
	return false


## 引星的路线报价。只读，选择与奖励未开放前不会自动生成星路。[param roads] = 连问几次时共用的路网（guide_roads.gd）
static func guide_plan(run: RunState, kind: StringName, preferred: int = -1, roads: RefCounted = null) -> Dictionary:
	if run == null or run.character_id != &"astrologer" or run.travel == null or run.travel.is_holding():
		return {}
	var cd := CountdownModule.of(run)
	var remaining := -1
	var delta := Callable()
	var shut := -1
	if cd != null and cd.has_countdown() and not cd.paused:
		shut = cd.closing_extract_id() if cd.is_shut() else -1
		remaining = cd.left()
		delta = cd.spent_delta
	var funds := run.wallet.balance if run.wallet != null else 0
	return preload("res://core/run/star_guide.gd").plan(run.travel, kind, remaining, funds, delta, preferred, roads, cd.clock_given() if cd != null else 0, shut)
#endregion
