## P07-T10 the scavenger's way back (core): the card's four rows (pocket first / wait for the miss / both miss / found
## plainly), judged only by what the replay did; one judgement for a step or a walk; the pocket not eaten by a node
## that is not judged; an interrupted walk; the third hit and a full chapter; the empty pool; no time; cancel, let
## be, a second confirm; undo, retry and change of sample; hints; the global stream and item counter untouched.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_return.gd")
const R := preload("res://core/run/faith/p07_scavenger_return.gd")


## Apply [param acts] (strings: "arm", "disarm", "again", "pass", "on", "stop"; ints: step; ["walk", id]); stops at
## the first refusal
static func _go(t: Dictionary, acts: Array) -> Dictionary:
	for a in acts:
		var r: Dictionary
		if a is int:
			r = T.step(t, int(a))
		elif a is Array:
			r = T.walk(t, int(a[1]))
		else:
			r = T.act(t, {"a": String(a)})
		if not bool(r["ok"]):
			return {"ok": false, "why": String(r["why"]), "trial": t, "at": a}
		t = r["trial"]
	return {"ok": true, "why": "", "trial": t}


static func _res(sample: String, acts: Array) -> Dictionary:
	var g := _go(T.fresh(sample), acts)
	return T.result(g["trial"]) if bool(g["ok"]) else {"refused": g["why"], "at": g.get("at")}


static func _found(side: Dictionary) -> int:
	return (side["found"] as Array).size()


static func run_card_rows(t) -> void:
	# late: first roll in [35%, 50%), the second misses
	var plain := _res(T.S_LATE, [4, "pass", 5, 6])
	t.eq([plain["state"], plain["extra"], _found(plain["mine"]), plain["gaps"]], [T.ST_NOT_YET, 0, 0, [T.G_NOT_FOUND]], "late: as it is, empty")
	var pocket := _res(T.S_LATE, ["arm", 4, 5, 6])
	t.eq([pocket["state"], pocket["extra"], _found(pocket["mine"]) > 0], [T.ST_MET, 1, true], "late: pocket first, 1 more, found")
	var g := _go(T.fresh(T.S_LATE), ["arm", 4])
	t.eq(T.snapshot(g["trial"])["pending"], "", "late: after a find no second try is offered")
	t.eq(String(T.again(g["trial"])["why"]), T.W_NO_PENDING, "late: again refused after a find")
	var waited := _res(T.S_LATE, [4, "again", 5, 6])
	t.eq([waited["state"], waited["extra"], waited["gaps"]], [T.ST_NOT_YET, 1, [T.G_NOT_FOUND]], "late: waiting misses (paid 1)")
	# wait: first roll above 50%, the second below 20%
	var w := _res(T.S_WAIT, [4, "again", 5, 6])
	t.eq([w["state"], w["extra"], _found(w["mine"]) > 0], [T.ST_MET, 1, true], "wait: let it miss, pay 1, found")
	var both := _res(T.S_WAIT, ["arm", 4, "again", 5, 6])
	t.eq([both["state"], both["extra"], _found(both["mine"]) > 0, both["gaps"]], [T.ST_NOT_YET, 2, true, [T.G_OVER]], "wait: both used, found but 2 more")
	t.eq(_res(T.S_WAIT, ["arm", 4, "pass", 5, 6])["gaps"], [T.G_NOT_FOUND], "wait: pocket alone misses")
	# dry: both miss
	var dry := _go(T.fresh(T.S_DRY), ["arm", 4, "again"])
	t.eq(String(T.again(dry["trial"])["why"]), T.W_NO_PENDING, "dry: no third try")
	var dr := _res(T.S_DRY, ["arm", 4, "again", 5, 6])
	t.eq([dr["state"], dr["extra"], dr["mine"]["paid"], dr["mine"]["judges"], dr["mine"]["agains"], dr["gaps"]],
		[T.ST_NOT_YET, 2, 2, 1, 1, [T.G_NOT_FOUND, T.G_OVER]], "dry: not found and over, both at once")
	# lucky: found plainly
	var lk := _res(T.S_LUCKY, [4, 5, 6])
	t.eq([lk["state"], lk["extra"], lk["base"]["found"].size() > 0], [T.ST_MET, 0, true], "lucky: nothing spent, met")
	var lkp := _res(T.S_LUCKY, ["arm", 4, 5, 6])
	t.eq([lkp["state"], lkp["extra"]], [T.ST_MET, 1], "lucky: the pocket only costs")
	var ids_plain: Array = (lk["mine"]["found"] as Array).map(func(f): return [f["id"], f["node"], f["where"]])
	var ids_paid: Array = (lkp["mine"]["found"] as Array).map(func(f): return [f["id"], f["node"], f["where"]])
	t.eq(ids_paid, ids_plain, "lucky: paying does not change the batch or where it lands")
	t.eq(ids_plain[0][2], "ground:%d" % T.SPOT, "lucky: the batch lands on the node's ground, not the bag")


