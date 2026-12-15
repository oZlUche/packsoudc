## P07-1B: natural discovery of the earth share trial (state steps only; real saves, draws and battles are not wired)
extends RefCounted

const D := preload("res://core/run/faith/p07_earth_discovery.gd")


static func _state() -> Dictionary:
	return {"save_key": "save_1", "faith": "earth", "discovered": false, "prefer": false, "offerable": false,
		"run_key": "", "past_runs": [], "trial_run": "", "offer_window": "", "skipped_window": "", "seen": []}


static func _ev(key: String, kind: String, source: String, run: String, extra := {}) -> Dictionary:
	var e := {"save_key": "save_1", "run_key": run, "event_key": key, "source": source, "kind": kind}
	e.merge(extra, true)
	return e


static func _xfer(key: String, run: String, mode := "normal", extra := {}) -> Dictionary:
	var f := {"mode": mode, "faith": "earth", "settled": true, "to_other": true, "borrowed": false, "gain": 1}
	f.merge(extra, true)
	return _ev(key, "transfer", "battle", run, f)


## Steps, checks inputs untouched and next independent, and the expected reason / discovery flag.
static func _step(t: TestCase, s: Variant, e: Variant, reason: String, tag: String, discovery := false) -> Dictionary:
	var s0: Variant = s.duplicate(true) if s is Dictionary else s
	var e0: Variant = e.duplicate(true) if e is Dictionary else e
	var out := D.advance(s, e)
	t.eq(s, s0, "%s: state unchanged" % tag)
	t.eq(e, e0, "%s: event unchanged" % tag)
	t.eq(out.get("reason"), reason, "%s: %s" % [tag, reason])
	t.eq(out.get("new_discovery"), discovery, "%s: new_discovery %s" % [tag, str(discovery)])
	if out.get("next") is Dictionary and s is Dictionary:
		(out["next"]["seen"] as Array).append("probe")
		t.eq(s, s0, "%s: next shares nothing with state" % tag)
		(out["next"]["seen"] as Array).pop_back()
		return out["next"]
	return {}


## Save-level and run-level fields to compare after a step.
static func _is(t: TestCase, s: Dictionary, want: Dictionary, tag: String) -> void:
	for k in want:
		t.eq(s.get(k), want[k], "%s: %s" % [tag, k])


## Simulated reload through an isolated text snapshot.
static func _reload(s: Dictionary) -> Dictionary:
	return str_to_var(var_to_str(s))


