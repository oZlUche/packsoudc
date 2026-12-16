## P07-L2-10: Brutus's "when to drop the load" rules, pure (practice only; no run, map, board, wallet or item counter
## is touched here).
##
## Weight is always the settled raw number (the sum of the items' real weights), never a shown percentage: a tier is
## reached by whole-number comparison (51 of 64 shows as 80% but is below 80%; 52 is not).
##
## A1, is going light worth it:
## - 03P1 以身护货: the opening shield at a fight's start from weight / capacity: 50% / 80% / 100% give 8 / 16 / 24,
##   the highest tier only; over 100% gives no more.
## - 03P2 轻装赶路: below half load (weight x 2 < capacity), each first walking arrival at 3 different normal nodes
##   stores one cut (at most 1 stored; while one is stored nothing more is counted). The next normal move below half
##   load costs 1 less time (down to 0; a move that already costs 0 keeps the store). At most 3 cuts cashed a chapter.
## - 03S1 扛过去: before a normal move with overweight extra time, pay 1 gold more to cancel at most 1 of that extra time.
## - 03S2 疾走: before a normal move below half load, pay 3 gold more: the base time -1, never below 1. Not on the same
##   step as a 03P2 cut (the stored cut stays).
## The hard cap is checked first: over it no move is made and nothing is charged; the same for a cancelled use, a use
## with nothing to gain and too little gold.
##
## Overweight extra time follows the game's own load rules ([EncumbranceRules] standard): a level with a travel
## multiplier makes a move cost base x multiplier; the extra is base x (multiplier - 1). The game has no hard cap on
## weight, so the practice's hard cap is a labelled sample ([constant NUMBERS] hard_mult x capacity).
##
## A normal move is a walking step chosen by the player (also back to a node reached before). Waiting in place, a
## teleport (portal road) and a forced move are not normal moves: they never count, never cash and take no card.
class_name P07BrutusLoad
extends RefCounted

const NUMBERS := {
	"p1_tiers": [[50, 8], [80, 16], [100, 24]],     # 03P1: [percent of capacity, opening shield], highest only
	"p2_need": 3, "p2_store": 1, "p2_cash": 3, "p2_cut": 1,     # 03P2
	"s1_fee": 1, "s1_cut": 1,                        # 03S1
	"s2_fee": 3, "s2_cut": 1, "s2_floor": 1,         # 03S2
	"hard_mult_x10": 25,                             # sample hard cap: capacity x 2.5 (the game has none)
}

#region why a move or a use is refused ("" = fine)
const W_OK := ""
const W_OVER_HARD := "over_hard"       # the weight is over the hard cap: no move at all
const W_NO_ROAD := "no_road"           # not a neighbour
const W_NOT_HELD := "not_held"         # that card is not held
const W_NOT_NORMAL := "not_normal"     # a teleport or a forced move takes no card
const W_NOT_OVER := "not_over"         # 03S1: this move has no overweight extra time
const W_NOT_LIGHT := "not_light"       # 03S2: not below half load
const W_NO_GAIN := "no_gain"           # 03S2: the base time is 1 already
const W_NO_GOLD := "no_gold"           # too little gold for the fee
#endregion

#region why a walking arrival did not count for 03P2 ("" = counted)
const C_OK := ""
const C_NOT_HELD := "not_held"
const C_NOT_WALK := "not_walk"         # teleport, forced move
const C_NOT_LIGHT := "not_light"       # the walk was made at half load or more
const C_SPECIAL := "special"           # the start, a shop, the exit... not a normal node
const C_SEEN := "seen"                 # reached before (a return is not a first arrival)
const C_STORED := "stored"             # a cut is stored already: nothing more is counted
#endregion

#region why a stored cut was not cashed on a move ("" = cashed, "none" = nothing stored)
const P_OK := ""
const P_NONE := "none"
const P_NOT_NORMAL := "not_normal"
const P_NOT_LIGHT := "not_light"
const P_S2 := "s2"                     # 03S2 on this step: the store stays
const P_CHAPTER := "chapter"           # 3 cashed this chapter
const P_ZERO := "zero"                 # the move costs 0 already
#endregion


#region weight
static func half_light(weight: int, cap: int) -> bool:
	return cap > 0 and weight * 2 < cap


## 03P1's tier: 0 = under 50%, 1 / 2 / 3 = 50% / 80% / 100% or more (whole numbers, no rounding)
static func tier_of(weight: int, cap: int) -> int:
	if cap <= 0:
		return 0
	var tier := 0
	var tiers: Array = NUMBERS["p1_tiers"]
	for i in tiers.size():
		if weight * 100 >= cap * int(tiers[i][0]):
			tier = i + 1
	return tier


## 03P1's opening shield (0 under 50%)
static func shield_of(weight: int, cap: int) -> int:
	var tier := tier_of(weight, cap)
	return int(NUMBERS["p1_tiers"][tier - 1][1]) if tier > 0 else 0


## The percent a tier needs (0 for tier 0)
static func tier_pct(tier: int) -> int:
	return int(NUMBERS["p1_tiers"][tier - 1][0]) if tier > 0 and tier <= (NUMBERS["p1_tiers"] as Array).size() else 0


## The least weight that reaches [param tier] at [param cap]
static func tier_floor(tier: int, cap: int) -> int:
	if tier <= 0 or cap <= 0:
		return 0
	return ceili(float(cap * tier_pct(tier)) / 100.0)


## The sample hard cap
static func hard_cap(cap: int) -> int:
	return floori(float(cap * int(NUMBERS["hard_mult_x10"])) / 10.0) if cap > 0 else 0


static func over_hard(weight: int, cap: int) -> bool:
	return cap > 0 and weight > hard_cap(cap)


