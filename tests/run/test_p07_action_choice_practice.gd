## P07-L2-13 A2 the practice of one fixed battle point ([P07ActionChoicePractice]): the first hand lands and the page
## comes back with Wits 2/3, the next hand 70 % and slip away 100 % for 1; the lifted second hand read from the same
## snapshot (85, 95 with insight); one confirm one hand (the same request again answers the same, an older page is
## refused); dropping gives nothing back; a caught theft leaves fight and feint only; a failed escape roll is the
## fight; an escape stays on E, takes no step, survives save and read back, and challenging again (or walking away and
## back) is a new encounter with the free escape back and the enemy's items and hands kept; 01S5 at zero Wits; an
## empty enemy; another enemy; the observation's look and payment; a blocked fight; and nothing outside is touched.
extends RefCounted

const R := preload("res://core/run/faith/p07_action_choice.gd")
const P := preload("res://core/run/faith/p07_action_choice_practice.gd")

## Seeds of the practice: 16 lands the second hand (and 01S5 after it), 17 is caught on the second hand, 20 lands it
## and then fails 01S5; Marcus gets away at 16 (43 < 50) and not at 17 (83)
const LANDS := 20261216
const CAUGHT := 20261217
const CHAOS_FAILS := 20261220


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _why(p: P07ActionChoicePractice, act: String) -> String:
	var r := p.row(act)
	return "<none>" if r.is_empty() else String(r["why"])


## Steal once, take it and tidy back to the page
static func _hand(p: P07ActionChoicePractice, req: String) -> Dictionary:
	var r := p.request(R.A_STEAL, req, p.ver())
	if String(r["outcome"]) == "pick":
		p.take()
		p.tidy_done()
	return r


static func run_first_hand(t: TestCase) -> void:
	var p := P.open({"cards": ["01S5"]})
	t.eq([_why(p, R.A_FREE), _why(p, R.A_STEAL), p.row(R.A_STEAL)["pct"]], [R.X_OK, R.X_OK, 100], "arriving: flee free, steal 100 %")
	var r := p.request(R.A_STEAL, "h1", p.ver())
	t.eq([r["ok"], r["cost"], r["pct"], r["outcome"]], [true, 1, 100, "pick"], "the first hand: 1 Wit, 100 %, one item to pick")
	t.eq(p.stage(), R.ST_PICK, "picking")
	t.eq(r["got"] in ["a", "b", "c"], true, "it landed on one of the enemy's items")
	t.eq(p.take(), R.X_OK, "take it")
	t.eq([p.stage(), p.page()["cells"], p.page()["carried"]], [R.ST_TIDY, P.cells_of(r["got"]), [r["got"]]], "tidying, its raw cells counted")
	t.eq(_why(p, R.A_FIGHT), R.X_TIDYING, "while tidying nothing on the page")
	t.eq(p.tidy_done(), R.X_OK, "back to the page")
	var pg := p.page()
	t.eq([pg["stolen"], pg["left"], pg["cap"]], [1, 2, 3], "stolen 1 · Wits 2/3")
	var slip := p.row(R.A_SLIP)
	t.eq([p.row(R.A_STEAL)["pct"], slip["why"], slip["pct"], slip["cost"], _why(p, R.A_FIGHT)], [70, R.X_OK, 100, 1, R.X_OK], "steal again 70 %, slip away 100 % for 1, fight")
	t.eq([p.row(R.A_FREE), _why(p, R.A_AMBUSH)], [{}, R.X_STOLEN], "the free escape and the ambush are gone for this encounter")
	t.eq(_why(p, R.A_CHAOS), R.X_OK, "01S5 listed on its own")


static func run_second_hand(t: TestCase) -> void:
	var p := P.open({"tread": 3})
	_hand(p, "h1")
	t.eq(p.row(R.A_STEAL)["pct"], 85, "three 踩点, no insight: the second hand shows 85")
	var q := P.open({"tread": 3, "cards": ["01S3"]})
	q.probe(2, "o", q.ver())
	_hand(q, "h1")
	t.eq([q.row(R.A_STEAL)["pct"], q.snapshot()["insight"]], [95, 2], "with insight from the observation: 95")
	t.eq(R.steal_pct(2, int(q.snapshot()["tread"]), int(q.snapshot()["insight"]) > 0), q.row(R.A_STEAL)["pct"], "the page's number is the rule's number on the same snapshot")


