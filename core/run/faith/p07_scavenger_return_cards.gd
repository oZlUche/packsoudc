## P07-L2-08: the scavenger's eight character cards (07P1..07P4 passives, 07S1..07S4 event cards) and the five
## normal qual slots they are taken at (practice only; no real character, card table or level code is touched).
##
## Taking: only for an explicit faithless trip; at each of the five normal qual slots (6 / 12 / 18 / 24 / 30) one
## card, either a character card not taken yet or the generic fallback; slots in order; no card twice; at most five.
## 07P1 fixes its class when it is taken (common materials, ingredients, remedies or minerals).
class_name P07ScavengerReturnCards
extends RefCounted

const P1 := "07P1"      # 挑拣: the chosen class's weight x2, quality and count as they were
const P2 := "07P2"      # 记路: every 2 different misses this chapter store one extra white common material (1 stored, 2 a chapter)
const P3 := "07P3"      # 拆零: own finds still carried weigh 1 less to move, never below 0, at most 4, the heaviest first
const P4 := "07P4"      # 旧地: each different normal node's first walking return: +2 opening shield to later fights, at most 6
const S1 := "07S1"      # 换一包: before it lands, give up the batch for one common material of its highest tier
const S2 := "07S2"      # 再找一遍: a first return comes up empty: pay 1 time, one more try at 20%
const S3 := "07S3"      # 拆件: before it lands, one green find for two whites of its class, sell price not above it
const S4 := "07S4"      # 翻口袋: before the judgement, pay 1 time: 50% instead of 35%; not when full
const ALL: Array[String] = [P1, P2, P3, P4, S1, S2, S3, S4]
const PASSIVES: Array[String] = [P1, P2, P3, P4]
const SPECIALS: Array[String] = [S1, S2, S3, S4]
const GENERIC := "generic"

const SLOTS: Array[int] = [6, 12, 18, 24, 30]

#region refusals of a take
const T_OK := ""
const T_NOT_FAITHLESS := "not_faithless"   # a god is chosen: the slots keep their original path
const T_NO_SLOT := "no_slot"               # all five slots are spent
const T_TAKEN := "taken"                   # that card is taken already
const T_UNKNOWN := "unknown"               # not one of the eight cards
const T_PREFER := "prefer"                 # 07P1 needs one of the four classes
#endregion


static func is_card(id: String) -> bool:
	return ALL.has(id)


## The next free slot (level), -1 when all five are spent
static func next_slot(picks: Array) -> int:
	return SLOTS[picks.size()] if picks.size() < SLOTS.size() else -1


## Character cards held (the generic picks are left out)
static func held_of(picks: Array) -> Array[String]:
	var out: Array[String] = []
	for p in picks:
		var c := String(p.get("card", ""))
		if is_card(c):
			out.append(c)
	return out


## The class 07P1 was taken with ("" = not held)
static func prefer_of(picks: Array) -> String:
	for p in picks:
		if String(p.get("card", "")) == P1:
			return String(p.get("prefer", ""))
	return ""


## What the next slot offers: the character cards not taken yet, then the generic fallback
static func offer(picks: Array, faithless: bool = true) -> Array[String]:
	var out: Array[String] = []
	if not faithless or next_slot(picks) < 0:
		return out
	var held := held_of(picks)
	for c in ALL:
		if not held.has(c):
			out.append(c)
	out.append(GENERIC)
	return out


static func take_why(picks: Array, card: String, faithless: bool = true, prefer: String = "") -> String:
	if not faithless:
		return T_NOT_FAITHLESS
	if next_slot(picks) < 0:
		return T_NO_SLOT
	if card != GENERIC and not is_card(card):
		return T_UNKNOWN
	if card != GENERIC and held_of(picks).has(card):
		return T_TAKEN
	if card == P1 and not P07ScavengerReturn.CLASSES.has(prefer):
		return T_PREFER
	return T_OK


## Take [param card] (or the generic fallback) at the next slot; returns the reason ("" = taken)
static func take(picks: Array, card: String, faithless: bool = true, prefer: String = "") -> String:
	var why := take_why(picks, card, faithless, prefer)
	if why == T_OK:
		var row := {"slot": next_slot(picks), "card": card}
		if card == P1:
			row["prefer"] = prefer
		picks.append(row)
	return why
