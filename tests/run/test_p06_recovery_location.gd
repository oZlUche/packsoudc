## P06-4A: recovery pack location (C6 location rule only; real reachability, pickup and expiry are line 1's)
extends RefCounted

const L := preload("res://core/run/p06_recovery_location.gd")

const CH := &"ruins"


static func _row(id: int, danger: int, reachable := true, placeable := true) -> Dictionary:
	return {"node_id": id, "danger": danger, "reachable": reachable, "placeable": placeable}


## Card sample: loss danger 1; 2 same danger unreachable, 3 same danger not placeable,
## 10 and 7 same danger placeable, 4 danger 0 placeable.
static func _sample() -> Array:
	return [_row(2, 1, false, true), _row(3, 1, true, false), _row(10, 1), _row(7, 1), _row(4, 0)]


## Calls the rule and checks every input comes back untouched.
static func _call(t: TestCase, loss_ch: Variant, cur_ch: Variant, danger: Variant, rows: Variant, delta: Variant, tag: String) -> Dictionary:
	var rows0: Variant = rows.duplicate(true) if rows is Array else rows
	var out := L.select_location(loss_ch, cur_ch, danger, rows, delta)
	t.eq(rows, rows0, "%s: rows unchanged" % tag)
	t.eq(out.keys().size(), 2, "%s: returns only reason and node_id" % tag)
	return out


static func _expect(t: TestCase, out: Dictionary, node: Variant, reason: String, tag: String) -> void:
	t.eq(out.get("reason"), reason, "%s: reason %s" % [tag, reason])
	t.eq(typeof(out.get("node_id")), typeof(node), "%s: node_id type" % tag)
	t.eq(out.get("node_id"), node, "%s: node %s" % [tag, str(node)])


static func run_selected(t: TestCase) -> void:
	t.begin("P06-4A card sample: picks 7; any order same; without 7/10 -> 4 at delta 1, none at delta 0")
	var rows := _sample()
	_expect(t, _call(t, CH, CH, 1, rows, 1, "ordered"), 7, L.REASON_SELECTED, "ordered")
	var rev := rows.duplicate(true)
	rev.reverse()
	_expect(t, _call(t, CH, CH, 1, rev, 1, "reversed"), 7, L.REASON_SELECTED, "reversed")
	for i in rows.size():
		var rot: Array = rows.slice(i) + rows.slice(0, i)
		_expect(t, _call(t, CH, CH, 1, rot, 1, "rotation %d" % i), 7, L.REASON_SELECTED, "rotation %d" % i)
	var rest := rows.filter(func(r: Dictionary) -> bool: return r["node_id"] != 7 and r["node_id"] != 10)
	_expect(t, _call(t, CH, CH, 1, rest, 1, "no 7/10 delta 1"), 4, L.REASON_SELECTED, "no 7/10 delta 1")
	_expect(t, _call(t, CH, CH, 1, rest, 0, "no 7/10 delta 0"), null, L.REASON_NO_LOCATION, "no 7/10 delta 0")
	# a closer danger beats a smaller id; a higher danger at the same gap ties on id only
	var gaps := [_row(1, 3), _row(9, 2), _row(5, 0)]
	_expect(t, _call(t, CH, CH, 1, gaps, 2, "closest danger"), 5, L.REASON_SELECTED, "closest danger (0 and 2 tie at gap 1, id 5 < 9)")
	_expect(t, _call(t, CH, CH, 1, [_row(1, 3), _row(9, 2)], 2, "gap 1 before gap 2"), 9, L.REASON_SELECTED, "gap 1 before gap 2")
	# delta is configurable
	_expect(t, _call(t, CH, CH, 0, [_row(1, 2)], 1, "delta 1 too small"), null, L.REASON_NO_LOCATION, "delta 1 too small")
	_expect(t, _call(t, CH, CH, 0, [_row(1, 2)], 2, "delta 2"), 1, L.REASON_SELECTED, "delta 2")
	# chapter ids: StringName and String are the same id; int ids work too
	_expect(t, _call(t, "ruins", CH, 1, _sample(), 1, "String vs StringName"), 7, L.REASON_SELECTED, "String vs StringName")
	_expect(t, _call(t, 2, 2, 1, _sample(), 1, "int chapters"), 7, L.REASON_SELECTED, "int chapters")
	# node id 0 is a real node
	_expect(t, _call(t, CH, CH, 0, [_row(0, 0), _row(1, 0)], 1, "node 0"), 0, L.REASON_SELECTED, "node 0")


