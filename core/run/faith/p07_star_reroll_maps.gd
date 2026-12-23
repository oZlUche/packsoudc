## P07-L2-07: the practice's own sample maps for the star change (never a real run's map).
##
## Three maps, as the base plan asks: the full pool, a battle-only pool and a map of special points only. Each one
## names its source: the node rules it reads its random weights from (data/authoring/node_rules/<id>.json, loaded
## from the imported asset). The weights are the map's own; no pool is laid over every map.
##
## Nodes, items, enemies and node rules are the game's real data; the graph, where each node came from, the type
## rules written on it and the content seeds are the sample's. Built anew for every practice, nothing is shared.
class_name P07StarRerollMaps
extends RefCounted

const FULL := "full"
const BATTLE_ONLY := "battle_only"
const SPECIAL_ONLY := "special_only"
const ALL: Array[String] = [FULL, BATTLE_ONLY, SPECIAL_ONLY]

## Where each map reads its random weights from
const SOURCE := {
	FULL: "standard",
	BATTLE_ONLY: "slice_ruins",
	SPECIAL_ONLY: "standard",
}
const SOURCE_FILE := "data/authoring/node_rules/%s.json"
const CHAPTER := "free_mode"      # enemy pool and drop rule only
const SEED_BASE := 700_000

## [id, type, column, row, origin, extra]; extra: visited, searches, revisit, danger
const NODES := {
	FULL: [
		[0, "spawn", 0, 1, "special", {"visited": true}],
		[18, "event", 0, 0, "pool", {"revisit": true}],
		[2, "search", 1, 0, "pool", {"visited": true}],
		[1, "battle", 1, 1, "pool", {}],
		[3, "random", 1, 2, "pool", {}],
		[19, "battle", 0, 2, "pool", {}],
		[16, "search", 0, 3, "stash", {}],
		[15, "event", 1, 3, "special", {}],
		[4, "shop", 2, 0, "pool", {}],
		[5, "event", 2, 1, "pool", {}],
		[6, "battle", 2, 2, "pool", {}],
		[7, "elite", 2, 3, "special", {}],
		[8, "search", 3, 0, "pool", {"searches": 1}],
		[10, "chest", 3, 1, "pool", {"danger": 2}],
		[9, "rest", 3, 2, "pool", {}],
		[14, "battle", 3, 3, "hunter", {}],
		[17, "battle", 4, 0, "anchor", {}],
		[11, "battle", 4, 1, "pool", {}],
		[13, "rest", 4, 2, "pool", {}],
		[12, "extract", 5, 1, "special", {}],
	],
	BATTLE_ONLY: [
		[0, "spawn", 0, 1, "special", {"visited": true}],
		[1, "battle", 1, 1, "pool", {}],
		[2, "battle", 1, 0, "pool", {}],
		[3, "battle", 2, 1, "pool", {}],
		[4, "rest", 2, 0, "special", {}],
		[5, "battle", 3, 1, "pool", {}],
		[6, "extract", 4, 1, "special", {}],
	],
	SPECIAL_ONLY: [
		[0, "spawn", 0, 1, "special", {"visited": true}],
		[1, "event", 1, 1, "special", {}],
		[2, "shop", 1, 0, "special", {}],
		[3, "rest", 1, 2, "special", {}],
		[4, "elite", 2, 1, "special", {}],
		[5, "extract", 3, 1, "special", {}],
		[6, "core", 3, 2, "special", {}],
	],
}
## [a, b] both ways; [a, b, true] one way from a to b
const EDGES := {
	FULL: [
		[0, 18], [0, 2], [0, 1], [0, 3], [19, 0, true],
		[18, 2], [2, 4], [4, 8], [8, 17],
		[1, 5], [5, 10], [10, 11], [11, 12],
		[3, 6], [3, 15], [3, 7], [15, 19], [15, 16],
		[6, 9], [6, 7], [9, 13], [9, 14], [13, 11], [17, 11],
	],
	BATTLE_ONLY: [[0, 1], [0, 2], [1, 3], [2, 4], [4, 3], [3, 5], [5, 6]],
	SPECIAL_ONLY: [[0, 1], [0, 2], [0, 3], [1, 4], [4, 5], [4, 6]],
}
## The type rules written on each map (the same shape the generators write)
const TYPE_RULES := {
	FULL: {"no_adjacent": [["rest", "rest"], ["shop", "shop"]], "mandatory_types": ["elite", "shop", "rest"],
		"no_haven_in_danger_above": 1, "coverage": {"rest": 4}},
	BATTLE_ONLY: {},
	SPECIAL_ONLY: {},
}