static func rules() -> EncumbranceRules:
	return EncumbranceRules.standard()


## The game's load level (0 = light) and its travel multiplier
static func level_of(weight: int, cap: int) -> int:
	var r := rules()
	return r.level_of(weight, cap) if r != null else 0


static func travel_mult(weight: int, cap: int) -> int:
	var r := rules()
	return r.travel_mult_of(level_of(weight, cap)) if r != null else 1


## The overweight extra time a move of [param base] costs at this weight
static func extra_of(base: int, weight: int, cap: int) -> int:
	return base * (travel_mult(weight, cap) - 1)


## The least weight whose game level has a travel multiplier (the start of the extra time)
static func extra_floor(cap: int) -> int:
	var r := rules()
	if r == null or cap <= 0:
		return 0
	for i in r.levels.size():
		if r.travel_mult_of(i + 1) > 1:
			return floori(float(cap) * r.levels[i].over) + 1
	return 0
#endregion


#region one move
## The bill of one move. [param m]: {kind "step" / "teleport" / "forced", base, weight, cap, gold, held [cards],
## stored (0 / 1), cashed (cuts cashed this chapter), s1, s2 (asked)}. Returns {why, base, extra, time, old,
## fee, s1 {asked, why, cut}, s2 {asked, why, cut}, p2 {why, cut}, normal, light, over_hard}:
## [code]old[/code] is the time without any card (the game's own bill), [code]why[/code] refuses the whole move.
static func bill(m: Dictionary) -> Dictionary:
	var held: Array = m.get("held", [])
	var base := maxi(0, int(m.get("base", 1)))
	var weight := int(m.get("weight", 0))
	var cap := int(m.get("cap", 0))
	var gold := int(m.get("gold", 0))
	var kind := String(m.get("kind", "step"))
	var normal := kind == "step"
	var light := half_light(weight, cap)
	var extra := extra_of(base, weight, cap)
	var out := {"why": W_OK, "base": base, "extra": extra, "time": base + extra, "old": base + extra, "fee": 0,
		"s1": {"asked": bool(m.get("s1", false)), "why": "", "cut": 0},
		"s2": {"asked": bool(m.get("s2", false)), "why": "", "cut": 0},
		"p2": {"why": P_NONE, "cut": 0}, "normal": normal, "light": light,
		"over_hard": over_hard(weight, cap), "level": level_of(weight, cap)}
	if bool(out["over_hard"]):
		out["why"] = W_OVER_HARD
		return out
	var fee := 0
	if bool(out["s1"]["asked"]):
		var w := s1_why(held, normal, extra, gold - fee)
		out["s1"]["why"] = w
		if w != W_OK:
			out["why"] = w
			return out
		fee += int(NUMBERS["s1_fee"])
		out["s1"]["cut"] = mini(int(NUMBERS["s1_cut"]), extra)
	if bool(out["s2"]["asked"]):
		var w2 := s2_why(held, normal, light, base, gold - fee)
		out["s2"]["why"] = w2
		if w2 != W_OK:
			out["why"] = w2
			return out
		fee += int(NUMBERS["s2_fee"])
		out["s2"]["cut"] = base - maxi(int(NUMBERS["s2_floor"]), base - int(NUMBERS["s2_cut"]))
	var time := base + extra - int(out["s1"]["cut"]) - int(out["s2"]["cut"])
	var pw := p2_why(held, int(m.get("stored", 0)), int(m.get("cashed", 0)), normal, light,
		bool(out["s2"]["asked"]), time)
	out["p2"]["why"] = pw
	if pw == P_OK:
		out["p2"]["cut"] = mini(int(NUMBERS["p2_cut"]), time)
		time -= int(out["p2"]["cut"])
	out["time"] = time
	out["fee"] = fee
	return out


static func s1_why(held: Array, normal: bool, extra: int, gold: int) -> String:
	if not held.has("03S1"):
		return W_NOT_HELD
	if not normal:
		return W_NOT_NORMAL
	if extra <= 0:
		return W_NOT_OVER
	if gold < int(NUMBERS["s1_fee"]):
		return W_NO_GOLD
	return W_OK


static func s2_why(held: Array, normal: bool, light: bool, base: int, gold: int) -> String:
	if not held.has("03S2"):
		return W_NOT_HELD
	if not normal:
		return W_NOT_NORMAL
	if not light:
		return W_NOT_LIGHT
	if base <= int(NUMBERS["s2_floor"]):
		return W_NO_GAIN
	if gold < int(NUMBERS["s2_fee"]):
		return W_NO_GOLD
	return W_OK


static func p2_why(held: Array, stored: int, cashed: int, normal: bool, light: bool, s2: bool, time: int) -> String:
	if not held.has("03P2") or stored <= 0:
		return P_NONE
	if not normal:
		return P_NOT_NORMAL
	if not light:
		return P_NOT_LIGHT
	if s2:
		return P_S2
	if cashed >= int(NUMBERS["p2_cash"]):
		return P_CHAPTER
	if time <= 0:
		return P_ZERO
	return P_OK


## Does a walking arrival count for 03P2. [param origin] "pool" = a normal node; [param seen] = reached before
## (this chapter's map); [param light] = the walk was made below half load; [param stored] = a cut is stored.
static func count_why(held: Array, walked: bool, light: bool, origin: String, seen: bool, stored: int) -> String:
	if not held.has("03P2"):
		return C_NOT_HELD
	if not walked:
		return C_NOT_WALK
	if not light:
		return C_NOT_LIGHT
	if origin != "pool":
		return C_SPECIAL
	if seen:
		return C_SEEN
	if stored >= int(NUMBERS["p2_store"]):
		return C_STORED
	return C_OK
#endregion
