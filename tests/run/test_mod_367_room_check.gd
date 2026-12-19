## MOD-367：留白词条与孤王行囊的空格条件（[Mod367RoomCheck]）。从占格重建有效件、空格数和逐件该加多少，
## 对照正式编译拆出来的实际加成；刚够 / 差一格、跨包、一件多格、不参战物、零空格；移走再放回分「条件休眠 / 每格累加 / 原词条丢失」。
extends RefCounted

const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const R := preload("res://core/run/calibration/mod_367/mod367_room_check.gd")

static var _db: ItemDatabase = null


static func _items() -> ItemDatabase:
	if _db == null:
		_db = Bags._db()
	return _db


static func _board(size: Vector2i = Vector2i(7, 5)) -> GridInventory:
	return GridInventory.new(size, 1, true)


static func _room(inst: ItemInstance, value: int = 2) -> void:
	inst.state[ItemAffixes.KEY] = {"v": 1, "src": "test", "slots": 1, "rolls": [{"id": "room", "value": value}]}


static func _row(c: Dictionary, uid: int) -> Dictionary:
	for r in c["rows"]:
		if int(r["uid"]) == uid:
			return r
	return {}


static func _ok(t: TestCase, c: Dictionary, tag: String) -> void:
	t.eq(c["board_bad"], [], tag + "：重建的包归属 / 空格和棋盘一致")
	t.check(bool(c["ok"]), tag + "：逐件预期 = 正式编译拆出的实际加成")


static func run_room_edge(t: TestCase) -> void:
	t.begin("MOD-367 · 留白：要 2 格空；空 5、刚够 2 生效 +2，差一格（空 1）休眠，空回来恢复；加成不随空格累加")
	t.eq(R.min_free(), 2, "规则里 room.min_free = 2")
	var db := _items()
	var board := _board()
	var bag := Bags._put(board, db, &"bag_leather", Vector2i(1, 1))
	var sword := Bags._put(board, db, &"scimitar", Vector2i(1, 1))
	_room(sword)
	var c := R.check(board)
	var r := _row(c, sword.uid)
	t.eq([r["free"], r["room_ok"], r["room_expect"], r["room_actual"]], [5, true, 2 * StatMath.ONE, 2 * StatMath.ONE], "空 5：+2")
	_ok(t, c, "空 5")
	var fillers: Array[ItemInstance] = []
	for y in 3:
		for x in 3:
			var cell := Vector2i(1 + x, 1 + y)
			if board.cell_uid(cell) == GridInventory.EMPTY_UID and BuildLayers.free_cells(board, bag.uid) > 2:
				fillers.append(Bags._put(board, db, &"bandage", cell))
	c = R.check(board)
	r = _row(c, sword.uid)
	t.eq([r["free"], r["room_ok"], r["room_actual"]], [2, true, 2 * StatMath.ONE], "刚够（空 2）：+2，和空 5 一样多（不按格累加）")
	_ok(t, c, "刚够")
	var before := R.snap(board)
	var one := Bags._put(board, db, &"bandage", _empty_cell(board, bag))
	c = R.check(board)
	r = _row(c, sword.uid)
	t.eq([r["free"], r["room_ok"], r["room_expect"], r["room_actual"]], [1, false, 0, 0], "差一格（空 1）：休眠")
	_ok(t, c, "差一格")
	t.eq(R.diff(before, R.snap(board))["items"][sword.uid], R.DORMANT, "快照：条件休眠（词条还在）")
	var mid := R.snap(board)
	board.remove(one.uid)
	t.eq(R.diff(mid, R.snap(board))["items"][sword.uid], R.WOKE, "拿走一件：又生效")


static func _empty_cell(board: GridInventory, bag: ItemInstance) -> Vector2i:
	for local in bag.cells():
		var cell := bag.origin + local
		if board.cell_uid(cell) == GridInventory.EMPTY_UID and not board.is_blocked(cell):
			return cell
	return Vector2i(-1, -1)


