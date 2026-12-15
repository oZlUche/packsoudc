## P06-5A: rebuild eligibility (C8 / C10 eligibility part; real scans, prices and the deal are line 1's)
extends RefCounted

const R := preload("res://core/meta/p06_rebuild_eligibility.gd")


static func _snap(loss_state := "expired", occupancy: Array = [], key := "item_7") -> Dictionary:
	return {"def_id": "longbow", "item_key": key, "allowed": true, "registered": true, "consumed": false,
		"scan_complete": true, "loss_state": loss_state, "occupancy": occupancy}


static func _check(t: TestCase, snap: Variant, reason: String, tag: String) -> void:
	var s0: Variant = snap.duplicate(true) if snap is Dictionary else snap
	var out := R.evaluate(snap)
	t.eq(snap, s0, "%s: snapshot unchanged" % tag)
	t.eq(out, {"eligible": reason == R.REASON_ELIGIBLE, "reason": reason}, "%s: %s" % [tag, reason])


static func run_lifecycle(t: TestCase) -> void:
	t.begin("P06-5A one piece through its life: only the expired, unheld sample may be rebuilt")
	_check(t, _snap("waiting"), R.REASON_RECOVERABLE, "lost, waiting")
	_check(t, _snap("active", ["recovery"]), R.REASON_RECOVERABLE, "last trip can still pick up")
	_check(t, _snap("recovered", ["warehouse"]), R.REASON_OCCUPIED, "recovered into the warehouse")
	_check(t, _snap("recovered"), R.REASON_OCCUPIED, "recovered, no holder listed")
	_check(t, _snap("expired", ["pending"]), R.REASON_OCCUPIED, "waiting to be claimed")
	_check(t, _snap("expired"), R.REASON_ELIGIBLE, "expired unpicked")
	var used := _snap("expired")
	used["consumed"] = true
	_check(t, used, R.REASON_ALREADY_REBUILT, "already rebuilt (old index replay)")
	_check(t, _snap("permanent"), R.REASON_ELIGIBLE, "lost for good directly")
	_check(t, _snap("unconfirmed"), R.REASON_NOT_FINAL, "not yet final")
	_check(t, _snap("unconfirmed", ["loan"]), R.REASON_OCCUPIED, "not final but held")


static func run_gates(t: TestCase) -> void:
	t.begin("P06-5A: not_allowed > unregistered > already_rebuilt > recoverable > occupied > not_final")
	var s := _snap("waiting", ["run"])
	s["allowed"] = false
	s["registered"] = false
	s["consumed"] = true
	_check(t, s, R.REASON_NOT_ALLOWED, "all gates closed")
	s["allowed"] = true
	_check(t, s, R.REASON_UNREGISTERED, "allowed only")
	s["registered"] = true
	_check(t, s, R.REASON_ALREADY_REBUILT, "registered, consumed")
	s["consumed"] = false
	_check(t, s, R.REASON_RECOVERABLE, "recoverable before occupied")
	s["loss_state"] = "expired"
	_check(t, s, R.REASON_OCCUPIED, "expired but held")
	s["occupancy"] = []
	_check(t, s, R.REASON_ELIGIBLE, "expired, free")
	var off := _snap()
	off["allowed"] = false
	_check(t, off, R.REASON_NOT_ALLOWED, "not in the rebuild list")
	var unreg := _snap()
	unreg["registered"] = false
	_check(t, unreg, R.REASON_UNREGISTERED, "not registered")


static func run_occupancy(t: TestCase) -> void:
	t.begin("P06-5A: every holder alone, mixed and shuffled, after eligibility; same def other piece")
	for kind in R.OCCUPANCY:
		_check(t, _snap("expired", [kind]), R.REASON_OCCUPIED, "held: %s" % kind)
		_check(t, _snap("permanent", [kind]), R.REASON_OCCUPIED, "held (permanent): %s" % kind)
	var mix: Array = R.OCCUPANCY.duplicate()
	for i in mix.size():
		var rot: Array = mix.slice(i) + mix.slice(0, i)
		_check(t, _snap("expired", rot), R.REASON_OCCUPIED, "all holders, rotation %d" % i)
	_check(t, _snap("expired", ["loan", "loan", &"sacrifice"]), R.REASON_OCCUPIED, "repeated kinds, StringName")
	# eligible, then a holder appears in the next (confirm-time) snapshot
	_check(t, _snap("expired"), R.REASON_ELIGIBLE, "preview eligible")
	_check(t, _snap("expired", ["entrusted"]), R.REASON_OCCUPIED, "confirm sees a new holder")
	# another piece of the same def: line 1 reports a unique clash as other_unique, or nothing
	_check(t, _snap("expired", ["other_unique"], "item_8"), R.REASON_OCCUPIED, "other piece, unique clash")
	_check(t, _snap("expired", [], "item_8"), R.REASON_ELIGIBLE, "other piece, no clash")


static func run_invalid(t: TestCase) -> void:
	t.begin("P06-5A: broken or incomplete snapshots are rejected, unknown is never empty")
	var bad := {
		"blank def": {"def_id": " "},
		"empty key": {"item_key": ""},
		"missing key": {"item_key": null},
		"int flag": {"allowed": 1},
		"string flag": {"registered": "true"},
		"missing consumed": {"consumed": null},
		"scan unfinished": {"scan_complete": false},
		"unknown state": {"loss_state": "lost"},
		"blank state": {"loss_state": " "},
		"state not a string": {"loss_state": 3},
		"occupancy null": {"occupancy": null},
		"occupancy not an array": {"occupancy": "warehouse"},
		"unknown holder": {"occupancy": ["statue"]},
		"blank holder": {"occupancy": ["warehouse", " "]},
		"holder not a string": {"occupancy": [1]},
	}
	for tag in bad:
		var s := _snap()
		var patch: Dictionary = bad[tag]
		for k in patch:
			s[k] = patch[k]
		_check(t, s, R.REASON_INVALID, tag)
	# invalid wins over every gate
	var s2 := _snap()
	s2["allowed"] = false
	s2["scan_complete"] = false
	_check(t, s2, R.REASON_INVALID, "scan unfinished beats not_allowed")
	var missing := _snap()
	missing.erase("occupancy")
	_check(t, missing, R.REASON_INVALID, "missing occupancy")
	_check(t, null, R.REASON_INVALID, "null snapshot")
	_check(t, {}, R.REASON_INVALID, "empty snapshot")


static func run_pure(t: TestCase) -> void:
	t.begin("P06-5A: same input same result; random state untouched")
	var first := R.evaluate(_snap())
	for i in 5:
		t.eq(R.evaluate(_snap()), first, "repeat %d" % i)
	seed(6051)
	var expect_next := randi()
	seed(6051)
	R.evaluate(_snap())
	R.evaluate(_snap("waiting"))
	R.evaluate(null)
	t.eq(randi(), expect_next, "global random sequence unchanged")
