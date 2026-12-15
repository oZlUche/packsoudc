## P07-1A: earth guard "share" trial on a 7x7 practice board with two steel round shields
## (A = the one with the demo earth guard layer). Expectations are written by hand per layout and
## the "before" table is also checked against the real battle compile.
extends RefCounted

const P := preload("res://core/run/faith/p07_earth_share.gd")
const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")

const SHIELD := &"steel_round_shield"


static func _put(board: GridInventory, db: ItemDatabase, at: Vector2i, guard := false) -> ItemInstance:
	var inst := Bags._put(board, db, SHIELD, at)
	if guard:
		inst.state[TempLayers.MARK_KEY] = {"kind": "earth_guard", "faith": "earth"}
	return inst


static func _fighters(board: GridInventory) -> Array[int]:
	var out: Array[int] = []
	for raw in board.items():
		var inst := raw as ItemInstance
		if not board.acts_as_bag(inst.def) and not inst.is_benched():
			out.append(inst.uid)
	out.sort()
	return out


static func _block(board: GridInventory, uid: int, faith: StringName) -> int:
	var inp := CompileInput.new()
	inp.faith = FaithTags.tag_of(faith)
	var it := BattleCompiler.compile(board, inp).item_of(uid)
	return roundi(StatMath.to_float(it.stats.total_of(BattleStats.BLOCK))) if it != null else -999


## Extra block each shield gets from the earth guard in the real compile.
static func _compiled_extra(board: GridInventory) -> Dictionary:
	var out := {}
	for uid in _fighters(board):
		var extra := _block(board, uid, &"earth") - _block(board, uid, &"")
		if extra != 0:
			out[uid] = extra
	return out


static func _layout(board: GridInventory) -> Array:
	var out := []
	for raw in board.items():
		var inst := raw as ItemInstance
		out.append([inst.uid, inst.origin, inst.rotation, inst.is_benched(), inst.state.duplicate(true)])
	out.sort_custom(func(x: Array, y: Array) -> bool: return int(x[0]) < int(y[0]))
	return out


static func _sum(d: Dictionary) -> int:
	var n := 0
	for k in d:
		n += int(d[k])
	return n


## Runs the preview with the trial on and off, checks purity, conservation and the real compile.
static func _case(t: TestCase, board: GridInventory, fighters: Array[int], dormant: Dictionary, src: int,
		reason: String, target: int, before: Dictionary, after: Dictionary, tag: String) -> void:
	var layout0 := _layout(board)
	var compiled0 := _compiled_extra(board)
	var f0 := fighters.duplicate()
	var d0 := dormant.duplicate(true)
	var on := P.preview(board, fighters, dormant, src, true)
	var off := P.preview(board, fighters, dormant, src, false)
	t.eq(on.get("reason"), reason, "%s: reason" % tag)
	t.eq(on.get("source_uid"), src, "%s: source" % tag)
	t.eq(on.get("target_uid"), target, "%s: target" % tag)
	t.eq(on.get("before"), before, "%s: before" % tag)
	t.eq(on.get("after"), after, "%s: after" % tag)
	t.eq((on.get("before") as Dictionary).keys(), _keys_sorted(before), "%s: before keyed by uid ascending" % tag)
	t.eq((on.get("after") as Dictionary).keys(), _keys_sorted(after), "%s: after keyed by uid ascending" % tag)
	t.eq(_sum(on.get("after")), _sum(on.get("before")), "%s: total block unchanged" % tag)
	t.eq(off.get("before"), before, "%s: off: same before" % tag)
	t.eq(off.get("after"), before, "%s: off: nothing moves" % tag)
	t.eq(off.get("target_uid"), target, "%s: off: same target" % tag)
	t.eq(off.get("reason"), P.REASON_DISABLED if reason == P.REASON_SHARED else reason, "%s: off: reason" % tag)
	# only A carries a layer, so when A is the source the whole compiled extra is A's contribution
	if fighters == _fighters(board) and dormant.is_empty() and TempLayers.held(board.get_item(src)):
		t.eq(before, compiled0, "%s: before matches the real compile" % tag)
	t.eq(_layout(board), layout0, "%s: board and instances untouched" % tag)
	t.eq(_compiled_extra(board), compiled0, "%s: real compile unchanged" % tag)
	t.eq(fighters, f0, "%s: fighters untouched" % tag)
	t.eq(dormant, d0, "%s: dormant untouched" % tag)


