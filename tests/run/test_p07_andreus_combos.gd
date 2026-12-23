## P07-L2-17 A1 Andreus' ten character cards ([P07AndreusCombos]): the table (kind, route, systems, who settles it,
## zh/en timing, inputs, effect and gap for each; the two new ones; the old eight's numbers with what changed), the
## five normal slots (explicit faithless only; one card or a generic each; the same slot twice refused; a passed slot
## not given back; five at most, generics still taken; missing systems hidden; a card with no use left greyed with its
## reason; a missing target only noted), and the combos without payment: the ambush cut (200 Health: 140 plain, 120
## with two marks, 140 with Strike First and two marks, rounded once like the real skill), the first strikes (the
## design's seven rows: 1.2 s to 3.2 s; Strike First 2.4 to 0.9, never before the start), Vanish after two Eye for Loot
## steals (cells added, the load after tidying, the probe once whatever its points), and the pre-battle page through
## L2-13 (Feint beside the ambush, both start the fight; after a steal no ambush but Feint stays; after a miss Feint
## stays and everything that leaves is closed; Vanish rolls into a fight); nothing outside touched.
extends RefCounted

const C := preload("res://core/run/faith/p07_andreus_combos.gd")
const AC := preload("res://core/run/faith/p07_action_choice.gd")


static func _ctx(more: Dictionary = {}) -> Dictionary:
	var c := {"systems": C.SYSTEMS.duplicate()}
	c.merge(more, true)
	return c


static func _state(rows: Array, id: String) -> String:
	for r in rows:
		if String(r["id"]) == id:
			return String(r["state"])
	return ""


static func run_table(t: TestCase) -> void:
	t.eq(C.card_ids().size(), 10, "ten cards")
	t.eq(C.card_ids().filter(func(id): return C.kind_of(id) == C.PASSIVE).size(), 5, "five passives, five event cards")
	var missing: Array = []
	for id in C.card_ids():
		for lang in ["zh", "en"]:
			for key in [id, "when_" + id, "needs_" + id, "does_" + id, "gap_" + id]:
				if not (C.TEXT[lang] as Dictionary).has(key):
					missing.append([lang, key])
		if C.route_of(id) == "" or C.wired_by(id) == "":
			missing.append(["route or wiring", id])
	t.eq(missing, [], "every card has a route, who settles it, and zh/en timing, inputs, effect and gap")
	t.eq([C.route_of("01P3"), C.route_of("01S4"), C.route_of("01P5"), C.route_of("01S5"), C.route_of("01P4"), C.route_of("01S3"),
		C.route_of("01P1"), C.route_of("01S1"), C.route_of("01P2"), C.route_of("01S2")],
		[C.R_DODGE, C.R_DODGE, C.R_THEFT, C.R_THEFT, C.R_SCOUT, C.R_SCOUT, C.R_FLEX, C.R_ANY, C.R_ANY, C.R_ANY],
		"dodge, theft and scouting cores; Head Start for either; Strike First, Negotiation and Haggle for any route")
	t.eq([C.wired_by("01P2"), C.wired_by("01S2")], [C.W_PAY, C.W_PAY], "the two payment cards wait for L2-16's checked version")
	t.eq([C.upstream_of("01P5"), C.upstream_of("01S5"), C.upstream_of("01S4")], ["L2-15", "L2-16", "L2-13"], "where the upstream rules come from")
	t.eq([C.old_note("01P5"), C.old_note("01S5")], [C.text("new"), C.text("new")], "the two new cards")
	t.eq(C.old_note("01S1"), C.text("old_same"), "Strike First kept its rules")
	t.check(C.old_note("01P3").contains("藏身") and C.old_note("01P2", "en").contains("25%"), "changed ones say what changed")
	t.eq(C.OLD.size(), 8, "the old eight stay as their own sample")


