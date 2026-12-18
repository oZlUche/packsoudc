## MOD-108 战后装备破损与碎片落地（[Mod108Place] [Mod108Run]），在 MOD-96 一致提交、原 WearModule.shatter、真实背包棋盘与地面上跑：
## 满包落地、腾一格、多件同破、保留原件的改名、免损、回调失败与重入、读回重放、核对不过整批退回；
## 逐件列碎片 UID、归属与位置；通知重试不重放碎片；关演出不影响实物；关耐久不干扰军功。
extends RefCounted

const T96 := preload("res://tests/run/test_mod_96_gear_commit.gd")
const P := preload("res://core/run/mod_108/mod108_place.gd")

const BLOCK := 9130
const JUNK := 9140


## A 换成会碎成竖两格（mod108_shard2）的晶石副本
static func _db() -> ItemDatabase:
	var db := T96._db()
	var s := db.get_def(&"ale").duplicate() as ItemDef
	s.id = &"mod108_shard2"
	s.shape = ItemShape.from_ascii(["1", "1"])
	db.register(s)
	var d := db.get_def(&"mod96_crystal").duplicate() as ItemDef
	d.id = &"mod108_crystal"
	d.wear = d.wear.duplicate() as WearProfile
	d.wear.broken_into = &"mod108_shard2"
	db.register(d)
	return db


## block = 在 A 下面一格放一件挡路的（碎片竖两格放不下原点）；wear_free = 背包是免损的
static func _board(db: ItemDatabase, block: bool, wear_free := false) -> GridInventory:
	var board := T96._board(db, 1, 0)
	var a := board.remove(T96.CRYS_A)
	var n := T96._inst(db.get_def(&"mod108_crystal"), T96.CRYS_A)
	n.state = a.state.duplicate(true)
	board.place(n, Vector2i(1, 0), 0)
	if block:
		board.place(T96._inst(db.get_def(&"ale"), BLOCK), Vector2i(1, 1), 0)
	if wear_free:
		(board.get_item(T96.BAG).def as ItemDef).bag_wear_free = true
	return board


static func _ground(full := false) -> ItemStash:
	var g := ItemStash.new(77, 1 if full else 0)
	if full:
		g.insert(T96._inst(T96._db().get_def(&"ale"), JUNK))
	return g


static func _go(board: GridInventory, db: ItemDatabase, ground: ItemStash, ev: String, raw := {}, opts := {}) -> Array:
	var cfg := T96._cfg(raw)
	var b96 := Mod96Commit.new_book()
	var book := P.new_book()
	var applied: Array = []
	var op := T96._open(board, cfg, ev)
	var o := opts.duplicate()
	o["ground"] = ground
	var r := P.settle(board, db, cfg, b96, book, op, T96._f(ev), applied, o)
	return [r, b96, book, applied, op, cfg]


static func _state(board: GridInventory, ground: ItemStash) -> Array:
	return [P.board_digest(board), P.ground_digest(ground)]


static func run_overflow(t: TestCase) -> void:
	t.begin("MOD-108 · 满包落地：碎片放不下原点 → 地面；腾一格 → 原点；与 MOD-96 原样提交（原 shatter）一字不差；批里背包、地面与记录同交")
	var db := _db()
	var b1 := _board(db, true)
	var g1 := _ground()
	var r: Dictionary = _go(b1, db, g1, "e1")[0]
	t.eq(r["why"], "", "结算")
	var rows: Array = r["batch"]["rows"]
	var a: Dictionary = rows.filter(func(x: Dictionary) -> bool: return int(x["uid"]) == T96.CRYS_A)[0]
	t.eq([a["result"], a["shard"], a["ground_index"], g1.has_item(int(a["shard_uid"]))], ["ground", "mod108_shard2", 0, true], "A 的碎片进地面第 0 件")
	t.eq([r["batch"]["board"], r["batch"]["ground"]], _state(b1, g1), "批里的摘要 = 真实背包与地面")
	var twin := _board(db, true)
	var tg := _ground()
	var cfg := T96._cfg()
	var twin_r := Mod96Commit.commit(twin, db, cfg, Mod96Commit.new_book(), T96._open(twin, cfg, "e1"), T96._f("e1"), [], Callable(), {"ground": tg})
	t.eq(twin_r["why"], "", "对照：MOD-96 直接提交")
	t.eq(P.board_digest(twin).map(func(x: Dictionary) -> Array: return [x["def"], x["at"]]), P.board_digest(b1).map(func(x: Dictionary) -> Array: return [x["def"], x["at"]]), "背包同（原溢出规则）")
	t.eq(P.ground_digest(tg).map(func(x: Dictionary) -> String: return x["def"]), P.ground_digest(g1).map(func(x: Dictionary) -> String: return x["def"]), "地面同")
	var b2 := _board(db, false)
	var g2 := _ground()
	var r2: Dictionary = _go(b2, db, g2, "e2")[0]
	var a2: Dictionary = (r2["batch"]["rows"] as Array).filter(func(x: Dictionary) -> bool: return int(x["uid"]) == T96.CRYS_A)[0]
	t.eq([a2["result"], a2["at"], g2.item_count()], ["board", [1, 0], 0], "腾一格：碎片占原点，地面没东西")
	t.eq(b2.get_item(int(a2["shard_uid"])).origin, Vector2i(1, 0), "棋盘上真在那")


