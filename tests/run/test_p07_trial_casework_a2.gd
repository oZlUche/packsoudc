## P07-T27 A2 ([P07TrialCasework]): the critical rolls 89 / 90 and 94 / 95 against 90% / 95% (strictly less lands),
## the third hand at 40%, resend and read-back without a second charge, stale and unpicked hands refused, another
## enemy from its first hand and back in order, an empty pool neither rolls nor charges, a retry clears everything.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_casework.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const P := preload("res://core/run/faith/p07_theft_pool.gd")


static func _to_quote(sample: String, n: int) -> Dictionary:
	var s := T.fresh(sample, n)
	s = T.steal(s)["state"]
	return T.pick(s, String(T.offer(s)[0]))["state"]


static func run_rolls(t: TestCase) -> void:
	for pair in [[T.S_R89, 2, true], [T.S_R90, 2, false], [T.S_R94, 3, true], [T.S_R95, 3, false]]:
		var sample := String(pair[0])
		var sd := T.sample_seed(sample)
		t.check(sd >= 0, "%s: a local seed exists" % sample)
		var s := _to_quote(sample, int(pair[1]))
		t.eq(H.roll_of(s["pool"], 2), int(T.ROLL_SAMPLES[sample]), "%s: the second hand's roll" % sample)
		s = T.steal(s)["state"]
		var r := T.second(s)
		t.eq([r["pct"], r["hit"], s["left"]], [H.pct(2, int(pair[1]), true), pair[2], 1],
			"%s at %d%%: lands only when the roll is strictly less; 1 paid either way" % [sample, H.pct(2, int(pair[1]), true)])
		var j := T.judge(s)
		t.eq([j["gap"], j["hit"]], [T.G_NONE if int(pair[1]) == 2 else T.G_SPENT, pair[2]], "%s: the goal does not follow the hit" % sample)
	var miss: Dictionary = T.steal(_to_quote(T.S_R90, 2))["state"]
	t.eq([miss["phase"], T.hit_text(miss)], [T.P_DONE, "这一手失手了，照扣 1 次"], "a miss ends the hand, told apart")
	t.eq(T.pick(miss, "x")["why"], H.X_MISSED, "nothing to pick after a miss")
	t.eq([H.lands(90, 89), H.lands(90, 90), H.lands(95, 94), H.lands(95, 95)], [true, false, true, false], "lands = roll < rate")


static func run_third(t: TestCase) -> void:
	for n in [0, 3]:
		var s: Dictionary = T.steal(_to_quote(T.S_INSIGHT, n))["state"]
		t.eq(s["phase"], T.P_PICK2, "second hand landed (%d copies)" % n)
		s = T.pick(s, String(T.offer(s)[0]))["state"]
		t.eq(T.quote(s), 40, "the third hand is 40%% whatever the copies (%d)" % n)
	var first := T.steal(T.fresh(T.S_INSIGHT, 3))
	t.eq(int(first["res"]["pct"]), 100, "the first hand is 100% with copies too")


static func run_resend(t: TestCase) -> void:
	var s: Dictionary = T.steal(T.fresh(T.S_INSIGHT, 2))["state"]
	var again := T.resend(s)
	t.eq([again["ok"], again["res"]["replay"], again["state"]["left"], (again["state"]["receipts"] as Array).size()], [true, true, 2, 1],
		"the same request again: the first answer, nothing paid")
	var back: Dictionary = T.read_back(s)["state"]
	var after := T.resend(back)
	t.eq([after["res"]["replay"], after["state"]["left"], T.offer(after["state"])], [true, 2, T.offer(s)], "read back then resend: the same offer")
	var k := String(T.offer(s)[0])
	s = T.pick(s, k)["state"]
	t.eq([T.pick(s, k)["ok"], T.pick(s, k)["res"]["replay"]], [true, true], "the same pick again: the same result")
	var other: Array = P07TheftPoolPractice.entries_of(T.ENEMY).map(func(e): return String(e["key"])).filter(func(x): return x != k)
	t.eq(T.pick(s, String(other[0]))["why"], H.X_PICKED, "another pick on a settled hand is refused")
	t.eq(T.send_stale(s)["why"], H.X_STALE, "a hand for the old order is refused")
	t.eq(T.send_stale(s)["state"]["left"], 2, "a stale hand pays nothing")
	s = T.steal(s)["state"]
	var two := T.resend(s)
	t.eq([two["res"]["replay"], two["state"]["left"], T.second(two["state"])["pct"]], [true, 1, 90], "the second hand resent: no new roll, no charge")


