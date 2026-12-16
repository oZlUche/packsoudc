## P07-L2-12: each card three ways: no card, held but not used, used. A card "not used" plays a scene where its
## condition is not met; "used" plays the scene where it is. Held-but-unused must equal no card; used must differ
## from no card in the same scene. [method eight_ids] lists what was tested against the eight ids (A1 covers the five
## look cards; the appraisal cards come with A2).
class_name P07AppraiserCheckCheck
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const K := preload("res://core/run/faith/p07_appraiser_check_cards.gd")
const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")

## card → [metric, what the "used" scene does]
const THREE := {
	"08P1": ["shield", "three prechecks (broadswords, mail), then a fight: the numeric ones in force"],
	"08P2": ["slots", "one precheck of both slots of the second broadsword"],
	"08P3": ["dealt", "three prechecks, then a fight: the weapons hit harder"],
	"08P4": ["chance", "three different pieces prechecked: the next ordinary search"],
	"08S4": ["ranges", "a precheck of the mail with its space range asked"],
}
const A1_IDS: Array[String] = ["08P1", "08P2", "08P3", "08P4", "08S4"]


## One scene for [param card] with [param cards] held; [param use] = the scene where it plays. Returns the metric
static func scene(card: String, cards: Array, use: bool) -> int:
	var p := P.open(cards, {"cat": "numeric"})
	match card:
		"08P1", "08P3":
			if use:
				p.check(p.uid_of("sw_a"), [0])
				p.check(p.uid_of("sw_b"), [0])
				p.check(p.uid_of("mail"), [0])
			var out: Dictionary = p.fight()["out"]
			return int(out["shield"]) if card == "08P1" else int(out["dealt"])
		"08P2":
			var u := p.uid_of("sw_b")
			if use and p.check(u, [0, 1]) == R.X_OK:
				return R.seen_slots(p.record, u).size()
			p.check(u, [0])
			return R.seen_slots(p.record, u).size()
		"08P4":
			if use:
				p.check(p.uid_of("sw_a"), [0])
				p.check(p.uid_of("sw_b"), [0])
				p.check(p.uid_of("mail"), [0])
			return int(round(p.chance(0)))
		"08S4":
			var u := p.uid_of("mail")
			if use and p.check(u, [0], {"slot": 0, "cat": "space"}) == R.X_OK:
				return 1
			p.check(u, [0])
			var n := 0
			for c in p.record["checks"]:
				if not ((c as Dictionary)["s4"] as Dictionary).is_empty():
					n += 1
			return n
	return 0


## {card, metric, none_unused, held_unused, none_used, used}
static func three_way(card: String) -> Dictionary:
	return {"card": card, "metric": String(THREE[card][0]), "none_unused": scene(card, [], false),
		"held_unused": scene(card, [card], false), "none_used": scene(card, [], true), "used": scene(card, [card], true)}


## {rows [three_way], expected [ids], tested [ids], diff [expected not tested], ok}
static func eight_ids(ids: Array[String] = A1_IDS) -> Dictionary:
	var rows: Array = []
	var tested: Array[String] = []
	for c in ids:
		if not THREE.has(c):
			continue
		var r := three_way(c)
		rows.append(r)
		if int(r["held_unused"]) == int(r["none_unused"]) and int(r["used"]) != int(r["none_used"]):
			tested.append(c)
	var diff: Array[String] = []
	for c in ids:
		if not tested.has(c):
			diff.append(c)
	return {"rows": rows, "expected": ids.duplicate(), "tested": tested, "diff": diff, "ok": diff.is_empty()}