static func run_rejects(t: TestCase) -> void:
	t.begin("P06-4A: other chapter, empty, only blocked nodes, invalid snapshots")
	_expect(t, _call(t, CH, &"hourglass", 1, _sample(), 1, "other chapter"), null, L.REASON_OTHER_CHAPTER, "other chapter")
	_expect(t, _call(t, 1, 2, 1, _sample(), 1, "other int chapter"), null, L.REASON_OTHER_CHAPTER, "other int chapter")
	# a broken snapshot of another chapter is not inspected: the answer is still other_chapter
	_expect(t, _call(t, CH, &"hourglass", 1, [_row(1, 1), _row(1, 1)], 1, "other chapter, dup rows"), null, L.REASON_OTHER_CHAPTER, "other chapter, dup rows")
	_expect(t, _call(t, CH, CH, 1, [], 1, "empty"), null, L.REASON_NO_LOCATION, "empty")
	var blocked := [_row(2, 1, false, true), _row(3, 1, true, false), _row(8, 1, false, false)]
	_expect(t, _call(t, CH, CH, 1, blocked, 2, "only blocked"), null, L.REASON_NO_LOCATION, "only blocked")
	var dup := _sample()
	dup.append(_row(7, 0))
	_expect(t, _call(t, CH, CH, 1, dup, 1, "duplicate id"), null, L.REASON_INVALID, "duplicate id")
	# a duplicate on an unreachable node still breaks the snapshot
	var dup_blocked := _sample()
	dup_blocked.append(_row(2, 1, false, false))
	_expect(t, _call(t, CH, CH, 1, dup_blocked, 1, "duplicate blocked id"), null, L.REASON_INVALID, "duplicate blocked id")
	var bad_rows := {
		"missing danger": {"node_id": 11, "reachable": true, "placeable": true},
		"missing node": {"danger": 1, "reachable": true, "placeable": true},
		"missing reachable": {"node_id": 11, "danger": 1, "placeable": true},
		"missing placeable": {"node_id": 11, "danger": 1, "reachable": true},
		"float node": {"node_id": 11.0, "danger": 1, "reachable": true, "placeable": true},
		"string node": {"node_id": "11", "danger": 1, "reachable": true, "placeable": true},
		"float danger": {"node_id": 11, "danger": 1.0, "reachable": true, "placeable": true},
		"negative danger": _row(11, -1),
		"int flag": {"node_id": 11, "danger": 1, "reachable": 1, "placeable": true},
	}
	for tag in bad_rows:
		var rows := _sample()
		rows.append(bad_rows[tag])
		_expect(t, _call(t, CH, CH, 1, rows, 1, tag), null, L.REASON_INVALID, tag)
	var not_dict := _sample()
	not_dict.append(7)
	_expect(t, _call(t, CH, CH, 1, not_dict, 1, "row not a dictionary"), null, L.REASON_INVALID, "row not a dictionary")
	_expect(t, _call(t, CH, CH, 1, null, 1, "rows null"), null, L.REASON_INVALID, "rows null")
	var bad_args := {
		"loss chapter null": [null, CH, 1, 1],
		"current chapter null": [CH, null, 1, 1],
		"blank loss chapter": ["  ", CH, 1, 1],
		"empty current chapter": [CH, &"", 1, 1],
		"int vs name chapter": [1, CH, 1, 1],
		"negative danger": [CH, CH, -1, 1],
		"float danger": [CH, CH, 1.0, 1],
		"null danger": [CH, CH, null, 1],
		"negative delta": [CH, CH, 1, -1],
		"float delta": [CH, CH, 1, 1.0],
	}
	for tag in bad_args:
		var a: Array = bad_args[tag]
		_expect(t, _call(t, a[0], a[1], a[2], _sample(), a[3], tag), null, L.REASON_INVALID, tag)


static func run_pure(t: TestCase) -> void:
	t.begin("P06-4A: same input same result; random state untouched")
	var first := L.select_location(CH, CH, 1, _sample(), 1)
	for i in 5:
		t.eq(L.select_location(CH, CH, 1, _sample(), 1), first, "repeat %d" % i)
	seed(6041)
	var expect_next := randi()
	seed(6041)
	L.select_location(CH, CH, 1, _sample(), 1)
	L.select_location(CH, &"hourglass", 1, _sample(), 1)
	L.select_location(CH, CH, 1, [], 0)
	t.eq(randi(), expect_next, "global random sequence unchanged")