static func run_multi_kept(t: TestCase) -> void:
	t.begin("MOD-108 · 多件同破：逐件按 UID 列安置；地面满 + 原点挡着 = 原件留原位、改名「破碎的…」；晶石 B 没写换件 = 原件留着改名")
	var db := _db()
	var board := _board(db, true)
	var g := _ground(true)
	var r: Dictionary = _go(board, db, g, "e3")[0]
	var rows: Array = r["batch"]["rows"]
	t.eq(rows.map(func(x: Dictionary) -> Array: return [x["uid"], x["result"], x["shard_uid"]]), [[T96.CRYS_A, "kept", -1], [T96.CRYS_B, "kept", -1]], "两件同破，按 UID 序；都留原件")
	for x in rows:
		var nb := P.label(x, db, "before")
		var na := P.label(x, db, "after")
		t.check(na != nb and na.begins_with(db.get_def(StringName(String(x["def"]))).wear.prefix_for(0)), "%d 显示时翻译：%s → %s" % [int(x["uid"]), nb, na])
		t.eq(na, P.label(x, db, "after", board.get_item(int(x["uid"]))), "%d 按定义翻译 = 按实例" % int(x["uid"]))
		t.check(not x.has("name_before") and not x.has("name_after") and (x["before"] as Dictionary).has("def") and int(x["after"]["charges"]) == 0, "%d 只存稳定标识与前后状态" % int(x["uid"]))
	t.eq([board.get_item(T96.CRYS_A).origin, board.get_item(T96.CRYS_A).charges(), g.item_count()], [Vector2i(1, 0), 0, 1], "A 原位、剩 0；地面还是那一件")
	var res: Array = _go(_board(db, true), db, _ground(true), "e3x")
	t.eq(P.row_of(res[2], "e3x", T96.CRYS_B)["result"], "kept", "表现层按场号与 UID 读")


