## P07-L2-17 A2 · 三趟可操作对照：每趟至多五张、按正常位选进来；放弃、成功、失败、败后支付；重放；应测减实测
extends RefCounted

const C := preload("res://core/run/faith/p07_andreus_combos.gd")
const AC := preload("res://core/run/faith/p07_action_choice.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")
const TR := preload("res://core/run/faith/p07_andreus_combos_trip.gd")
const PR := preload("res://core/run/faith/p07_andreus_combos_practice.gd")


static func final(trip: int, name: String) -> P07AndreusCombosPractice:
	return PR.run_route(trip, name)["practice"]


static func run_cards(t) -> void:
	var all: Array = []
	for trip in TR.TRIP_IDS:
		var s := TR.fresh(trip, 1)
		var cards: Array = s["cards"]
		t.check(cards.size() <= C.MAX_CARDS, "trip %d: at most five character cards" % trip)
		var levels: Array = (s["slots"]["slots"] as Array).map(func(x): return int(x["level"]))
		t.eq(levels, C.SLOTS.slice(0, cards.size()), "trip %d: picked at the normal slots in order" % trip)
		for id in cards:
			if not id in all:
				all.append(id)
	all.sort()
	t.eq(all, C.IDS, "three trips together hold all ten")


static func run_trip_one(t) -> void:
	var g := final(1, "give_up").state
	t.eq([g["outcome"], g["left"], g["countdown"], (g["scout"]["marks"] as Array).size()], [TR.O_STAY, 3, 10, 1],
		"give up: free, still here, the Mark is kept")
	var w := final(1, "raid_win").state
	var f: Dictionary = w["fight"]
	t.eq([f["start_hp"], f["foe_first"], f["me_first"], w["left"]], [150, 16, 9, 2], "Rush + one Mark: 150 left, 1.6 s vs 0.9 s, one use")
	t.eq([w["outcome"], (w["scout"]["marks"] as Array).size(), w["scout"]["cleared"]], [TR.O_WON, 0, true], "won: the record is cleared")
	var l := final(1, "marks_probe_raid_lose").state
	var lf: Dictionary = l["fight"]
	t.eq([lf["start_hp"], lf["foe_first"], lf["insight"], lf["head"], l["countdown"]], [140, 32, 5, 18, 5],
		"two Marks + peek 3: 140 left, 3.2 s, insight 5, Head Start 3+6+9 before the first loss, countdown 12-7")
	t.eq([l["outcome"], l["coins"], l["left"]], [TR.O_PAID, 30, 2], "lost: the tray covers 110 of 100, no gold, no use")
	var d := final(1, "probe_then_detour").state
	t.eq([d["fight"]["insight"], d["fight"]["start_hp"], d["countdown"]], [5, 140, 5], "peek first, then round to B: same as Marks then peek")
	var p := final(1, "plain_fight").state
	t.eq([p["fight"]["start_hp"], p["fight"]["me_first"], p["left"]], [200, 24, 3], "a plain fight costs no use and cuts nothing")


static func run_trip_two(t) -> void:
	var ok := final(2, "vanish_ok")
	var s := ok.state
	var res: Dictionary = ok.last["res"]
	var steals: Array = (s["taken"] as Array).map(func(r): return {"key": r["key"], "cells": r["cells"]})
	var want := C.chaos_after(steals, int(s["weight"]), int(s["capacity"]), null, int(s["scout"]["probe"]))
	t.eq([res["pct"], res["ok"], s["outcome"], s["left"]], [int(want["pct"]), true, TR.O_STAY, 2],
		"Vanish after Eye: rate from the stolen cells and the load after tidying; success keeps the loot, no use")
	t.check(int(res["roll"]) < int(res["pct"]), "lucky seed rolls under")
	var fail := final(2, "vanish_fail")
	var fs := fail.state
	t.eq([String(fs["fight"]["mode"]), fs["fight"]["sure"]], [AC.A_FIGHT, 0], "Vanish failed: the fight starts at once, no feint")
	t.eq([fs["outcome"], fs["coins"]], [TR.O_PAID, 30], "lost after it: the tray pays")
	var feint := final(2, "steal_feint").state
	t.eq([feint["fight"]["mode"], feint["fight"]["sure"], "01S4" in feint["used"]], [AC.A_FEINT, 2, true], "feint after a steal: two sure dodges")
	# 偷到之后：偷袭关（已偷到），假退还开
	var mid := PR.open(2, true)
	for id in ["walk:A", "walk:E", "steal", "pick:first"]:
		mid.do(id)
	t.eq([TR.page_row(mid.state, AC.A_AMBUSH)["why"], TR.page_row(mid.state, AC.A_FEINT)["why"]], [AC.X_STOLEN, ""],
		"after a steal: ambush closed, feint open")
	var back := final(2, "escape_back").state
	t.eq([(back["scout"]["marks"] as Array).size(), back["enc"], back["left"], back["countdown"]], [2, 2, 1, 8],
		"A—E—B: escape, Mark at B, back to E as a second encounter")


