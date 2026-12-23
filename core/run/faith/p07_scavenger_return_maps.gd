## P07-L2-08: the practice's own sample map for "pick it up on the way back" (never a real run's map).
##
## One small map you can walk around in loops: the start, normal nodes (the ones a return may be judged at), an
## original special node (a fixed shop) and the exit, a portal road (a teleport, never judged) and a node a forced
## encounter can be set on. Each node names where it came from ("pool" = a normal node); real maps do not keep that,
## so the sample does. The item pool reads the game's real items and the map's own node rules (search exclusions
## from data/authoring/node_rules/standard.json). Three samples on the same map: the standard pool, a constructed
## empty pool, and a constructed crowded ground (room for two) to show items waiting for a place.
class_name P07ScavengerReturnMaps
extends RefCounted

const LOOP := "loop"
const EMPTY := "empty"
const CROWDED := "crowded"
const ALL: Array[String] = [LOOP, EMPTY, CROWDED]
## The node rules each sample reads its exclusions from; the constructed parts
const SOURCE := "standard"
const SOURCE_FILE := "data/authoring/node_rules/%s.json"
const SAMPLE := {
	LOOP: {},
	EMPTY: {"empty_pool": true},
	CROWDED: {"ground_cap": 2},
}
const SEED_BASE := 710_000

## [id, type, column, row, origin]
const NODES: Array = [
	[0, "spawn", 0, 1, "start"],
	[1, "search", 1, 0, "pool"],
	[2, "battle", 2, 0, "pool"],
	[3, "event", 3, 0, "pool"],
	[4, "rest", 1, 1, "pool"],
	[5, "chest", 2, 1, "pool"],
	[6, "extract", 4, 1, "special"],
	[7, "shop", 0, 2, "special"],
	[8, "battle", 1, 2, "pool"],
	[9, "search", 2, 2, "pool"],
]
## [a, b] both ways; [a, b, "portal"] a portal road
const EDGES: Array = [
	[0, 1], [0, 4], [0, 7], [1, 2], [1, 4], [2, 3], [2, 5], [4, 5], [5, 6], [3, 6],
	[7, 8], [4, 8], [8, 9], [5, 9], [9, 3, "portal"],
]

static var _items: ItemDatabase = null
static var _econ: EconomyRules = null


static func items() -> ItemDatabase:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
	return _items


static func econ() -> EconomyRules:
	if _econ == null:
		_econ = load(ContentPaths.asset_file("economy_rules", "standard")) as EconomyRules
	return _econ


static func rules() -> NodeRules:
	return load(ContentPaths.asset_file("node_rules", SOURCE)) as NodeRules


## The map's search exclusions (treasure in the standard rules)
static func exclude_tags() -> Array:
	var r := rules()
	var out: Array = []
	if r != null and r.search != null:
		for t in r.search.exclude_tags:
			out.append(String(t))
	return out


## The pool a sample draws from ({class: [[white], [green]]})
static func pool_of(key: String) -> Dictionary:
	if bool((SAMPLE.get(key, {}) as Dictionary).get("empty_pool", false)):
		return P07ScavengerReturn.empty_pool()
	return P07ScavengerReturn.pool_of(items(), exclude_tags())


static func ground_cap(key: String) -> int:
	return int((SAMPLE.get(key, {}) as Dictionary).get("ground_cap", 0))


static func graph_of(chapter: int = 1) -> MapGraph:
	var g := MapGraph.new()
	for row in NODES:
		var n := MapNode.new()
		n.id = int(row[0])
		n.type = StringName(String(row[1]))
		n.tier = 1
		n.content_seed = SEED_BASE + chapter * 100 + n.id
		n.layout = {"col": int(row[2]), "row": int(row[3])}
		g.add_node(n)
	for e in EDGES:
		g.connect_nodes(int(e[0]), int(e[1]), StringName(String(e[2])) if e.size() > 2 else &"")
	return g


## Where each node came from: id → "start" / "pool" / "special"
static func origins() -> Dictionary:
	var out := {}
	for row in NODES:
		out[int(row[0])] = String(row[4])
	return out


static func start_id() -> int:
	return 0


## A fresh map and travel for [param chapter]; [param saved] = {graph, travel} from a practice save
static func world(chapter: int = 1, saved: Dictionary = {}) -> Dictionary:
	var g: MapGraph
	var travel: MapTravel
	if saved.has("graph"):
		g = MapGraph.from_dict(saved["graph"])
		travel = MapTravel.from_dict(saved.get("travel", {}), g)
	else:
		g = graph_of(chapter)
		travel = MapTravel.new(g, ActionClock.new())
		travel.start_at(start_id())
	return {"graph": g, "travel": travel, "origins": origins()}