static func run_free_and_off(t: TestCase) -> void:
	t.begin("MOD-108 · 免损背包不扣不碎；关耐久不碎、军功照加；关一致提交 = 原 MOD-08 逐件写，本层不出批")
	var db := _db()
	var b1 := _board(db, true, true)
	var g1 := _ground()
	var r1: Dictionary = _go(b1, db, g1, "e4")[0]
	t.eq([r1["why"], r1["batch"]["rows"], r1["batch"]["wear"], r1["batch"]["honor"]], ["", [], {}, {str(T96.PLATE): 3}], "免损：没有破损行，军功 +3")
	t.eq([b1.get_item(T96.CRYS_A).charges(), g1.item_count()], [1, 0], "晶石还剩 1")
	var b2 := _board(db, true)
	var r2: Dictionary = _go(b2, db, _ground(), "e5", {"items.wear": false})[0]
	t.eq([r2["batch"]["rows"], r2["batch"]["honor"]], [[], {str(T96.PLATE): 3}], "关耐久：不碎，军功照加")
	var b3 := _board(db, true)
	var r3: Dictionary = _go(b3, db, _ground(), "e6", {"items.gear_commit": false})[0]
	t.eq([r3["why"], r3["original"]["original"]], [P.PREFIX + P.X_OFF, true], "关一致提交：交原 MOD-08")
	# dispatch116：关批处理走原逐件后再开回来，同场不双写（原事件账已有）；反过来批处理过的同场关掉再来也不写
	var cfg_on := T96._cfg()
	var g3 := _ground()
	var bb := _board(db, true)
	var op3 := T96._open(bb, cfg_on, "e6c")
	var ap3: Array = []
	var b96c := Mod96Commit.new_book()
	var bkc := P.new_book()
	var off1 := P.settle(bb, db, T96._cfg({"items.gear_commit": false}), b96c, bkc, op3, T96._f("e6c"), ap3, {"ground": g3})
	var st3 := _state(bb, g3)
	var on1 := P.settle(bb, db, cfg_on, b96c, bkc, op3, T96._f("e6c"), ap3, {"ground": g3})
	t.eq([off1["why"], on1["why"], _state(bb, g3) == st3, (bkc["done"] as Dictionary).has("e6c")], [P.PREFIX + P.X_OFF, Mod96Commit.X_DUP, true, false], "逐件写过再开批处理：原事件账拦下，不双写")
	var b4 := _board(db, true)
	var g4 := _ground()
	var w: Array = _go(b4, db, g4, "e6d")
	var st4 := _state(b4, g4)
	var again := P.settle(b4, db, T96._cfg({"items.gear_commit": false}), w[1], w[2], w[4], T96._f("e6d"), w[3], {"ground": g4})
	t.eq([String(again["original"]["why"]), _state(b4, g4) == st4], [Mod96Commit.X_DUP, true], "批处理过再关：逐件路径按原事件账拦下")


static func run_notify(t: TestCase) -> void:
	t.begin("MOD-108 · 关演出不影响实物；回调失败重试只补发通知、不重放碎片；回调里重入 = 不重放")
	var db := _db()
	var bon := _board(db, true)
	var gon := _ground()
	var box := {}
	var on: Array = _go(bon, db, gon, "e7", {}, {"send": T96._sender(box)})
	var boff := _board(db, true)
	var goff := _ground()
	var off: Array = _go(boff, db, goff, "e7", {}, {"show": false, "send": T96._sender({})})
	t.eq([on[0]["sent"], off[0]["sent"]], [2, 0], "演出开发 2 条；关 0 条")
	# dispatch116：关演出不追播，事件留着可查
	var n96: Dictionary = off[1]["notices"]
	t.eq([n96.size(), Mod96Commit.pending(off[1]).size(), n96.values().all(func(n: Dictionary) -> bool: return bool(n.get("muted", false)))], [2, 0, true], "关演出：两条留档、标 muted、不待发")
	t.eq(bool(off[2]["done"]["e7"]["show"]), false, "批上记演出关")
	# 补件（四线 #1983）：兼容旧 sent 去重；另记 muted 原因；统计不算已展示
	t.eq(n96.values().map(func(n: Dictionary) -> Array: return [bool(n.get("sent", false)), String(n.get("muted_why", ""))]), [[true, P.MUTED_SHOW_OFF], [true, P.MUTED_SHOW_OFF]], "muted 条仍 sent（原件去重）、另记原因")
	t.eq(P.stats(off[1], "e7"), {"shown": 0, "muted": 2, "pending": 0, "why": {P.MUTED_SHOW_OFF: 2}}, "统计：关演出两条不算已展示")
	t.eq(P.stats(on[1], "e7"), {"shown": 2, "muted": 0, "pending": 0, "why": {}}, "统计：演出开两条已展示")
	var old96: Dictionary = off[1].duplicate(true)
	for nk in old96["notices"]:
		(old96["notices"][nk] as Dictionary).erase("muted_why")
	t.eq(P.stats(old96)["why"], {"legacy": 2}, "旧档只有 muted：照不算已展示，原因记 legacy")
	t.eq(Mod96Commit.pending(old96).size(), 0, "旧档：原件按 sent 去重，不追播")
	var later := P.settle(boff, db, off[5], off[1], off[2], off[4], T96._f("e7"), off[3], {"ground": goff, "show": true, "send": T96._sender({})})
	t.eq([later["why"], later["sent"]], [P.PREFIX + P.X_DONE, 0], "演出开回来再读这场：不追播")
	t.eq(P.stats(off[1], "e7")["shown"], 0, "开回来后统计仍不算已展示")
	t.eq(P.board_digest(bon).map(func(x: Dictionary) -> Array: return [x["def"], x["at"], x["charges"]]), P.board_digest(boff).map(func(x: Dictionary) -> Array: return [x["def"], x["at"], x["charges"]]), "实物一样")
	t.eq(P.ground_digest(gon).size(), P.ground_digest(goff).size(), "地面一样")
	# 回调失败：先失败两次
	var b := _board(db, true)
	var g := _ground()
	var fb := {}
	var res: Array = _go(b, db, g, "e8", {}, {"send": T96._sender(fb, 2)})
	t.eq([res[0]["sent"], Mod96Commit.pending(res[1]).size()], [0, 2], "两条都没发出")
	var st := _state(b, g)
	var again := P.settle(b, db, res[5], res[1], res[2], res[4], T96._f("e8"), res[3], {"ground": g, "send": T96._sender(fb)})
	t.eq([again["why"], again["sent"], _state(b, g), Mod96Commit.pending(res[1]).size()], [P.PREFIX + P.X_DONE, 2, st, 0], "重试：补发两条，背包地面不变")
	# 回调里重入
	var b9 := _board(db, true)
	var g9 := _ground()
	var cfg := T96._cfg()
	var b96 := Mod96Commit.new_book()
	var book := P.new_book()
	var applied: Array = []
	var op := T96._open(b9, cfg, "e9")
	var inner := {"r": []}
	var send := func(_n: Dictionary) -> bool:
		(inner["r"] as Array).append(P.settle(b9, db, cfg, b96, book, op, T96._f("e9"), applied, {"ground": g9, "send": func(_m: Dictionary) -> bool: return true})["why"])
		return true
	var r9 := P.settle(b9, db, cfg, b96, book, op, T96._f("e9"), applied, {"ground": g9, "send": send})
	t.eq([r9["why"], r9["sent"], inner["r"]], ["", 2, [P.PREFIX + P.X_DONE, P.PREFIX + P.X_DONE]], "重入：原批，不再结算")
	t.eq(g9.item_count(), 1, "地面只一件碎片")


