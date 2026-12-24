## P07-L2-07: the astrologer's star change on a map (rules only; the practice and its sample maps live apart).
##
## A change picks one node, shows what it may become and the chances, and only a confirm spends one of the
## chapter's two uses and reveals the result at once. This module answers, for a map as it stands:
## - which nodes may be picked, and for every other node the reason ([method node_why]);
## - what the picked node may become, and how likely each is ([method table], [method chances]);
## - the draw itself from a local stream ([method pick_one], [method pick_two]).
## It reads the map (graph, node state and content, the map's own type rules), the map's own random weights
## (never a pool forced on every map) and the practice record; it writes nothing.
##
## Where a node came from (the normal random pool, a special point, a commission anchor ...) is not recorded on
## real maps, so the practice hands it in ([param origins]); everything else is read from the map itself.
class_name P07StarReroll
extends RefCounted

const KEY := "p07_star_reroll"
## Uses a chapter
const PER_CHAPTER := 2
## Reach along the shortest known passable path, in edges; 04S2 adds exactly [constant FAR_REACH]
const REACH := 2
const FAR_REACH := 3

#region where a node came from (handed in by the practice; real maps do not record it)
const O_POOL := "pool"          # the map's normal random pool
const O_GUARD := "guard"        # from the pool, but the route's only supply or a guarantee
const O_SPECIAL := "special"    # spawn, core, exit, altar, fixed shop or rest, special event, tutorial, elite
const O_ANCHOR := "anchor"      # a commission anchor
const O_HUNTER := "hunter"      # a hunter stands there
const O_STASH := "stash"        # supplies are stored there
#endregion

#region refusals of the whole skill ("" = may use)
const W_OK := ""
const W_BATTLE := "battle"          # a fight is on or waiting
const W_MOVING := "moving"          # a move has not finished arriving
const W_EVENT := "event"            # an event waits for an answer
const W_PICKING := "picking"        # a card pick is open
const W_NO_USES := "no_uses"        # both uses of this chapter are spent
const W_PENDING := "pending"        # a revealed result waits for a choice
const W_NO_TARGET := "no_target"    # nothing on this map may be changed now
#endregion

#region per-node reasons ("" = may pick)
const N_OK := ""
const N_STRUCTURAL := "structural"  # spawn, core, exit, junction
const N_SPECIAL := "special"
const N_GUARD := "guard"
const N_ANCHOR := "anchor"
const N_HUNTER := "hunter"
const N_STASH := "stash"
const N_UNKNOWN := "unknown"        # an unrevealed question mark: not peeked
const N_CHANGED := "changed"        # changed already this chapter (locked)
const N_HERE := "here"
const N_VISITED := "visited"
const N_UNRESOLVED := "unresolved"  # an unfinished event is there
const N_PROGRESS := "progress"      # searched, a shop opened, a chest or rest used
const N_UNREACHABLE := "unreachable"
const N_FAR := "far"                # more than the reach
const N_NEEDS_FAR := "needs_far"    # exactly three edges: only with 04S2
const N_NO_CANDIDATE := "no_candidate"  # nothing left to become (a battle-only pool)
#endregion

## What a node may become: the random pool's own list
const ALLOWED: Array[StringName] = [&"battle", &"search", &"shop", &"rest", &"event", &"chest"]
## Content keys that belong to the old node and never pass to the new one
## (the enemy keys too: the shared retype clears the board but leaves spoils, build, wild and the hp / stamina multipliers; TERRAIN-01: the ground too)
const STALE_KEYS: Array[String] = ["shop", "searches", "search_finds", "spot", "chest", "revisit_event", "used_rest", "used_forge", "used_altar",
	"enemy", "strength", "board", "items", "spoils", "build", "wild", "hp_mult", "stamina_mult", Terrain.KEY, "bags", "bag", "event", "outcome"]
const PROGRESS_KEYS: Array[String] = ["searches", "shop", "used_rest", "used_forge", "used_altar", "revisit_event"]


