## P07-T30 A2 ([P07TrialDrawtwo]): the shown pair read back, the same seed on a new copy, the second taken, bad
## indexes, a processed piece, no card, fewer than two, a resend, a chapter change, and the same-named others.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_drawtwo.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")


static func _shown(s: Dictionary) -> Dictionary:
	var s1: Dictionary = T.select(T.fresh(), T.uid_of(T.fresh(), T.SW_A), 0)["state"]
	return T.reveal(s1)["state"] if s.is_empty() else s


static func _ids(s: Dictionary) -> Array:
	return A.shown(T.practice_of(s).record).map(func(r: Dictionary) -> String: return String(r["id"]))


static func run_cancel_free(t: TestCase) -> void:
	var s0 := T.fresh()
	var s: Dictionary = T.select(s0, T.uid_of(s0, T.SW_A), 0)["state"]
	s = T.back(s)["state"]
	s = T.select(s, T.uid_of(s, T.SW_B), 0)["state"]
	s = T.back(s)["state"]
	t.eq(T.practice_of(s).record, T.practice_of(s0).record, "two previews cancelled: nothing spent or drawn")
	t.eq(T.preview(T.select(s, T.uid_of(s, T.SW_A), 0)["state"])["left"], 1, "still one appraisal left")


static func run_read_back(t: TestCase) -> void:
	var s := _shown({})
	var ids := _ids(s)
	var back: Dictionary = T.read_back(s)["state"]
	t.eq(_ids(back), ids, "read back: the same two in the same order")
	t.eq(A.current(T.practice_of(back).record)["uid"], A.current(T.practice_of(s).record)["uid"], "the same piece")
	t.eq(T.phase(back), T.X_SHOWN, "still waiting for a choice")
	t.check(not T.reveal(back)["ok"], "no new draw after read back")
	t.eq(_ids(T.read_back(back)["state"]), ids, "twice read back: same")
	var c: Dictionary = T.choose(back, 1)["res"]
	t.eq(String(c["after"]["rolls"][0]["id"]), String(ids[1]), "the second taken after read back")


static func run_same_seed(t: TestCase) -> void:
	var a := _ids(_shown({}))
	var b := _ids(_shown({}))
	t.eq(a, b, "same seed, new copy: same two")
	var other: Dictionary = T.fresh(T.S_TRIAL, 777)
	other = T.reveal(T.select(other, T.uid_of(other, T.SW_A), 0)["state"])["state"]
	t.eq(_ids(other).size(), 2, "another seed: still two")


static func run_take_second(t: TestCase) -> void:
	var s := _shown({})
	var ids := _ids(s)
	var u := T.uid_of(s, T.SW_A)
	var r := T.choose(s, 1)
	t.check(r["ok"], "take the second")
	var rc: Dictionary = r["res"]
	t.eq(int(rc["uid"]), u, "the same uid")
	t.eq(String(rc["after"]["rolls"][0]["id"]), String(ids[1]), "slot 0 = the second shown")
	t.eq(int(rc["after"]["proc"]), int(rc["before"]["proc"]) + 1, "one more processing")
	t.eq((rc["after"]["hist"] as Array).size(), (rc["before"]["hist"] as Array).size() + 1, "one more history line")
	var h: Dictionary = (rc["after"]["hist"] as Array)[-1]
	t.eq([h["kind"], h["by"], h["from"], h["to"]], ["refresh", "appraise", "flat", ids[1]], "history: refresh by appraise flat → second")
	t.check(bool(rc["others_same"]), "other pieces unchanged (B and C same name)")
	var sb := T.practice_of(r["state"]).piece(T.uid_of(s, T.SW_B))
	t.eq((sb["rolls"] as Array).map(func(x: Dictionary) -> String: return String(x["id"])), ["edge", "pct"], "B untouched")


