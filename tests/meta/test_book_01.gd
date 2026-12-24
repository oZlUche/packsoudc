## BOOK-01 摆法册：记、改名、删；照着摆回来（叠放、穿带、折角都在内）；缺件、放不回、锁定、借来的；「上次赢的」；存读
extends RefCounted

const Book := preload("res://core/meta/layout_book.gd")


static func _db() -> ItemDatabase:
	return TestSupport.load_content().items


static func _meta() -> MetaState:
	return MetaState.new(GameFlow.load_meta_rules())


static func _board() -> GridInventory:
	var b := GridInventory.new(Vector2i(9, 9), RunState.BOARD_ID, true)
	b.stack_quota = 1
	return b


static func _put(db: ItemDatabase, m: MetaState, b: GridInventory, id: StringName, at: Vector2i, rot := 0, top := false) -> ItemInstance:
	var it := ItemInstance.create(db.get_def(id), 0)
	it.uid = m.allocate_uid()
	return it if BoardStack.put(b, it, at, rot, top) else null


## 两只皮包并排、一只折过角的皮包在下面；右下一只里小刀叠在圆盾上；短剑跨着两只包、系给左边
static func _packed(db: ItemDatabase, m: MetaState) -> GridInventory:
	var b := _board()
	var left := _put(db, m, b, &"bag_leather", Vector2i(0, 0))
	_put(db, m, b, &"bag_leather", Vector2i(3, 0))
	var low := _put(db, m, b, &"bag_leather", Vector2i(0, 4))
	BagFold.apply(b, low, [[Vector2i(2, 0), Vector2i(3, 1)]], 3)
	_put(db, m, b, &"bag_leather", Vector2i(5, 5))
	_put(db, m, b, &"round_shield", Vector2i(6, 6))
	_put(db, m, b, &"knife", Vector2i(6, 5), 0, true)
	var sword := _put(db, m, b, &"shortsword", Vector2i(2, 0), 1)
	BagStrap.apply(b, left, sword, 3)
	_put(db, m, b, &"ration", Vector2i(0, 4))
	return b


static func _all(b: GridInventory) -> Dictionary:
	var out := {}
	for it: ItemInstance in b.items():
		out[it.uid] = true
	return out


## 棋盘清空：包回包架，东西回仓库
static func _unpack(m: MetaState, b: GridInventory) -> void:
	for bags: bool in [false, true]:
		for it: ItemInstance in b.items():
			if BagRack.holds(it.def) == bags:
				b.remove(it.uid)
				if bags:
					m.put_bag(it)
				else:
					m.warehouse.try_add(it, true)


static func _lay(m: MetaState, b: GridInventory, rows: Array, mine: Dictionary = {}, items_ok := true, level := 3) -> Dictionary:
	return Book.lay(m, b, rows, mine, null, items_ok, {BagTune.FOLD: level, BagTune.STRAP: level})


static func _ids(list: Array) -> Array:
	var out := list.map(func(x: Variant) -> String: return x["row"]["id"] if x is Dictionary else String(x.def.id))
	out.sort()
	return out


static func run_pages(t: TestCase) -> void:
	t.begin("BOOK-01 · 记、默认名、改名、删、最多十二页；空棋盘不记")
	var db := _db()
	var m := _meta()
	var book := m.layout_book
	t.check(not Book.unlocked(m), "没研究仓库：没有册子")
	m.tech_levels["warehouse"] = 1
	t.check(Book.unlocked(m), "仓库Ⅰ以后有")
	t.eq(book.add(_board(), "老兵"), -1, "空棋盘不记")
	var b := _packed(db, m)
	t.eq([book.add(b, "老兵"), book.add(b, "老兵"), book.pages[0]["name"], book.pages[1]["name"]], [0, 1, "老兵 1", "老兵 2"], "角色名加数字")
	t.check(book.rename(0, "  开荒  ") and book.pages[0]["name"] == "开荒", "改名去掉两头空白")
	t.check(not book.rename(0, " ") and not book.rename(9, "x"), "空名字、没有的页不改")
	t.check(book.remove(0) and book.pages.size() == 1 and not book.remove(5), "删")
	t.eq(book.add(b, "老兵"), 1, "空出来的名字接着用")
	t.eq(book.pages[1]["name"], "老兵 1", "不重名")
	while book.pages.size() < Book.PAGES:
		book.add(b, "老兵")
	t.eq(book.add(b, "老兵"), -1, "满了")
	book.note_won(Book.rows_of(b))
	t.eq([book.pages.size(), book.won["rows"]], [Book.PAGES, book.pages[0]["rows"]], "上次赢的不占页")
	b.remove(b.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"ration")[0].uid)
	book.note_won(Book.rows_of(b))
	t.check(book.won["rows"] != book.pages[0]["rows"], "再赢一次就换掉")
	book.note_won([] as Array[Dictionary])
	t.check(not book.won.is_empty(), "空的不盖掉")


