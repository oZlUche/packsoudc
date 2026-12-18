## MOD-96 战后一致提交（[Mod96Config] [Mod96Commit] [Mod96Run]），在 MOD-08 真实棋盘、真实编译与破碎上跑：
## 两件同破、同名换件、末件校验失败、回调重入、存读重放；逐件实值、占位与通知次数；
## 分别关耐久、军功与同关时另一项不受影响；预演失败不留半批写入；开关关 = 原 MOD-08 逐件写。
extends RefCounted

const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")
const H := preload("res://core/inventory/mod_08/mod08_item_host.gd")

const BAG := 9100
const WAND_A := 9101
const CRYS_A := 9102
const PLATE := 9104
const WAND_B := 9111
const CRYS_B := 9112
const SWAP := 9120


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	var d := db.get_def(&"fire_crystal_low").duplicate() as ItemDef
	d.id = &"mod96_crystal"
	d.wear = d.wear.duplicate() as WearProfile
	d.wear.broken_into = &"ale"     # 碎成一格的物品：看占位
	db.register(d)
	return db


static func _inst(def: ItemDef, uid: int) -> ItemInstance:
	var inst := ItemInstance.create(def)
	inst.uid = uid
	return inst


## 两根法杖各供一颗晶石（A 是会碎成一格的副本、B 是原晶石）+ 军功牌。charges：两颗晶石的剩余耐久
static func _board(db: ItemDatabase, charges: int = 1, honor: int = 0) -> GridInventory:
	var board := GridInventory.new(Vector2i(8, 6), 1, true)
	var bag_def := ItemDef.new()
	bag_def.id = &"mod96_bag"
	bag_def.shape = ItemShape.from_ascii(["11111111", "11111111", "11111111", "11111111"])
	bag_def.is_bag = true
	board.place(_inst(bag_def, BAG), Vector2i(0, 0), 0)
	board.place(_inst(db.get_def(&"quickcast_wand"), WAND_A), Vector2i(0, 0), 0)
	var a := _inst(db.get_def(&"mod96_crystal"), CRYS_A)
	a.state[WearProfile.CHARGES_KEY] = charges
	board.place(a, Vector2i(1, 0), 0)
	board.place(_inst(db.get_def(&"quickcast_wand"), WAND_B), Vector2i(4, 0), 0)
	var b := _inst(db.get_def(&"fire_crystal_low"), CRYS_B)
	b.state[WearProfile.CHARGES_KEY] = charges
	board.place(b, Vector2i(5, 0), 0)
	var plate := _inst(db.get_def(&"legion_phalera"), PLATE)
	if honor > 0:
		GrowthProfile.add_honor(plate, honor)
	board.place(plate, Vector2i(7, 2), 0)
	return board


static func _cfg(raw := {}) -> Mod96Config:
	return Mod96Config.from(raw)


static func _open(board: GridInventory, cfg: Mod96Config, ev: String, type := "elite") -> Dictionary:
	return Mod96Commit.open(board, ev, H.compile(board, cfg.s08), type)


static func _f(ev: String, type := "elite") -> Dictionary:
	return {"event": ev, "won": true, "type": type}


static func _vals(board: GridInventory) -> Dictionary:
	var out := {}
	for raw in board.items():
		var inst := raw as ItemInstance
		out[inst.uid] = [String(inst.def.id), [inst.origin.x, inst.origin.y], inst.charges(), GrowthProfile.honor_of(inst)]
	return out


## 发通知的计数写手；fail_first：前 n 次都失败
static func _sender(box: Dictionary, fail_first := 0) -> Callable:
	box["calls"] = 0
	box["got"] = []
	return func(n: Dictionary) -> bool:
		box["calls"] = int(box["calls"]) + 1
		if int(box["calls"]) <= fail_first:
			return false
		(box["got"] as Array).append("%s@%d" % [n["battle"], int(n["uid"])])
		return true