static func run_replay(t: TestCase) -> void:
	t.begin("P07-1B replay: normal pass -> skip -> accept next time -> trigger -> defeat -> next run prefer on -> off")
	var s := _state()
	s = _step(t, s, _ev("e1", "run_start", "run", "r1"), D.REASON_RUN_STARTED, "start r1")
	_is(t, s, {"run_key": "r1", "offerable": false, "discovered": false}, "start r1")
	s = _step(t, s, _ev("e2", "pick_window", "pick", "r1", {"window_key": "w0"}), D.REASON_NO_OFFER, "pick before any pass")
	s = _step(t, s, _xfer("e3", "r1"), D.REASON_OFFERABLE, "normal pillar pass")
	_is(t, s, {"offerable": true, "discovered": false, "trial_run": ""}, "after normal pass")
	s = _step(t, s, _ev("e4", "pick_window", "pick", "r1", {"window_key": "w1"}), D.REASON_OFFER, "pick w1 offers")
	_is(t, s, {"offer_window": "w1"}, "offer shown")
	s = _step(t, s, _ev("e5", "skip", "player", "r1", {"window_key": "w1"}), D.REASON_SKIPPED, "skip w1")
	_is(t, s, {"offer_window": "", "skipped_window": "w1", "trial_run": ""}, "skipped")
	s = _step(t, s, _ev("e6", "pick_window", "pick", "r1", {"window_key": "w1"}), D.REASON_NO_OFFER, "same window does not pop again")
	s = _step(t, s, _ev("e7", "pick_window", "pick", "r1", {"window_key": "w2"}), D.REASON_OFFER, "next window offers again")
	s = _step(t, s, _ev("e8", "accept", "player", "r1", {"window_key": "w2"}), D.REASON_ACCEPTED, "accept w2")
	_is(t, s, {"trial_run": "r1", "discovered": false, "offer_window": ""}, "accepted, not yet discovered")
	s = _step(t, s, _ev("e9", "accept", "player", "r1", {"window_key": "w2"}), D.REASON_ALREADY_ACCEPTED, "accept again")
	s = _step(t, s, _ev("e10", "pick_window", "pick", "r1", {"window_key": "w3"}), D.REASON_NO_OFFER, "no second offer this run")
	s = _reload(s)
	var trial := _xfer("e11", "r1", "trial", {"gain": 1})
	s = _step(t, s, trial, D.REASON_DISCOVERED, "first trial pass that helps", true)
	_is(t, s, {"discovered": true, "prefer": false}, "discovered, preference still off")
	s = _step(t, s, trial, D.REASON_DUPLICATE, "same battle report again")
	s = _step(t, s, _xfer("e12", "r1", "trial"), D.REASON_ALREADY_DISCOVERED, "second trial pass")
	s = _step(t, s, _ev("e13", "run_end", "run", "r1", {"result": "lose"}), D.REASON_RUN_ENDED, "defeat")
	_is(t, s, {"discovered": true, "trial_run": "", "run_key": "", "seen": [], "past_runs": ["r1"]}, "defeat keeps discovery")
	s = _reload(s)
	s = _step(t, s, _ev("e14", "run_start", "run", "r2"), D.REASON_RUN_STARTED, "start r2")
	s = _step(t, s, _ev("e15", "pick_window", "pick", "r2", {"window_key": "w1"}), D.REASON_NO_OFFER, "no trial offer once discovered")
	s = _step(t, s, _ev("e16", "set_prefer", "player", "r2", {"value": true}), D.REASON_PREFER_SET, "prefer on")
	_is(t, s, {"prefer": true, "discovered": true}, "prefer on")
	s = _step(t, s, _ev("e17", "set_prefer", "player", "r2", {"value": false}), D.REASON_PREFER_SET, "prefer off")
	_is(t, s, {"prefer": false, "discovered": true}, "off keeps discovery")
	s = _step(t, s, _ev("e18", "run_end", "run", "r2", {"result": "win"}), D.REASON_RUN_ENDED, "win")
	s = _step(t, s, _ev("e19", "set_prefer", "player", "", {"value": true}), D.REASON_PREFER_SET, "prefer on at camp")
	_is(t, s, {"prefer": true, "discovered": true, "seen": []}, "camp toggle")


static func run_unused_trial(t: TestCase) -> void:
	t.begin("P07-1B: accepted but not triggered then defeat; faith change voids the trial; no early unlock")
	var s := _state()
	s = _step(t, s, _ev("a1", "run_start", "run", "r1"), D.REASON_RUN_STARTED, "start")
	s = _step(t, s, _xfer("a2", "r1"), D.REASON_OFFERABLE, "normal pass")
	s = _step(t, s, _ev("a3", "pick_window", "pick", "r1", {"window_key": "w1"}), D.REASON_OFFER, "offer")
	s = _step(t, s, _ev("a4", "accept", "player", "r1", {"window_key": "w1"}), D.REASON_ACCEPTED, "accept")
	_is(t, s, {"discovered": false}, "accept alone does not unlock")
	s = _step(t, s, _xfer("a5", "r1"), D.REASON_OFFERABLE, "normal pass with trial accepted is not the trial")
	_is(t, s, {"discovered": false}, "still not discovered")
	var lost := _step(t, s, _ev("a6", "run_end", "run", "r1", {"result": "lose"}), D.REASON_RUN_ENDED, "defeat untriggered")
	_is(t, lost, {"discovered": false, "offerable": true, "trial_run": ""}, "trial gone, still offerable")
	var again := _step(t, lost, _ev("a7", "run_start", "run", "r2"), D.REASON_RUN_STARTED, "next run")
	_step(t, again, _ev("a8", "pick_window", "pick", "r2", {"window_key": "w1"}), D.REASON_OFFER, "offered again next run")
	# faith change while the trial waits
	var changed := _step(t, s, _ev("a9", "faith_change", "run", "r1", {"faith": "sun"}), D.REASON_FAITH_CHANGED, "change faith")
	_is(t, changed, {"faith": "sun", "trial_run": "", "discovered": false}, "trial stopped")
	_step(t, changed, _xfer("a10", "r1", "trial", {"faith": "sun"}), D.REASON_NOT_EARTH, "trial pass under sun")
	_step(t, changed, _xfer("a11", "r1", "trial"), D.REASON_NOT_ACCEPTED, "old confirm is void")
	_step(t, changed, _ev("a12", "accept", "player", "r1", {"window_key": "w1"}), D.REASON_STALE_WINDOW, "old window cannot be reused")
	_step(t, changed, _ev("a13", "pick_window", "pick", "r1", {"window_key": "w2"}), D.REASON_NO_OFFER, "no offer without earth")
	var back := _step(t, changed, _ev("a14", "faith_change", "run", "r1", {"faith": "earth"}), D.REASON_FAITH_CHANGED, "back to earth")
	_is(t, back, {"trial_run": ""}, "trial not restored by switching back")
	var re := _step(t, back, _ev("a15", "pick_window", "pick", "r1", {"window_key": "w2"}), D.REASON_OFFER, "offer at a fresh window")
	_step(t, re, _ev("a16", "accept", "player", "r1", {"window_key": "w2"}), D.REASON_ACCEPTED, "accept again with a new confirm")


