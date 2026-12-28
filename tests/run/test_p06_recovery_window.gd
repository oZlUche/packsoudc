## P06-4B: recovery chances and the last trip (C6 / C7 / C10 rule part; real map, saves and items are line 1's)
extends RefCounted

const W := preload("res://core/run/p06_recovery_window.gd")


static func _state(remaining := 3) -> Dictionary:
	return {"loss_key": "loss_1", "chapter_id": "ruins", "origin_run": "run_0", "remaining": remaining,
		"status": W.WAITING, "active_run": "", "charged_runs": []}


static func _ev(run: String, kind: String, loss := "loss_1", chapter := "ruins") -> Dictionary:
	return {"loss_key": loss, "chapter_id": chapter, "run_key": run, "kind": kind}


## Steps the rule, checks the inputs stay untouched and the snapshot is independent.
static func _step(t: TestCase, state: Variant, event: Variant, tag: String) -> Dictionary:
	var s0: Variant = state.duplicate(true) if state is Dictionary else state
	var e0: Variant = event.duplicate(true) if event is Dictionary else event
	var out := W.advance(state, event)
	t.eq(state, s0, "%s: state unchanged" % tag)
	t.eq(event, e0, "%s: event unchanged" % tag)
	t.eq(out.keys().size(), 3, "%s: returns reason, next, charged" % tag)
	if out.get("next") is Dictionary and state is Dictionary:
		(out["next"]["charged_runs"] as Array).append("probe")
		t.eq(state, s0, "%s: next does not share arrays with state" % tag)
		(out["next"]["charged_runs"] as Array).pop_back()
	return out


## Expects a reason, the remaining count and status after it, and charged only where told.
static func _expect(t: TestCase, out: Dictionary, reason: String, remaining: int, status: String, active: String, tag: String) -> Dictionary:
	t.eq(out.get("reason"), reason, "%s: reason %s" % [tag, reason])
	t.eq(out.get("charged"), reason == W.REASON_ACTIVATED, "%s: charged only on activation" % tag)
	var n: Dictionary = out.get("next", {})
	t.eq(n.get("remaining"), remaining, "%s: remaining %d" % [tag, remaining])
	t.eq(n.get("status"), status, "%s: status %s" % [tag, status])
	t.eq(n.get("active_run"), active, "%s: active run '%s'" % [tag, active])
	return n


static func _invalid(t: TestCase, out: Dictionary, tag: String) -> void:
	t.eq(out.get("reason"), W.REASON_INVALID, "%s: invalid" % tag)
	t.eq(out.get("next"), null, "%s: no writable state" % tag)
	t.eq(out.get("charged"), false, "%s: nothing charged" % tag)


## Card walk: start 3; origin run, other chapter, failed placement keep 3; A placed, reload,
## left, same-trip return -> 2; B placed, left -> 1; C placed -> 0 still pickable.
static func _to_c(t: TestCase) -> Dictionary:
	var s := _state()
	s = _expect(t, _step(t, s, _ev("run_0", W.PLACED), "origin run"), W.REASON_ORIGIN_RUN, 3, W.WAITING, "", "origin run")
	s = _expect(t, _step(t, s, _ev("run_a", W.PLACED, "loss_1", "hourglass"), "other chapter"), W.REASON_OTHER_CHAPTER, 3, W.WAITING, "", "other chapter")
	s = _expect(t, _step(t, s, _ev("run_a", W.NOOP), "placement failed"), W.REASON_NOOP, 3, W.WAITING, "", "placement failed")
	s = _expect(t, _step(t, s, _ev("run_a", W.PLACED), "A placed"), W.REASON_ACTIVATED, 2, W.ACTIVE, "run_a", "A placed")
	s = _expect(t, _step(t, s, _ev("run_a", W.PLACED), "A reload"), W.REASON_ALREADY_ACTIVE, 2, W.ACTIVE, "run_a", "A reload")
	s = _expect(t, _step(t, s, _ev("run_a", W.LEFT), "A left"), W.REASON_LEFT_WAITING, 2, W.WAITING, "", "A left")
	s = _expect(t, _step(t, s, _ev("run_a", W.PLACED), "A comes back"), W.REASON_ALREADY_CHARGED, 2, W.WAITING, "", "A comes back")
	s = _expect(t, _step(t, s, _ev("run_a", W.PICKED), "A picks after leaving"), W.REASON_NOT_ACTIVE, 2, W.WAITING, "", "A picks after leaving")
	s = _expect(t, _step(t, s, _ev("run_b", W.PLACED), "B placed"), W.REASON_ACTIVATED, 1, W.ACTIVE, "run_b", "B placed")
	s = _expect(t, _step(t, s, _ev("run_b", W.LEFT), "B left"), W.REASON_LEFT_WAITING, 1, W.WAITING, "", "B left")
	s = _expect(t, _step(t, s, _ev("run_c", W.PLACED), "C placed"), W.REASON_ACTIVATED, 0, W.ACTIVE, "run_c", "C placed")
	t.eq(s["charged_runs"], ["run_a", "run_b", "run_c"], "each run charged once, in order")
	return s