static func run_config(t: TestCase) -> void:
	t.begin("MOD-96 · 配置：一键默认开；坏值只停本项；MOD-08 十项交 MOD-08 快照；未知键留")
	t.check(Mod96Keys.present(), "MOD-08 在")
	t.eq(_cfg().off_keys(), [] as Array[String], "默认全开")
	var bad := _cfg({"items.gear_commit": 1, "items.wear": false, "zz": true})
	t.eq([bad.why_off(Mod96Keys.COMMIT), bad.on(&"items.wear"), bad.on(&"items.honor"), bad.unknown], ["invalid", false, true, {"zz": true}], "坏值只停本项；耐久交 MOD-08")
	t.eq(Mod96Config.from({}, false).why_off(Mod96Keys.COMMIT), "absent", "MOD-08 不在")
	t.eq(Mod96Config.from({}, null, {"modules": {"honor": false}}).why_off(&"items.honor"), K.WHY_LEGACY_OFF, "旧档模块开关照 MOD-08")
	t.eq(Mod96Config.from_dict(JSON.parse_string(JSON.stringify(_cfg({"items.gear_commit": false}).to_dict()))).off_keys(), ["items.gear_commit"] as Array[String], "读回一致")


static func run_two_break(t: TestCase) -> void:
	t.begin("MOD-96 · 两件同破：逐件实值、碎片占位、通知每件一次；重发同一场原回执")
	var db := _db()
	var board := _board(db, 1, 0)
	var cfg := _cfg()
	var book := Mod96Commit.new_book()
	var op := _open(board, cfg, "b1")
	t.eq(op["spec"].fed_uids.has(CRYS_A) and op["spec"].fed_uids.has(CRYS_B), true, "两颗都供能")
	var box := {}
	var applied: Array = []
	var r := Mod96Commit.commit(board, db, cfg, book, op, _f("b1"), applied, _sender(box))
	t.eq(r["why"], "", "提交")
	var rec: Dictionary = r["receipt"]
	t.eq([rec["honor"], rec["wear"]], [{str(PLATE): 3}, {str(CRYS_A): [1, 0], str(CRYS_B): [1, 0]}], "军功 +3；两颗 1 → 0")
	var br: Array = rec["broken"]
	t.eq(br.map(func(x: Dictionary) -> Array: return [x["uid"], x["result"], x["into"], x["at"]]),
		[[CRYS_A, "board", "ale", [1, 0]], [CRYS_B, "kept", "", [5, 0]]], "A 碎成一格占原点；B 原地变碎晶石（无换件）")
	t.check(not board.has_item(CRYS_A) and board.get_item(int(br[0]["into_uid"])).origin == Vector2i(1, 0), "碎片在原点")
	t.eq([board.get_item(CRYS_B).charges(), GrowthProfile.honor_of(board.get_item(PLATE))], [0, 3], "B 剩 0，军功 3")
	t.eq([int(box["calls"]), box["got"], r["sent"]], [2, ["b1@%d" % CRYS_A, "b1@%d" % CRYS_B], 2], "两条通知各一次")
	var v0 := _vals(board)
	var again := Mod96Commit.commit(board, db, cfg, book, op, _f("b1"), applied, _sender(box))
	t.eq([again["why"], _vals(board), int(box["calls"]), applied.count("b1")], [Mod96Commit.X_DONE, v0, 0, 1], "重发：原回执，不写不发")


static func run_swap(t: TestCase) -> void:
	t.begin("MOD-96 · 同名换件：开战后把 A 换成同名新件（新 UID）= 整批拒、零写入；新件不按名字领")
	var db := _db()
	var board := _board(db, 1, 0)
	var cfg := _cfg()
	var book := Mod96Commit.new_book()
	var op := _open(board, cfg, "b2")
	board.remove(CRYS_A)
	var n := _inst(db.get_def(&"mod96_crystal"), SWAP)
	n.state[WearProfile.CHARGES_KEY] = 1
	board.place(n, Vector2i(1, 0), 0)
	var v0 := _vals(board)
	var box := {}
	var applied: Array = []
	var r := Mod96Commit.commit(board, db, cfg, book, op, _f("b2"), applied, _sender(box))
	t.eq([r["why"], r["uid"], _vals(board), int(box["calls"]), applied, book["done"], book["notices"]],
		[Mod96Commit.X_GONE, CRYS_A, v0, 0, [], {}, {}], "拒因 uid_gone；军功牌、B 都没写；无通知、无回执")
	var orig_board := _board(db, 1, 0)
	var op2 := _open(orig_board, cfg, "b2")
	orig_board.remove(CRYS_A)
	var n2 := _inst(db.get_def(&"mod96_crystal"), SWAP)
	n2.state[WearProfile.CHARGES_KEY] = 1
	orig_board.place(n2, Vector2i(1, 0), 0)
	H.apply_battle(orig_board, cfg.s08, _f("b2"), op2["spec"], [], func(b: GridInventory, i: ItemInstance) -> void: WearModule.shatter(b, i, db))
	t.eq([GrowthProfile.honor_of(orig_board.get_item(PLATE)), orig_board.get_item(CRYS_B).charges(), orig_board.get_item(SWAP).charges()], [3, 0, 1],
		"对照原逐件写：A 跳过，牌、B 照写（半批）")


