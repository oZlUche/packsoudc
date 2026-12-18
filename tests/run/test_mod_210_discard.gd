## MOD-210 放弃返营棋盘余货时回收背包（[Mod210Config] [Mod210Discard] [Mod210Run]），真实 MetaState / 返营棋盘 / BagRack / 原 discard_board、drop_empty_board：
## 与原入口对照包架与板；空板收起、仅有包、混合承载、同名不同件、预览后包被移走、包架插不全、插到一半失败、存档写失败、二次确认、明细关；
## 失败保留原板与包架，成功只清一次，两轮读回无重收、无卖价入账。
extends RefCounted

const P := preload("res://core/run/mod_210/mod210_discard.gd")


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode")


## 一块返营棋盘：包 bags 只（同名不同件），货 goods 件
static func _meta(c: TestSupport.Content, bags: int, goods: int, with_board := true) -> MetaState:
	var m := MetaState.new(c.meta_rules)
	m.funds = 100
	if not with_board:
		return m
	m.board = GridInventory.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, true)
	for i in bags:
		var b := ItemInstance.create(c.items.get_def(&"bag_small"), 0)
		b.uid = m.allocate_uid()
		m.board.try_add(b, true)
	for i in goods:
		var k := ItemInstance.create(c.items.get_def(&"knife"), 0)
		k.uid = m.allocate_uid()
		m.board.try_add(k, true)
	return m


static func _m(m: MetaState) -> Array:
	var bd := "null"
	if m.board != null:
		bd = JSON.stringify(m.board.to_dict())
	return [bd, JSON.stringify(m.rack.to_save()), m.funds, JSON.stringify(m.warehouse.to_dict())]


static func run_config(t: TestCase) -> void:
	t.begin("MOD-210 · 配置：只有可选明细 board.discard_detail（缺省开）；非布尔只停明细；未知键留")
	t.eq(Mod210Config.from({}).detail_why(), "", "缺省开")
	t.eq(Mod210Config.from({"board.discard_detail": false}).detail_why(), "off", "关")
	var bad := Mod210Config.from({"board.discard_detail": 1, "zz": 2})
	t.eq([bad.detail_why(), bad.unknown], ["invalid", {"zz": 2}], "非布尔只停明细；未知键留")


static func run_mixed(t: TestCase) -> void:
	t.begin("MOD-210 · 混合承载（两只同名包 + 两把同名刀）：逐 UID 列回包架与放弃清单；与原 discard_board 一样；只清一次、两轮读回无重收、无卖价")
	var c := _c()
	var a := _meta(c, 2, 2)
	var b := _meta(c, 2, 2)
	t.eq([a.board.item_count(), a.board.bags().size()], [4, 2], "板上 2 包 2 刀")
	var m0 := _m(a)
	var lk := P.look(a)
	t.eq([bool(lk["ok"]), String(lk["kind"]), (lk["bags"] as Array).size(), (lk["goods"] as Array).size(), _m(a)], [true, P.KIND_DISCARD, 2, 2, m0], "预览：2 包回包架、2 刀放弃；只读")
	var bu: Array = (lk["bags"] as Array).map(func(x: Dictionary) -> int: return int(x["uid"]))
	t.check(bu[0] != bu[1], "同名两只按 UID 各一行")
	var r := P.confirm(a, Mod210Config.from({}), P.new_book(), lk, "d1")
	b.discard_board()
	t.eq(r["why"], "", "放弃")
	t.eq(_m(a), _m(b), "与原 discard_board 一样（板没了、包进包架、仓库与钱不动）")
	t.eq(a.funds, 100, "无卖价入账")
	t.eq(JSON.stringify(r["receipt"]["detail"]["bags"]), JSON.stringify(lk["bags"]), "明细：回包架的逐 UID")
	t.eq(JSON.stringify(r["receipt"]["detail"]["goods"]), JSON.stringify(lk["goods"]), "明细：放弃的逐 UID")
	var back := a
	for i in 2:
		back = MetaState.from_dict(JSON.parse_string(JSON.stringify(back.to_dict())), c.items, c.meta_rules)
	t.eq([back.board == null, back.rack.count_of(&"bag_small"), back.funds], [true, 2, 100], "两轮读回：板没了、包两只不多、钱不变")