static func run_bad_index(t: TestCase) -> void:
	var s := _shown({})
	for k in [2, 3, -2, 99]:
		var r := T.choose(s, k)
		t.eq(r["why"], A.X_PICK, "index %d refused" % k)
		t.eq(r["state"], s, "index %d: nothing changed" % k)


static func run_processed(t: TestCase) -> void:
	var s := T.fresh()
	var u := T.uid_of(s, T.SW_A)
	s = T.process(s, u)["state"]
	var rows: Array = T.pieces(s).filter(func(r: Dictionary) -> bool: return int(r["uid"]) == u)
	t.eq(rows[0]["why"], R.X_PROCESSED, "processed: cannot take the appraisal")
	var sel: Dictionary = T.select(s, u, 0)["state"]
	t.eq(T.reveal(sel)["why"], R.X_PROCESSED, "reveal refused")
	t.eq(T.preview(sel)["left"], 1, "nothing spent")


static func run_no_card(t: TestCase) -> void:
	var s := T.fresh(T.S_NO_CARD)
	var sel: Dictionary = T.select(s, T.uid_of(s, T.SW_A), 0)["state"]
	var r := T.reveal(sel)
	t.eq(r["why"], R.X_NOT_HELD, "no card: refused")
	t.eq(r["state"], sel, "nothing changed")


static func run_too_few(t: TestCase) -> void:
	var s := T.fresh()
	var sel: Dictionary = T.select(s, T.uid_of(s, T.SW_B), 1)["state"]
	t.eq(T.preview(sel)["legal"], 1, "B slot 1: one legal")
	var r := T.reveal(sel)
	t.eq(r["why"], A.X_S2_FEW, "fewer than two: refused")
	t.eq(T.practice_of(r["state"]).record, T.practice_of(sel).record, "not spent")
	var ok: Dictionary = T.select(sel, T.uid_of(sel, T.SW_B), 0)["state"]
	var rv := T.reveal(ok)
	t.check(rv["ok"], "B slot 0 still can")
	var ids: Array = rv["res"]["shown"]
	ids.sort()
	t.eq(ids, ["flat", "room"], "B slot 0 shows both legal ones")


static func run_resend(t: TestCase) -> void:
	var s := _shown({})
	t.eq(T.reveal(s)["why"], A.X_PENDING, "resend while shown: refused (no new draw)")
	var kept: Dictionary = T.choose(s, T.KEEP)["state"]
	var again := T.reveal(T.select(kept, T.uid_of(kept, T.SW_A), 0)["state"])
	t.eq(again["why"], A.X_USED, "resend after keeping: used")
	t.eq(T.choose(kept, T.KEEP)["why"], A.X_NOT_SHOWN, "choose twice: refused")
	t.eq((kept["receipts"] as Array).size(), 2, "two receipts: reveal, choice")


static func run_chapter(t: TestCase) -> void:
	var s := _shown({})
	t.eq(T.next_chapter(s)["why"], A.X_PENDING, "no chapter change while shown")
	var kept: Dictionary = T.choose(s, T.KEEP)["state"]
	var nx := T.next_chapter(kept)
	t.check(nx["ok"], "next chapter after the choice")
	var p := T.practice_of(nx["state"])
	t.eq([p.chapter(), A.used(p.record)], [2, true], "chapter 2, the appraisal not given back")
	t.eq(T.preview(T.select(nx["state"], T.uid_of(s, T.SW_B), 0)["state"])["why"], A.X_USED, "B in chapter 2: used")
	t.eq(T.judge(nx["state"])["met"], true, "the goal stays met")


static func run_untouched(t: TestCase) -> void:
	var uid0 := ItemInstance._next_uid
	seed(3030)
	var want := randi()
	seed(3030)
	var s := _shown({})
	s = T.choose(s, 0)["state"]
	T.read_back(s)
	T.table()
	T.endings()
	t.eq([randi() == want, ItemInstance._next_uid == uid0], [true, true], "global random stream and item uids untouched")