static func run_card_walk(t: TestCase) -> void:
	t.begin("P06-4B card walk: 3 -> 2 -> 1 -> 0; last trip can pick up; unpicked last trip expires")
	var c := _to_c(t)
	# branch 1: bag full (noop), make room, pick, then leave: stays recovered
	var b1 := _expect(t, _step(t, c, _ev("run_c", W.NOOP), "C bag full"), W.REASON_NOOP, 0, W.ACTIVE, "run_c", "C bag full")
	b1 = _expect(t, _step(t, b1, _ev("run_c", W.PICKED), "C picks"), W.REASON_RECOVERED, 0, W.RECOVERED, "", "C picks")
	b1 = _expect(t, _step(t, b1, _ev("run_c", W.LEFT), "C leaves after pick"), W.REASON_CLOSED, 0, W.RECOVERED, "", "C leaves after pick")
	_expect(t, _step(t, b1, _ev("run_c", W.PICKED), "pick replay"), W.REASON_CLOSED, 0, W.RECOVERED, "", "pick replay")
	_expect(t, _step(t, b1, _ev("run_d", W.PLACED), "new run after recovery"), W.REASON_CLOSED, 0, W.RECOVERED, "", "new run after recovery")
	# branch 2: leave without picking -> expired, and nothing brings it back
	var b2 := _expect(t, _step(t, c, _ev("run_c", W.LEFT), "C leaves unpicked"), W.REASON_EXPIRED, 0, W.EXPIRED, "", "C leaves unpicked")
	for kind in [W.PLACED, W.PICKED, W.LEFT]:
		for run in ["run_c", "run_d"]:
			var tag := "expired %s %s" % [run, kind]
			_expect(t, _step(t, b2, _ev(run, kind), tag), W.REASON_CLOSED, 0, W.EXPIRED, "", tag)


static func run_counts(t: TestCase) -> void:
	t.begin("P06-4B chances come from the record (1, 3, bonus 4); never hard-coded")
	var one := _expect(t, _step(t, _state(1), _ev("run_a", W.PLACED), "1: placed"), W.REASON_ACTIVATED, 0, W.ACTIVE, "run_a", "1: placed")
	_expect(t, _step(t, one, _ev("run_a", W.LEFT), "1: left"), W.REASON_EXPIRED, 0, W.EXPIRED, "", "1: left")
	_expect(t, _step(t, one, _ev("run_a", W.PICKED), "1: picked"), W.REASON_RECOVERED, 0, W.RECOVERED, "", "1: picked")
	var s := _state(4)
	var left := 4
	for run in ["run_a", "run_b", "run_c", "run_d"]:
		left -= 1
		s = _expect(t, _step(t, s, _ev(run, W.PLACED), "4: %s placed" % run), W.REASON_ACTIVATED, left, W.ACTIVE, run, "4: %s placed" % run)
		var after := W.EXPIRED if left == 0 else W.WAITING
		var why := W.REASON_EXPIRED if left == 0 else W.REASON_LEFT_WAITING
		s = _expect(t, _step(t, s, _ev(run, W.LEFT), "4: %s left" % run), why, left, after, "", "4: %s left" % run)