static func run_replay(t: TestCase) -> void:
	t.begin("MOD-108 · 读回重放：两轮存读后同场 = 原批，背包地面不变、不新造碎片；旧档无 mod108 = 空账本")
	var db := _db()
	var board := _board(db, true)
	var g := _ground()
	var res: Array = _go(board, db, g, "e10")
	var st := _state(board, g)
	var bk := Mod108Run.round_trip(Mod108Run.round_trip(res[2]))
	t.eq(JSON.stringify(bk), JSON.stringify(Mod108Run.round_trip(bk)), "两轮一致")
	t.eq(bk, res[2], "读回 = 原本（整数还原）")
	var c96 := Mod96Run.round_trip(res[5], res[1])
	var op := Mod96Run.restore_opening(JSON.parse_string(JSON.stringify(Mod96Commit.opening_dict(res[4]))) as Dictionary)
	var again := P.settle(board, db, c96[0], c96[1], bk, op, T96._f("e10"), res[3], {"ground": g})
	t.eq([again["why"], _state(board, g), again["batch"]], [P.PREFIX + P.X_DONE, st, res[0]["batch"]], "重放：原批")
	t.eq(Mod108Run.restore({}), P.new_book(), "旧档：空账本")


static func run_check(t: TestCase) -> void:
	t.begin("MOD-108 · 写完核对不过：整批退回（背包、地面、MOD-96 回执本与事件账都回到结算前），再结算照常")
	var db := _db()
	var board := _board(db, true)
	var g := _ground()
	var cfg := T96._cfg()
	var b96 := Mod96Commit.new_book()
	var book := P.new_book()
	var applied: Array = []
	var op := T96._open(board, cfg, "e11")
	var v0 := T96._vals(board)
	var s0 := _state(board, g)
	var r := P.settle(board, db, cfg, b96, book, op, T96._f("e11"), applied, {"ground": g, "break_check": "inject"})
	t.eq([r["why"], T96._vals(board), _state(board, g), b96, applied, book["done"]], [P.PREFIX + P.X_CHECK + ":inject", v0, s0, Mod96Commit.new_book(), [], {}], "整批退回")
	var ok := P.settle(board, db, cfg, b96, book, op, T96._f("e11"), applied, {"ground": g})
	t.eq([ok["why"], (ok["batch"]["rows"] as Array).size(), g.item_count()], ["", 2, 1], "再结算照常")