static func run_straddle(t: TestCase) -> void:
	t.begin("MOD-367 · 跨包整件：横跨孤王和小包的铜护板带留白，两层都不生效；重建认出跨包件")
	var db := _items()
	var board := _board(Vector2i(6, 4))
	var lone := Bags._put(board, db, &"lone_king_pack", Vector2i.ZERO)
	Bags._put(board, db, &"bag_small", Vector2i(3, 0))
	var plating := Bags._put(board, db, &"brass_plating", Vector2i(2, 0), 1)
	t.check(board.has_item(plating.uid), "横放跨两包")
	_room(plating)
	var c := R.check(board)
	var r := _row(c, plating.uid)
	t.eq(c["rebuild"]["bags"][lone.uid]["straddle"], [plating.uid], "重建：跨在孤王上")
	t.eq([r["bag"], r["room_ok"], r["room_actual"]], [GridInventory.EMPTY_UID, false, 0], "不归任何包：留白休眠")
	t.eq([r["solo_why"], r["solo_actual"]], ["straddle", 0], "孤王：跨包不给")
	_ok(t, c, "跨包")


static func run_multi_cell(t: TestCase) -> void:
	t.begin("MOD-367 · 一件多格：孤王里只一件，按空格每格 +1；多格只算一件，加成 = 每格 × 空格")
	var db := _items()
	var board := _board(Vector2i(6, 4))
	var lone := Bags._put(board, db, &"lone_king_pack", Vector2i.ZERO)
	var buckler := Bags._put(board, db, &"riposte_buckler", Vector2i.ZERO)
	var c := R.check(board)
	var r := _row(c, buckler.uid)
	t.eq([r["free"], r["solo_expect"], r["solo_actual"]], [4, 4 * StatMath.ONE, 4 * StatMath.ONE], "小盾占 2 空 4：+4")
	_ok(t, c, "小盾")
	var a := R.snap(board)
	board.remove(buckler.uid)
	var blade := Bags._put(board, db, &"round_shield", Vector2i.ZERO)
	t.check(board.has_item(blade.uid), "圆盾放进孤王")
	c = R.check(board)
	r = _row(c, blade.uid)
	var free := 6 - blade.cells().size()
	t.eq([r["free"], r["solo_expect"], r["solo_actual"]], [free, free * StatMath.ONE, free * StatMath.ONE], "圆盾占 %d 格空 %d：格挡 +%d（多格只算一件）" % [blade.cells().size(), free, free])
	_ok(t, c, "圆盾")
	board.remove(blade.uid)
	var kite := Bags._put(board, db, &"kite_shield", Vector2i.ZERO, 1)
	t.eq(R.check(board)["rows"][0]["solo_why"], "no_room", "鸢盾横放塞满 6 格：零空格不给")
	board.remove(kite.uid)
	board.place(blade, Vector2i.ZERO)
	t.eq(R.diff(a, R.snap(board))["bags"][lone.uid], R.PER_CELL, "孤王里换了一件：两边都生效，加成按空格从 4 变 %d" % free)


static func run_benched(t: TestCase) -> void:
	t.begin("MOD-367 · 不参战物：占位不算空格，也让孤王不再独占；留白照算它占的格")
	var db := _items()
	var board := _board(Vector2i(6, 4))
	var lone := Bags._put(board, db, &"lone_king_pack", Vector2i.ZERO)
	var buckler := Bags._put(board, db, &"riposte_buckler", Vector2i.ZERO)
	_room(buckler)
	var gauze := Bags._put(board, db, &"bandage", Vector2i(2, 1))
	gauze.set_benched(true)
	var c := R.check(board)
	var r := _row(c, buckler.uid)
	t.check(not R.fighters(board).has(gauze.uid), "纱布不参战")
	t.eq(c["rebuild"]["bags"][lone.uid]["free"], 3, "空格 6 − 2 − 1 = 3（不参战的照样占格）")
	t.eq([r["solo_why"], r["solo_actual"]], ["crowded", 0], "孤王：不止一件")
	t.eq([r["room_ok"], r["room_actual"]], [true, 2 * StatMath.ONE], "留白：空 3 ≥ 2 照样 +2")
	_ok(t, c, "不参战物")
	buckler.set_benched(true)
	gauze.set_benched(false)
	board.remove(gauze.uid)
	c = R.check(board)
	t.eq(R.fighters(board), [] as Array[int], "小盾也不参战")
	t.eq(c["rows"], [], "没有参战件就没有逐件行")