static func _keys_sorted(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k


static func run_card(t: TestCase) -> void:
	t.begin("P07-1A card: A(1,1)+B(3,1) 1/1 -> 0/2; B at (4,1) A keeps 1; A at (0,1) self 2; A over the centre nothing")
	var db := Bags._db()
	var board := GridInventory.new(Vector2i(7, 7))
	var b := _put(board, db, Vector2i(3, 1))
	var a := _put(board, db, Vector2i(1, 1), true)
	t.check(a.origin == Vector2i(1, 1) and b.origin == Vector2i(3, 1), "both shields placed")
	var A := a.uid
	var B := b.uid
	_case(t, board, _fighters(board), {}, A, P.REASON_SHARED, B, {A: 1, B: 1}, {A: 0, B: 2}, "A(1,1) B(3,1) touching on two cells")
	board.remove(B)
	t.check(board.place(b, Vector2i(4, 1)), "B to (4,1)")
	_case(t, board, _fighters(board), {}, A, P.REASON_NO_NEIGHBOUR, GridInventory.EMPTY_UID, {A: 1}, {A: 1}, "B at (4,1)")
	board.remove(B)
	t.check(board.place(b, Vector2i(3, 1)), "B back to (3,1)")
	_case(t, board, _fighters(board), {}, A, P.REASON_SHARED, B, {A: 1, B: 1}, {A: 0, B: 2}, "undo: back to shared")
	board.remove(A)
	t.check(board.place(a, Vector2i(0, 1)), "A to (0,1)")
	_case(t, board, _fighters(board), {}, A, P.REASON_GROUND, GridInventory.EMPTY_UID, {A: 2}, {A: 2}, "A at (0,1) ground")
	board.remove(A)
	board.remove(B)
	t.check(board.place(a, Vector2i(2, 2)), "A to (2,2) over the centre")
	t.check(board.place(b, Vector2i(4, 2)), "B touching A at (4,2)")
	_case(t, board, _fighters(board), {}, A, P.REASON_DOME, GridInventory.EMPTY_UID, {}, {}, "A at (2,2) dome")


static func run_shapes(t: TestCase) -> void:
	t.begin("P07-1A: missing cell, diagonal only, two neighbours, reversed order, moved / benched / dormant target")
	var db := Bags._db()
	var board := GridInventory.new(Vector2i(7, 7))
	var a := _put(board, db, Vector2i(1, 1), true)
	var b := _put(board, db, Vector2i(3, 1))
	var A := a.uid
	var B := b.uid
	board.set_blocked(Vector2i(2, 3), true)
	t.check(board.is_blocked(Vector2i(2, 3)), "missing cell under A")
	_case(t, board, _fighters(board), {}, A, P.REASON_GROUND, GridInventory.EMPTY_UID, {A: 2}, {A: 2}, "missing cell makes A ground")
	board.set_blocked(Vector2i(2, 3), false)
	board.remove(B)
	t.check(board.place(b, Vector2i(3, 3)), "B diagonal at (3,3)")
	_case(t, board, _fighters(board), {}, A, P.REASON_NO_NEIGHBOUR, GridInventory.EMPTY_UID, {A: 1}, {A: 1}, "diagonal only")
	board.remove(B)
	t.check(board.place(b, Vector2i(3, 1)), "B right of A")
	var c := _put(board, db, Vector2i(1, 3))
	t.check(c.origin == Vector2i(1, 3), "C below A")
	var C := c.uid
	# the rule picks by row, then column, then uid: B (row 1) before C (row 3)
	_case(t, board, _fighters(board), {}, A, P.REASON_SHARED, B, {A: 1, B: 1}, {A: 0, B: 2}, "two neighbours: B")
	var rev := _fighters(board)
	rev.reverse()
	_case(t, board, rev, {}, A, P.REASON_SHARED, B, {A: 1, B: 1}, {A: 0, B: 2}, "reversed fighters: still B")
	_case(t, board, _fighters(board), {B: true}, A, P.REASON_SHARED, C, {A: 1, C: 1}, {A: 0, C: 2}, "B dormant: C")
	b.set_benched(true)
	_case(t, board, _fighters(board), {}, A, P.REASON_SHARED, C, {A: 1, C: 1}, {A: 0, C: 2}, "B benched: C")
	b.set_benched(false)
	board.remove(B)
	t.check(board.place(b, Vector2i(5, 5)), "B moved away")
	_case(t, board, _fighters(board), {}, A, P.REASON_SHARED, C, {A: 1, C: 1}, {A: 0, C: 2}, "B moved: C")
	board.remove(C)
	_case(t, board, _fighters(board), {}, A, P.REASON_NO_NEIGHBOUR, GridInventory.EMPTY_UID, {A: 1}, {A: 1}, "no shield left beside A")


static func run_refusals(t: TestCase) -> void:
	t.begin("P07-1A: no layer, benched, dormant keep the original; unknown or contradictory sources are refused")
	var db := Bags._db()
	var board := GridInventory.new(Vector2i(7, 7))
	var a := _put(board, db, Vector2i(1, 1), true)
	var b := _put(board, db, Vector2i(3, 1))
	var A := a.uid
	var B := b.uid
	_case(t, board, _fighters(board), {}, B, P.REASON_NO_LAYER, GridInventory.EMPTY_UID, {}, {}, "B has no layer")
	_case(t, board, _fighters(board), {A: true}, A, P.REASON_DORMANT, GridInventory.EMPTY_UID, {}, {}, "A dormant")
	a.set_benched(true)
	_case(t, board, _fighters(board), {}, A, P.REASON_BENCHED, GridInventory.EMPTY_UID, {}, {}, "A benched")
	a.set_benched(false)
	a.state.erase(TempLayers.MARK_KEY)
	_case(t, board, _fighters(board), {}, A, P.REASON_NO_LAYER, GridInventory.EMPTY_UID, {}, {}, "A lost its layer")
	a.state[TempLayers.MARK_KEY] = {"kind": "earth_guard", "faith": "earth"}
	var missing := A + B + 1000
	_case(t, board, _fighters(board), {}, missing, P.REASON_UNKNOWN_SOURCE, GridInventory.EMPTY_UID, {}, {}, "source not on board")
	_case(t, board, _fighters(board), {}, GridInventory.EMPTY_UID, P.REASON_UNKNOWN_SOURCE, GridInventory.EMPTY_UID, {}, {}, "empty source")
	var dup: Array[int] = [A, B, A]
	_case(t, board, dup, {}, A, P.REASON_INVALID, GridInventory.EMPTY_UID, {}, {}, "duplicate fighter")
	var dup_other: Array[int] = [A, B, B]
	_case(t, board, dup_other, {}, A, P.REASON_INVALID, GridInventory.EMPTY_UID, {}, {}, "duplicate neighbour fighter")
	var ghost: Array[int] = [A, B, missing]
	_case(t, board, ghost, {}, A, P.REASON_INVALID, GridInventory.EMPTY_UID, {}, {}, "fighter not on board")
	var none := P.preview(null, _fighters(board), {}, A, true)
	t.eq(none.get("reason"), P.REASON_UNKNOWN_SOURCE, "no board")
	t.eq(none.get("before"), {}, "no board: empty table")
	# the move is the rule's own neighbour: still shared once the source is fine again
	_case(t, board, _fighters(board), {}, A, P.REASON_SHARED, B, {A: 1, B: 1}, {A: 0, B: 2}, "restored")


static func run_pure(t: TestCase) -> void:
	t.begin("P07-1A: same input same result; random state untouched")
	var db := Bags._db()
	var board := GridInventory.new(Vector2i(7, 7))
	var a := _put(board, db, Vector2i(1, 1), true)
	_put(board, db, Vector2i(3, 1))
	var first := P.preview(board, _fighters(board), {}, a.uid, true)
	for i in 5:
		t.eq(P.preview(board, _fighters(board), {}, a.uid, true), first, "repeat %d" % i)
	seed(7011)
	var expect_next := randi()
	seed(7011)
	P.preview(board, _fighters(board), {}, a.uid, true)
	P.preview(board, _fighters(board), {}, a.uid, false)
	t.eq(randi(), expect_next, "global random sequence unchanged")
