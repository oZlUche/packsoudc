## MOD-119 地图商店交易盘与找零（[Mod119Table] [Mod119Run]）：真实 ShopSession。以物易物、补差、商人零钱不足、腰带满、临时撤单、
## 离点后旧请求、重复确认；逐件核物主、成交事件和资金；关地图商店不吞盘上物；营地集市开关不影响。
extends RefCounted

const S := preload("res://tests/run/test_shop_barter_290.gd")
const T := preload("res://core/run/mod_119/mod119_table.gd")


static func _cfg(raw := {}) -> Mod06Config:
	return Mod06Config.from(raw)


## 钱与归属的快照
static func _m(s: ShopSession) -> Array:
	var mine: Array = []
	for c in [s.home_board, s.home_ground]:
		for v in c.items():
			mine.append((v as ItemInstance).uid)
	mine.sort()
	var his: Array = []
	for v in s.board.items():
		his.append([(v as ItemInstance).uid, s.is_merchants((v as ItemInstance).uid)])
	his.sort()
	return [s.wallet.balance, s.purse, mine, his, s.belt_sold.duplicate()]


static func run_barter_and_topup(t: TestCase) -> void:
	t.begin("MOD-119 · 以物易物找零与补差：报价逐件（物主、UID、价），确认交原 deal 一次，钱与成交事件 = 报价")
	var items := S._items()
	# A 以物易物、他找零
	var s := S._shop(items, Wallet.new(0))
	var ware := S._cheapest(s)
	var mine := S._own(s, items, &"longsword")
	S._give(s, mine)
	S._take(s, ware)
	var q := T.quote(s, _cfg())
	var d := int(q["right"]) - int(q["left"])
	if d <= 0:
		t.uncovered("长剑收购价不比最便宜的货高：跳过找零分支")
		return
	t.check(bool(q["ok"]), "能报价")
	t.eq([(q["taken"] as Array)[0]["uid"], (q["taken"] as Array)[0]["owner"], (q["given"] as Array)[0]["uid"], (q["given"] as Array)[0]["owner"]],
		[ware.uid, "merchant", mine.uid, "player"], "逐件：物主与 UID")
	t.eq([q["paid"], q["change"], q["his_coins"]], [0, d, d], "他找零 %d" % d)
	t.eq([s.my_coins, s.his_coins], [0, d], "报价与原 settle 一致")
	var book := T.new_book()
	var p0 := s.purse
	var r := T.confirm(s, _cfg(), book, q["ticket"], "d1")
	t.eq(r["why"], "", "成交")
	t.eq([s.wallet.balance, s.purse], [d, p0 - d], "钱的变化 = 报价")
	t.eq([r["receipt"]["event"]["got"], r["receipt"]["event"]["gave"], r["receipt"]["event"]["change"]], [[ware.uid], [mine.uid], d], "成交事件")
	t.check(s.is_merchants(mine.uid) and not s.is_merchants(ware.uid) and s.home_board.has_item(ware.uid), "两件换了主人")
	var m1 := _m(s)
	t.eq([T.confirm(s, _cfg(), book, q["ticket"], "d1")["why"], _m(s)], [T.PREFIX + T.X_DONE, m1], "重复确认：回执，不再成交")
	t.eq([T.confirm(s, _cfg(), book, q["ticket"], "d2")["why"], _m(s)], [T.PREFIX + T.X_EMPTY, m1], "换号旧单：桌上空，不成交")
	# B 补差：只买，你补钱
	var w2 := Wallet.new(100000)
	var s2 := S._shop(items, w2, S._node(9))
	var ware2 := S._cheapest(s2)
	S._take(s2, ware2)
	var q2 := T.quote(s2, _cfg())
	var price := s2.tag_price(ware2)
	t.eq([q2["paid"], q2["change"], q2["my_coins"]], [price, 0, price], "补差 = 标价")
	var p2 := s2.purse
	t.eq(T.confirm(s2, _cfg(), T.new_book(), q2["ticket"], "b1")["why"], "", "成交")
	t.eq([w2.balance, s2.purse], [100000 - price, p2 + price], "你付、他收")


