## P07-L2-07: the astrologer's eight character cards (04P1..04P4 passives, 04S1..04S4 event cards) and the five
## normal qual slots they are taken at (practice only; no real character, card table or level code is touched).
##
## Taking: only for an explicit faithless trip; at each of the five normal qual slots (6 / 12 / 18 / 24 / 30) one
## card, either a character card not taken yet or the generic fallback; slots in order; no card twice; at most five.
## The numbers are the design table's first-test values ([constant NUMBERS]).
class_name P07StarRerollCards
extends RefCounted

const P1 := "04P1"      # 择路: each arrival at a node you changed into a new type: +4 to each fight's first own weapon hit, up to 4 nodes
const P2 := "04P2"      # 移星: a change from exactly 2 or 3 edges gives a marker (up to 2); the first step that brings you closer to it costs 1 less time
const P3 := "04P3"      # 守成: the chapter's first fight: 8 shield a use left; later fights of the chapter: 4 a use left
const P4 := "04P4"      # 观星: the first arrival at each changed node: 4 base exp, up to 8 a chapter, nothing paid back
const S1 := "04S1"      # 双解
const S2 := "04S2"      # 远引
const S3 := "04S3"      # 悔棋
const S4 := "04S4"      # 避忌
const ALL: Array[String] = [P1, P2, P3, P4, S1, S2, S3, S4]
const PASSIVES: Array[String] = [P1, P2, P3, P4]
const SPECIALS: Array[String] = [S1, S2, S3, S4]
const GENERIC := "generic"

const NUMBERS := {
	"p1_hit": 4, "p1_max": 4,
	"p2_max": 2, "p2_dist": [2, 3], "p2_time": 1,
	"p3_first": 8, "p3_later": 4,
	"p4_exp": 4, "p4_max": 8,
}

const SLOTS: Array[int] = [6, 12, 18, 24, 30]

#region refusals of a take
const T_OK := ""
const T_NOT_FAITHLESS := "not_faithless"   # a god is chosen: the slots keep their original path
const T_NO_SLOT := "no_slot"               # all five slots are spent
const T_TAKEN := "taken"                   # that card is taken already
const T_UNKNOWN := "unknown"               # not one of the eight cards
#endregion


static func is_card(id: String) -> bool:
	return ALL.has(id)


static func is_passive(id: String) -> bool:
	return PASSIVES.has(id)


## The picks so far: [{slot, card}], in slot order
static func new_picks() -> Array:
	return []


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


static func take_why(picks: Array, card: String, faithless: bool = true) -> String:
	if not faithless:
		return T_NOT_FAITHLESS
	if next_slot(picks) < 0:
		return T_NO_SLOT
	if card != GENERIC and not is_card(card):
		return T_UNKNOWN
	if card != GENERIC and held_of(picks).has(card):
		return T_TAKEN
	return T_OK


## Take [param card] (or the generic fallback) at the next slot; returns the reason ("" = taken)
static func take(picks: Array, card: String, faithless: bool = true) -> String:
	var why := take_why(picks, card, faithless)
	if why == T_OK:
		picks.append({"slot": next_slot(picks), "card": card})
	return why
