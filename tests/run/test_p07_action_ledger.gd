## P07-L2-14 A1 the shared chances ledger ([P07ActionLedger]): the card's check list (an ambush, then in the next fight
## a steal and a slip away, 3 → 2 → 1 → 0; coming back with nothing stolen leaves free; a rest gives 1; a read-back opens
## no new encounter; the same confirm never rolls again; the same rest called back again is still 1; a full rest keeps
## nothing; an empty pool, a stale confirm, a withdrawal, a failed write and a cancelled rest pay nothing), one hand at a
## time, the per-enemy and per-encounter records, another hero, the ransom, the first spend, and that nothing outside
## is touched.
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


## Send [param act] on the current page under id [param req]; [param input] is the fixed L2-13 record
static func _q(s: Dictionary, req: String, act: String, input: String = "", more: Dictionary = {}) -> Dictionary:
	var q := {"req": req, "enc": int(L.enc(s)["no"]), "ver": int(s["ver"]), "act": act, "input": input,
		"hand": L.next_hand(s)}
	for k in more:
		q[k] = more[k]
	return L.request(s, q)


static func _lr(s: Dictionary) -> Array:
	return [int(s["left"]), int(s["cap"])]


## Enter, steal (hit), take and tidy: back on the page
static func _steal_back(s: Dictionary, req: String, item: String, cells: int = 1) -> Dictionary:
	var r := _q(s, req, L.A_STEAL, L.IN_HIT, {"item": item, "cells": cells})
	var n: Dictionary = r["state"]
	n = L.took(n)["state"]
	return L.tidied(n)["state"]


static func run_card(t: TestCase) -> void:
	var s := L.fresh("R1")
	t.eq([_lr(s), L.text("chances") % [3, 3]], [[3, 3], "随机应变 3/3"], "a new run: Wits 3/3")
	s = L.enter(s, "s1:R1:m1:e1")["state"]
	var a := _q(s, "a1", L.A_AMBUSH)
	t.eq([a["ok"], a["res"]["cost"], a["res"]["outcome"], _lr(a["state"])], [true, 1, L.O_BATTLE, [2, 3]], "an ambush: 1 paid, the fight starts, 3 → 2")
	s = L.battle_over(a["state"], true)["state"]
	t.eq([L.stage(s), (s["enemies"] as Dictionary).has("s1:R1:m1:e1")], [L.ST_NONE, false], "won: the enemy and its record are gone")
	s = L.enter(s, "s1:R1:m1:e2")["state"]
	s = _steal_back(s, "b1", "silver_nugget")
	t.eq(_lr(s), [1, 3], "the next fight, a steal: 2 → 1")
	var slip := _q(s, "b2", L.A_SLIP)
	s = slip["state"]
	t.eq([slip["res"]["cost"], slip["res"]["outcome"], _lr(s), L.stage(s)], [1, L.O_STAY, [0, 3], L.ST_DONE], "slip away after the theft: 1 → 0, still on the point")
	s = L.rechallenge(s)["state"]
	t.eq([int(L.enc(s)["no"]), int(L.enc(s)["stolen"]), L.why_not(s, L.A_FREE), L.why_not(s, L.A_STEAL)], [3, 0, L.X_OK, L.X_LEFT], "challenge again: a new encounter, nothing stolen this time, free escape open, stealing at 0 greyed")
	var free := _q(s, "b3", L.A_FREE)
	s = free["state"]
	t.eq([free["res"]["cost"], free["res"]["outcome"], _lr(s)], [0, L.O_STAY, [0, 3]], "the free escape at 0: nothing paid")
	s = L.rest(s, "rest:R1:m1:n7")["state"]
	t.eq(_lr(s), [1, 3], "a rest: 1")
	var back := L.read_back(s)
	t.eq([back, int(L.enc(back)["no"]), L.stage(back)], [s, 3, L.ST_DONE], "save and read back: the same state, no new encounter, the page stays closed")
	var once := L.rest(back, "rest:R1:m1:n7")
	t.eq([once["ok"], once["why"], _lr(once["state"])], [false, L.X_REST_SEEN, [1, 3]], "the same rest called back again: still 1")