static func run_once(t: TestCase) -> void:
	var p := P.open()
	var v0 := p.ver()
	var r1 := p.request(R.A_STEAL, "x", v0)
	var left: int = p.page()["left"]
	var r2 := p.request(R.A_STEAL, "x", v0)
	t.eq([r2["replay"], r2["roll"], r2["got"], r2["outcome"], p.page()["left"]], [true, r1["roll"], r1["got"], r1["outcome"], left], "the same request again: the first answer, nothing paid or rolled again")
	var stale := p.request(R.A_FIGHT, "y", v0)
	t.eq([stale["ok"], stale["why"], p.stage()], [false, P.X_STALE, R.ST_PICK], "a request made on an older page is refused; nothing changes")
	var picking := p.request(R.A_FIGHT, "z", p.ver())
	t.eq(picking["why"], R.X_PICKING, "while picking the fight waits")
	p.take()
	p.tidy_done()
	var before := p.to_dict()
	var bad := p.request("nothing", "w", p.ver())
	t.eq([bad["why"], p.to_dict()], [P.X_NOT_HERE, before], "an action not on the page changes nothing")


static func run_drop(t: TestCase) -> void:
	var p := P.open()
	var r := _hand(p, "h1")
	var cells := int(p.page()["cells"])
	t.eq(p.drop(String(r["got"])), R.X_OK, "drop what was stolen")
	t.eq([p.row(R.A_FREE), p.page()["cells"], p.enemy()["pool"].has(r["got"]), p.page()["carried"]], [{}, cells, false, []], "no free escape back, the cells stay counted, it does not return to the enemy")
	t.eq(p.drop("a" if r["got"] != "a" else "b"), P.X_NO_ITEM, "only what is carried can be dropped")


static func run_caught(t: TestCase) -> void:
	var p := P.open({"seed": CAUGHT, "cards": ["01S5", "01S4"]})
	_hand(p, "h1")
	var r := p.request(R.A_STEAL, "h2", p.ver())
	t.eq([r["ok"], r["cost"], r["pct"], r["outcome"], r["roll"] >= 70], [true, 1, 70, "forced", true], "the second hand is caught: 1 Wit paid all the same")
	t.eq(p.page()["left"], 1, "3 - 1 - 1")
	var got := {}
	for row in R.actions(p.snapshot()):
		got[String(row["id"])] = String(row["why"])
	t.eq(got, {R.A_SLIP: R.X_FORCED, R.A_CHAOS: R.X_FORCED, R.A_FIGHT: R.X_OK, R.A_FEINT: R.X_OK, R.A_AMBUSH: R.X_FORCED, R.A_STEAL: R.X_FORCED}, "caught: fight or feint only")
	t.eq(p.drop(String(p.page()["carried"][0])), R.X_OK, "tidying (dropping) is still allowed")
	t.eq(p.enemy()["pool"].size(), 2, "the item the caught hand did not get stays on the enemy")
	var f := p.request(R.A_FEINT, "f", p.ver())
	t.eq([f["ok"], f["outcome"], p.stage()], [true, "battle", R.ST_DONE], "feint back into the fight")


static func run_flee_roll(t: TestCase) -> void:
	var ok := P.open({"seed": LANDS, "role": "marcus"})
	var r := ok.request(R.A_FLEE, "f", ok.ver())
	t.eq([r["pct"], r["roll"], r["outcome"], ok.page()["stay"], ok.page()["countdown"]], [50, 43, "stay", true, P.COUNTDOWN], "Marcus at 50 %: 43 gets away, stays on E, no time taken")
	var bad := P.open({"seed": CAUGHT, "role": "marcus"})
	var b := bad.request(R.A_FLEE, "f", bad.ver())
	t.eq([b["roll"], b["outcome"], bad.stage(), bad.page()["outcome"]], [83, "battle", R.ST_DONE, "flee:battle"], "83 does not: straight into the fight")
	t.eq(bad.request(R.A_FLEE, "g", bad.ver())["why"], R.X_ENDED, "no second choice")
	t.eq(bad.page()["left"], 3, "nothing extra is paid")