static func run_short_and_belt(t: TestCase) -> void:
	t.begin("MOD-119 · 商人零钱不足 / 你钱不够：报价拒、一分不动；腰带满：那格退回不算钱，报价按只读探针先算对")
	var items := S._items()
	var r3 := S._rules()
	r3.shop_purse_base = 1
	r3.shop_purse_depth = 0
	var s3 := S._shop(items, Wallet.new(0), S._node(8), r3)
	var m3 := S._own(s3, items, &"longsword")
	S._give(s3, m3)
	var q3 := T.quote(s3, _cfg())
	t.eq([q3["ok"], q3["why"], q3["short"]], [false, T.PREFIX + T.X_SHORT + ":his", "his"], "商人零钱不足")
	var m0 := _m(s3)
	t.eq([T.confirm(s3, _cfg(), T.new_book(), {"stamp": "x"}, "s1")["why"], _m(s3)], [T.PREFIX + T.X_SHORT + ":his", m0], "确认也拒，一分不动")
	var s4 := S._shop(items, Wallet.new(0), S._node(12))
	S._take(s4, S._cheapest(s4))
	t.eq(T.quote(s4, _cfg())["why"], T.PREFIX + T.X_SHORT + ":mine", "你钱不够")
	# 腰带满
	var r := S._rules()
	var std: EconomyRules = load(ContentPaths.asset_file("economy_rules", "standard"))
	r.belt_stock = std.belt_stock.duplicate()
	if r.belt_stock.is_empty():
		t.uncovered("没有随身技能：跳过腰带")
		return
	var w := Wallet.new(100000)
	var s := S._shop(items, w, S._node(11), r)
	s.belt_grant = func(_id: StringName, _n: int) -> int: return 0
	s.toggle_belt(0)
	var mine := S._own(s, items, &"knife")
	S._give(s, mine)
	var run := Mod119Run.open(s)
	run.belt_room = func() -> int: return 0
	var q := run.quote()
	var sell: int = s.given[mine.uid]
	t.eq([q["belt_kept"], q["belt_back"], q["paid"], q["change"]], [[], [0], 0, mini(sell, s.purse)], "报价：那格退回不算钱，照样找零")
	t.eq(run.confirm(q["ticket"], "belt1")["why"], "", "成交，事件与报价一致")
	t.eq([w.balance, s.belt_sold.has(0)], [100000 + mini(sell, q["purse"]), false], "钱 = 报价；那格没卖掉")
	# 腰带能收
	var w5 := Wallet.new(100000)
	var s5 := S._shop(items, w5, S._node(13), r)
	var got: Array = []
	s5.belt_grant = func(id: StringName, n: int) -> int:
		got.append(id)
		return n
	s5.toggle_belt(0)
	var run5 := Mod119Run.open(s5)
	run5.belt_room = func() -> int: return 1
	var q5 := run5.quote()
	t.eq([q5["belt_kept"], q5["paid"]], [[0], int(s5.belt_offers[0]["price"])], "腰带能收：一格，付标价")
	t.eq(run5.confirm(q5["ticket"], "belt2")["why"], "", "成交")
	t.eq([got.size(), w5.balance], [1, 100000 - int(s5.belt_offers[0]["price"])], "进腰带一次、付一次")