static func run_rest(t: TestCase) -> void:
	var s := L.fresh("R1")
	var full := L.rest(s, "r1")
	t.eq([full["ok"], full["res"]["gained"], _lr(full["state"])], [true, 0, [3, 3]], "a rest when full: nothing gained")
	s = full["state"]
	s = L.enter(s, "e")["state"]
	s = _q(s, "x", L.A_AMBUSH)["state"]
	t.eq(_lr(s), [2, 3], "after one spend 2/3")
	s = L.rest(s, "r2")["state"]
	t.eq(_lr(s), [3, 3], "the earlier full rest carried nothing over: one rest, one back")
	var cancel := L.rest(s, "r3", true)
	t.eq([cancel["ok"], cancel["why"], cancel["state"] == s, (s["rests"] as Array).has("r3")], [false, L.X_CANCELLED, true, false], "a cancelled rest: nothing, and its id is still free")
	t.eq(L.rest(s, "")["why"], L.X_BAD, "a rest needs its settlement id")


static func run_unpaid(t: TestCase) -> void:
	var s: Dictionary = L.enter(L.fresh("R1"), "e")["state"]
	var empty := _q(s, "q1", L.A_STEAL, L.IN_HIT, {"empty": true})
	var es: Dictionary = empty["state"]
	t.eq([empty["ok"], empty["why"], _lr(es), int(L.enemy(es)["hands"]), L.why_not(es, L.A_STEAL)], [false, L.X_EMPTY, [3, 3], 0, L.X_EMPTY], "an empty pool found on asking: nothing paid, no hand counted, stealing greyed from now on")
	var stale := L.request(s, {"req": "q2", "enc": int(L.enc(s)["no"]), "ver": int(s["ver"]) - 1, "act": L.A_AMBUSH})
	t.eq([stale["why"], stale["state"] == s], [L.X_STALE, true], "a confirm from an older page: refused, nothing changes")
	var wrong_enc := L.request(s, {"req": "q3", "enc": 9, "ver": int(s["ver"]), "act": L.A_AMBUSH})
	t.eq(wrong_enc["why"], L.X_STALE, "a confirm for another encounter: refused")
	var wrong_hand := L.request(s, {"req": "q4", "enc": int(L.enc(s)["no"]), "ver": int(s["ver"]), "act": L.A_STEAL, "input": L.IN_HIT, "hand": 2})
	t.eq(wrong_hand["why"], L.X_STALE, "a steal bound to another hand: refused")
	var sel: Dictionary = L.select(s, L.A_STEAL)["state"]
	var gone := L.withdraw(sel)
	t.eq([gone["ok"], String(L.enc(gone["state"])["sel"]), _lr(gone["state"])], [true, "", [3, 3]], "a withdrawn choice: nothing paid")
	t.eq(L.withdraw(s)["why"], L.X_NO_SEL, "nothing to withdraw")
	var step := _q(s, "q5", L.A_AMBUSH)
	var failed := L.attempt(s, step, false)
	t.eq([failed["ok"], failed["why"], failed["state"] == s, _lr(failed["state"])], [false, L.X_WRITE, true, [3, 3]], "the write failed: the old state stays, nothing paid")
	var retry := L.attempt(s, _q(s, "q5", L.A_AMBUSH), true)
	t.eq([retry["ok"], _lr(retry["state"])], [true, [2, 3]], "the same confirm again after the failed write goes once")
	var r0 := L.rest(s, "r", true)
	t.eq(r0["state"] == s, true, "a cancelled rest: nothing")


static func run_once(t: TestCase) -> void:
	var s: Dictionary = L.enter(L.fresh("R1"), "e")["state"]
	var first := _q(s, "h1", L.A_STEAL, L.IN_MISS)
	var after: Dictionary = first["state"]
	var again := L.request(after, {"req": "h1", "enc": 1, "ver": 0, "act": L.A_STEAL, "input": L.IN_HIT})
	t.eq([again["res"]["replay"], again["res"]["outcome"], again["state"] == after, _lr(after)], [true, L.O_FORCED, true, [2, 3]], "the same confirm again (even claiming a hit): the first answer, nothing rolled or paid again")
	var two := _q(s, "h2", L.A_STEAL, L.IN_HIT, {"item": "x"})
	var other := L.request(two["state"], {"req": "h3", "enc": 1, "ver": int(s["ver"]), "act": L.A_STEAL, "input": L.IN_HIT, "hand": 1})
	t.eq([other["why"], _lr(two["state"])], [L.X_STALE, [2, 3]], "two confirms on the same page: only one goes")
	var picking: Dictionary = two["state"]
	t.eq([L.why_not(picking, L.A_STEAL), L.why_not(picking, L.A_SLIP), L.why_not(picking, L.A_FIGHT)], [L.X_BUSY, L.X_BUSY, L.X_BUSY], "while picking: no hand, no slip, no fight")
	var tidy: Dictionary = L.took(picking)["state"]
	t.eq(L.why_not(tidy, L.A_STEAL), L.X_BUSY, "while tidying: still none")
	t.eq(L.dropped(tidy, "x")["ok"], true, "dropping while tidying is fine")
	var page: Dictionary = L.tidied(tidy)["state"]
	t.eq([L.why_not(page, L.A_STEAL), L.next_hand(page)], [L.X_OK, 2], "back on the page: the second hand may start")
	t.eq(L.tidied(page)["why"], L.X_BUSY, "tidied twice: refused")


