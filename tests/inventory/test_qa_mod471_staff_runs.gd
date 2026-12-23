## QA-Entrust-Coverage#main487 MOD-471：普通法杖回基地只在带入标记确是布尔真时 +1；标记不管什么值收尾都摘掉。
## 缺失 / false / true / 非布尔值 × 普通杖 / 非杖 / 独一件；正常出发补真；重复收尾；仓库存读回来；49 → 50 变黑与献祭只在真标记时发生
extends RefCounted


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## 走存档那条路造一件（标记值按 JSON 读回的类型），runs = n；flag 为 &"none" 表示不写标记
static func _make(db: ItemDatabase, id: String, flag: Variant, n: int) -> ItemInstance:
	var state := {ItemInstance.RUNS_KEY: n} if n > 0 else {}
	if not (flag is StringName and flag == &"none"):
		state[ItemInstance.RUN_IN_KEY] = flag
	return ItemInstance.from_dict(JSON.parse_string(JSON.stringify({"uid": 42, "def": id, "state": state})), db)


static func run_marker_values(t: TestCase) -> void:
	t.begin("mod471_marker_values")
	var db := _db()
	var cases := [[&"none", 0], [false, 0], [true, 1], [1, 0], [0, 0], ["true", 0], [null, 0], [{}, 0]]
	for row in cases:
		var tag := "标记 %s" % JSON.stringify(row[0])
		var staff := _make(db, "magic_staff", row[0], 49)
		staff.close_run()
		t.eq(staff.runs(), 49 + int(row[1]), tag + "：普通杖次数")
		t.check(not staff.state.has(ItemInstance.RUN_IN_KEY), tag + "：普通杖收尾摘掉标记")
		t.eq(staff.is_black_staff(), int(row[1]) == 1, tag + "：变黑只在真标记")
		for other in ["longsword", "jimie"]:
			var it := _make(db, other, row[0], 0)
			it.close_run()
			t.eq(it.runs(), 0, tag + "：%s 不记" % other)
			t.check(not it.state.has(ItemInstance.RUN_IN_KEY), tag + "：%s 收尾摘掉标记" % other)
			t.check(not it.state.has(ItemInstance.RUNS_KEY), tag + "：%s 不写次数键" % other)


static func run_repeat_and_other_state(t: TestCase) -> void:
	t.begin("mod471_repeat_and_other_state")
	var db := _db()
	var staff := ItemInstance.create(db.get_def(&"magic_staff"))
	staff.mark_run_in()
	t.eq(staff.state.get(ItemInstance.RUN_IN_KEY), true, "正常出发写布尔真")
	staff.state[ItemInstance.STONE_KEY] = true
	staff.close_run()
	t.eq(staff.runs(), 1, "回来一次 +1")
	staff.close_run()
	staff.close_run()
	t.eq(staff.runs(), 1, "重复收尾不再加")
	t.check(not staff.state.has(ItemInstance.STONE_KEY), "基石照旧摘掉")
	var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(staff.to_dict())), db)
	t.eq(back.runs(), 1, "存读回来次数不变")
	back.close_run()
	t.eq(back.runs(), 1, "读回后再收尾不加")


## 仿检验线 entry：棋盘上的 49 次杖（标记缺失 / 假 / 真，正常出发补记与否）→ 回仓库（_adopt）→ 局外存读 → 再上棋盘，看变黑与献祭
static func run_warehouse_roundtrip(t: TestCase) -> void:
	t.begin("mod471_warehouse_roundtrip")
	var db := _db()
	for flag in [&"none", false, true]:
		for departed in [false, true]:
			var tag := "标记 %s 出发补记 %s" % [JSON.stringify(flag), departed]
			var r := RunState.new()
			r.board = GridInventory.new()
			var a := _make(db, "magic_staff", flag, 49)
			r.board.try_add(a)
			if departed:
				r._seed_owned()
				t.eq(a.state.get(ItemInstance.RUN_IN_KEY), true, tag + "：出发写成真")
			r.board.remove(a.uid)
			var m := MetaState.new()
			t.check(m._adopt(a), tag + "：回仓库")
			m.warehouse.try_add(a)
			var restored := MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), db)
			var b: ItemInstance = restored.warehouse.items()[0]
			var counted: bool = departed or (flag is bool and flag == true)
			t.eq(b.runs(), 50 if counted else 49, tag + "：仓库读回次数")
			t.check(not b.state.has(ItemInstance.RUN_IN_KEY), tag + "：仓库里没有残留标记")
			restored.warehouse.remove(b.uid)
			r.board.try_add(b)
			for core in JimiePath.CORES.values():
				r.board.try_add(ItemInstance.create(db.get_def(core)))
			t.eq(JimiePath.has_black_staff(r), counted, tag + "：变黑")
			t.eq(JimiePath.sacrifice(r.board, null, db), counted, tag + "：献祭")