static func run_trip_three(t) -> void:
	var w := final(3, "feint_win").state
	var h: Dictionary = w["fight"]["hide"]
	t.eq([h["pct"], h["by_cells"], h["by_load"]], [21, 6, 5], "Hide 10 + 6 cells (one repeat, one disabled out) + 5 load")
	t.eq([w["fight"]["sure"], w["fight"]["before"]["layers"], "01P3" in w["used"]], [2, 2, true], "feint two sure dodges, Light Step 2 layers")
	var neg := PR.run_route(3, "feint_lose_neg")
	var bad: Array = (neg["steps"] as Array).filter(func(st): return not st["ok"])
	t.eq(bad.map(func(st): return [st["id"], st["why"]]), [["haggle", M.H_COVERED]], "tray covered: haggle refused")
	var ns: Dictionary = neg["practice"].state
	t.eq([ns["coins"], ns["left"], ns["ransom"]["deals"]["d1"]["neg_extra"]], [50, 3, 35], "70 counts 105: no gold, no use")
	var hg := final(3, "fight_lose_haggle").state
	t.eq([hg["coins"], hg["left"], hg["ransom"]["deals"]["d1"]["neg_extra"], "01S2" in hg["used"]], [50, 2, 20, true],
		"40 counts 60, haggle saves the last 40 for one use")
	var zero := PR.run_route(3, "zero_left")
	var zs: Dictionary = zero["practice"].state
	t.eq([zs["coins"], zs["left"]], [10, 0], "zero uses: still a ransom, 40 gold")
	t.eq((zero["steps"] as Array).filter(func(st): return not st["ok"]).map(func(st): return st["why"]), [M.H_NO_LEFT],
		"zero uses: haggle refused")


static func run_replay(t) -> void:
	var p := PR.open(2, true)
	for id in ["walk:A", "probe:2", "walk:E", "steal"]:
		p.do(id)
	var before := p.state.duplicate(true)
	var again := p.resend()
	t.eq([again["ok"], again["res"]["replay"], again["state"] == before], [true, true, true], "same request: first result, nothing changes")
	var other := TR.act(p.state, {"req": "q4", "act": "chaos"})
	t.eq(other["why"], TR.X_SAME_REQ, "same request id with another act is refused")
	var r1 := PR.run_route(1, "marks_probe_raid_lose", "en")
	var r2 := PR.run_route(1, "marks_probe_raid_lose", "en")
	t.eq((r1["steps"] as Array).map(func(st): return st["lines"]), (r2["steps"] as Array).map(func(st): return st["lines"]),
		"the same route shows the same lines")


static func run_refusals(t) -> void:
	var p := PR.open(1, true)
	t.eq(TR.act(p.state, {"req": "x1", "act": "win"})["why"], TR.X_STAGE, "no win on the map")
	t.eq(TR.act(p.state, {"req": "x2", "act": "walk", "to": "E"})["why"], "not_next", "not next to it")
	t.eq(TR.act(p.state, {"req": "x3", "act": "probe", "n": 1})["why"], "not_beside", "peek from the start")
	var s := p.state.duplicate(true)
	s["countdown"] = 0
	t.eq(TR.act(s, {"req": "x4", "act": "walk", "to": "A"})["why"], TR.X_COUNTDOWN, "no countdown left")
	t.eq(TR.act(p.state, {"req": "", "act": "walk"})["why"], TR.X_BAD, "no request id")


static func run_id_report(t) -> void:
	var states: Array = []
	for trip in TR.TRIP_IDS:
		for name in PR.ROUTES[trip]:
			states.append(final(trip, name).state)
	var rep := TR.id_report(states)
	t.eq([rep["should"].size(), rep["missing"]], [10, []], "ten should be tested, none missing")
	for row in rep["rows"]:
		t.check(TR.U_USED in row["per"], "%s used in at least one route" % row["id"])
		t.check(TR.U_NONE in row["per"], "%s missing from at least one trip" % row["id"])
	var held := (rep["rows"] as Array).filter(func(r): return TR.U_HELD in r["per"]).map(func(r): return r["id"])
	t.check(held.size() >= 5, "several cards held but not triggered in some route: %s" % [held])
	t.eq(TR.source_of("01P1"), TR.SRC_DEMO, "Head Start: demo only")
	t.eq(TR.source_of("01S5"), TR.SRC_UPSTREAM, "Vanish: upstream event")


static func run_l118(t) -> void:
	var s := final(3, "feint_win").state
	var rows := TR.for_l118(s)
	var foes := rows.filter(func(r): return r["side"] == "foe")
	t.eq(foes.slice(0, 2).map(func(r): return r["src"]), [D.SRC_SURE, D.SRC_SURE], "first two hits: sure dodges")
	t.eq(foes[1]["id"], "f2", "the three-segment hit is one attack")
	for r in rows:
		t.check(r.has("layers_before") and r.has("layers_after") and r.has("loss"), "row %s has layers and loss" % r["id"])
	var dot: Array = rows.filter(func(r): return r["id"] == "dot1")
	t.eq([dot[0]["src"], dot[0]["loss"]], ["", TR.DOT_LOSS], "an independent damage-over-time tick is not judged")


static func run_clean(t) -> void:
	var uid0 := ItemInstance._next_uid
	seed(424242)
	var want := randi()
	seed(424242)
	for trip in TR.TRIP_IDS:
		for name in PR.ROUTES[trip]:
			PR.run_route(trip, name)
	t.eq([randi() == want, ItemInstance._next_uid == uid0], [true, true], "no global random draw, no item uid")
