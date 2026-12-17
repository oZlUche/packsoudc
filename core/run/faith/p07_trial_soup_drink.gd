## P07-T36 A2: when the soup is really drunk. The same fight input with and without 06P1, on the original fight
## implementation ([P07GardenerSeedFight.play_plan], kit "bare": no salve, so only the soup and the mix heal) and fixed
## constructed foes, at Health built to land exactly on half, below half once while alive, below half twice, never hit
## and dead. The plan is the one a met soup leaves (the card's row: 06S1 and 06P2, the hand-picked pear and red berries
## in the soup, three kinds still counted: 9 shield). Every number is read from the fight's own lines; a case without
## the soup line says "not triggered", never an estimate.
##
## Also the keep quota spent first ([method quota]): on n4 then n2 with 06S1 and 06P2, two counted kinds eaten raw before
## the soup use both keep places, so the soup's kinds stop counting; the same pair cooked first keeps them.
class_name P07TrialSoupDrink
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_soup.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const F := preload("res://core/run/faith/p07_gardener_seed_fight.gd")
const E := preload("res://core/run/faith/p07_gardener_seed_effect.gd")

## Foes hit at their cooldown; [constant F.BASE] gives 220 Health, half = 110. The shield (9) takes the first hit's top
const CASES := {
	"half": {"foe": [{"dmg": 119.0, "cd": 1.0}], "seconds": 1.5},                                    # 220 - (119 - 9) = 110
	"below": {"foe": [{"dmg": 131.0, "cd": 1.0}], "seconds": 1.5},                                   # 220 - 122 = 98
	"twice": {"foe": [{"dmg": 131.0, "cd": 1.0}, {"dmg": 40.0, "cd": 1.6}], "seconds": 1.9},         # 98, back up, then down again
	"full": {"foe": [{"dmg": 131.0, "cd": 1.0}], "seconds": 0.5},                                    # no hit before the end
	"lethal": {"foe": [{"dmg": 240.0, "cd": 1.0}], "seconds": 1.5},                                  # 220 - 231 < 0
}
const ORDER: Array[String] = ["half", "below", "twice", "full", "lethal"]


## The plan a met soup leaves (kinds after the deduction from the real practice), with or without 06P1
static func plan(with_p1: bool) -> Dictionary:
	var met := T.route(T.SM_N4, T.PL_KEEP, ["mountain_pear@natural", "red_berry_cluster"])
	var kinds := int((met["fight"] as Dictionary).get("kinds", 0))
	var held: Array = [T.S1]
	if with_p1:
		held.append(T.P1)
	return F.plan_of(kinds, held, true)


## One case: {case, p1, kinds, shield, max, pre (Health before the first hit), hit (raw), took (the shield's part),
## after (Health after the first hit), hits, soup (healed, -1 = not triggered), soup_dead, mix (healed, -1 = not
## triggered), end (Health at the end), lows (times Health went below half)}
static func play(key: String, with_p1: bool) -> Dictionary:
	var row: Dictionary = CASES[key].duplicate(true)
	row["kit"] = "bare"
	var pl := plan(with_p1)
	var out := F.play_plan(pl, row)
	var top := int(out["my_max"])
	var hp := top
	var pre := top
	var after := top
	var raw := 0
	var lows := 0
	var steps: Array = []
	for h in out["taken"]:
		steps.append({"t": int(h["t"]), "d": -int(h["amount"]), "raw": int(h["raw"]), "shield": int(h["shield"])})
	for h in out["heals"]:
		steps.append({"t": int(h["t"]), "d": int(h["amount"]), "by": String(h["by"])})
	steps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["t"]) < int(b["t"]) or (int(a["t"]) == int(b["t"]) and int(a["d"]) < int(b["d"])))
	var first := true
	for s in steps:
		var was := hp
		hp += int(s["d"])
		if int(s["d"]) < 0:
			if first:
				pre = was
				after = hp
				raw = int(s["raw"])
				first = false
			if hp * 100 < top * int(R.NUMBERS["s1_pct"]) and was * 100 >= top * int(R.NUMBERS["s1_pct"]):
				lows += 1
	var sl: Dictionary = out["soup"]
	var mx: Dictionary = out["mix"]
	return {"case": key, "p1": with_p1, "kinds": int(pl["kinds"]), "shield": int(pl["shield"]), "max": top, "pre": pre,
		"hit": raw, "took": F.shield_total(out), "after": after, "hits": (out["taken"] as Array).size(),
		"soup": int(sl.get("got", 0)) if String(sl.get("act", "")) == E.A_SOUP else -1, "soup_dead": String(sl.get("act", "")) == E.A_SOUP_DEAD,
		"mix": int(mx.get("got", 0)) if not mx.is_empty() else -1, "end": int(out["my_hp"]), "lows": lows,
		"dead": int(out["my_hp"]) <= 0}


static func table() -> Array:
	var out: Array = []
	for c in ORDER:
		for p1 in [false, true]:
			out.append(play(c, p1))
	return out


## The keep quota spent first: {eat_first {eats, soup, kept, kinds, open, ready}, soup_first {...}} on n4 then n2
static func quota() -> Dictionary:
	var t := T.fresh(T.SM_N4N2, T.PL_KEEP)
	var p: P07GardenerSeedPractice = T.run(T.SM_N4N2, T.PL_KEEP, [])["p"]
	var bag := p.pouch()
	var eats: Array = []
	var others: Array = []
	var kinds := {}
	for pc in p.pieces():
		var d: Dictionary = pc
		var uid := int(d["uid"])
		if not R.counts(bag, uid):
			continue
		if R.is_edible(String(d["id"])) and eats.size() < 2:
			eats.append(uid)
		elif others.size() < 2 and not kinds.has(String(d["id"])):
			others.append(uid)
			kinds[String(d["id"])] = true
	var a := t
	for u in eats:
		a = T.pick(a, u)["trial"]
		a = T.eat(a)["trial"]
	for u in others:
		a = T.pick(a, u)["trial"]
	var ra := T.result(T.confirm(a)["trial"])
	var b := t
	for u in others:
		b = T.pick(b, u)["trial"]
	var rb := T.result(T.confirm(b)["trial"])
	return {"eats": eats, "soup": others, "eat_first": _brief(ra), "soup_first": _brief(rb)}


static func _brief(r: Dictionary) -> Dictionary:
	var f: Dictionary = r["fight"]
	return {"kept": r["kept"], "kinds": int(f.get("kinds", -1)), "open": int(f.get("open", -1)), "ready": bool(f.get("ready", false)),
		"state": String(r["state"]), "ids": f.get("ids", [])}