static func run_caught(t: TestCase) -> void:
	var s: Dictionary = L.enter(L.fresh("R1"), "e")["state"]
	s = _steal_back(s, "h1", "a")
	var miss := _q(s, "h2", L.A_STEAL, L.IN_MISS)
	var c: Dictionary = miss["state"]
	t.eq([miss["res"]["cost"], miss["res"]["outcome"], _lr(c), L.stage(c)], [1, L.O_FORCED, [1, 3], L.ST_FORCED], "a miss still costs 1: caught")
	var shut: Array = []
	for act in [L.A_STEAL, L.A_SLIP, L.A_CHAOS, L.A_AMBUSH, L.A_FREE]:
		shut.append(L.why_not(c, act))
	t.eq(shut, [L.X_FORCED, L.X_FORCED, L.X_FORCED, L.X_FORCED, L.X_FORCED], "caught: no steal, slip, 01S5, ambush or free escape")
	t.eq([L.why_not(c, L.A_FIGHT), L.why_not(c, L.A_FEINT), L.dropped(c, "a")["ok"]], [L.X_OK, L.X_OK, true], "fight or 01S4, and tidying stays")
	var feint := _q(c, "f", L.A_FEINT)
	t.eq([feint["res"]["cost"], feint["res"]["outcome"]], [0, L.O_BATTLE], "01S4: free, into the fight")


static func run_records(t: TestCase) -> void:
	var s: Dictionary = L.enter(L.fresh("R1"), "k")["state"]
	s = _steal_back(s, "h1", "a", 2)
	s = _q(s, "f1", L.A_CHAOS, L.IN_STAY)["state"]
	t.eq([int(L.enc(s)["stolen"]), int(L.enc(s)["cells"]), L.enc(s)["tried"], int(L.enemy(s)["hands"]), L.enemy(s)["taken"]], [1, 2, [L.A_CHAOS], 1, ["a"]], "01S5 held: per encounter 1 stolen, 2 cells, one try; per enemy 1 hand, a taken")
	t.eq(_lr(s), [2, 3], "01S5 costs nothing")
	s = L.walk_off(s)["state"]
	t.eq([L.stage(s), int(L.enemy(s, "k")["hands"])], [L.ST_NONE, 1], "walked off: the encounter closes, the enemy's record stays")
	s = L.enter(s, "k")["state"]
	t.eq([int(L.enc(s)["no"]), int(L.enc(s)["stolen"]), int(L.enc(s)["cells"]), L.enc(s)["tried"], L.next_hand(s)], [2, 0, 0, [], 2], "back again: a new encounter resets stolen, cells and tries; the enemy's next hand is its second")
	var old := L.request(s, {"req": "h1", "enc": 2, "ver": int(s["ver"]), "act": L.A_STEAL, "input": L.IN_HIT, "hand": 2})
	t.eq([old["why"], old["res"]["replay"], old["state"] == s], [L.X_STALE, false, true], "an answer from the earlier encounter does not carry over")
	var s2 := L.enter(s, "other")
	t.eq(s2["why"], L.X_OPEN, "another enemy while this encounter is open: refused")
	t.eq(L.enter(L.fresh("R1"), "")["why"], L.X_BAD, "an enemy needs its key")
	t.eq(L.rechallenge(s)["why"], L.X_NOT_STAY, "challenge again only after getting away")