static func run_slots(t: TestCase) -> void:
	var ctx := _ctx()
	t.eq(C.pick(C.fresh(C.F_UNDECLARED), 6, "01P1", ctx)["why"], C.F_UNDECLARED, "no explicit faithless choice: no card")
	t.eq(C.pick(C.fresh(C.F_FAITH), 6, "01P1", ctx)["why"], C.F_FAITH, "following a god: no card")
	var s := C.fresh()
	t.eq(C.pick(s, 3, "01P1", ctx)["why"], C.X_NOT_SLOT, "level 3 is not one of the five")
	var r := C.pick(s, 6, "01P4", ctx)
	t.check(bool(r["ok"]), "level 6: Marked Ground")
	s = r["state"]
	t.eq(C.pick(s, 6, "01S3", ctx)["why"], C.X_SLOT_USED, "the same slot cannot take a second card")
	t.eq(C.pick(s, 12, "01P4", ctx)["why"], C.X_TAKEN, "no card twice")
	s = C.pick_generic(s, 12, "generic_a")["state"]
	t.eq(C.pick(s, 12, "01S3", ctx)["why"], C.X_SLOT_USED, "a generic used the slot")
	s = C.pass_slot(s, 18)["state"]
	t.eq(C.pick(s, 18, "01S3", ctx)["why"], C.X_SLOT_USED, "a passed slot is spent")
	for lv in [24, 30]:
		s = C.pick(s, lv, "01S3" if lv == 24 else "01P5", ctx)["state"]
	t.eq([C.chosen(s), C.used_levels(s)], [["01P4", "01S3", "01P5"], [6, 12, 18, 24, 30]], "three cards, a generic and a pass over five slots")
	var late: Dictionary = C.pick(C.fresh(), 12, "01P1", ctx)["state"]
	t.eq(C.pick(late, 6, "01P2", ctx)["why"], C.X_MISSED, "going back to a passed slot: missed, not given back")
	var full := C.fresh()
	for i in 5:
		full = C.pick(full, C.SLOTS[i], C.card_ids()[i], ctx)["state"]
	t.eq(C.chosen(full).size(), 5, "five cards over five slots")
	t.eq(C.slot_why(full, 30), C.X_SLOT_USED, "no sixth slot")
	var four := C.fresh()
	for i in 4:
		four = C.pick(four, C.SLOTS[i], C.card_ids()[i], ctx)["state"]
	t.check(bool(C.pick_generic(four, 30, "generic_b")["ok"]), "a generic is always a choice")


static func run_rows(t: TestCase) -> void:
	var s := C.fresh()
	var no_dodge := _ctx({"systems": [C.SYS_AMBUSH, C.SYS_STEAL, C.SYS_RANSOM, C.SYS_INSIGHT]})
	var rows := C.rows(s, 6, no_dodge)
	t.eq([_state(rows, "01P3"), _state(rows, "01S4"), _state(rows, "01P1")], [C.S_HIDDEN, C.S_HIDDEN, C.S_OPEN],
		"no dodge system: Hide and Feint hidden, Head Start still there")
	t.eq(C.pick(s, 6, "01P3", no_dodge)["why"], C.X_HIDDEN, "a hidden card cannot be taken")
	var dead := _ctx({"dead": {"01S2": "随机应变上限为零"}, "waiting": {"01S1": "现在没有偷袭次数"}})
	rows = C.rows(s, 6, dead)
	var grey: Dictionary = rows.filter(func(r): return String(r["id"]) == "01S2")[0]
	var wait: Dictionary = rows.filter(func(r): return String(r["id"]) == "01S1")[0]
	t.eq([grey["state"], C.row_text(grey)], [C.S_GREY, C.text(C.X_DEAD) % "随机应变上限为零"], "no use left this trip: greyed with the reason")
	var refused := C.pick(s, 6, "01S2", dead)
	t.eq([refused["why"], refused["text_zh"]], [C.X_DEAD, C.text(C.X_DEAD) % "随机应变上限为零"], "a greyed card cannot be taken; the refusal carries the reason")
	t.eq([wait["state"], C.row_text(wait)], [C.S_OPEN, "现在没有偷袭次数"], "a missing target only notes the condition")
	t.check(bool(C.pick(s, 6, "01S1", dead)["ok"]), "and can be taken")
	rows = C.rows(C.fresh(C.F_UNDECLARED), 6, _ctx())
	t.eq(rows.filter(func(r): return String(r["state"]) == C.S_CLOSED).size(), 10, "not faithless: every card closed with the slot's reason")
	t.eq(C.row_text(rows[0], "en"), C.text(C.F_UNDECLARED, "en"), "the reason in English")


static func run_raid(t: TestCase) -> void:
	t.eq(C.base_pct(), 30, "the real ambush cuts 30%")
	var rows := [[0, false, 30, 140], [1, false, 35, 130], [2, false, 40, 120], [0, true, 20, 160], [2, true, 30, 140], [3, false, 40, 120]]
	for r in rows:
		var got := C.raid(200, int(r[0]), bool(r[1]))
		t.eq([got["pct"], got["left"]], [r[2], r[3]], "200 Health, %d marks%s: %d%%, %d left" % [r[0], ", Strike First" if bool(r[1]) else "", r[2], r[3]])
	t.eq(C.raid(161, 1, false)["left"], 105, "161 x 0.65 = 104.65: rounded once like the real skill")
	t.eq(C.raid(200, 0, false)["left"], AC.ambush_left(200), "no marks: the same as the real ambush")


