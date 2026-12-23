## P07-L2-08: the scavenger's "pick it up on the way back" rules, pure (practice only; no run, map, ground or item
## counter is touched here).
##
## When it is judged (self-reliance plan, "回头捡"): a walk that really enters a normal node reached before, the
## first such return this chapter, intermediate nodes of a multi-step walk included. The map's start, waiting, a
## teleport, tidying in place, the not-yet-reached nodes of an interrupted walk, a forced move and the original
## special nodes are not. A judged node stays judged, hit or miss, so walking one edge back and forth cannot farm it.
## 35% a judgement, at most 3 hits a chapter; once full nothing more is judged. Picking it up adds no step.
##
## What is found: 1 / 2 / 3 items by 75 / 20 / 5; each item's class by common materials 45, ingredients 25,
## remedies 15, common minerals 15; its quality white 85 / green 15; class first, then quality, then evenly inside
## (the map gives no per-item weight); the same batch avoids a repeat while it can. Only items the map allows at a
## normal node: the item base's random-source list minus the map's search exclusions (treasure), minus loans, quest
## items, unique, signature, finished gear, money and protected items. An empty class or tier is left out and the
## rest renormalised. An empty pool spends no hit but the node stays checked.
##
## The cards' numbers are the design table's first-test values ([constant NUMBERS]); the streams are local
## (practice seed, chapter, node, what), never the global random stream.
class_name P07ScavengerReturn
extends RefCounted

const CHANCE := 0.35
const POCKET_CHANCE := 0.50      # 07S4: pay 1 time before the judgement
const AGAIN_CHANCE := 0.20       # 07S2: a miss, pay 1 time, one more try
const MAX_HITS := 3
const COUNT_WEIGHTS: Array[int] = [75, 20, 5]      # 1, 2, 3 items
const QUALITY_WEIGHTS: Array[int] = [85, 15]       # white, green

#region classes
const C_CRAFT := "craft"       # 普通工料: material / component, not mineral, not an ingredient
const C_FOOD := "food"         # 食材: ingredient
const C_REMEDY := "remedy"     # 药品: remedy
const C_ORE := "ore"           # 普通矿物: material with the mineral tag
const CLASSES: Array[String] = [C_CRAFT, C_FOOD, C_REMEDY, C_ORE]
const CLASS_WEIGHTS := {C_CRAFT: 45, C_FOOD: 25, C_REMEDY: 15, C_ORE: 15}
#endregion

#region why a step is not judged ("" = judged)
const J_OK := ""
const J_START := "start"           # the map's start (entered by spawning, not a return)
const J_FIRST := "first"           # never reached before: a first visit, not a return
const J_NOT_WALK := "not_walk"     # teleport, portal or forced move
const J_SPECIAL := "special"       # an original special node (or the start / exit)
const J_JUDGED := "judged"         # judged already this chapter (hit, miss or empty)
const J_FULL := "full"             # three hits this chapter
#endregion

#region why an item is not in the pool
const P_OK := ""
const P_CLASS := "no_class"        # not a common material, ingredient, remedy or mineral
const P_QUALITY := "quality"       # not white or green
const P_MAP := "map_excluded"      # the map's search exclusions (treasure)
const P_GEAR := "gear"             # finished gear
const P_MONEY := "money"           # bullion / valuables
const P_SOURCE := "source"         # not in the random-source list (quest, unique, signature, token, locked ...)
#endregion

## The tags that make an item finished gear
const GEAR_TAGS: Array[StringName] = [&"weapon", &"armor", &"shield", &"trinket", &"ammo"]
const MONEY_TAGS: Array[StringName] = [&"bullion", &"valuable"]

const NUMBERS := {
	"p1_mult": 2,                      # 07P1: the chosen class's weight x2
	"p2_misses": 2, "p2_store": 1, "p2_redeem": 2,     # 07P2: 2 different misses store 1 (at most 1), 2 a chapter
	"p3_cut": 1, "p3_max": 4,          # 07P3: -1 move weight a carried own find, at most 4, the heaviest first
	"p4_shield": 2, "p4_max": 6,       # 07P4: +2 opening shield a first return, at most 6 nodes a chapter
}