static func run_not_counted(t: TestCase) -> void:
	t.begin("P07-1B: preview, hover, demo, self only, zero gain, borrowed, unsettled, other faith do not count")
	var s := _step(t, _state(), _ev("b1", "run_start", "run", "r1"), D.REASON_RUN_STARTED, "start")
	var cases := {
		"preview move": [_ev("b2", "transfer", "preview", "r1", {"mode": "normal", "faith": "earth", "settled": true, "to_other": true, "borrowed": false, "gain": 1}), D.REASON_NOT_BATTLE],
		"demo": [_ev("b3", "transfer", "demo", "r1", {"mode": "trial", "faith": "earth", "settled": true, "to_other": true, "borrowed": false, "gain": 1}), D.REASON_NOT_BATTLE],
		"self only": [_xfer("b4", "r1", "normal", {"to_other": false}), D.REASON_SELF_ONLY],
		"zero gain": [_xfer("b5", "r1", "normal", {"gain": 0}), D.REASON_NO_GAIN],
		"borrowed": [_xfer("b6", "r1", "normal", {"borrowed": true}), D.REASON_BORROWED],
		"not settled": [_xfer("b7", "r1", "normal", {"settled": false}), D.REASON_NOT_SETTLED],
		"other faith": [_xfer("b8", "r1", "normal", {"faith": "sun"}), D.REASON_NOT_EARTH],
		"trial without accept": [_xfer("b9", "r1", "trial"), D.REASON_NOT_ACCEPTED],
	}
	for tag in cases:
		var c: Array = cases[tag]
		var n := _step(t, s, c[0], c[1], tag)
		_is(t, n, {"offerable": false, "discovered": false}, tag)