static func run_busy(t: TestCase) -> void:
	var s: Dictionary = T.steal(T.fresh(T.S_INSIGHT, 2))["state"]
	var q := {"req": "t27:x", "enc": int(s["enc"]), "hand": 2, "left": int(s["left"]), "eye": false, "case": 2, "insight": true}
	t.eq(T.send(s, q)["why"], H.X_BUSY, "the next hand waits for the pick")
	t.eq(T.face(s, "E2")["why"], H.X_BUSY, "no leaving with a hand open")


static func run_enemies(t: TestCase) -> void:
	var s := _to_quote(T.S_INSIGHT, 2)
	s = T.face(s, "E2")["state"]
	t.eq([T.quote(s), int(H.next_hand(T.pool_of(s)))], [100, 1], "another enemy starts at its first hand")
	s = T.steal(s)["state"]
	t.eq([s["left"], T.second(s).is_empty()], [1, true], "the other enemy's hand pays from the same 3; not the E1 second hand")
	s = T.pick(s, String(T.offer(s)[0]))["state"]
	s = T.face(s, T.ENEMY)["state"]
	t.eq([H.next_hand(s["pool"]), T.quote(s)], [2, 90], "back on E1: its order goes on (second hand, 90%)")
	s = T.steal(s)["state"]
	t.eq([T.second(s)["pct"], s["left"]], [90, 0], "E1's second hand settles with what is left")
	t.eq(T.face(T.fresh(), "E9")["why"], T.X_SAMPLE, "unknown enemy refused")


static func run_empty(t: TestCase) -> void:
	var s: Dictionary = T.face(T.fresh(T.S_INSIGHT, 0), "E3")["state"]
	var pool: Dictionary = T.pool_of(s)
	t.eq(P.pool_size(pool), 0, "E3 has nothing that may be taken")
	var r := T.steal(s)
	t.eq([r["ok"], r["why"], r["state"]["left"], (r["state"]["receipts"] as Array).size()], [false, H.X_EMPTY, 3, 0], "an empty pool: no roll, no charge")
	var r2 := T.steal(r["state"])
	t.eq([r2["why"], r2["state"]["left"]], [H.X_EMPTY, 3], "asked again: still nothing paid")


static func run_retry(t: TestCase) -> void:
	var s: Dictionary = T.steal(_to_quote(T.S_INSIGHT, 2))["state"]
	t.check(bool(T.judge(s)["met"]), "met once")
	var r: Dictionary = T.reset(s)["state"]
	t.eq([r["phase"], r["left"], (r["receipts"] as Array).size(), (r["picked"] as Array).size(), T.judge(r)["met"], r["case"]],
		[T.P_CONFIG, 3, 0, 0, false, 2], "retry: the start again, the result cleared, the copies kept")
	var c: Dictionary = T.set_case(r, 3)["state"]
	t.eq([T.judge(c)["met"], T.second(c).is_empty()], [false, true], "changing copies inherits no first success")
	t.eq(T.set_case(s, 1)["why"], T.X_PHASE, "copies cannot change after the hands went")
	var sw: Dictionary = T.switch(s, T.S_PLAIN)["state"]
	t.eq([sw["insight"], sw["left"], (sw["receipts"] as Array).size()], [false, 3, 0], "another sample: insight from the sample, fresh")


static func run_write(t: TestCase) -> void:
	var s: Dictionary = T.fail_next(T.fresh(T.S_INSIGHT, 2))["state"]
	var r := T.steal(s)
	t.eq([r["ok"], r["why"], r["state"]["left"], (r["state"]["receipts"] as Array).size()], [false, T.X_WRITE, 3, 0],
		"a failed write: nothing paid, nothing kept")
	var ok := T.steal(r["state"])
	t.eq([ok["ok"], ok["state"]["left"]], [true, 2], "the next try goes through")


## Codex T27 A1 answer: another legal first thing leaves the second hand's rate as it is
static func run_other_first(t: TestCase) -> void:
	var firsts := {}
	for sample in T.ORDER:
		var p := T.plan(sample, 2)
		var s: Dictionary = p["state"]
		var first := String((P.entry(s["pool"], String(p["first"])) as Dictionary).get("id", ""))
		firsts[first] = true
		t.eq(int(T.second(s)["pct"]), H.pct(2, 2, T.insight_of(sample)), "%s: first %s, the second hand's rate by copies and insight only" % [sample, first])
	t.check(firsts.size() >= 2, "at least two different first things across the seeds (%s)" % ", ".join(firsts.keys()))
