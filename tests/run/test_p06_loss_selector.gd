## P06-3A: loss selector (C5 selection rule only; real defeat / save / recovery wiring is line 1's)
extends RefCounted

const S := preload("res://core/run/p06_loss_selector.gd")


static func _row(key: String, def: String, value: int, equip := true, unprotected := true) -> Dictionary:
	return {"item_key": key, "def_id": def, "value": value, "is_equipment": equip, "unprotected_loss": unprotected}


## Sample 1 base: b and a tie; richer rows that must not win (entrusted, sacrificed, consumable, off-list).
static func _sample() -> Array:
	return [
		_row("b", "steel_round_shield", 120),
		_row("entrusted_1", "longbow", 900, true, false),
		_row("sacrifice_1", "plate_cuirass", 800, true, false),
		_row("potion_1", "steel_round_shield", 700, false, true),
		_row("offlist_1", "grand_magus_staff", 1000),
		_row("a", "steel_round_shield", 120),
	]


const ELIGIBLE := ["steel_round_shield", "longbow", "plate_cuirass"]


## Calls the selector and checks the inputs come back untouched.
static func _call(t: TestCase, rows: Array, ids: Array, pending: bool, tag: String) -> Dictionary:
	var rows0 := rows.duplicate(true)
	var ids0 := ids.duplicate(true)
	var out := S.select_loss(rows, ids, pending)
	t.eq(rows, rows0, "%s: rows unchanged" % tag)
	t.eq(ids, ids0, "%s: eligible ids unchanged" % tag)
	t.eq(out.keys().size(), 2, "%s: returns only item_key and reason" % tag)
	return out


static func _expect(t: TestCase, out: Dictionary, key: String, reason: String, tag: String) -> void:
	t.eq(out.get("reason"), reason, "%s: reason %s" % [tag, reason])
	t.eq(out.get("item_key"), key, "%s: key '%s'" % [tag, key])


static func run_selected(t: TestCase) -> void:
	t.begin("P06-3A sample 1: tie on value -> smaller key; reverse order same; raise b -> b")
	var rows := _sample()
	_expect(t, _call(t, rows, ELIGIBLE, false, "ordered"), "a", S.REASON_SELECTED, "ordered")
	var rev := rows.duplicate(true)
	rev.reverse()
	_expect(t, _call(t, rev, ELIGIBLE, false, "reversed"), "a", S.REASON_SELECTED, "reversed")
	# every rotation of the input picks the same piece
	for i in rows.size():
		var rot: Array = rows.slice(i) + rows.slice(0, i)
		_expect(t, _call(t, rot, ELIGIBLE, false, "rotation %d" % i), "a", S.REASON_SELECTED, "rotation %d" % i)
	var raised := _sample()
	raised[0]["value"] = 121
	_expect(t, _call(t, raised, ELIGIBLE, false, "b raised"), "b", S.REASON_SELECTED, "b raised")
	raised.reverse()
	_expect(t, _call(t, raised, ELIGIBLE, false, "b raised reversed"), "b", S.REASON_SELECTED, "b raised reversed")
	# StringName ids from data defs are accepted as the same id
	_expect(t, _call(t, _sample(), [&"steel_round_shield"], false, "StringName ids"), "a", S.REASON_SELECTED, "StringName ids")
	# same definition, different items both take part (key decides, not def)
	var twins := [_row("shield_2", "steel_round_shield", 50), _row("shield_1", "steel_round_shield", 50)]
	_expect(t, _call(t, twins, ELIGIBLE, false, "same def"), "shield_1", S.REASON_SELECTED, "same def")
	# tie break is plain string order, not natural number order
	var strs := [_row("item_10", "longbow", 5), _row("item_9", "longbow", 5)]
	_expect(t, _call(t, strs, ELIGIBLE, false, "string order"), "item_10", S.REASON_SELECTED, "string order")