static func run_base_side(t) -> void:
	for s in T.SAMPLES:
		var b := T.plain(s)
		t.eq([b["time"], b["end"], b["paid"]], [3, true, 0], "%s: the plain way costs 3, pays nothing" % s)


static func run_walks(t) -> void:
	# a walk 8 → 4 → 5 judges 4 once, the same as two steps
	var a := _res(T.S_LUCKY, [["walk", 5], "on", 6])
	var b := _res(T.S_LUCKY, [4, 5, 6])
	t.eq([a["mine"]["judges"], a["mine"]["found"].size(), a["state"]], [b["mine"]["judges"], b["mine"]["found"].size(), b["state"]], "walk = steps")
	# the walk stops where something landed; stopping leaves 5 unreached
	var g := _go(T.fresh(T.S_LUCKY), [["walk", 5]])
	var snap := T.snapshot(g["trial"])
	t.eq([snap["here"], snap["can"]["stop"]], [T.SPOT, T.W_OK], "walk stops on the landing at 4")
	var st := _go(g["trial"], ["stop"])
	t.eq([T.snapshot(st["trial"])["here"], T.snapshot(st["trial"])["can"]["on"]], [T.SPOT, T.W_NO_WALK], "stopped: the rest is not walked")
	t.eq(_go(g["trial"], ["on"])["ok"], true, "or go on")
	# the pocket is not eaten by a first visit: 8 → 9 → 5 → 4 (judged, pays) → 5 → 6
	var detour := _go(T.fresh(T.S_LATE), ["arm", 9])
	t.eq(T.snapshot(detour["trial"])["pocket"], true, "the pocket stays set over a first visit")
	# with 5 time left the detour and the pay do not fit: 8-9-5-4-5-6 = 5 steps + 1 pay
	var d1 := _go(detour["trial"], [5])
	t.eq([bool(d1["ok"]), String(T.step(d1["trial"], 4)["why"])], [true, T.W_NO_TIME], "detour + pay does not fit the time")
	var d2 := _go(T.fresh(T.S_LATE), [9, 5])
	t.eq(String(T.step(d2["trial"], 4)["why"]), T.W_OK, "the detour without paying fits")
	# 4 is judged once; walking back to 5 is a first return there too, judged as well (a qualifying middle node)
	var d3 := _go(d2["trial"], [4, "pass", 5])
	var r3 := T.result(_go(d3["trial"], ["pass", 6] if T.snapshot(d3["trial"])["pending"] == "again" else [6])["trial"])
	t.eq([r3["mine"]["judges"], r3["extra"], (r3["gaps"] as Array).has(T.G_OVER)], [2, 2, true], "detour: 4 and 5 judged once each, 2 more")


static func run_chapter_counts(t) -> void:
	var third := _res(T.S_THIRD, [4, 5, 6])
	t.eq([third["state"], third["mine"]["hits_chapter"]], [T.ST_MET, 3], "two hits before: this find is the third")
	var g := _go(T.fresh(T.S_FULL), [])
	t.eq([String(T.arm(g["trial"])["why"]), T.snapshot(g["trial"])["spot"]], [T.W_FULL, "full"], "full: no pocket, the spot shows full")
	var full := _res(T.S_FULL, [4, 5, 6])
	t.eq([full["gaps"], full["mine"]["why_none"], full["mine"]["judges"]], [[T.G_NO_CHANCE], R.J_FULL, 0], "full: no chance, by the real reason")
	var empty := _res(T.S_EMPTY, ["arm", 4, 5, 6])
	t.eq([empty["gaps"], empty["mine"]["empty"], empty["extra"], empty["mine"]["judges"]], [[T.G_NOT_FOUND], true, 1, 1], "empty pool: judged, nothing found, paid")