#region reach
## Shortest number of edges from [param from] to every node walkable from it (one-way roads only forwards; a
## portal is one edge, like the travel code counts it)
static func reach_from(graph: MapGraph, from: int) -> Dictionary:
	return MapNavigator.distance_map(graph, from)

#endregion


#region nodes
static func origin_of(origins: Dictionary, id: int) -> String:
	return String(origins.get(id, origins.get(str(id), O_POOL)))


## The map's own type rules (written by the generator; empty on hand-drawn maps)
static func type_rules(graph: MapGraph) -> Dictionary:
	if graph == null:
		return {}
	var r = graph.layout_meta.get("type_rules", {})
	return r if r is Dictionary else {}


## How many nodes of [param type] the map has now (question marks count as what they revealed)
static func count_of(graph: MapGraph, type: StringName) -> int:
	var n := 0
	for id in graph.node_ids():
		if NodeEvents.effective_type(graph.get_node(id)) == type:
			n += 1
	return n


## The map's rules ask for at least one of this type and this is the last one
static func last_of_kind(graph: MapGraph, node: MapNode) -> bool:
	var t := NodeEvents.effective_type(node)
	for m in type_rules(graph).get("mandatory_types", []):
		if StringName(String(m)) == t and count_of(graph, t) <= 1:
			return true
	return false


## Something already happened there: searched, a shop opened, a chest opened, a rest or forge used, an event
## left to come back to
static func has_progress(node: MapNode) -> bool:
	for k in PROGRESS_KEYS:
		var v: Variant = node.content.get(k, null)
		if v is bool:
			if v:
				return true
		elif v is int or v is float:
			if float(v) > 0.0:
				return true
		elif v is Dictionary:
			if not (v as Dictionary).is_empty():
				return true
		elif v != null:
			return true
	return bool(ChestPlacer.chest_of(node).get("opened", false))


## Why [param id] cannot be picked now ("" = it can). [param dist] is [method reach_from] of where the player
## stands; [param far] = 04S2 is used for this change; [param weights] = the map's own random weights.
static func node_why(graph: MapGraph, id: int, here: int, dist: Dictionary, origins: Dictionary, record: Dictionary,
		far: bool, weights: Dictionary, unresolved: Array = []) -> String:
	var node := graph.get_node(id)
	if node == null:
		return N_UNREACHABLE
	var t := NodeEvents.effective_type(node)
	if MapNodeTypes.STRUCTURAL.has(node.type):
		return N_STRUCTURAL
	match origin_of(origins, id):
		O_SPECIAL:
			return N_SPECIAL
		O_GUARD:
			return N_GUARD
		O_ANCHOR:
			return N_ANCHOR
		O_HUNTER:
			return N_HUNTER
		O_STASH:
			return N_STASH
	if not ALLOWED.has(t) and t != &"random":
		return N_SPECIAL                # elite, core ...: never from the random pool
	if t == &"random":
		return N_UNKNOWN
	if changed_at(record, id):
		return N_CHANGED
	if id == here:
		return N_HERE
	if node.is_visited():
		return N_VISITED
	if unresolved.has(id) or bool(node.content.get("revisit_event", false)):
		return N_UNRESOLVED
	if has_progress(node):
		return N_PROGRESS
	if last_of_kind(graph, node):
		return N_GUARD
	if not dist.has(id):
		return N_UNREACHABLE
	var d := int(dist[id])
	if d > FAR_REACH:
		return N_FAR
	if d == FAR_REACH and not far:
		return N_NEEDS_FAR
	if table(graph, node, weights).is_empty():
		return N_NO_CANDIDATE
	return N_OK
#endregion