static var _items: ItemDatabase = null
static var _enemies: EnemyDatabase = null
static var _events: Dictionary = {}


static func items() -> ItemDatabase:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
	return _items


static func enemies() -> EnemyDatabase:
	if _enemies == null:
		_enemies = EnemyDatabase.new()
		_enemies.load_all()
	return _enemies


static func event_defs() -> Dictionary:
	if _events.is_empty():
		_events = EventPlacer.load_all()
	return _events


static func rules_of(key: String) -> NodeRules:
	return load(ContentPaths.asset_file("node_rules", String(SOURCE.get(key, "standard")))) as NodeRules


## The sample graph, with its own type rules and content seeds
static func graph_of(key: String) -> MapGraph:
	var g := MapGraph.new()
	for row in NODES.get(key, []):
		var n := MapNode.new()
		n.id = int(row[0])
		n.type = StringName(String(row[1]))
		var extra: Dictionary = row[5]
		n.tier = 1
		n.danger = int(extra.get("danger", 0))
		n.content_seed = SEED_BASE + n.id
		n.layout = {"col": int(row[2]), "row": int(row[3])}
		if bool(extra.get("visited", false)):
			n.state = MapNode.State.VISITED
		if extra.has("searches"):
			n.content["searches"] = int(extra["searches"])
		if bool(extra.get("revisit", false)):
			n.content["revisit_event"] = true
		g.add_node(n)
	for e in EDGES.get(key, []):
		var edge := g.connect_nodes(int(e[0]), int(e[1]))
		if e.size() > 2 and bool(e[2]):
			edge.directed = true
	g.layout_meta["type_rules"] = (TYPE_RULES.get(key, {}) as Dictionary).duplicate(true)
	return g


## Where each node came from: id → P07StarReroll.O_*
static func origins_of(key: String) -> Dictionary:
	var out := {}
	for row in NODES.get(key, []):
		out[int(row[0])] = String(row[4])
	return out


## Where the player starts
static func start_of(_key: String) -> int:
	return 0


## The world a practice plays on: graph, travel, node events with the real rules and data. [param no_enemies] =
## a constructed world without an enemy pool (a battle cannot be built there: the generation-failure sample).
## [param saved] = {graph, travel} from a practice save: the world is rebuilt around them instead of a fresh map.
static func world(key: String, no_enemies: bool = false, saved: Dictionary = {}) -> Dictionary:
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", CHAPTER))
	var it := items()
	var en := enemies()
	var pool := en.pool(chapter.enemy_pool)
	var g: MapGraph
	var travel: MapTravel
	if saved.has("graph"):
		g = MapGraph.from_dict(saved["graph"])
		travel = MapTravel.from_dict(saved.get("travel", {}), g)
	else:
		g = graph_of(key)
		var uid := ItemInstance._next_uid
		EnemyPlacer.fill(g, pool, en, it, 0, &"")
		ItemInstance._next_uid = uid
		travel = MapTravel.new(g, ActionClock.new())
		travel.start_at(start_of(key))
	var ev := NodeEvents.new(g)
	ev.rules = rules_of(key)
	ev.items = it
	ev.enemies = en
	ev.pool = null if no_enemies else pool
	ev.drop_rule = load(ContentPaths.asset_file("drop_rules", String(chapter.drop_rule)))
	ev.event_defs = event_defs()
	if not saved.has("graph"):
		for id in g.node_ids():
			if g.get_node(id).type == &"chest":
				ChestPlacer.roll_one(g.get_node(id), ev.chest_rules(), ev.chest_skin)
	return {"key": key, "graph": g, "travel": travel, "events": ev, "origins": origins_of(key)}