static func run_save(t: TestCase) -> void:
	t.begin("BOOK-01 · 存读一字不差；没用过不写键；旧存档、坏数据照样能开")
	var db := _db()
	var m := _meta()
	t.check(not m.to_dict().has("layout_book"), "没用过不写")
	var b := _packed(db, m)
	m.layout_book.add(b, "老兵")
	m.layout_book.note_won(Book.rows_of(b))
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), db)
	t.eq([back.layout_book.pages, back.layout_book.won], [m.layout_book.pages, m.layout_book.won], "一样")
	for raw: Variant in [null, 3, [], {"pages": 4, "won": []}, {"pages": [null, {"name": "a", "rows": [{"id": 3}, 5]}, {"name": 4, "rows": [{"id": "knife", "origin": [0, 0], "rot": 0}]}]}]:
		t.check(Book.from_dict(raw).untouched(), "读不懂当没有")
	var odd: RefCounted = Book.from_dict({"pages": [{"name": "a", "rows": [{"id": 3}, {"id": "bag_leather", "origin": [0, 0], "rot": 0}, {"id": "knife", "origin": [0, 0], "rot": 0, "strap": 1.0}]}]})
	t.eq([odd.pages[0]["rows"].size(), odd.pages[0]["rows"][1].get("strap")], [2, 0], "坏行拿掉，穿带跟着换行号")


static func run_round(t: TestCase) -> void:
	t.begin("BOOK-01 · 照着摆：叠放、穿带、折角都摆回原样；再摆一次什么也不动")
	var db := _db()
	var m := _meta()
	var b := _packed(db, m)
	t.eq(b.items().size(), 8, "摆好了八件")
	var rows := Book.rows_of(b)
	t.eq([rows.filter(func(r: Dictionary) -> bool: return r.has("top")).size(), rows.filter(func(r: Dictionary) -> bool: return r.has("strap")).size(),
		rows.filter(func(r: Dictionary) -> bool: return r.has("fold")).size()], [1, 1, 1], "叠放、穿带、折角各一行")
	t.check(not rows.any(func(r: Dictionary) -> bool: return r.has("mark")), "不记词条")
	var kept: Array = JSON.parse_string(JSON.stringify(Book.from_dict({"pages": [{"name": "a", "rows": rows}]}).pages[0]["rows"]))
	kept = Book.from_dict({"pages": [{"name": "a", "rows": kept}]}).pages[0]["rows"]
	t.eq(kept, rows, "读回来的行一样")
	_unpack(m, b)
	t.eq([b.items().size(), m.warehouse.items().size(), m.rack.items().size()], [0, 4, 4], "都收走了")
	t.eq(Book.gaps(b, kept).size(), 8, "全缺")
	var got := _lay(m, b, kept)
	t.eq([got["placed"], got["missing"], got["stuck"]], [8, [], []], "八件都摆上")
	t.eq(Book.rows_of(b), rows, "和记的时候一样")
	t.eq([m.warehouse.items().size(), m.rack.items().size(), Book.gaps(b, kept).size()], [0, 0, 0], "仓库、包架空了")
	var uids := _all(b)
	got = _lay(m, b, kept, uids)
	t.eq([got["placed"], _all(b)], [8, uids], "再摆一次还是那几件")


static func run_swap(t: TestCase) -> void:
	t.begin("BOOK-01 · 换一页：原来的放回仓库，两页都有的直接挪过去")
	var db := _db()
	var m := _meta()
	var b := _packed(db, m)
	var rows := Book.rows_of(b)
	_unpack(m, b)
	_put(db, m, b, &"sack", Vector2i(0, 0))
	_put(db, m, b, &"longsword", Vector2i(0, 0))     # 放不下（麻袋三格高），不算
	_put(db, m, b, &"knife", Vector2i(0, 0))
	var spare := _put(db, m, b, &"whetstone", Vector2i(1, 0))
	t.check(spare != null, "多一块磨刀石")
	var before := _all(b)
	var got := _lay(m, b, rows, before)
	t.eq([got["missing"], got["stuck"], Book.rows_of(b)], [[], [], rows], "换成那一页")
	t.check(m.warehouse.has_item(spare.uid) and m.rack.items().any(func(i: ItemInstance) -> bool: return i.def.id == &"sack"), "多出来的回仓库、包架")


static func run_missing(t: TestCase) -> void:
	t.begin("BOOK-01 · 缺件、锁定、这里不能带、折不了：各说各的；其余照摆，不凭空给")
	var db := _db()
	var m := _meta()
	var b := _packed(db, m)
	var rows := Book.rows_of(b)
	_unpack(m, b)
	var knife: ItemInstance = m.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"knife")[0]
	var ration: ItemInstance = m.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"ration")[0]
	knife.set_locked(true)
	m.warehouse.remove(ration.uid)
	var got := _lay(m, b, rows)
	t.eq(_ids(got["missing"]), ["knife", "ration"], "少两件")
	for x: Dictionary in got["missing"]:
		t.eq(x["why"], RepeatTrip.LOCKED if x["row"]["id"] == "knife" else RepeatTrip.GONE, x["row"]["id"])
	t.check(m.warehouse.has_item(knife.uid) and b.items().size() == 6, "锁着的留在仓库")
	t.eq(Book.gaps(b, rows).size(), 2, "只剩两处影子")
	_unpack(m, b)
	got = _lay(m, b, rows, {}, false)
	t.eq([_ids(got["missing"]), b.items().size()], [["knife", "ration", "round_shield", "shortsword"], 4], "不许带东西：只摆包")
	t.check(got["missing"].any(func(x: Dictionary) -> bool: return x["why"] == Book.BARRED), "写明这里不能带")
	_unpack(m, b)
	for bag: ItemInstance in m.rack.items():
		if bag.state.has(BagFold.KEY):
			BagFold.remake(bag, [])
	got = _lay(m, b, rows, {}, true, 0)
	t.check(got["missing"].any(func(x: Dictionary) -> bool: return x["why"] == RepeatTrip.CHANGED and x["row"].has("fold")), "没有折角工艺：那只包折不回来")