static func run_stay_again(t: TestCase) -> void:
	var p := P.open()
	_hand(p, "h1")
	var taken := String(p.page()["carried"][0])
	var s := p.request(R.A_SLIP, "s", p.ver())
	t.eq([s["cost"], s["outcome"], p.page()["left"], p.page()["pos"], p.page()["countdown"]], [1, "stay", 1, "E", P.COUNTDOWN], "slip away: 1 Wit, still on E, no step, no time")
	t.eq(_why(p, R.A_FIGHT), R.X_ENDED, "the page stays closed while the hero stands there")
	var back := p.round_trip()
	t.eq([back.page(), back.snapshot()], [p.page(), p.snapshot()], "save and read back: still on E, the enemy still there, no page reopened")
	t.eq(back.rechallenge(), R.X_OK, "challenge again")
	t.eq([back.page()["no"], _why(back, R.A_FREE), back.row(R.A_STEAL)["pct"], back.enemy()["hands"]], [2, R.X_OK, 70, 1], "a new encounter: the free escape is back, the enemy's next hand is its second, 70")
	t.eq([back.enemy()["pool"].has(taken), back.page()["carried"], back.page()["cells"]], [false, [taken], 0], "what was taken stays taken and carried; this encounter's cells start at 0")
	var w := P.open()
	w.request(R.A_FREE, "f", w.ver())
	t.eq([w.walk("B"), w.page()["pos"], w.page()["countdown"]], [R.X_OK, "B", P.COUNTDOWN - 1], "walk on to B: one step, one countdown")
	t.eq(w.walk("A"), P.X_BAD, "no edge from B to A")
	t.eq([w.walk("E"), w.page()["no"], w.page()["countdown"], _why(w, R.A_FREE)], [R.X_OK, 2, P.COUNTDOWN - 2, R.X_OK], "back to E: another step, a new encounter, the enemy must be dealt with again")
	t.eq(P.open().walk("A"), P.X_NO_STAGE, "no walking off before choosing")


static func run_chaos_zero(t: TestCase) -> void:
	var p := P.open({"cards": ["01S5"], "left": 1})
	_hand(p, "h1")
	t.eq([p.page()["left"], _why(p, R.A_SLIP), _why(p, R.A_CHAOS)], [0, R.X_LEFT, R.X_OK], "Wits 0: slip greyed, 01S5 may still be tried")
	var c := p.request(R.A_CHAOS, "c", p.ver())
	t.eq([c["cost"], c["outcome"], p.page()["left"]], [0, "stay" if int(c["roll"]) < int(c["pct"]) else "battle", 0], "01S5 is free")
	var f := P.open({"seed": CHAOS_FAILS, "cards": ["01S5"]})
	_hand(f, "h1")
	_hand(f, "h2")
	var cf := f.request(R.A_CHAOS, "c", f.ver())
	t.eq([cf["pct"], cf["roll"], cf["outcome"], f.page()["outcome"]], [50, 52, "battle", "chaos:battle"], "52 at 50 fails: the fight at once")
	t.eq(f.request(R.A_SLIP, "s", f.ver())["why"], R.X_ENDED, "no slip away after it")


static func run_empty(t: TestCase) -> void:
	var p := P.open({"empty": true})
	t.eq(R.actions(p.snapshot()), R.actions(P.open().snapshot()), "before asking, an empty enemy looks like any other")
	var r := p.request(R.A_STEAL, "e", p.ver())
	t.eq([r["ok"], r["why"], r["cost"], r["roll"], p.page()["left"]], [false, R.X_EMPTY, 0, -1, 3], "asked: nothing to take, nothing paid, no roll")
	t.eq([_why(p, R.A_STEAL), _why(p, R.A_FREE)], [R.X_EMPTY, R.X_OK], "the steal key now greyed with its reason; the free escape untouched")
	var all := P.open({"seed": LANDS})
	_hand(all, "h1")
	_hand(all, "h2")
	var third := all.request(R.A_STEAL, "h3", all.ver())
	if String(third["outcome"]) == "pick":
		all.take()
		all.tidy_done()
		t.eq(_why(all, R.A_STEAL), R.X_EMPTY, "all three taken: steal greyed, known empty")
	else:
		t.eq(third["outcome"], "forced", "the third hand at 40 % was caught")


static func run_swap(t: TestCase) -> void:
	var p := P.open({"cards": ["01S3"]})
	p.probe(1, "o", p.ver())
	_hand(p, "h1")
	p.request(R.A_FREE if p.row(R.A_FREE).size() > 0 else R.A_SLIP, "s", p.ver())
	var carried: Array = p.page()["carried"]
	t.eq(p.swap_enemy(), R.X_OK, "another enemy takes the point")
	var e := p.enemy()
	t.eq([e["inst"], e["pool"].size(), e["hands"], e["probed"], e["insight"]], [2, 3, 0, 0, 0], "its own items, hand count, observation and insight")
	t.eq([p.page()["carried"], p.row(R.A_STEAL)["pct"], _why(p, R.A_FREE)], [carried, 100, R.X_OK], "the hero keeps what was taken; the new enemy's first hand is 100")