static func run_first(t: TestCase) -> void:
	# [marks, probe, insight, foe first strike]: the design's table (1.2 s, 200 Health)
	var rows := [[0, 0, 0, 12], [1, 0, 1, 16], [1, 3, 4, 28], [2, 0, 2, 20], [0, 3, 3, 24], [2, 2, 4, 28], [2, 3, 5, 32], [2, 5, 5, 32]]
	for r in rows:
		var f := C.first_strikes(12, 24, int(r[0]), int(r[1]), false)
		t.eq([f["insight"], f["foe"]], [r[2], r[3]], "%d marks, probe %d: insight %d, the foe's first strike at %d tenths" % [r[0], r[1], r[2], r[3]])
	t.eq([C.first_strikes(12, 24, 2, 0, true)["me"], C.first_strikes(12, 24, 2, 0, false)["me"]], [9, 24], "Strike First: 2.4 s to 0.9 s")
	t.eq(C.first_strikes(12, 10, 0, 0, true)["me"], 0, "never before the fight starts")


static func run_eye_chaos(t: TestCase) -> void:
	var std := EncumbranceRules.standard()
	var steals := [{"key": "E1#13", "cells": 1, "weight": 1}, {"key": "E1#11", "cells": 3, "weight": 9}]
	var one := C.chaos_after(steals.slice(0, 1), 41, 48, std, 0)
	var two := C.chaos_after(steals, 50, 48, std, 0)
	t.eq([one["cells"], one["pct"], two["cells"], two["pct"]], [1, 75, 4, 45], "Eye for Loot twice: 1 cell 75%, then 4 cells 45% (light)")
	t.eq([C.chaos_after(steals, 50, 48, std, 1)["pct"], C.chaos_after(steals, 50, 48, std, 3)["pct"]], [55, 55], "the probe adds 10 once, whatever its points")
	t.eq(C.chaos_after(steals, 60, 48, std, 0)["pct"], 35, "heavier after tidying (60, burdened): 35%")
	t.eq(C.chaos_after(steals + [{"key": "E1#11", "cells": 3, "weight": 9}], 42, 48, std, 0)["cells"], 4, "the same item counts once; dropping it keeps its cells")


static func run_page(t: TestCase) -> void:
	var cards := ["01S4", "01S5"]
	var p := C.page({"cards": cards})
	t.eq([p["feint"]["why"], p["ambush"]["why"], p["feint"]["to"], p["ambush"]["to"]], ["", "", AC.TO_BATTLE, AC.TO_BATTLE],
		"on arrival Feint and the ambush both start the fight: one or the other")
	t.eq(C.page({"cards": cards, "stage": AC.ST_DONE})["feint"]["why"], AC.X_ENDED, "once the ambush is used the page is over: no Feint")
	p = C.page({"cards": cards, "stolen": 1, "cells": 1, "weight": 41, "stage": AC.ST_BACK})
	t.eq([p["ambush"]["why"], p["feint"]["why"], p["chaos"]["why"], p["chaos"]["to"]], [AC.X_STOLEN, "", "", AC.TO_ROLL],
		"after a steal: no ambush, Feint stays, Vanish rolls (a failure is a fight)")
	p = C.page({"cards": cards, "stolen": 1, "cells": 1, "stage": AC.ST_FORCED})
	t.eq([p["feint"]["why"], p["fight"]["why"], p["steal"]["why"], p["chaos"]["why"], p["slip"]["why"]], ["", "", AC.X_FORCED, AC.X_FORCED, AC.X_FORCED],
		"after a failed steal: Feint or the fight only")
	t.check(not C.page({"cards": []}).has("feint") and not C.page({"cards": []}).has("chaos"), "without the cards neither is listed")


static func run_clean(t: TestCase) -> void:
	var uid0 := ItemInstance._next_uid
	seed(717171)
	var want := randi()
	seed(717171)
	var s := C.fresh()
	for i in 5:
		s = C.pick(s, C.SLOTS[i], C.card_ids()[i + 5], _ctx())["state"]
	C.raid(200, 2, true)
	C.first_strikes(12, 24, 2, 3, true)
	C.chaos_after([{"key": "a", "cells": 2, "weight": 3}], 45, 48, EncumbranceRules.standard(), 2)
	C.page({"cards": ["01S4"]})
	t.eq([randi() == want, ItemInstance._next_uid == uid0], [true, true], "the global random stream and item numbers are untouched")