static func run_rejects(t: TestCase) -> void:
	t.begin("P06-3A sample 2: pending first, none when nothing qualifies, invalid on bad identity")
	_expect(t, _call(t, _sample(), ELIGIBLE, true, "pending"), "", S.REASON_PENDING, "pending")
	# pending wins even over invalid input
	var dup := _sample()
	dup.append(_row("a", "longbow", 1))
	_expect(t, _call(t, dup, ELIGIBLE, true, "pending over invalid"), "", S.REASON_PENDING, "pending over invalid")
	_expect(t, _call(t, _sample(), [], false, "empty list"), "", S.REASON_NONE, "empty list")
	_expect(t, _call(t, [], ELIGIBLE, false, "no rows"), "", S.REASON_NONE, "no rows")
	var excluded := [
		_row("entrusted_1", "longbow", 900, true, false),
		_row("potion_1", "steel_round_shield", 700, false, true),
		_row("offlist_1", "grand_magus_staff", 1000),
	]
	_expect(t, _call(t, excluded, ELIGIBLE, false, "only excluded"), "", S.REASON_NONE, "only excluded")
	_expect(t, _call(t, dup, ELIGIBLE, false, "duplicate key"), "", S.REASON_INVALID, "duplicate key")
	# duplicate on a row that would never be picked still blocks: the projection itself is broken
	var dup_excluded := _sample()
	dup_excluded.append(_row("potion_1", "steel_round_shield", 1, false, true))
	_expect(t, _call(t, dup_excluded, ELIGIBLE, false, "duplicate on excluded row"), "", S.REASON_INVALID, "duplicate on excluded row")
	var bad_rows := {
		"empty key": _row("", "longbow", 5),
		"blank key": _row("  ", "longbow", 5),
		"empty def": _row("x", "", 5),
		"float value": {"item_key": "x", "def_id": "longbow", "value": 5.0, "is_equipment": true, "unprotected_loss": true},
		"negative value": _row("x", "longbow", -1),
		"missing flag": {"item_key": "x", "def_id": "longbow", "value": 5, "is_equipment": true},
		"int flag": {"item_key": "x", "def_id": "longbow", "value": 5, "is_equipment": 1, "unprotected_loss": true},
		"int key": {"item_key": 7, "def_id": "longbow", "value": 5, "is_equipment": true, "unprotected_loss": true},
	}
	for tag in bad_rows:
		var rows := _sample()
		rows.append(bad_rows[tag])
		_expect(t, _call(t, rows, ELIGIBLE, false, tag), "", S.REASON_INVALID, tag)
	var not_dict := _sample()
	not_dict.append("a")
	_expect(t, _call(t, not_dict, ELIGIBLE, false, "row not a dictionary"), "", S.REASON_INVALID, "row not a dictionary")
	_expect(t, _call(t, _sample(), ["steel_round_shield", ""], false, "empty eligible id"), "", S.REASON_INVALID, "empty eligible id")


static func run_pure(t: TestCase) -> void:
	t.begin("P06-3A: same input same result; random state untouched")
	var first := S.select_loss(_sample(), ELIGIBLE, false)
	for i in 5:
		t.eq(S.select_loss(_sample(), ELIGIBLE, false), first, "repeat %d" % i)
	seed(6031)
	var expect_next := randi()
	seed(6031)
	S.select_loss(_sample(), ELIGIBLE, false)
	S.select_loss(_sample(), ELIGIBLE, true)
	S.select_loss([], [], false)
	t.eq(randi(), expect_next, "global random sequence unchanged")


## QA-Selector-Blank: blank (spaces / tab) def ids count as missing identity -> invalid, empty key, inputs untouched;
## only-row, only-list, both at once; an existing pack still wins (pending). Control: "other" picked when ids are clean
static func run_blank_ids(t: TestCase) -> void:
	t.begin("P06-3A QA-Selector-Blank: blank def_id or eligible id -> invalid; pending still first")
	var base := [_row("key", "a", 8), _row("other", "b", 15)]
	for blank in [" ", "\t", " \t "]:
		var tag := "blank %s" % JSON.stringify(blank)
		var row_only := [_row("key", "a", 8), _row("other", blank, 15)]
		_expect(t, _call(t, row_only, ["a"], false, tag + " row only"), "", S.REASON_INVALID, tag + " row only")
		_expect(t, _call(t, base.duplicate(true), ["a", blank], false, tag + " list only"), "", S.REASON_INVALID, tag + " list only")
		_expect(t, _call(t, row_only, ["a", blank], false, tag + " both"), "", S.REASON_INVALID, tag + " both")
		_expect(t, _call(t, row_only, ["a", blank], true, tag + " both + pending"), "", S.REASON_PENDING, tag + " both + pending")
		_expect(t, _call(t, [_row("key", "a", 8), _row("other", StringName(blank), 15)], [StringName("a")], false, tag + " StringName row"), "", S.REASON_INVALID, tag + " StringName row")
	_expect(t, _call(t, base.duplicate(true), ["a", "b"], false, "clean control"), "other", S.REASON_SELECTED, "clean control")

