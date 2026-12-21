extends SceneTree

const Audit = preload("audit.gd")
const Events = preload("events.gd")
const Ownership = preload("ownership.gd")

var checked := 0
var failed := 0


func _expect(condition: bool, label: String) -> void:
	checked += 1
	if not condition:
		failed += 1
		printerr("FAIL ", label)


func _initialize() -> void:
	var take := [["start", 1], ["finish", 1, true]]
	var swap := take + [["start", 2], ["displaced", [2], true], ["finish", 2, false]]
	var pair := take + [["displaced", [3, 2], false]]
	_expect(Events.check(take, [1, 0]) == "", "place")
	_expect(Events.check(swap, [1, 0, 2, 2, 0]) == "", "swap")
	_expect(Events.check(pair, [1, 0, 0]) == "", "pair")
	for bad in [
		[[], []], [take, [1]], [take, [1, 1]], [[null, null], [1, 0]],
		[[["start", true], ["finish", 1, true]], [1, 0]],
		[[["start", 1], ["finish", 2, false]], [1, 0]],
		[take + [["displaced", [2, 2], false]], [1, 0, 0]],
		[take + [["displaced", [2, 1], false]], [1, 0, 0]],
		[take + [["displaced", [2], false]], [1, 0, 0]],
		[swap, [1, 0, 2, 0, 0]], [pair, [1, 0, false]],
		[[["start", 1], ["finish", 1, 1]], [1, 0]],
	]:
		_expect(Events.check(bad[0], bad[1]) != "", str(bad))
	var big := 9007199254740993
	var frames := [
		{"a": [], "b": [], "hand": [big], "stash": [big - 1]},
		{"a": [big, big], "b": [], "hand": [], "stash": [5, 5]},
		{"a": [big], "b": [big], "hand": [big - 1], "stash": []},
	]
	var saved := frames.duplicate(true)
	_expect(Ownership.check([big, big - 1], frames) == [
		{"frame": 1, "uid": 5, "kind": "unexpected", "count": 2},
		{"frame": 1, "uid": 5, "kind": "duplicate", "count": 2},
		{"frame": 1, "uid": big - 1, "kind": "missing", "count": 0},
		{"frame": 1, "uid": big, "kind": "duplicate", "count": 2},
		{"frame": 2, "uid": big, "kind": "duplicate", "count": 2},
	], "ownership and ordering")
	_expect(saved == frames, "read-only")
	_expect(Ownership.check([], []) == [], "empty")
	_check_report()
	print("checks=", checked, " failed=", failed)
	quit(1 if failed else 0)


func _check_report() -> void:
	var snaps := {}
	for step in Audit.STEPS:
		snaps[step] = {"a": [1], "b": [], "hand": [], "stash": []}
	snaps.held.a = []
	snaps.held.hand = [1]
	var row := {"uids": [1], "snaps": snaps, "events": [["start", 1], ["finish", 1, false]],
		"callback_hand": [1, 0]}
	var entry := {"live": {"normal": row}, "constructed": {"control": row.duplicate(true)}}
	var data: Dictionary = JSON.parse_string(JSON.stringify({"rounds": [entry]}))
	_expect(Audit.audit(data).exit_code == 0, "valid JSON")
	var normal: Dictionary = data.rounds[0].live.normal
	normal.snaps.next.a = []
	var report := Audit.audit(data)
	_expect(report.exit_code == 1 and report.findings.size() == 1 and
		report.findings[0].step == "next" and report.findings[0].kind == "missing", "lost")
	normal.snaps.next.a = [1]
	normal.events = [["start", 2], ["finish", 2, false]]
	normal.callback_hand = [2, 0]
	_expect(Audit.audit(data).exit_code == 1, "unknown event UID")
	normal.snaps.next.a = [1.5]
	_expect(Audit.audit(data).exit_code == 2, "fractional UID")
	normal.snaps.next.a = [9007199254740992.0]
	_expect(Audit.audit(data).exit_code == 2, "unsafe JSON UID")
	normal.snaps.erase("next")
	_expect(Audit.audit(data).exit_code == 2, "missing snapshot")
	_expect(Audit.audit({"rounds": []}).exit_code == 2, "empty rounds")