static func run_last_fails(t: TestCase) -> void:
	t.begin("MOD-96 · 末件校验失败：最后一件开战后耐久被别处动过 = 前面各件都不写")
	var db := _db()
	var board := _board(db, 2, 1)
	var cfg := _cfg()
	var op := _open(board, cfg, "b3")
	board.get_item(CRYS_B).state[WearProfile.CHARGES_KEY] = 5     # B 的 uid 最大，最后核
	var v0 := _vals(board)
	var book := Mod96Commit.new_book()
	var applied: Array = []
	var pl := Mod96Commit.plan(board, cfg, op, _f("b3"), applied)
	t.eq([pl["ok"], pl["fails"], pl["plan"]], [false, [{"uid": CRYS_B, "why": Mod96Commit.X_CHARGES}], []], "预演：只 B 不过，计划清空")
	var r := Mod96Commit.commit(board, db, cfg, book, op, _f("b3"), applied)
	t.eq([r["why"], _vals(board), applied], [Mod96Commit.X_CHARGES, v0, []], "零写入")
	board.get_item(CRYS_B).state[WearProfile.CHARGES_KEY] = 2
	var r2 := Mod96Commit.commit(board, db, cfg, book, op, _f("b3"), applied)
	t.eq([r2["why"], r2["receipt"]["wear"], r2["receipt"]["honor"]], ["", {str(CRYS_A): [2, 1], str(CRYS_B): [2, 1]}, {str(PLATE): 3}], "改回后重交：照常一次")
	var b4 := _board(db, 2, 1)
	var op4 := _open(b4, cfg, "b4")
	GrowthProfile.add_honor(b4.get_item(PLATE), 1)
	var v4 := _vals(b4)
	t.eq([Mod96Commit.commit(b4, db, cfg, Mod96Commit.new_book(), op4, _f("b4"), [])["why"], _vals(b4)], [Mod96Commit.X_HONOR, v4], "军功被别处动过：同样零写入")
	t.eq(Mod96Commit.commit(b4, db, cfg, Mod96Commit.new_book(), op4, _f("b5"), [])["why"], Mod96Commit.X_OTHER, "快照不是这一场")