static func run_rejects(t: TestCase) -> void:
	t.begin("P07-1B: other save, wrong run, stale window, old events across runs, duplicates, broken input")
	var s := _step(t, _state(), _ev("c1", "run_start", "run", "r1"), D.REASON_RUN_STARTED, "start")
	s = _step(t, s, _xfer("c2", "r1"), D.REASON_OFFERABLE, "pass")
	var other_save := _xfer("c3", "r1")
	other_save["save_key"] = "save_2"
	_step(t, s, other_save, D.REASON_OTHER_SAVE, "other save")
	_step(t, s, _xfer("c4", "r0"), D.REASON_OTHER_RUN, "wrong run")
	_step(t, s, _ev("c5", "run_start", "run", "r1"), D.REASON_DUPLICATE, "re-enter same run")
	_step(t, s, _ev("c6", "run_start", "run", "r9"), D.REASON_OTHER_RUN, "second run while one is open")
	_step(t, s, _ev("c7", "skip", "player", "r1", {"window_key": "w1"}), D.REASON_STALE_WINDOW, "skip without offer")
	var o := _step(t, s, _ev("c8", "pick_window", "pick", "r1", {"window_key": "w1"}), D.REASON_OFFER, "offer w1")
	var o2 := _step(t, o, _ev("c9", "pick_window", "pick", "r1", {"window_key": "w2"}), D.REASON_OFFER, "offer moves to w2")
	_step(t, o2, _ev("c10", "accept", "player", "r1", {"window_key": "w1"}), D.REASON_STALE_WINDOW, "accept expired window")
	_step(t, o, _ev("c8", "pick_window", "pick", "r1", {"window_key": "w1"}), D.REASON_DUPLICATE, "same pick event twice")
	_step(t, s, _ev("c11", "set_prefer", "player", "r1", {"value": true}), D.REASON_NOT_DISCOVERED, "prefer before discovery")
	var ended := _step(t, s, _ev("c12", "run_end", "run", "r1", {"result": "lose"}), D.REASON_RUN_ENDED, "end r1")
	var r2 := _step(t, ended, _ev("c13", "run_start", "run", "r2"), D.REASON_RUN_STARTED, "start r2")
	_step(t, r2, _xfer("c2", "r1"), D.REASON_OTHER_RUN, "old r1 report in r2")
	_step(t, r2, _ev("c14", "accept", "player", "r1", {"window_key": "w1"}), D.REASON_OTHER_RUN, "old r1 accept in r2")
	var r2_end := _step(t, r2, _ev("c15", "run_end", "run", "r2", {"result": "win"}), D.REASON_RUN_ENDED, "end r2")
	_step(t, r2_end, _ev("c16", "run_start", "run", "r1"), D.REASON_STALE_RUN, "old run cannot restart")
	_step(t, r2_end, _ev("c17", "run_end", "run", "r2", {"result": "win"}), D.REASON_OTHER_RUN, "ended run cannot end again")
	var bad_events := {
		"blank event key": _xfer(" ", "r1"),
		"blank run key": _xfer("d1", "  "),
		"unknown kind": _ev("d2", "teleport", "run", "r1"),
		"wrong source": _ev("d3", "accept", "battle", "r1", {"window_key": "w1"}),
		"missing gain": _ev("d4", "transfer", "battle", "r1", {"mode": "normal", "faith": "earth", "settled": true, "to_other": true, "borrowed": false}),
		"float gain": _xfer("d5", "r1", "normal", {"gain": 1.0}),
		"unknown mode": _xfer("d6", "r1", "boost"),
		"int flag": _xfer("d7", "r1", "normal", {"settled": 1}),
		"blank window": _ev("d8", "pick_window", "pick", "r1", {"window_key": " "}),
		"prefer not bool": _ev("d9", "set_prefer", "player", "r1", {"value": 1}),
		"bad result": _ev("d10", "run_end", "run", "r1", {"result": "draw"}),
		"missing save": {"run_key": "r1", "event_key": "d11", "source": "run", "kind": "run_end", "result": "win"},
	}
	for tag in bad_events:
		var out := _step(t, s, bad_events[tag], D.REASON_INVALID, tag)
		t.eq(out, {}, "%s: no writable state" % tag)
	_step(t, s, null, D.REASON_INVALID, "event null")
	var bad_states := {
		"blank save": {"save_key": " "},
		"prefer without discovery": {"prefer": true},
		"trial for another run": {"trial_run": "r0"},
		"run listed as ended": {"past_runs": ["r1"]},
		"duplicate seen": {"seen": ["c1", "c1"]},
		"flag not bool": {"offerable": "yes"},
		"faith not string": {"faith": null},
	}
	for tag in bad_states:
		var b := s.duplicate(true)
		var patch: Dictionary = bad_states[tag]
		for k in patch:
			b[k] = patch[k]
		_step(t, b, _xfer("d12", "r1"), D.REASON_INVALID, tag)
	var camp := _state()
	camp["offer_window"] = "w1"
	_step(t, camp, _ev("d13", "run_start", "run", "r1"), D.REASON_INVALID, "run-scoped leftovers outside a run")
	_step(t, null, _ev("d14", "run_start", "run", "r1"), D.REASON_INVALID, "state null")


static func run_pure(t: TestCase) -> void:
	t.begin("P07-1B: same input same result; random state untouched")
	var s := _state()
	var e := _ev("p1", "run_start", "run", "r1")
	var first := D.advance(s, e)
	for i in 5:
		t.eq(D.advance(s, e), first, "repeat %d" % i)
	seed(7021)
	var expect_next := randi()
	seed(7021)
	D.advance(s, e)
	D.advance(null, null)
	t.eq(randi(), expect_next, "global random sequence unchanged")