static func run_only_bags_and_empty(t: TestCase) -> void:
	t.begin("MOD-210 · 仅有包 = 放弃（包全回包架）；真实空板 = 收起（原 drop_empty_board）；没有板 = no_board")
	var c := _c()
	var a := _meta(c, 1, 0)
	var b := _meta(c, 1, 0)
	var lk := P.look(a)
	t.eq([String(lk["kind"]), (lk["goods"] as Array).size()], [P.KIND_DISCARD, 0], "仅有包：放弃、没货")
	t.eq(P.confirm(a, Mod210Config.from({}), P.new_book(), lk, "d1")["why"], "", "放弃")
	b.discard_board()
	t.eq(_m(a), _m(b), "与原一样")
	var e := _meta(c, 0, 0)
	var f := _meta(c, 0, 0)
	var le := P.look(e)
	t.eq(String(le["kind"]), P.KIND_EMPTY, "空板：收起")
	t.eq(P.confirm(e, Mod210Config.from({}), P.new_book(), le, "e1")["why"], "", "收起")
	f.drop_empty_board()
	t.eq(_m(e), _m(f), "与原 drop_empty_board 一样")
	t.eq(P.look(_meta(c, 0, 0, false))["why"], P.PREFIX + P.X_NO_BOARD, "没有板")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-210 · 预览后包被移走 / 多了件货 / 包架变了：拒旧确认，板与包架保持当时样子")
	var c := _c()
	var a := _meta(c, 2, 0)
	var lk := P.look(a)
	var bag := a.board.get_item(int(lk["bags"][1]["uid"]))
	t.check(a.board.remove(bag.uid) != null, "移走一只空包")
	t.check(a.put_bag(bag), "放回包架")
	var m1 := _m(a)
	t.eq([P.confirm(a, Mod210Config.from({}), P.new_book(), lk, "d1")["why"], _m(a)], [P.PREFIX + P.X_STALE, m1], "包已被移走：拒，不动")
	var lk2 := P.look(a)
	var k := ItemInstance.create(c.items.get_def(&"knife"), 0)
	k.uid = a.allocate_uid()
	a.board.try_add(k, true)
	t.eq(P.confirm(a, Mod210Config.from({}), P.new_book(), lk2, "d2")["why"], P.PREFIX + P.X_STALE, "多了件货：拒")
	var lk3 := P.look(a)
	a.rack.capacity = 9
	t.eq(P.confirm(a, Mod210Config.from({}), P.new_book(), lk3, "d3")["why"], P.PREFIX + P.X_STALE, "包架变了：拒")


static func run_failures(t: TestCase) -> void:
	t.begin("MOD-210 · 包架插不全（原入口会白丢包）= 预览就拒；真包架插到一半、存档写失败 = 整板与包架退回原样；之后照常放弃一次")
	var c := _c()
	var a := _meta(c, 2, 1)
	a.rack.capacity = 1
	var m0 := _m(a)
	var lk := P.look(a)
	t.eq([bool(lk["ok"]), String(lk["why"]), int(lk["fit"])], [false, P.PREFIX + P.X_ROOM, 1], "包架只收 1：预览拒")
	t.eq([P.confirm(a, Mod210Config.from({}), P.new_book(), lk, "d1")["why"], _m(a)], [P.PREFIX + P.X_ROOM, m0], "确认也拒，不动")
	var o := _meta(c, 2, 1)
	o.rack.capacity = 1
	o.discard_board()
	t.eq([o.board == null, o.rack.item_count()], [true, 1], "对照：原入口板没了、只收到 1 只包（另一只白丢）")
	var b := _meta(c, 2, 1)
	var mb := _m(b)
	var lb := P.look(b)
	var book := P.new_book()
	var r := P.confirm(b, Mod210Config.from({}), book, lb, "d1", {"fail_after": 1})
	t.eq([String(r["why"]).begins_with(P.PREFIX + P.X_ROLLBACK), _m(b), b.rack.capacity], [true, mb, 0], "插到一半：退回，板与包架同前")
	t.check(not (book["done"] as Dictionary).has("d1"), "没留回执")
	var r2 := P.confirm(b, Mod210Config.from({}), book, P.look(b), "d2", {"save": func() -> bool: return false})
	t.eq([String(r2["why"]), _m(b)], [P.PREFIX + P.X_ROLLBACK + ":save", mb], "存档写失败：退回")
	var tw := _meta(c, 2, 1)
	tw.discard_board()
	t.eq([P.confirm(b, Mod210Config.from({}), book, P.look(b), "d3", {"save": func() -> bool: return true})["why"], _m(b)], ["", _m(tw)], "之后照常放弃一次，与原一样")


static func run_repeat(t: TestCase) -> void:
	t.begin("MOD-210 · 二次确认：同号 = 原回执；换号 = 没板了；同号异单拒；明细关照样收包；回执两轮存读")
	var c := _c()
	var a := _meta(c, 1, 1)
	var lk := P.look(a)
	var book := P.new_book()
	var cfg := Mod210Config.from({"board.discard_detail": false})
	var r := P.confirm(a, cfg, book, lk, "d1")
	t.eq([r["why"], r["receipt"]["detail"], String(r["receipt"]["detail_off"]), int(r["receipt"]["bags_n"])], ["", {}, "off", 1], "明细关：没明细，照样收 1 包")
	var m1 := _m(a)
	t.eq([P.confirm(a, cfg, book, lk, "d1")["why"], _m(a)], [P.PREFIX + P.X_DONE, m1], "同号：原回执，不再动")
	t.eq(P.confirm(a, cfg, book, lk, "d2")["why"], P.PREFIX + P.X_NO_BOARD, "换号：没板了")
	t.eq(P.confirm(a, cfg, book, {"stamp": "x"}, "d1")["why"], P.PREFIX + P.X_MISMATCH, "同号异单拒")
	t.eq(a.rack.count_of(&"bag_small"), 1, "只收一次")
	var back := Mod210Run.round_trip(cfg, book)
	t.eq(JSON.stringify(Mod210Run.round_trip(back[0], back[1])[1]), JSON.stringify(back[1]), "两轮一致")
	t.eq(P.confirm(a, back[0], back[1], lk, "d1")["why"], P.PREFIX + P.X_DONE, "读回后同号：原回执")
	t.eq(JSON.stringify(Mod210Run.restore({})[1]), JSON.stringify(P.new_book()), "旧档没有 mod210：空本")
