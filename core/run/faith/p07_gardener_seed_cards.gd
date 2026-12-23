## P07-L2-11: the gardener's eight character cards (06P1..06P4 passives, 06S1..06S4 event cards) and the five normal
## qual slots they are taken at (practice only; no real character, card table or level code is touched).
##
## Taking: only for an explicit faithless trip; at each of the five normal qual slots (6 / 12 / 18 / 24 / 30) one
## card, either a character card not taken yet or the generic fallback; slots in order; no card twice; at most five.
## Eight cards do not fit one trip: the practice covers them in two trips ([constant TRIPS]).
class_name P07GardenerSeedCards
extends RefCounted

const ALL: Array[String] = ["06P1", "06P2", "06P3", "06P4", "06S1", "06S2", "06S3", "06S4"]
const PASSIVES: Array[String] = ["06P1", "06P2", "06P3", "06P4"]
const SPECIALS: Array[String] = ["06S1", "06S2", "06S3", "06S4"]
const GENERIC := "generic"

const SLOTS: Array[int] = [6, 12, 18, 24, 30]
## The two sample trips that cover all eight: eat (A1), then keep (A2), each with one generic slot
const TRIP_EAT := "eat"
const TRIP_KEEP := "keep"
const TRIPS := {
	TRIP_EAT: ["06P1", "06P2", "06P4", "06S1", GENERIC],
	TRIP_KEEP: ["06P3", "06S2", "06S3", "06S4", GENERIC],
}
const TRIP_KEYS: Array[String] = [TRIP_EAT, TRIP_KEEP]

#region refusals of a take
const T_OK := ""
const T_NOT_FAITHLESS := "not_faithless"   # a god is chosen: the slots keep their original path
const T_NO_SLOT := "no_slot"               # all five slots are spent
const T_TAKEN := "taken"                   # that card is taken already
const T_UNKNOWN := "unknown"               # not one of the eight cards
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
		var c := String((p as Dictionary).get("card", ""))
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


## A sample trip's picks (slots in order)
static func trip(key: String) -> Array:
	var picks: Array = []
	for c in TRIPS.get(key, []):
		take(picks, String(c))
	return picks


## Picks for [param held] in the order of [constant ALL]; what does not fit five slots is left out
static func picks_for(held: Array) -> Array:
	var picks: Array = []
	for c in ALL:
		if held.has(c):
			take(picks, c)
	return picks
