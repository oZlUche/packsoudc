## P07-L2-11: the practice's own sample points, shops and starting pieces for the gardener (never a real run's map).
##
## Each chapter has natural points (a resource node searched as a grove: the search draws from the grove's own class
## of plant and beast materials, and a quarter of the time from the ordinary pool), ordinary search points (the
## ordinary pool only) and one ordinary shop. The finds are scripted, not rolled; each one is a real item that the real
## search rules ([SearchSession], the standard node rules) can give at that kind of point: [method pool_check] says
## where in the real pool it sits. Prices and the starting pieces are constructed.
class_name P07GardenerSeedPoints
extends RefCounted

const R := preload("res://core/run/faith/p07_gardener_seed.gd")

const NODE_RULES := "res://data/node_rules/standard.tres"
const GROVE := "grove"

const KIND_NATURAL := "natural"
const KIND_PLAIN := "plain"
const KIND_SHOP := "shop"

## key → {ch, kind, finds (natural / plain) or goods (shop)}
const POINTS := {
	"n1": {"ch": 1, "kind": KIND_NATURAL, "finds": ["dried_herbs", "datura_flower", "beast_hide"]},
	"n2": {"ch": 1, "kind": KIND_NATURAL, "finds": ["black_bean", "black_bean", "black_bean"]},
	"n3": {"ch": 1, "kind": KIND_NATURAL, "finds": ["mountain_yam", "long_scallion", "honeydew"]},
	"n4": {"ch": 1, "kind": KIND_NATURAL, "finds": ["big_pumpkin", "red_berry_cluster", "mountain_pear"]},
	"o1": {"ch": 1, "kind": KIND_PLAIN, "finds": ["turnip", "iron_ore"]},
	"o2": {"ch": 1, "kind": KIND_PLAIN, "finds": ["cabbage", "mint_bundle", "rice_sack"]},
	"m1": {"ch": 1, "kind": KIND_SHOP, "goods": ["honey_pomelo", "black_bean", "cabbage", "iron_ore"]},
	"n5": {"ch": 2, "kind": KIND_NATURAL, "finds": ["honey_pomelo", "fragrant_root"]},
	"o3": {"ch": 2, "kind": KIND_PLAIN, "finds": ["bitter_endive", "coarse_wheat_bundle"]},
	"m2": {"ch": 2, "kind": KIND_SHOP, "goods": ["mountain_yam", "turnip"]},
	"n6": {"ch": 3, "kind": KIND_NATURAL, "finds": ["dried_herbs", "honeydew"]},
	"m3": {"ch": 3, "kind": KIND_SHOP, "goods": ["cabbage"]},
}
const ORDER: Array[String] = ["n1", "n2", "n3", "n4", "o1", "o2", "m1", "n5", "o3", "m2", "n6", "m3"]
const CHAPTERS := 3

## Brought along / given at the start: [id, source]
const START: Array = [["black_bean", "own"], ["honey_pomelo", "own"], ["mountain_pear", "gift"]]
## Constructed prices: a buy costs this, a sale gives this
const PRICE := 2
const SELL := 1
const GOLD := 20

static var _check: Dictionary = {}


static func point(key: String) -> Dictionary:
	return POINTS.get(key, {})


static func kind_of(key: String) -> String:
	return String(point(key).get("kind", ""))


static func of_chapter(ch: int) -> Array[String]:
	var out: Array[String] = []
	for k in ORDER:
		if int(POINTS[k]["ch"]) == ch:
			out.append(k)
	return out


static func source_of(key: String) -> String:
	match kind_of(key):
		KIND_NATURAL:
			return R.SRC_NATURAL
		KIND_PLAIN:
			return R.SRC_PLAIN
		KIND_SHOP:
			return R.SRC_SHOP
	return ""


#region the real pool
## Where each scripted find sits in the real search pool: {id: {kind (in the grove's own class), share (in the
## ordinary pool), plant}} and the grove's own plants: {rows, grove_plants [ids], ok (each find can come at its point)}
static func pool_check() -> Dictionary:
	if not _check.is_empty():
		return _check
	var items := R.items()
	var rules := load(NODE_RULES) as NodeRules
	var rows := {}
	var plants: Array = []
	var ok := rules != null and rules.search != null
	if ok:
		var cands := SearchSession.candidates(rules.search, items)
		var tags: Array = (rules.search_kinds.get(GROVE, {}) as Dictionary).get("tags", [])
		for id in cands:
			var d := items.get_def(id)
			if SearchSession.in_kind(d, tags) and d.has_tag(R.PLANT_TAG):
				plants.append(String(id))
		for key in ORDER:
			var p: Dictionary = POINTS[key]
			for f in p.get("finds", []):
				var id := String(f)
				var d := items.get_def(StringName(id))
				var in_share := cands.has(StringName(id))
				var in_kind := d != null and SearchSession.in_kind(d, tags)
				rows[id] = {"kind": in_kind, "share": in_share, "plant": d != null and d.has_tag(R.PLANT_TAG)}
				var can := in_share or (String(p["kind"]) == KIND_NATURAL and in_kind)
				if not can:
					ok = false
	_check = {"rows": rows, "grove_plants": plants, "ok": ok}
	return _check
#endregion
