## P07-T36: a free practice "cook a soup and still keep the opening shield" for the gardener (practice only).
##
## Everything runs on [code]P07GardenerSeedPractice.open(cards)[/code] (L2-11): the sample searches a point of chapter 1,
## [code]piece_rows / pouch[/code] give each piece's source, whether it counts and why, [code]soup_look[/code] previews a soup
## (nothing changes), and a confirm calls [code]fight({"soup": [a, b]})[/code] once (or [code]fight()[/code] without a
## soup). The original holds 06S1 alone and cooks nothing. The goal: a soup really cooked and still 9 shield at this
## fight's opening. The verdict crosses the deduction record (pieces gone into the soup), the keep record (06P2's kinds
## this chapter), the kinds counted after the deduction, the shield the fight really opened with and whether the soup
## was ready (and, apart from that, whether it was drunk in the fight).
##
## Every op takes a trial (a Dictionary) and returns {ok, why, trial, res}; a refusal keeps the trial as it was. The
## trial keeps its acts and replays them on a fresh copy. A confirm carries its own id ("g<gen>c<n>"): the same id again
## returns the first answer and fights nothing; an id of an earlier copy (a retry, a plan or sample switch) is refused.
class_name P07TrialSoup
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const F := preload("res://core/run/faith/p07_gardener_seed_fight.gd")
const E := preload("res://core/run/faith/p07_gardener_seed_effect.gd")

const GOAL := 9
const S1 := "06S1"
const P2 := "06P2"
const P1 := "06P1"

## Samples: the points searched (in order) from the start
const SM_N4 := "n4"         # the card's sample: big pumpkin, red berries, mountain pear by hand; the pear given too
const SM_N2 := "n2"         # three black beans of one kind
const SM_N4N2 := "n4n2"     # n4 then n2: four kinds (the black beans one kind)
const SAMPLES: Array[String] = [SM_N4, SM_N2, SM_N4N2]
const SEARCHES := {SM_N4: ["n4"], SM_N2: ["n2"], SM_N4N2: ["n4", "n2"]}

## Plans: the cards held
const PL_ONE := "one"       # 06S1 alone
const PL_KEEP := "keep"     # 06S1 and 06P2
const PLANS: Array[String] = [PL_ONE, PL_KEEP]
const CARDS := {PL_ONE: [S1], PL_KEEP: [S1, P2]}

## Refusals of the trial itself (the rules' own reasons pass through)
const W_OK := ""
const W_BAD := "bad"
const W_NO_ACT := "no_act"
const W_HINTS := "hints"
const W_ONE := "one_pick"       # one piece chosen: a soup takes two
const W_PICKS := "two_picks"    # two pieces chosen already
const W_FOUGHT := "fought"      # this copy has had its fight
const W_REPLAY := "replay"      # the same confirm again: the first answer
const W_OLD := "old_confirm"    # a confirm of an earlier copy
const W_NONE := "no_confirm"    # nothing confirmed yet
const W_EAT_ONE := "eat_one"    # eating takes exactly one chosen piece

## Verdict
const ST_NONE := "none"
const ST_MET := "met"
const ST_NOT_YET := "not_yet"
const G_SOUP := "soup"          # no soup cooked
const G_SHIELD := "shield"      # the opening shield is short of 9


#region copies
## A fresh copy: the plan's cards, then the sample's searches
static func base(sample: String, plan: String) -> P07GardenerSeedPractice:
	var p := P.open(CARDS.get(plan, CARDS[PL_ONE]))
	for key in SEARCHES.get(sample, SEARCHES[SM_N4]):
		p.search(String(key))
	return p


static var _orig: Dictionary = {}


## The original: 06S1 alone on the same sample, nothing eaten, the fight without a soup (the same every time: kept)
static func original(sample: String) -> Dictionary:
	if _orig.has(sample):
		return (_orig[sample] as Dictionary).duplicate(true)
	var p := base(sample, PL_ONE)
	var bag := p.pouch()
	var out: Dictionary = p.fight()["out"]
	_orig[sample] = {"kinds": int(bag["kinds"]), "shield": int(bag["shield"]), "open": opening(out), "ids": kind_ids(bag)}
	return (_orig[sample] as Dictionary).duplicate(true)
#endregion


