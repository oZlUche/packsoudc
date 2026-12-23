## P07-L2-11: no card / held but not used / used, for each of the gardener's eight cards, and the eight ids' expected
## versus tested difference. Fights come from [P07GardenerSeedFight] scenes, the rest from the practice's sample routes
## ([constant P07GardenerSeedPractice.ROUTES]).
class_name P07GardenerSeedCheck
extends RefCounted

const K := preload("res://core/run/faith/p07_gardener_seed_cards.gd")
const F := preload("res://core/run/faith/p07_gardener_seed_fight.gd")
const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")

## Each card: where it cannot act (unused) and where it does (used). Fights: [scene, tune]; routes: [route, variant].
## metric: hp (Health left), shield (the pouch's shield after the route), xp (experience from tasting)
const THREE := {
	"06P1": {"how": "fight", "metric": "hp", "unused": ["a1_mix_one", {}], "used": ["a1_mix", {}]},
	"06P2": {"how": "route", "metric": "shield", "unused": ["eat_own", P.HOLD], "used": ["eat_last", P.USE]},
	"06P3": {"how": "route", "metric": "shield", "unused": ["natural", P.HOLD], "used": ["plain", P.USE]},
	"06P4": {"how": "route", "metric": "xp", "unused": ["eat_own", P.HOLD], "used": ["eat_last", P.USE]},
	"06S1": {"how": "fight", "metric": "hp", "unused": ["a1_soup", {"soup": false}], "used": ["a1_soup", {}]},
	"06S2": {"how": "route", "metric": "shield", "unused": ["hand_on", P.HOLD], "used": ["hand_on", P.USE]},
	"06S3": {"how": "route", "metric": "shield", "unused": ["soil", P.HOLD], "used": ["soil", P.USE]},
	"06S4": {"how": "route", "metric": "shield", "unused": ["graft", P.HOLD], "used": ["graft", P.USE]},
}

static var _eight: Dictionary = {}


static func measure(card: String, at: Array, with_card: bool) -> int:
	var d: Dictionary = THREE[card]
	match String(d["how"]):
		"fight":
			var tune: Dictionary = (at[1] as Dictionary).duplicate()
			if not with_card:
				tune["held"] = []
			return int(F.play(String(at[0]), tune)["my_hp"])
		"route":
			var p := P.run_route(String(at[0]), String(at[1]) if with_card else P.NONE, {"cards": [card]})
			return int(p.record["xp"]) if String(d["metric"]) == "xp" else p.shield_now()
	return 0


## {card, metric, none_unused, held_unused, none_used, used, held_same, used_differs}
static func three_way(card: String) -> Dictionary:
	var d: Dictionary = THREE[card]
	var out := {"card": card, "metric": String(d["metric"]),
		"none_unused": measure(card, d["unused"], false), "held_unused": measure(card, d["unused"], true),
		"none_used": measure(card, d["used"], false), "used": measure(card, d["used"], true)}
	out["held_same"] = out["none_unused"] == out["held_unused"]
	out["used_differs"] = out["none_used"] != out["used"]
	return out


## The eight ids: {expected, tested (held but unused = no card, and used differs), diff, rows}
static func eight_ids(fresh: bool = false) -> Dictionary:
	if not _eight.is_empty() and not fresh:
		return _eight
	var tested: Array[String] = []
	var rows: Array = []
	for c in K.ALL:
		var r := three_way(c)
		rows.append(r)
		if bool(r["held_same"]) and bool(r["used_differs"]):
			tested.append(c)
	var diff: Array[String] = []
	for c in K.ALL:
		if not tested.has(c):
			diff.append(c)
	_eight = {"expected": K.ALL.duplicate(), "tested": tested, "diff": diff, "rows": rows}
	return _eight