static func run_reentry(t: TestCase) -> void:
	t.begin("MOD-96 · 回调重入：通知里再交同一场、再发通知 = busy / 原回执；通知失败只重发通知")
	var db := _db()
	var board := _board(db, 1, 0)
	var cfg := _cfg()
	var book := Mod96Commit.new_book()
	var op := _open(board, cfg, "b6")
	var applied: Array = []
	var seen := {"inner": [], "calls": 0}
	var send := func(n: Dictionary) -> bool:
		seen["calls"] = int(seen["calls"]) + 1
		var c := Mod96Commit.commit(board, db, cfg, book, op, _f("b6"), applied)
		var nn := Mod96Commit.notify(book, func(_x: Dictionary) -> bool: return true)
		(seen["inner"] as Array).append([c["why"], nn["why"]])
		return int(n["uid"]) != CRYS_B     # B 的通知第一次发失败
	var v_before := _vals(board)
	var r := Mod96Commit.commit(board, db, cfg, book, op, _f("b6"), applied, send)
	var v1 := _vals(board)
	t.check(v1 != v_before, "写了")
	t.eq([r["sent"], seen["calls"], seen["inner"], Mod96Commit.pending(book)], [1, 2, [[Mod96Commit.X_DONE, Mod96Commit.X_BUSY], [Mod96Commit.X_DONE, Mod96Commit.X_BUSY]], ["b6@%d" % CRYS_B]],
		"回调里再交 = 原回执，再发 = busy；B 待重发")
	var box := {}
	var nr := Mod96Commit.notify(book, _sender(box))
	t.eq([nr["sent"], box["got"], _vals(board), applied.count("b6"), book["notices"]["b6@%d" % CRYS_B]["tries"]], [1, ["b6@%d" % CRYS_B], v1, 1, 2], "重发通知：只发 B，实物不动")
	t.eq(Mod96Commit.notify(book, _sender(box))["sent"], 0, "全发完后不再发")
	var b2 := _board(db, 1, 0)
	var bk2 := Mod96Commit.new_book()
	bk2["busy"] = "b7"
	t.eq(Mod96Commit.commit(b2, db, cfg, bk2, _open(b2, cfg, "b7"), _f("b7"), [])["why"], Mod96Commit.X_BUSY, "提交途中重入同一场 = busy")


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-96 · 分别关耐久、军功与同关：另一项照写；同关只记回执不动实物")
	var db := _db()
	var rows := []
	for raw in [{}, {"items.wear": false}, {"items.honor": false}, {"items.wear": false, "items.honor": false}]:
		var board := _board(db, 1, 0)
		var cfg := _cfg(raw)
		var r := Mod96Commit.commit(board, db, cfg, Mod96Commit.new_book(), _open(board, cfg, "s"), _f("s"), [])
		rows.append([r["why"], (r["receipt"]["wear"] as Dictionary).size(), (r["receipt"]["honor"] as Dictionary).size(), (r["receipt"]["broken"] as Array).size(),
			GrowthProfile.honor_of(board.get_item(PLATE))])
	t.eq(rows, [["", 2, 1, 2, 3], ["", 0, 1, 0, 3], ["", 2, 0, 2, 0], ["", 0, 0, 0, 0]], "全开 / 关耐久 / 关军功 / 同关")
	var b1 := _board(db, 1, 0)
	var b2 := _board(db, 1, 0)
	var on := _cfg()
	var off := _cfg({"items.gear_commit": false})
	var a1: Array = []
	var a2: Array = []
	Mod96Commit.commit(b1, db, on, Mod96Commit.new_book(), _open(b1, on, "o"), _f("o"), a1)
	var r2 := Mod96Commit.commit(b2, db, off, Mod96Commit.new_book(), _open(b2, off, "o"), _f("o"), a2)
	var strip := func(v: Dictionary) -> Array:
		var o: Array = v.values()
		o.sort()
		return o
	t.eq([r2["original"], strip.call(_vals(b1)), a1], [true, strip.call(_vals(b2)), a2], "开关关 = 原 MOD-08 逐件写；正常一场两边逐件结果相同（碎片 UID 由棋盘分配）")
	t.eq(Mod96Commit.commit(b2, db, off, Mod96Commit.new_book(), _open(b2, off, "o"), _f("o"), a2)["why"], Mod96Commit.X_DUP, "关着也守原事件账")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-96 · 存读重放：提交后存读，重发同一场原回执；通知待发读回后只发一次；开战快照存读后照常提交")
	var db := _db()
	var board := _board(db, 1, 0)
	var cfg := _cfg({"items.honor": false})
	var book := Mod96Commit.new_book()
	var op := _open(board, cfg, "r1")
	var applied: Array = []
	var box := {}
	Mod96Commit.commit(board, db, cfg, book, op, _f("r1"), applied, _sender(box, 99))
	var back := Mod96Run.round_trip(cfg, book)
	var c2: Mod96Config = back[0]
	var bk: Dictionary = back[1]
	t.eq([JSON.stringify(bk), c2.off_keys()], [JSON.stringify(Mod96Run.save(cfg, book)["mod96"]["book"]), ["items.honor"] as Array[String]], "回执本、开关一字不差")
	t.eq(bk, Mod96Run.save(cfg, book)["mod96"]["book"], "类型也一致（整数）")
	var v0 := _vals(board)
	t.eq([Mod96Commit.commit(board, db, c2, bk, op, _f("r1"), applied)["why"], _vals(board)], [Mod96Commit.X_DONE, v0], "读回后重发：原回执")
	var box2 := {}
	t.eq([Mod96Commit.notify(bk, _sender(box2))["sent"], Mod96Commit.notify(bk, _sender(box2))["sent"]], [2, 0], "读回后补发两条，再发 0")
	var b2 := _board(db, 1, 0)
	var op2 := _open(b2, cfg, "r2")
	var od := JSON.parse_string(JSON.stringify(Mod96Commit.opening_dict(op2))) as Dictionary
	var op3 := Mod96Run.restore_opening(od, H.compile(b2, cfg.s08))
	var bx := Mod96Commit.new_book()
	t.eq(Mod96Commit.commit(b2, db, cfg, bx, op3, _f("r2"), [])["receipt"]["wear"], {str(CRYS_A): [1, 0], str(CRYS_B): [1, 0]}, "快照读回后照常提交")
	var old := Mod96Run.restore({})
	t.eq([(old[0] as Mod96Config).off_keys(), old[1]], [[] as Array[String], Mod96Commit.new_book()], "旧档无 mod96：全开、空回执本")