#region running
## Run [param acts] on a fresh copy: {p, rows [{seq, kind, ...}], done {id: seq}, last, fight {} (the confirmed fight)}
static func run(sample: String, plan: String, acts: Array) -> Dictionary:
	var p := base(sample, plan)
	var rows: Array = []
	var done := {}
	var last := ""
	var fight := {}
	for a in acts:
		var out := apply(p, a, done, rows.size(), not fight.is_empty())
		if String(out["why"]) != W_OK:
			continue
		if String(a[0]) == "fight":
			done[String(a[2])] = rows.size() + 1
			last = String(a[2])
			fight = out["fight"]
		rows.append(out["row"])
	return {"p": p, "rows": rows, "done": done, "last": last, "fight": fight}


## One act on [param p]: ["eat", uid] / ["fight", [a, b] or [], id]. Returns {why, row?, fight?}
static func apply(p: P07GardenerSeedPractice, a: Array, done: Dictionary, seq: int, fought: bool) -> Dictionary:
	match String(a[0]):
		"eat":
			if fought:
				return {"why": W_FOUGHT}
			var uid := int(a[1])
			var before := p.pouch()
			var counted := R.counts(before, uid)
			var id := String(p.piece(uid).get("id", ""))
			var why := p.eat(uid)
			if why != R.X_OK:
				return {"why": why}
			return {"why": W_OK, "row": {"seq": seq + 1, "kind": "eat", "uid": uid, "id": id, "counted": counted,
				"kept": kept_ids(p), "shield": p.shield_now()}}
		"fight":
			var cid := String(a[2])
			if done.has(cid):
				return {"why": W_REPLAY}
			if fought:
				return {"why": W_FOUGHT}
			var soup: Array = a[1]
			var res := p.fight({"soup": soup.duplicate()} if not soup.is_empty() else {})
			if String(res["why"]) != R.X_OK:
				return {"why": String(res["why"])}
			var got := read_fight(p, soup, res)
			return {"why": W_OK, "fight": got, "row": {"seq": seq + 1, "kind": "fight", "id": cid, "soup": soup.duplicate(),
				"shield": int(got["open"])}}
	return {"why": W_BAD}


## What the confirmed fight left: {soup [uids], gone [{uid, id}] (deducted), kept [ids] (06P2 this chapter), kinds,
## ids (the kinds counted after the deduction), plan_shield, open (the shield the fight really opened with), ready (a
## soup was made for this fight), drank {} (the soup's heal line, empty = not drunk), dead (the soup was used up at 0),
## mix {}, hp, max, out}
static func read_fight(p: P07GardenerSeedPractice, soup: Array, res: Dictionary) -> Dictionary:
	var out: Dictionary = res["out"]
	var plan: Dictionary = res["plan"]
	var gone: Array = []
	for u in soup:
		var pc := p.piece(int(u))
		gone.append({"uid": int(u), "id": String(pc.get("id", "")), "gone": String(pc.get("gone", ""))})
	var bag := p.pouch()
	var line: Dictionary = out["soup"]
	var uses := 0
	for u in p.record["uses"]:
		if String((u as Dictionary)["card"]) == S1:
			uses += 1
	return {"soup": soup.duplicate(), "gone": gone, "kept": kept_ids(p), "kinds": int(plan["kinds"]), "ids": kind_ids(bag),
		"plan_shield": int(plan["shield"]), "open": opening(out), "ready": not soup.is_empty() and uses > 0 and int(plan["soup"]) > 0,
		"drank": line if String(line.get("act", "")) == E.A_SOUP else {}, "dead": String(line.get("act", "")) == E.A_SOUP_DEAD,
		"mix": out["mix"], "hp": int(out["my_hp"]), "max": int(out["my_max"]), "out": out}


## The shield the fight opened with (the effect's own opening line; 0 = none)
static func opening(out: Dictionary) -> int:
	var l := F.line(out, E.A_OPEN)
	return int(l.get("shield", 0))


static func kind_ids(bag: Dictionary) -> Array:
	var ids: Array = []
	for row in bag["rows"]:
		ids.append(String((row as Dictionary)["id"]))
	return ids


## 06P2's keep record this chapter (empty when 06P2 is not held: nothing is kept then)
static func kept_ids(p: P07GardenerSeedPractice) -> Array:
	return R.kept(p.record, p.chapter()).duplicate() if p.holds(P2) else []
#endregion


#region trial
static func fresh(sample := SM_N4, plan := PL_ONE, gen := 1) -> Dictionary:
	return {"sample": sample if SAMPLES.has(sample) else SM_N4, "plan": plan if PLANS.has(plan) else PL_ONE, "acts": [],
		"picks": [], "n": 0, "gen": gen, "hint": 0, "goal": false}


static func _ok(t: Dictionary, res: Variant = null) -> Dictionary:
	return {"ok": true, "why": W_OK, "trial": t, "res": res}


static func _no(t: Dictionary, why: String, res: Variant = null) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": res}