static func run_probe(t: TestCase) -> void:
	var p := P.open({"cards": ["01S3"]})
	var before := p.to_dict()
	var look := p.probe_look(2)
	t.eq([look["why"], look["countdown"], look["after"], look["first"], look["first_after"], look["way_out"], look["short"]], [R.X_OK, 9, 7, 1.2, 2.0, 6, false], "observe 2: countdown 9 → 7, the enemy's first move 1.2 → 2.0 s, the known way out 6")
	t.eq(p.to_dict(), before, "looking costs nothing")
	t.eq(p.probe_look(3)["short"], false, "9 → 6 still reaches the way out")
	var tight := P.open({"cards": ["01S3"], "countdown": 7})
	t.eq([tight.probe_look(2)["short"], tight.probe_look(3)["after"]], [true, 4], "7 → 5 is short of 6: the look warns, it does not pay")
	var r := p.probe(2, "o", p.ver())
	t.eq([r["ok"], p.page()["countdown"], p.snapshot()["insight"], p.snapshot()["probe"]], [true, 7, 2, true], "paid: 2 countdown, 2 insight")
	t.eq(p.probe(1, "o2", p.ver())["why"], P.X_PROBED, "no second purchase")
	t.eq(p.probe(2, "o", 0)["replay"], true, "the same request again answers the same")
	var q := P.open({"cards": ["01S3"]})
	_hand(q, "h1")
	t.eq(q.probe_look(1)["why"], P.X_ACTED, "not after a theft")
	t.eq(P.open().probe_look(1)["why"], P.X_NO_CARD, "without 01S3 nothing")
	t.eq(P.open({"cards": ["01S3"], "countdown": 1}).probe_look(2)["why"], P.X_TIME, "not more than the countdown left")


static func run_blocked(t: TestCase) -> void:
	var m := P.open({"role": "marcus", "fight_why": "no_weapon"})
	var r := m.request(R.A_FLEE, "f", m.ver())
	t.eq([r["ok"], r["why"], r["roll"], m.page()["left"]], [false, R.X_CANT_FIGHT, -1, 3], "another hero, the fight blocked: the try is refused, nothing rolled or paid")
	var a := P.open({"fight_why": "no_weapon"})
	var f := a.request(R.A_FREE, "f", a.ver())
	t.eq([f["ok"], f["outcome"]], [true, "stay"], "Andreus' free escape is not held up")
	m.set_fight_why("")
	t.eq(m.request(R.A_FLEE, "g", m.ver())["ok"], true, "the fight possible again: the try goes")


static func run_save(t: TestCase) -> void:
	var p := P.open({"cards": ["01S5", "01S3"], "tread": 2})
	var bad: Array = []
	var steps: Array[Callable] = [func(): p.probe(1, "o", p.ver()), func(): p.request(R.A_STEAL, "h1", p.ver()),
		func(): p.take(), func(): p.tidy_done(), func(): p.request(R.A_STEAL, "h2", p.ver())]
	for i in steps.size():
		steps[i].call()
		var rb := p.round_trip()
		if rb.snapshot() != p.snapshot() or rb.page() != p.page() or rb.to_dict() != p.to_dict():
			bad.append(i)
	t.eq(bad, [], "after every step the read-back is the same")
	var back := p.round_trip()
	var again := back.request(R.A_STEAL, "h1", 0)
	t.eq([again["replay"], again["outcome"]], [true, "pick"], "an old request answered from the save, not rolled again")



## Codex 8: one confirm is sent once, and an old answer does not carry into another encounter
static func run_other_encounter(t: TestCase) -> void:
	var p := P.open()
	var f := p.request(R.A_FREE, "f", p.ver())
	t.eq(p.request(R.A_FREE, "f", p.ver())["replay"], true, "same encounter: the first answer again")
	p.rechallenge()
	var old := p.request(R.A_FREE, "f", p.ver())
	t.eq([f["ok"], old["ok"], old["why"], old["replay"], p.stage(), p.page()["no"]], [true, false, P.X_STALE, false, R.ST_ARRIVE, 2], "a new encounter: the old request is refused as stale, nothing changes")
	var back := p.round_trip().request(R.A_FREE, "f", 0)
	t.eq([back["ok"], back["why"]], [false, P.X_STALE], "the same after a save and read back")
	var q := P.open({"cards": ["01S3"]})
	q.probe(1, "o", q.ver())
	q.request(R.A_FREE, "x", q.ver())
	q.rechallenge()
	t.eq(q.probe(1, "o", q.ver())["why"], P.X_STALE, "an observation answer does not carry over either")

static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var uid0 := ItemInstance._next_uid
	seed(20261219)
	var r0 := randi()
	seed(20261219)
	var p := P.open({"cards": ["01S5", "01S4", "01S3"]})
	p.probe(1, "o", p.ver())
	_hand(p, "h1")
	_hand(p, "h2")
	p.request(R.A_CHAOS, "c", p.ver())
	p.round_trip()
	t.eq(randi(), r0, "the global random stream is not drawn")
	t.eq(ItemInstance._next_uid, uid0, "no item uid is taken")
	t.eq(_user_files(), files, "nothing under user:// changes")