static func run_refusals(t) -> void:
	var tight := T.fresh(T.S_TIGHT)
	t.eq(String(T.arm(tight)["why"]), T.W_NO_TIME, "tight: the pocket would leave the end out of reach")
	var tg := _go(tight, [4])
	t.eq([String(T.again(tg["trial"])["why"]), bool(T.pass_again(tg["trial"])["ok"])], [T.W_NO_TIME, true], "tight: again refused, letting it be is free")
	t.eq(String(T.step(tight, 7)["why"]), T.W_NO_TIME, "tight: a step away is refused")
	var r := _res(T.S_TIGHT, [4, "pass", 5, 6])
	t.eq([r["extra"], r["mine"]["left"]], [0, 0], "tight: the plain way uses all the time")
	var g := _go(T.fresh(T.S_LATE), ["arm"])
	t.eq(String(T.arm(g["trial"])["why"]), T.W_ARMED, "a second arm is refused")
	var c := _go(g["trial"], ["disarm"])
	t.eq([T.snapshot(c["trial"])["pocket"], String(T.disarm(c["trial"])["why"])], [false, T.W_NOT_ARMED], "cancel, then a second cancel refused")
	t.eq(_res(T.S_LATE, ["arm", "disarm", 4, "pass", 5, 6])["extra"], 0, "cancelled pocket costs nothing")
	var pend := _go(T.fresh(T.S_LATE), [4])
	t.eq([String(T.step(pend["trial"], 5)["why"]), String(T.arm(pend["trial"])["why"])], [T.W_PENDING, T.W_PENDING], "the empty return waits")
	var once := _go(pend["trial"], ["pass"])
	t.eq(String(T.pass_again(once["trial"])["why"]), T.W_NO_PENDING, "a second let-be refused")
	t.eq(String(T.step(T.fresh(), 0)["why"]), T.W_NO_ROAD, "not a neighbour")
	var end := _go(T.fresh(T.S_LUCKY), [4, 5, 6])
	t.eq(String(T.step(end["trial"], 5)["why"]), T.W_AT_END, "after the end nothing more")
	# a refusal keeps the trial
	var before: Dictionary = pend["trial"].duplicate(true)
	T.step(pend["trial"], 5)
	t.eq(pend["trial"], before, "a refusal changes nothing")


static func run_undo_retry(t) -> void:
	var g := _go(T.fresh(T.S_WAIT), ["arm", 4])
	var u := T.undo(g["trial"])
	t.eq([T.snapshot(u["trial"])["here"], T.snapshot(u["trial"])["pocket"]], [8, true], "undo the step: back at 8, still armed")
	var rt := T.retry(g["trial"])
	t.eq([(rt["trial"]["acts"] as Array).size(), T.snapshot(rt["trial"])["left"]], [0, T.LEFT], "retry: the same start")
	t.eq(String(T.undo(rt["trial"])["why"]), T.W_NO_ACT, "nothing to undo")
	var ch := T.change_sample(g["trial"], T.S_DRY)
	t.eq([ch["trial"]["sample"], (ch["trial"]["acts"] as Array).size(), ch["res"]["state"]], [T.S_DRY, 0, T.ST_GOING], "change sample clears")
	t.eq(String(T.change_sample(g["trial"], "nope")["why"]), T.W_SAMPLE, "unknown sample")
	# the same acts give the same result twice
	t.eq(_res(T.S_WAIT, [4, "again", 5, 6]), _res(T.S_WAIT, [4, "again", 5, 6]), "replay is stable")


static func run_hints(t) -> void:
	var h := T.hint(T.fresh(T.S_LATE))
	t.eq((h["res"] as Array).map(func(x): return x["key"]), ["h_chance", "h_spare"], "first hint: the chance and the time")
	var h2 := T.hint(h["trial"])
	t.eq((h2["res"] as Array).map(func(x): return x["key"]), ["h_chance", "h_spare", "h_pocket", "h_again", "h_both"], "second hint")
	t.eq(String(T.hint(h2["trial"])["why"]), T.W_HINTS, "two hints at most")
	t.eq((T.hints(T.fresh(T.S_FULL), 1) as Array).map(func(x): return x["key"]), ["h_full", "h_spare"], "full chapter hint")
	t.eq((T.hints(T.fresh(T.S_TIGHT), 1) as Array).map(func(x): return x["key"]), ["h_chance", "h_no_spare"], "tight hint")
	t.eq((h2["trial"]["acts"] as Array).size(), 0, "hints spend nothing")


static func run_untouched(t) -> void:
	seed(4242)
	var before := randi()
	seed(4242)
	var uid := ItemInstance._next_uid
	_res(T.S_WAIT, ["arm", 4, "again", 5, 6])
	_res(T.S_LUCKY, [["walk", 5], "on", 6])
	t.eq([randi(), ItemInstance._next_uid], [before, uid], "the global stream and the item counter are untouched")