#region when it is judged
## Why entering [param id] now is not judged ("" = judged). [param origin] is where the node came from ("pool" =
## a normal node); [param walked] = a walking step (not a teleport, portal or forced move); [param seen] = it was
## reached before this step; [param judged] = judged already this chapter; [param hits] = hits this chapter.
static func judge_why(origin: String, walked: bool, seen: bool, judged: bool, hits: int, is_start: bool = false) -> String:
	if is_start:
		return J_START
	if not walked:
		return J_NOT_WALK
	if origin != "pool":
		return J_SPECIAL
	if not seen:
		return J_FIRST
	if judged:
		return J_JUDGED
	if hits >= MAX_HITS:
		return J_FULL
	return J_OK


static func chance_of(pocket: bool) -> float:
	return POCKET_CHANCE if pocket else CHANCE


## A local stream: practice seed, chapter, node, what ("first", "again", "batch", "swap", "split", "reserve")
static func stream(seed_base: int, chapter: int, id: int, what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:scavenge:%d:%d:%s" % [seed_base, chapter, id, what])
	return rng


static func roll(rng: RandomNumberGenerator, chance: float) -> bool:
	return rng.randf() < chance
#endregion


#region the pool
static func class_of(def: ItemDef) -> String:
	if def == null:
		return ""
	if def.has_tag(&"ingredient"):     # meat carries the material tag too: one class only, the ingredient first
		return C_FOOD
	if def.has_tag(&"remedy"):
		return C_REMEDY
	if def.has_tag(&"material") or def.has_tag(&"component"):
		return C_ORE if def.has_tag(&"mineral") else C_CRAFT
	return ""


## Why [param def] is not in the pool ("" = it is). [param sourced] = it is in the random-source list
static func pool_why(def: ItemDef, sourced: bool, exclude: Array) -> String:
	if def == null or not sourced:
		return P_SOURCE
	for t in exclude:
		if def.has_tag(StringName(String(t))):
			return P_MAP
	for t in MONEY_TAGS:
		if def.has_tag(t):
			return P_MONEY
	for t in GEAR_TAGS:
		if def.has_tag(t):
			return P_GEAR
	if class_of(def) == "":
		return P_CLASS
	if def.rarity < 0 or def.rarity > 1:
		return P_QUALITY
	return P_OK


## The pool: {class: [[white ids], [green ids]]}, ids sorted by text. [param exclude] = the map's search exclusions
static func pool_of(items: ItemDatabase, exclude: Array) -> Dictionary:
	var out := {}
	for c in CLASSES:
		out[c] = [[], []]
	if items == null:
		return out
	var sourced := {}
	for id in items.ids():
		sourced[StringName(id)] = true
	var all: Array = items.all_ids()
	Ids.sort(all)
	for id in all:
		var def := items.get_def(StringName(id))
		if pool_why(def, sourced.has(StringName(id)), exclude) == P_OK:
			((out[class_of(def)] as Array)[def.rarity] as Array).append(String(id))
	return out


static func empty_pool() -> Dictionary:
	var out := {}
	for c in CLASSES:
		out[c] = [[], []]
	return out


static func pool_size(pool: Dictionary) -> int:
	var n := 0
	for c in pool:
		for tier in pool[c]:
			n += (tier as Array).size()
	return n


## The class weights a draw uses: empty classes out, [param prefer] (07P1) x2
static func class_weights(pool: Dictionary, prefer: String = "") -> Dictionary:
	var out := {}
	for c in CLASSES:
		var tiers: Array = pool.get(c, [[], []])
		if (tiers[0] as Array).is_empty() and (tiers[1] as Array).is_empty():
			continue
		out[c] = int(CLASS_WEIGHTS[c]) * (int(NUMBERS["p1_mult"]) if c == prefer else 1)
	return out


## The quality weights inside [param c]: an empty tier out
static func quality_weights(pool: Dictionary, c: String) -> Array[int]:
	var tiers: Array = pool.get(c, [[], []])
	var out: Array[int] = []
	for r in 2:
		out.append(QUALITY_WEIGHTS[r] if not (tiers[r] as Array).is_empty() else 0)
	return out


## Index by integer weights (all zero = -1)
static func pick_weighted(rng: RandomNumberGenerator, weights: Array) -> int:
	var total := 0
	for w in weights:
		total += int(w)
	if total <= 0:
		return -1
	var at := rng.randi_range(0, total - 1)
	for i in weights.size():
		at -= int(weights[i])
		if at < 0:
			return i
	return weights.size() - 1


## One batch: [{id, cls, rarity}]. Empty pool = []
static func draw_batch(pool: Dictionary, rng: RandomNumberGenerator, prefer: String = "") -> Array:
	var out: Array = []
	var cw := class_weights(pool, prefer)
	if cw.is_empty():
		return out
	var count := pick_weighted(rng, COUNT_WEIGHTS) + 1
	var names: Array = cw.keys()
	var ws: Array = cw.values()
	var taken := {}
	for _i in count:
		var c := String(names[pick_weighted(rng, ws)])
		var r := pick_weighted(rng, quality_weights(pool, c))
		var ids: Array = (pool[c] as Array)[r]
		var fresh: Array = ids.filter(func(x: String) -> bool: return not taken.has(x))
		var from: Array = fresh if not fresh.is_empty() else ids
		var id := String(from[rng.randi_range(0, from.size() - 1)])
		taken[id] = true
		out.append({"id": id, "cls": c, "rarity": r})
	return out
#endregion


#region the event cards on a batch
## 07S1: one legal common material of the batch's highest tier ("" = none at that tier)
static func swap_for(batch: Array, pool: Dictionary, rng: RandomNumberGenerator) -> String:
	if batch.is_empty():
		return ""
	var top := 0
	for b in batch:
		top = maxi(top, int(b["rarity"]))
	var ids: Array = (pool.get(C_CRAFT, [[], []]) as Array)[top]
	if ids.is_empty():
		return ""
	return String(ids[rng.randi_range(0, ids.size() - 1)])


## The normal sell price (the chapter's shop rules, the item new)
static func sell_of(def: ItemDef, econ: EconomyRules) -> int:
	return ShopSession.sell_price_for(def, null, econ)


## 07S3: two whites of [param cls] whose sell prices together are at most [param price]: every such pair (a <= b by
## text), two different ones first; one of them by [param rng]. [] = none
static func split_for(cls: String, price: int, pool: Dictionary, items: ItemDatabase, econ: EconomyRules, rng: RandomNumberGenerator) -> Array:
	var whites: Array = (pool.get(cls, [[], []]) as Array)[0]
	var pairs: Array = []
	var same: Array = []
	for i in whites.size():
		for j in range(i, whites.size()):
			var a := String(whites[i])
			var b := String(whites[j])
			if sell_of(items.get_def(StringName(a)), econ) + sell_of(items.get_def(StringName(b)), econ) > price:
				continue
			if i == j:
				same.append([a, b])
			else:
				pairs.append([a, b])
	var from: Array = pairs if not pairs.is_empty() else same
	if from.is_empty():
		return []
	return from[rng.randi_range(0, from.size() - 1)]
#endregion


#region the passives
## 07P3: [{uid, weight}] of the carried own finds → {uid: cut}: the heaviest first (uid breaks a tie), at most 4,
## each by 1, never below 0
static func light_cuts(carried: Array) -> Dictionary:
	var rows := carried.duplicate()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["weight"]) > int(b["weight"]) or (int(a["weight"]) == int(b["weight"]) and int(a["uid"]) < int(b["uid"])))
	var out := {}
	for row in rows.slice(0, int(NUMBERS["p3_max"])):
		out[int(row["uid"])] = mini(int(NUMBERS["p3_cut"]), int(row["weight"]))
	return out


## 07P4: the opening shield from [param points] first returns this chapter
static func old_ground_shield(points: int) -> int:
	return int(NUMBERS["p4_shield"]) * mini(points, int(NUMBERS["p4_max"]))
#endregion


#region where a found item lands on the ground
## A cell across the ground ([member ItemStash.cell_norm] x); the first lands near the middle at half height, the
## next ones left, right, left ... about a cell apart, 0.12 s apart. [param reduced] = reduced motion: no fall
const LAND_GAP := 0.12
const LAND_Y := 0.5


static func land_plan(count: int, cell_x: float, reduced: bool) -> Array:
	var out: Array = []
	for i in count:
		var side := 0 if i == 0 else (-1 if i % 2 == 1 else 1) * ceili(i / 2.0)
		out.append({"spot": Vector2(0.5 + float(side) * cell_x, LAND_Y), "delay": 0.0 if reduced else LAND_GAP * float(i), "fall": not reduced})
	return out
#endregion