static func run_stuck(t: TestCase) -> void:
	t.begin("BOOK-01 · 仓库满了放不回：那件不动，一件不丢；棋盘上锁着的也不动")
	var db := _db()
	var m := _meta()
	var b := _board()
	_put(db, m, b, &"bag_leather", Vector2i(0, 0))
	_put(db, m, b, &"round_shield", Vector2i(0, 0))
	var rows := Book.rows_of(b)
	_unpack(m, b)
	_put(db, m, b, &"bag_leather", Vector2i(0, 0))
	var rations := [_put(db, m, b, &"longsword", Vector2i(0, 0)), _put(db, m, b, &"shortsword", Vector2i(0, 0))]
	t.check(rations[0] == null and rations[1] != null, "短剑占着左边一列")
	while m.warehouse.try_add(ItemInstance.create(db.get_def(&"ration"), 0), true):
		pass
	var total := m.warehouse.items().size() + b.items().size() + m.rack.items().size()
	var mine := _all(b)
	var got := _lay(m, b, rows, mine)
	# 盾从仓库出来，空出 2×2，短剑（三格长）还是放不回去
	t.eq([_ids(got["stuck"]), _ids(got["missing"])], [["shortsword"], ["round_shield"]], "短剑没处放，留在原地；盾摆不下")
	t.eq(got["missing"][0]["why"], RepeatTrip.NO_ROOM, "说的是摆不下")
	t.eq(m.warehouse.items().size() + b.items().size() + m.rack.items().size(), total, "一件不少")
	var b2 := _board()
	_put(db, m, b2, &"bag_leather", Vector2i(0, 0))
	var held := _put(db, m, b2, &"knife", Vector2i(2, 0))
	held.set_locked(true)
	got = _lay(m, b2, rows, _all(b2))
	t.eq([_ids(got["stuck"]), held.origin, _ids(got["missing"])], [["knife"], Vector2i(2, 0), []], "锁着的不动，盾照样摆上")


static func run_loans(t: TestCase) -> void:
	t.begin("BOOK-01 · 借来的、钉着的不记，也不会被拿下来")
	var db := _db()
	var m := _meta()
	var b := _board()
	_put(db, m, b, &"bag_leather", Vector2i(0, 0))
	_put(db, m, b, &"knife", Vector2i(0, 0))
	var loan := LoanCase.make(db.get_def(&"whetstone"), m.allocate_uid())
	t.check(b.try_add(loan, true), "借来的磨刀石")
	var rows := Book.rows_of(b)
	t.eq(rows.map(func(r: Dictionary) -> String: return r["id"]), ["bag_leather", "knife"], "没记借来的")
	var at := loan.origin
	var got := _lay(m, b, [rows[0]] as Array, {b.items()[0].uid: true, b.items()[1].uid: true})
	t.eq([b.has_item(loan.uid), loan.origin, got["stuck"]], [true, at, []], "借来的还在原位")
	t.eq(b.items().size(), 2, "小刀收回仓库")
	_put(db, m, b, &"ration", Vector2i(2, 2))
	m.warehouse.try_add(LoanCase.make(db.get_def(&"longsword"), m.allocate_uid()), true)
	got = _lay(m, b, [{"id": "longsword", "origin": [4, 0], "rot": 0}])
	t.eq(_ids(got["missing"]), ["longsword"], "借来的不拿来顶")


static func run_won(t: TestCase) -> void:
	t.begin("BOOK-01 · 打赢首领自动记一页「上次赢的」；普通战斗、没研究仓库都不记")
	for kind: String in ["core", "battle", "locked"]:
		var f := NodeTrial.new_flow("user://book1_" + kind)
		if kind != "locked":
			f.meta.tech_levels["warehouse"] = 1
		else:
			f.meta.tech_levels.erase("warehouse")
		t.eq(NodeTrial.enter(f, {"kind": "battle", "id": "raider", "items": "shortsword,knife"}), "", "进得去")
		f.run.player_baseline = CombatantBaseline.with_hp(100000.0)
		f.run.events.pending_battle["type"] = "battle" if kind == "battle" else "core"
		var rows := Book.rows_of(f.run.board)
		t.check(rows.size() >= 3, "包、短剑、小刀都在")
		t.check(f.start_battle(), "开打")
		t.eq(f.meta.layout_book.won.get("rows", []), rows if kind == "core" else [], kind)
		NodeTrial.remove_saves(f)