static func run_ignored(t: TestCase) -> void:
	t.begin("P06-4B: wrong record, other runs, repeats keep state; a new run cannot take over")
	var a := _expect(t, _step(t, _state(), _ev("run_a", W.PLACED), "A placed"), W.REASON_ACTIVATED, 2, W.ACTIVE, "run_a", "A placed")
	_expect(t, _step(t, a, _ev("run_a", W.PICKED, "loss_old"), "old loss key"), W.REASON_OTHER_LOSS, 2, W.ACTIVE, "run_a", "old loss key")
	_expect(t, _step(t, a, _ev("run_b", W.PLACED), "B while A active"), W.REASON_BUSY, 2, W.ACTIVE, "run_a", "B while A active")
	_expect(t, _step(t, a, _ev("run_b", W.PICKED), "B picks A's pack"), W.REASON_NOT_ACTIVE, 2, W.ACTIVE, "run_a", "B picks A's pack")
	_expect(t, _step(t, a, _ev("run_b", W.LEFT), "B leaves"), W.REASON_NOT_ACTIVE, 2, W.ACTIVE, "run_a", "B leaves")
	_expect(t, _step(t, a, _ev("run_a", W.LEFT, "loss_1", "hourglass"), "A leaves another chapter"), W.REASON_OTHER_CHAPTER, 2, W.ACTIVE, "run_a", "A leaves another chapter")
	_expect(t, _step(t, a, _ev("run_0", W.PICKED), "origin run picks"), W.REASON_ORIGIN_RUN, 2, W.ACTIVE, "run_a", "origin run picks")
	var w := _state()
	_expect(t, _step(t, w, _ev("run_a", W.PICKED), "pick while waiting"), W.REASON_NOT_ACTIVE, 3, W.WAITING, "", "pick while waiting")
	_expect(t, _step(t, w, _ev("run_a", W.LEFT), "leave while waiting"), W.REASON_NOT_ACTIVE, 3, W.WAITING, "", "leave while waiting")
	# StringName keys from data defs match their String form
	var sn := {"loss_key": &"loss_1", "chapter_id": &"ruins", "run_key": &"run_a", "kind": &"placed"}
	_expect(t, _step(t, _state(), sn, "StringName event"), W.REASON_ACTIVATED, 2, W.ACTIVE, "run_a", "StringName event")
	# save failed: the caller keeps the old snapshot and the same event gives the same answer again
	var base := _state()
	var first := W.advance(base, _ev("run_a", W.PLACED))
	var again := W.advance(base, _ev("run_a", W.PLACED))
	t.eq(again, first, "retry after a failed save gives the same result")
	t.eq(base, _state(), "old snapshot reusable after a failed save")


static func run_invalid(t: TestCase) -> void:
	t.begin("P06-4B: broken records and events are rejected, never repaired")
	var active := _state()
	active["status"] = W.ACTIVE
	active["active_run"] = "run_a"
	active["remaining"] = 2
	active["charged_runs"] = ["run_a"]
	_expect(t, _step(t, active, _ev("run_a", W.NOOP), "valid active record"), W.REASON_NOOP, 2, W.ACTIVE, "run_a", "valid active record")
	var bad_states := {
		"blank loss key": {"loss_key": " "},
		"missing chapter": {"chapter_id": null},
		"empty origin": {"origin_run": ""},
		"negative remaining": {"remaining": -1},
		"float remaining": {"remaining": 2.0},
		"unknown status": {"status": "lost"},
		"active_run not a string": {"active_run": 0},
		"charged_runs not an array": {"charged_runs": "run_a"},
		"blank charged run": {"charged_runs": ["run_a", "  "]},
		"duplicate charged run": {"charged_runs": ["run_a", "run_a"]},
		"origin run charged": {"charged_runs": ["run_a", "run_0"]},
		"active without run": {"active_run": ""},
		"active with blank run": {"active_run": " "},
		"active run never charged": {"active_run": "run_b"},
		"waiting with a run": {"status": W.WAITING},
		"recovered with a run": {"status": W.RECOVERED},
		"expired with a run": {"status": W.EXPIRED},
	}
	for tag in bad_states:
		var s: Dictionary = active.duplicate(true)
		var patch: Dictionary = bad_states[tag]
		for k in patch:
			s[k] = patch[k]
		_invalid(t, _step(t, s, _ev("run_a", W.LEFT), tag), tag)
	var waiting_zero := _state(0)
	_invalid(t, _step(t, waiting_zero, _ev("run_a", W.PLACED), "waiting with 0 chances"), "waiting with 0 chances")
	var missing := _state()
	missing.erase("charged_runs")
	_invalid(t, _step(t, missing, _ev("run_a", W.PLACED), "missing charged_runs"), "missing charged_runs")
	_invalid(t, _step(t, null, _ev("run_a", W.PLACED), "state null"), "state null")
	var bad_events := {
		"blank event loss": _ev("run_a", W.PLACED, "\t"),
		"empty event chapter": _ev("run_a", W.PLACED, "loss_1", ""),
		"blank run key": _ev(" ", W.PLACED),
		"unknown kind": _ev("run_a", "teleport"),
		"missing kind": {"loss_key": "loss_1", "chapter_id": "ruins", "run_key": "run_a"},
		"int run key": {"loss_key": "loss_1", "chapter_id": "ruins", "run_key": 5, "kind": W.PLACED},
	}
	for tag in bad_events:
		_invalid(t, _step(t, _state(), bad_events[tag], tag), tag)
	_invalid(t, _step(t, _state(), null, "event null"), "event null")