static func run_zero_room(t: TestCase) -> void:
	t.begin("MOD-367 · 零空格：皮甲塞满孤王，孤王没有、带留白也没有")
	var db := _items()
	var board := _board(Vector2i(6, 4))
	var lone := Bags._put(board, db, &"lone_king_pack", Vector2i.ZERO)
	var armor := Bags._put(board, db, &"leather_armor", Vector2i.ZERO)
	t.check(board.has_item(armor.uid), "皮甲 3×2 塞满")
	_room(armor, 16)
	var c := R.check(board)
	var r := _row(c, armor.uid)
	t.eq(c["rebuild"]["bags"][lone.uid]["free"], 0, "空 0")
	t.eq([r["solo_why"], r["solo_actual"], r["room_ok"], r["room_actual"]], ["no_room", 0, false, 0], "两层都是 0")
	_ok(t, c, "零空格")


static func run_move_back(t: TestCase) -> void:
	t.begin("MOD-367 · 移走再放回：同一件放回原处两层都照旧；放进第二件孤王休眠而留白不受影响；存取一遍词条不丢；词条被清才算丢失")
	var db := _items()
	var board := _board(Vector2i(6, 4))
	var lone := Bags._put(board, db, &"lone_king_pack", Vector2i.ZERO)
	var buckler := Bags._put(board, db, &"riposte_buckler", Vector2i.ZERO)
	_room(buckler)
	var a := R.snap(board)
	t.eq([a["items"][buckler.uid]["room"], a["bags"][lone.uid]["amount"]], [2 * StatMath.ONE, 4 * StatMath.ONE], "起点：留白 +2、孤王 +4")
	var held := board.remove(buckler.uid)
	var away := R.snap(board)
	var d := R.diff(a, away)
	t.eq([d["items"][buckler.uid], d["bags"][lone.uid]], [R.GONE, R.DORMANT], "拿走：件不在、孤王空了休眠")
	t.check(board.place(held, Vector2i.ZERO, held.rotation), "放回原处")
	var back := R.snap(board)
	d = R.diff(a, back)
	t.eq([d["items"][buckler.uid], d["bags"][lone.uid]], [R.SAME, R.SAME], "放回：两层都照旧")
	var gauze := Bags._put(board, db, &"bandage", Vector2i(2, 0))
	d = R.diff(back, R.snap(board))
	t.eq([d["items"][buckler.uid], d["bags"][lone.uid]], [R.SAME, R.DORMANT], "第二件进包：孤王休眠，留白（空 3）不受影响")
	board.remove(gauze.uid)
	held = board.remove(buckler.uid)
	var copy := ItemInstance.from_dict(held.to_dict(), db)
	t.check(board.place(copy, Vector2i.ZERO, copy.rotation), "存取一遍再放回")
	var again := R.snap(board)
	t.eq(copy.uid, held.uid, "存取后还是同一个 uid")
	t.eq(R.diff(back, again)["items"][copy.uid], R.SAME, "存取后词条照旧、留白照旧")
	copy.state.erase(ItemAffixes.KEY)
	d = R.diff(again, R.snap(board))
	t.eq(d["items"][copy.uid], R.LOST, "词条被清：记作原词条丢失（和休眠分开）")
	t.eq(d["bags"][lone.uid], R.SAME, "孤王不看词条，照旧")
	_ok(t, R.check(board), "最后")