static func run_cancel_left_stale(t: TestCase) -> void:
	t.begin("MOD-119 · 临时撤单（所有权还原）、桌面变了旧单过期、离点后旧请求、两轮存读回执一致")
	var items := S._items()
	var w := Wallet.new(500)
	var s := S._shop(items, w)
	var ware := S._cheapest(s)
	var at := ware.origin
	var mine := S._own(s, items, &"longsword")
	S._take(s, ware)
	S._give(s, mine)
	var q := T.quote(s, _cfg())
	var c := T.cancel(s)
	t.eq([c["why"], c["back"], c["home"]], ["", [ware.uid], [mine.uid]], "撤单：他的回去、你的回来")
	t.check(s.board.get_item(ware.uid).origin == at and s.is_merchants(ware.uid) and not s.is_merchants(mine.uid), "原位、物主还原")
	var m0 := _m(s)
	t.eq([T.confirm(s, _cfg(), T.new_book(), q["ticket"], "c1")["why"], _m(s)], [T.PREFIX + T.X_EMPTY, m0], "撤单后旧单：不成交")
	# 桌面变了：报价后又拿了一件
	S._take(s, ware)
	var q2 := T.quote(s, _cfg())
	var other: ItemInstance = null
	for v in s.board.items():
		if (v as ItemInstance).uid != ware.uid:
			other = v
			break
	S._take(s, other)
	var m2 := _m(s)
	t.eq([T.confirm(s, _cfg(), T.new_book(), q2["ticket"], "c2")["why"], _m(s)], [T.PREFIX + T.X_STALE, m2], "加了一件：旧单过期")
	# 离点
	var q3 := T.quote(s, _cfg())
	s.leave()
	var m3 := _m(s)
	t.eq([T.confirm(s, _cfg(), T.new_book(), q3["ticket"], "c3")["why"], _m(s)], [T.PREFIX + T.X_LEFT, m3], "离点后旧请求：拒")
	t.check(s.is_merchants(ware.uid) and s.is_merchants(other.uid) and w.balance == 500, "离点：货回去、钱没动")
	# 再进同一个点（新一次进店）：旧单不认
	var s2 := ShopSession.new(s.node, S._rules(), items, w, 0.3)
	s2.home_board = s.home_board
	s2.home_ground = s.home_ground
	S._take(s2, s2.board.get_item(ware.uid))
	t.eq(T.confirm(s2, _cfg(), T.new_book(), q3["ticket"], "c4")["why"], T.PREFIX + T.X_STALE, "再进店：旧单过期")
	# 回执存读
	var q4 := T.quote(s2, _cfg())
	var book := T.new_book()
	t.eq(T.confirm(s2, _cfg(), book, q4["ticket"], "c5")["why"], "", "成交")
	var back := Mod119Run.restore(Mod119Run.save(Mod119Run.restore(Mod119Run.save(book))))
	t.eq(back, book, "两轮存读一致（整数还原）")
	t.eq(T.confirm(s2, _cfg(), back, q4["ticket"], "c5")["why"], T.PREFIX + T.X_DONE, "读回后同号：回执，不再成交")


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-119 · 关地图商店：不成交、盘上物各回各家不吞；坏值只停本项；营地集市关不影响")
	var items := S._items()
	var w := Wallet.new(500)
	var s := S._shop(items, w)
	var ware := S._cheapest(s)
	var mine := S._own(s, items, &"longsword")
	S._take(s, ware)
	S._give(s, mine)
	var q := T.quote(s, _cfg())
	var m0 := _m(s)
	t.eq([T.confirm(s, _cfg({"map.shop": false}), T.new_book(), q["ticket"], "o1")["why"], _m(s)], [T.PREFIX + T.X_OFF + ":disabled", m0], "关：不成交，桌面原样")
	t.eq(T.quote(s, _cfg({"map.shop": "yes"}))["why"], T.PREFIX + T.X_OFF + ":invalid", "坏值：只停本项")
	var sh := Mod119Run.open(s, {"map.shop": false}).shut()
	t.eq([sh["why"], sh["back"], sh["home"]], ["", [ware.uid], [mine.uid]], "关店退回：一件不吞")
	t.check(not s.active and s.is_merchants(ware.uid) and s.home_board.has_item(mine.uid) and not s.is_merchants(mine.uid) and w.balance == 500, "他的回去、你的在你这、钱不动")
	# 营地集市关：照样成交
	var w2 := Wallet.new(100000)
	var s2 := S._shop(items, w2, S._node(9))
	S._take(s2, S._cheapest(s2))
	var run := Mod119Run.open(s2, {"camp.market": false})
	t.eq(run.cfg.unknown.get("camp.market"), false, "营地集市键留在未知键")
	var q2 := run.quote()
	t.eq(run.confirm(q2["ticket"], "o2")["why"], "", "营地集市关：地图商店照样成交")
	# 不能上桌的东西被硬塞上去：报价原话拒
	var s3 := S._shop(items, Wallet.new(0), S._node(14))
	var lk := S._own(s3, items, &"knife")
	lk.set_locked(true)
	s3.home_board.remove(lk.uid)
	s3.board.try_add(lk, true)
	t.check(String(T.quote(s3, _cfg())["why"]).begins_with(T.PREFIX + T.X_REFUSED + ":"), "锁着的被塞上桌：拒")