static func _fought(t: Dictionary) -> bool:
	return not (run(String(t["sample"]), String(t["plan"]), t["acts"])["fight"] as Dictionary).is_empty()


## Choose / unchoose a piece (two at most; the order is kept)
static func pick(t: Dictionary, uid: int) -> Dictionary:
	var p: P07GardenerSeedPractice = run(String(t["sample"]), String(t["plan"]), t["acts"])["p"]
	if p.piece(uid).is_empty():
		return _no(t, W_BAD)
	var n := t.duplicate(true)
	var s: Array = n["picks"]
	if s.has(uid):
		s.erase(uid)
	elif s.size() >= 2:
		return _no(t, W_PICKS)
	else:
		s.append(uid)
	return _ok(n)


## Clear the choice: nothing is spent
static func cancel(t: Dictionary) -> Dictionary:
	var n := t.duplicate(true)
	n["picks"] = []
	return _ok(n)


## What the chosen pair would do (soup_look: nothing changes): {why, before, after, diff} or {} with fewer than two
static func preview(t: Dictionary) -> Dictionary:
	var s: Array = t["picks"]
	if s.size() != 2:
		return {}
	var p: P07GardenerSeedPractice = run(String(t["sample"]), String(t["plan"]), t["acts"])["p"]
	return p.soup_look(int(s[0]), int(s[1]))


## Eat the one chosen piece raw (before the fight)
static func eat(t: Dictionary) -> Dictionary:
	var s: Array = t["picks"]
	if s.size() != 1:
		return _no(t, W_EAT_ONE)
	return _act(t, ["eat", int(s[0])])


## Confirm: the fight with the chosen pair in the soup (none chosen = no soup)
static func confirm(t: Dictionary) -> Dictionary:
	var s: Array = t["picks"]
	if s.size() == 1:
		return _no(t, W_ONE)
	return _act(t, ["fight", s.duplicate(), "g%dc%d" % [int(t["gen"]), int(t["n"]) + 1]])


## Send confirm [param cid] again (a repeated or stale callback); empty = the last one of this copy
static func resend(t: Dictionary, cid := "") -> Dictionary:
	var out := run(String(t["sample"]), String(t["plan"]), t["acts"])
	var id := cid if cid != "" else String(out["last"])
	if id == "":
		return _no(t, W_NONE)
	if (out["done"] as Dictionary).has(id):
		return _no(t, W_REPLAY, out["fight"])
	return _no(t, W_OLD if not id.begins_with("g%dc" % int(t["gen"])) else W_NONE)


static func _act(t: Dictionary, a: Array) -> Dictionary:
	var before := run(String(t["sample"]), String(t["plan"]), t["acts"])
	var out := apply(before["p"], a, before["done"], (before["rows"] as Array).size(), not (before["fight"] as Dictionary).is_empty())
	if String(out["why"]) != W_OK:
		return _no(t, String(out["why"]))
	var n := t.duplicate(true)
	(n["acts"] as Array).append(a.duplicate(true))
	if String(a[0]) == "fight":
		n["n"] = int(n["n"]) + 1
	n["picks"] = []
	return _ok(n, out["row"])


static func undo(t: Dictionary) -> Dictionary:
	if (t["acts"] as Array).is_empty():
		return _no(t, W_NO_ACT)
	var n := t.duplicate(true)
	(n["acts"] as Array).pop_back()
	n["picks"] = []
	n["gen"] = int(t["gen"]) + 1     # a confirm made before the step back is stale
	return _ok(n)


static func _again(t: Dictionary, sample: String, plan: String) -> Dictionary:
	var n := fresh(sample, plan, int(t["gen"]) + 1)
	n["goal"] = bool(t["goal"])
	return n


static func retry(t: Dictionary) -> Dictionary:
	return _ok(_again(t, String(t["sample"]), String(t["plan"])))


static func switch_sample(t: Dictionary, sample: String) -> Dictionary:
	if not SAMPLES.has(sample):
		return _no(t, W_BAD)
	return _ok(_again(t, sample, String(t["plan"])))


static func switch_plan(t: Dictionary, plan: String) -> Dictionary:
	if not PLANS.has(plan):
		return _no(t, W_BAD)
	return _ok(_again(t, String(t["sample"]), plan))


static func show_goal(t: Dictionary, on: bool = true) -> Dictionary:
	var n := t.duplicate(true)
	n["goal"] = on
	if not on:
		n["hint"] = 0
	return _ok(n)