static func run_others(t: TestCase) -> void:
	var m: Dictionary = L.enter(L.fresh("R1", "marcus"), "e")["state"]
	var hero: Array = []
	for act in [L.A_AMBUSH, L.A_STEAL, L.A_SLIP, L.A_FREE, L.A_CHAOS, L.A_FEINT]:
		hero.append(L.why_not(m, act))
	t.eq(hero, [L.X_NOT_HERO, L.X_NOT_HERO, L.X_NOT_HERO, L.X_NOT_HERO, L.X_NOT_HERO, L.X_NOT_HERO], "another hero: none of Andreus' choices")
	var held := _q(m, "f", L.A_FLEE, L.IN_STAY)
	t.eq([held["res"]["cost"], held["res"]["outcome"], _lr(held["state"])], [0, L.O_STAY, [3, 3]], "another hero's flee: free, held")
	var lost := _q(m, "g", L.A_FLEE, L.IN_BATTLE)
	t.eq([lost["res"]["outcome"], L.stage(lost["state"]), L.why_not(lost["state"], L.A_FLEE)], [L.O_BATTLE, L.ST_DONE, L.X_ENDED], "a failed flee: straight into the fight, no second choice")
	t.eq(_q(m, "h", L.A_FLEE)["why"], L.X_BAD, "a flee needs its fixed record")
	t.eq(L.why_not(L.enter(L.fresh("R1"), "e")["state"], L.A_FLEE), L.X_NOT_HERO, "Andreus has the free escape, not the chance flee")


static func run_ransom(t: TestCase) -> void:
	var s: Dictionary = L.enter(L.fresh("R1"), "e")["state"]
	s = _q(s, "f", L.A_FIGHT)["state"]
	t.eq([_lr(s), L.why_not(s, L.A_HAGGLE)], [[3, 3], L.X_NOT_RANSOM], "a fight is free; no haggling before a defeat")
	s = L.battle_over(s, false)["state"]
	t.eq(L.stage(s), L.ST_RANSOM, "lost: the ransom")
	var none := _q(s, "h1", L.A_HAGGLE, L.IN_NO_DEAL)
	t.eq([none["why"], none["state"] == s], [L.X_NO_DEAL, true], "haggled with no deal (withdrawn or not paid): nothing charged")
	var deal := _q(s, "h2", L.A_HAGGLE, L.IN_DEAL)
	t.eq([deal["res"]["cost"], _lr(deal["state"]), L.ransom_done(deal["state"])["ok"]], [1, [2, 3], true], "a deal: 1 more, then the ransom settles")
	t.eq(L.ransom_done(s)["ok"], true, "begging without haggling settles too")
	var zero := L.fresh("R1")
	zero["left"] = 0
	zero = L.enter(zero, "e")["state"]
	zero = L.battle_over(_q(zero, "f", L.A_FIGHT)["state"], false)["state"]
	t.eq(L.why_not(zero, L.A_HAGGLE), L.X_LEFT, "at 0 no haggling (begging itself is not this module's)")


static func run_first_spend(t: TestCase) -> void:
	var s := L.fresh("R1")
	t.eq(int(s["first_spend_up"]), -1, "nothing spent yet")
	s["ups_opened"] = 2
	s = L.enter(s, "e")["state"]
	s = _q(s, "f", L.A_FREE)["state"]
	t.eq(int(s["first_spend_up"]), -1, "a free escape is no spend")
	s = L.rechallenge(s)["state"]
	s = _q(s, "a", L.A_AMBUSH)["state"]
	t.eq([int(s["first_spend_up"]), int(s["spent"])], [2, 1], "the first real spend notes how many upgrades were already offered")
	var n: Dictionary = L.new_run(s, "R2")["state"]
	t.eq([_lr(n), int(n["first_spend_up"]), n["enemies"], int(L.enc(n)["no"]), n["run"]], [[3, 3], -1, {}, 0, "R2"], "a new run: everything back to 3/3")


static func run_text(t: TestCase) -> void:
	var missing: Array = []
	for lang in ["zh", "en"]:
		for why in L.REASONS:
			if not (L.TEXT[lang] as Dictionary).has(why):
				missing.append([lang, why])
	t.eq(missing, [], "every reason has its zh and en text")
	t.eq(L.text("chances", "en") % [1, 4], "Wits 1/4", "en chances")


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var uid0 := ItemInstance._next_uid
	seed(20261219)
	var r0 := randi()
	seed(20261219)
	var s: Dictionary = L.enter(L.fresh("R1"), "e")["state"]
	var keep: Dictionary = s.duplicate(true)
	_q(s, "a", L.A_STEAL, L.IN_HIT, {"item": "x"})
	L.rest(s, "r")
	L.select(s, L.A_STEAL)
	t.eq(s, keep, "the state passed in is never changed")
	t.eq(randi(), r0, "the global random stream is not drawn")
	t.eq(ItemInstance._next_uid, uid0, "no item uid is taken")
	t.eq(_user_files(), files, "nothing under user:// changes")