#region what it may become
## Types the map's own rules forbid here: a pair that may not touch a neighbour, a haven in a danger zone
static func banned_for(graph: MapGraph, node: MapNode) -> Array[StringName]:
	var out: Array[StringName] = []
	var rules := type_rules(graph)
	var pairs: Array = rules.get("no_adjacent", [])
	if not pairs.is_empty():
		for nb in graph.neighbors(node.id):
			var nt := NodeEvents.effective_type(graph.get_node(nb))
			for t in ALLOWED:
				if not out.has(t) and MapNodeTypes.pair_forbidden(pairs, t, nt):
					out.append(t)
	if rules.has("no_haven_in_danger_above") and node.danger > int(rules["no_haven_in_danger_above"]):
		for k in rules.get("coverage", {}):
			var t := StringName(String(k))
			if ALLOWED.has(t) and not out.has(t):
				out.append(t)
	return out


## What [param node] may become, type → weight: the map's random weights, without the node's own type, without
## what the map forbids there, and without [param avoid] (04S4). Empty = nothing.
static func table(graph: MapGraph, node: MapNode, weights: Dictionary, avoid: StringName = &"") -> Dictionary:
	var out := {}
	var from := NodeEvents.effective_type(node)
	var banned := banned_for(graph, node)
	for k in weights:
		var t := StringName(String(k))
		var w := float(weights[k])
		if w <= 0.0 or not ALLOWED.has(t) or t == from or banned.has(t) or (avoid != &"" and t == avoid):
			continue
		out[t] = w
	return out


## The same table as rows [type, weight, total], in a stable order (heaviest first, then by name)
static func chances(t: Dictionary) -> Array:
	var keys: Array = t.keys()
	keys.sort_custom(func(a, b) -> bool:
		return float(t[a]) > float(t[b]) or (float(t[a]) == float(t[b]) and String(a) < String(b)))
	var total := 0.0
	for k in keys:
		total += float(t[k])
	var out: Array = []
	for k in keys:
		out.append([StringName(k), float(t[k]), total])
	return out


## One type by weight
static func pick_one(t: Dictionary, rng: RandomNumberGenerator) -> StringName:
	var keys: Array = t.keys()
	Ids.sort(keys)
	var weights: Array[float] = []
	for k in keys:
		weights.append(float(t[k]))
	var i := MapRng.pick_index(weights, rng)
	return StringName(keys[i]) if i >= 0 else &""


## Two different types by weight without putting the first back (04S1); fewer than two = empty
static func pick_two(t: Dictionary, rng: RandomNumberGenerator) -> Array[StringName]:
	var out: Array[StringName] = []
	if t.size() < 2:
		return out
	var rest := t.duplicate()
	for i in 2:
		var p := pick_one(rest, rng)
		out.append(p)
		rest.erase(p)
	return out


## The local stream of one change: the practice seed, the chapter and the node; the same change always draws the same
static func stream(seed_base: int, chapter: int, id: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d:%d:%d" % [KEY, seed_base, chapter, id])
	return rng
#endregion


#region the record (kept by the practice next to the map, never in it)
static func new_record() -> Dictionary:
	return {"v": 1, "chapter": 1, "uses": {}, "changed": {}, "pending": {}, "log": []}


static func used(record: Dictionary, chapter: int) -> int:
	return int((record.get("uses", {}) as Dictionary).get(str(chapter), 0))


static func left(record: Dictionary, chapter: int) -> int:
	return maxi(0, PER_CHAPTER - used(record, chapter))


## Changes are kept by "chapter:node" (the lock lasts the chapter; the next chapter is another map)
static func change_key(chapter: int, id: int) -> String:
	return "%d:%d" % [chapter, id]


static func change_of(record: Dictionary, id: int, chapter: int = -1) -> Dictionary:
	var c := int(record.get("chapter", 1)) if chapter < 0 else chapter
	return (record.get("changed", {}) as Dictionary).get(change_key(c, id), {})


static func changed_at(record: Dictionary, id: int, chapter: int = -1) -> bool:
	return not change_of(record, id, chapter).is_empty()
#endregion
