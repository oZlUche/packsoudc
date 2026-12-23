## P07-T24 A2 ([P07TrialLoadHide]): after the confirmed 45% the first incoming hit replayed twice from the same
## snapshot (roll 44 dodges: 5 layers → 2, next 30%; roll 45 lands: loss 6, still 5 layers, next 45%), the same event
## again changes nothing, the first-round verdict kept apart from whether this hit was dodged, the boundary samples
## (filter by board position then count once, at most 10 cells, no capacity no load term, an empty bag with seven Light
## Step at 70%), and nothing written back to the snapshot by later changes.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_loadhide.gd")


static func run_first_hit(t: TestCase) -> void:
	var c: Dictionary = T.confirm(T.swap_light(T.fresh())["state"])["state"]
	var a := T.first_hit(c, 44)
	var b := T.first_hit(c, 45)
	t.eq([a["res"]["pct"], a["res"]["dodged"], a["res"]["layers_before"], a["res"]["layers_after"], a["res"]["next"], a["res"]["loss"]],
		[45, true, 5, 2, 30, 0], "roll 44 at 45%: dodged, 5 layers → 2, next 30%")
	t.eq([b["res"]["dodged"], b["res"]["layers_after"], b["res"]["next"], b["res"]["loss"]], [false, 5, 45, 6], "roll 45: lands, loss 6, still 5 layers, next 45%")
	var again := T.first_hit(c, 44, 6, "t24:foe1", a["state"])
	t.eq([again["res"]["replay"], again["res"]["layers_after"], again["res"]["next"]],
		[true, 2, 30], "the same event again: the first answer, no more layers lost")
	t.eq([T.judge(c)["met"], c["fight"]["layers"]], [true, 5], "the first-round verdict stays met whatever the hit does; the snapshot is untouched")
	t.eq(T.first_hit(T.fresh(), 44)["why"], T.X_NOT_LOCKED, "no hit before the fight is confirmed")


static func run_boundary(t: TestCase) -> void:
	var got := {}
	for r in T.boundary():
		var m: Dictionary = r["m"]
		got[r["name"]] = [m["cells"], m["by_cells"], m["by_load"], m["hide"], m["layers"], m["pct"]]
	t.eq(got["cross"], [4, 4, 4, 18, 5, 43], "across two bags: a repeat, a disabled cell and a spot outside are left out (7 → 4)")
	t.eq(got["many"], [14, 10, 4, 24, 5, 49], "14 empty cells count 10")
	t.eq(got["no_cap"], [5, 5, 0, 15, 5, 40], "no capacity: no load term")
	t.eq(got["seven"], [12, 10, 10, 30, 8, 70], "an empty bag, no weight, seven Light Step: 8 layers + Hide 30 → 70%")


static func run_lock(t: TestCase) -> void:
	var s := T.swap_light(T.fresh())["state"] as Dictionary
	var c: Dictionary = T.confirm(s)["state"]
	var snap: Dictionary = (c["locked"] as Dictionary).duplicate(true)
	t.eq([T.toggle(c, T.U_A)["state"]["locked"], T.swap_light(c)["state"]["locked"]], [snap, snap], "changing the load after the confirm is refused; the snapshot stays")
	var back: Dictionary = T.back_out(c)["state"]
	var other: Dictionary = T.confirm(T.toggle(back, T.U_A)["state"])["state"]
	t.eq([T.judge(other)["gap"], T.judge(c)["met"]], [T.G_GOODS, true], "back out and choose again: a new snapshot; the old one is not rewritten")
	var r1: Dictionary = T.reset(other)["state"]
	var r2: Dictionary = T.reset(r1)["state"]
	t.eq([r1 == T.fresh(), r2 == T.fresh()], [true, true], "two retries: the same start each time")