static func run_pure(t: TestCase) -> void:
	t.begin("P06-4B: same input same result; random state untouched")
	var first := W.advance(_state(), _ev("run_a", W.PLACED))
	for i in 5:
		t.eq(W.advance(_state(), _ev("run_a", W.PLACED)), first, "repeat %d" % i)
	seed(6042)
	var expect_next := randi()
	seed(6042)
	W.advance(_state(), _ev("run_a", W.PLACED))
	W.advance(_state(), _ev("run_a", W.LEFT))
	W.advance(null, null)
	t.eq(randi(), expect_next, "global random sequence unchanged")


static func run_closed_contradictions(t: TestCase) -> void:
	t.begin("QA-Window-State: contradictory closed records are invalid; legal closed records replay closed")
	var expired_left := _state(2)
	expired_left["status"] = W.EXPIRED
	expired_left["charged_runs"] = ["run_a"]
	var recovered_never := _state(3)
	recovered_never["status"] = W.RECOVERED
	var expired_never := _state(0)
	expired_never["status"] = W.EXPIRED
	var cases := {"expired with chances left": expired_left, "recovered never charged": recovered_never,
		"expired never charged": expired_never}
	for tag in cases:
		for kind in [W.PICKED, W.PLACED, W.LEFT, W.NOOP]:
			_invalid(t, _step(t, cases[tag], _ev("run_a", kind), "%s / %s" % [tag, kind]), "%s / %s" % [tag, kind])
	# legal terminal replays stay closed, untouched
	var c := _to_c(t)
	var picked := _expect(t, _step(t, c, _ev("run_c", W.PICKED), "last chance picks"), W.REASON_RECOVERED, 0, W.RECOVERED, "", "last chance picks")
	_expect(t, _step(t, picked, _ev("run_a", W.PICKED), "recovered replay"), W.REASON_CLOSED, 0, W.RECOVERED, "", "recovered replay")
	var gone := _expect(t, _step(t, c, _ev("run_c", W.LEFT), "last chance leaves"), W.REASON_EXPIRED, 0, W.EXPIRED, "", "last chance leaves")
	_expect(t, _step(t, gone, _ev("run_a", W.PICKED), "expired replay"), W.REASON_CLOSED, 0, W.EXPIRED, "", "expired replay")
	var early := _state(3)
	early = _expect(t, _step(t, early, _ev("run_a", W.PLACED), "early A placed"), W.REASON_ACTIVATED, 2, W.ACTIVE, "run_a", "early A placed")
	var early_done := _expect(t, _step(t, early, _ev("run_a", W.PICKED), "early pick"), W.REASON_RECOVERED, 2, W.RECOVERED, "", "early pick")
	_expect(t, _step(t, early_done, _ev("run_b", W.PLACED), "recovered with chances left replay"), W.REASON_CLOSED, 2, W.RECOVERED, "", "recovered with chances left replay")