static func hint(t: Dictionary) -> Dictionary:
	if int(t["hint"]) >= 2:
		return _no(t, W_HINTS)
	var n := t.duplicate(true)
	n["hint"] = int(t["hint"]) + 1
	return _ok(n, hints(n))
#endregion


#region reading
## Each piece: {uid, id, src, held, gone, counts, why, kind, edible, chosen}
static func pieces(p: P07GardenerSeedPractice, picks: Array) -> Array:
	var out: Array = []
	for r in p.piece_rows():
		var row: Dictionary = (r as Dictionary).duplicate()
		row["edible"] = R.is_edible(String(row["id"]))
		row["chosen"] = picks.has(int(row["uid"]))
		out.append(row)
	return out


## Keep places left this chapter (06P2: the first two kinds eaten or cooked while counting); -1 = 06P2 not held
static func keep_left(p: P07GardenerSeedPractice) -> int:
	if not p.holds(P2):
		return -1
	return maxi(0, int(R.NUMBERS["p2_keep"]) - kept_ids(p).size())


## The verdict of a confirmed fight
static func judge(fight: Dictionary) -> Dictionary:
	var gaps: Array = []
	if not bool(fight["ready"]):
		gaps.append(G_SOUP)
	var short := maxi(0, GOAL - int(fight["open"]))
	if short > 0:
		gaps.append(G_SHIELD)
	return {"state": ST_MET if gaps.is_empty() else ST_NOT_YET, "gaps": gaps, "short": short,
		"agree": int(fight["open"]) == int(fight["plan_shield"]) and int(fight["plan_shield"]) == int(fight["kinds"]) * int(R.NUMBERS["per_kind"])}


static func result(t: Dictionary) -> Dictionary:
	var sample := String(t["sample"])
	var plan := String(t["plan"])
	var out := run(sample, plan, t["acts"])
	var p: P07GardenerSeedPractice = out["p"]
	var bag := p.pouch()
	var res := {"sample": sample, "plan": plan, "rows": out["rows"], "pieces": pieces(p, t["picks"]), "held": p.held(),
		"kinds": int(bag["kinds"]), "shield": int(bag["shield"]), "ids": kind_ids(bag), "kept": kept_ids(p),
		"keep_left": keep_left(p), "fight": out["fight"], "orig": original(sample), "preview": preview(t),
		"state": ST_NONE, "gaps": [], "short": 0, "agree": true}
	if not (out["fight"] as Dictionary).is_empty():
		var j := judge(out["fight"])
		res["state"] = String(j["state"])
		res["gaps"] = j["gaps"]
		res["short"] = int(j["short"])
		res["agree"] = bool(j["agree"])
	return res


## A pair on a fresh copy, confirmed (the card's rows): pair = ids picked in order, each the first held piece of that
## id and source ("mountain_pear@gift" names the given pear)
static func route(sample: String, plan: String, pair: Array, eats: Array = []) -> Dictionary:
	var t := fresh(sample, plan)
	for e in eats:
		t = pick(t, uid_of(t, String(e)))["trial"]
		var r := eat(t)
		t = r["trial"]
	for s in pair:
		t = pick(t, uid_of(t, String(s)))["trial"]
	var c := confirm(t)
	var res := result(c["trial"])
	res["why"] = String(c["why"])
	res["trial"] = c["trial"]
	return res


## The uid of the first held piece named [param name] ("id" or "id@src"); 0 = none
static func uid_of(t: Dictionary, tag: String) -> int:
	var parts := tag.split("@")
	var p: P07GardenerSeedPractice = run(String(t["sample"]), String(t["plan"]), t["acts"])["p"]
	for pc in p.pieces():
		var d: Dictionary = pc
		if bool(d["held"]) and String(d["id"]) == parts[0] and (parts.size() < 2 or String(d["src"]) == parts[1]):
			return int(d["uid"])
	return 0


## Hints by level: [[key, args], …]. Level 1 tells the materials from the shield; level 2 the order (the deduction
## first, then the kinds the opening counts). Nothing names a card to take
static func hints(t: Dictionary) -> Array:
	var out: Array = []
	if int(t["hint"]) < 1:
		return out
	var r := result(t)
	if String(r["state"]) == ST_MET:
		out.append(["h_met", []])
	elif (r["fight"] as Dictionary).is_empty():
		out.append(["h_first", []])
	elif (r["gaps"] as Array).has(G_SOUP):
		out.append(["h_soup", []])
	else:
		out.append(["h_shield", [int(r["short"]), int(r["fight"]["kinds"])]])
	if int(t["hint"]) >= 2:
		out.append(["h_order", [int(R.NUMBERS["per_kind"])]])
	return out
#endregion
