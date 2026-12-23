## P07-L2-10: the practice's own sample map, goods and capacities for Brutus's load cards (never a real run's map).
##
## One small map: the start, normal nodes (the ones a 03P2 first arrival counts at), two fights, an original shop and
## the exit, two constructed long roads (base time 2: every road of a real map costs 1) and a portal road (a
## teleport). Each node names where it came from ("pool" = a normal node); real maps do not keep that, so the
## sample does.
##
## The goods are real items with their real settled weights ([ItemWeight]) and cells: three heavy fight pieces and
## eight common goods, the same set for both sample routes, dropped and picked up again. Capacities: Brutus's real 64
## (data/characters/brutus.tres, no tech) and the card's constructed 100.
class_name P07BrutusLoadMaps
extends RefCounted

const CAP_BRUTUS := "brutus"
const CAP_CARD := "card"
const CAPS: Array[String] = [CAP_BRUTUS, CAP_CARD]
const CARD_CAP := 100
const CHARACTER := "brutus"
const SEED_BASE := 720_000

## [id, type, column, row, origin]
const NODES: Array = [
	[0, "spawn", 0, 1, "start"],
	[1, "search", 1, 0, "pool"],
	[2, "battle", 2, 0, "pool"],
	[3, "event", 3, 0, "pool"],
	[4, "rest", 1, 1, "pool"],
	[5, "search", 2, 1, "pool"],
	[6, "extract", 4, 1, "special"],
	[7, "shop", 0, 2, "special"],
	[8, "battle", 1, 2, "pool"],
	[9, "event", 2, 2, "pool"],
]
## [a, b, base] both ways; [a, b, base, "portal"] a portal road. Base 2 = a constructed long road
const EDGES: Array = [
	[0, 1, 1], [0, 4, 1], [0, 7, 1], [1, 2, 2], [1, 4, 1], [2, 3, 1], [2, 5, 1], [4, 5, 2], [5, 6, 1], [3, 6, 1],
	[7, 8, 1], [4, 8, 1], [8, 9, 2], [5, 9, 1], [9, 3, 1, "portal"],
]

## The goods: key → item id. "fight" = a weapon / armour / shield (not a non-fight good)
const GOODS := {
	"maul": "meteor_maul", "plate": "plate_cuirass", "tower": "tower_shield",
	"keg": "nail_keg", "mortar": "granite_mortar", "log": "oak_log", "copper": "copper_ingot", "ore": "iron_ore",
	"steel": "steel_ingot", "hide": "beast_hide", "cabbage": "cabbage",
}
const GOODS_ORDER: Array[String] = ["maul", "plate", "tower", "keg", "mortar", "log", "copper", "ore", "steel", "hide",
	"cabbage"]
const FIGHT_TAGS: Array[StringName] = [&"weapon", &"armor", &"shield"]

static var _items: ItemDatabase = null
static var _rows: Dictionary = {}


static func items() -> ItemDatabase:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
	return _items


## Brutus's real capacity (the character data, no tech)
static func brutus_cap() -> int:
	var path := ContentPaths.asset_file("characters", CHARACTER)
	var ch := load(path) as CharacterDef if ResourceLoader.exists(path) else null
	return ch.weight_capacity if ch != null else 0


static func cap_of(key: String) -> int:
	return CARD_CAP if key == CAP_CARD else brutus_cap()


## One good: {key, id, name, weight, cells, fight, rarity}
static func good(key: String) -> Dictionary:
	if _rows.has(key):
		return _rows[key]
	var def := items().get_def(StringName(String(GOODS.get(key, ""))))
	var row := {"key": key, "id": String(GOODS.get(key, "")), "name": Names.of(def) if def != null else key,
		"weight": ItemWeight.of(def), "cells": def.cell_count() if def != null else 0, "fight": false,
		"rarity": def.rarity if def != null else 0}
	if def != null:
		for t in FIGHT_TAGS:
			if def.has_tag(t):
				row["fight"] = true
	_rows[key] = row
	return row


static func weight_of(keys: Array) -> int:
	var sum := 0
	for k in keys:
		sum += int(good(String(k))["weight"])
	return sum


static func all_goods() -> Array[String]:
	return GOODS_ORDER.duplicate()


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
		g.connect_nodes(int(e[0]), int(e[1]), StringName(String(e[3])) if e.size() > 3 else &"", int(e[2]))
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
