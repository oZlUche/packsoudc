## MOD-141：地图商店换一批货与关店再开（真 ShopSession、真道具表；一条走真 GameFlow 的回头再逛）。
extends RefCounted

const Q := preload("res://core/run/mod_141/mod141_shop_restock.gd")
const Shop := preload("res://tests/run/test_shop_barter_290.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func _open(db: ItemDatabase, wallet: Wallet, node: MapNode, r: EconomyRules = null) -> ShopSession:
	var s := Shop._shop(db, wallet, node, r)
	s.refreshes = 1
	return s


static func _sell_in(s: ShopSession, db: ItemDatabase) -> ItemInstance:
	var mine := ItemInstance.create(db.get_def(&"knife"))
	s.home_board.try_add(mine)
	Shop._give(s, mine)
	s.deal()
	return mine


static func run_quote_and_confirm(t: TestCase) -> void:
	var db := Shop._items()
	var wallet := Wallet.new(500)
	var s := _open(db, wallet, Shop._node(9))
	var mine := _sell_in(s, db)
	var g := Q.new(s)
	var board0: Dictionary = s.board.to_dict()
	seed(141)
	var want := randi()
	seed(141)
	var q := g.quote()
	t.check(bool(q["ok"]) and int(q["left"]) == 1, "quote: can restock once")
	t.eq(s.board.to_dict(), board0, "quote does not stock new goods")
	t.eq(randi(), want, "quote does not touch the random stream")
	var tk: Dictionary = q["ticket"]
	t.check((tk["keep"] as Array).size() == 1 and int(tk["keep"][0][0]) == mine.uid, "sold-in item listed as kept")
	t.eq(int(tk["seq"]), 0, "first restock")
	var bal := wallet.balance
	var a := g.confirm(tk, "r1")
	t.check(bool(a["ok"]) and int(a["spent"]) == s.refresh_price() and int(a["seq"]) == 1, "restocked, paid once")
	t.eq(wallet.balance, bal - s.refresh_price(), "wallet charged once")
	t.eq(int(a["notes"]), 1, "one restock notice")
	t.eq(Q.spots(s.board, true), tk["keep"], "kept items stay in place")
	t.eq(int(s.node.content["shop"]["refreshed"]), 1, "count written to the node")
	var b := g.confirm(tk, "r1")
	t.check(bool(b["replay"]) and wallet.balance == bal - s.refresh_price() and s.refreshed == 1, "same req: replay, no second charge")
	var other := tk.duplicate()
	other["price"] = 1
	t.eq(String(g.confirm(other, "r1")["why"]), Q.X_REQ, "same req, other ticket: refused")
	t.eq(String(g.confirm(tk, "r2")["why"]), Q.X_SEQ, "old ticket after restock: refused")
	t.eq(String(g.quote()["why"]), Q.X_USED, "limit reached")


static func run_refusals(t: TestCase) -> void:
	var db := Shop._items()
	var wallet := Wallet.new(500)
	var s := Shop._shop(db, wallet, Shop._node(9))
	var g := Q.new(s)
	t.eq(String(g.quote()["why"]), Q.X_LOCKED, "no refresh count: locked")
	s.refreshes = 1
	var tk: Dictionary = g.quote()["ticket"]
	var one := Shop._cheapest(s)
	Shop._take(s, one)
	var bal := wallet.balance
	t.eq(String(g.confirm(tk, "t1")["why"]), Q.X_TABLE, "item on the table: refused")
	s.cancel_table()
	t.check(s.board.has_item(one.uid) and wallet.balance == bal, "table back, no charge")
	s.wallet = Wallet.new(s.refresh_price() - 1)
	t.eq(String(g.confirm(tk, "t2")["why"]), Q.X_POOR, "short of money: refused")
	s.wallet = wallet
	var moved := tk.duplicate(true)
	moved["stock"] = []
	t.eq(String(g.confirm(moved, "t3")["why"]), Q.X_STALE, "stock differs from ticket: refused")
	var far := tk.duplicate(true)
	far["node"] = 99
	t.eq(String(g.confirm(far, "t4")["why"]), Q.X_NODE, "other point: refused")
	t.check(s.refreshed == 0 and wallet.balance == bal, "nothing changed by refusals")
	t.check(g.receipts.is_empty(), "refusals leave no receipt")


static func run_empty_restock(t: TestCase) -> void:
	var db := Shop._items()
	var wallet := Wallet.new(500)
	var s := _open(db, wallet, Shop._node(3), Shop._rules(0))
	var old := ItemInstance.create(db.get_def(&"knife"))
	s.board.try_add(old)
	s._commit_owned()
	var g := Q.new(s)
	var tk: Dictionary = g.quote()["ticket"]
	var bal := wallet.balance
	var a := g.confirm(tk, "e1")
	t.check(String(a["why"]) == Q.X_EMPTY and int(a["spent"]) == 0 and int(a["notes"]) == 0, "nothing to stock: refused, no charge, no notice")
	t.check(s.refreshed == 0 and wallet.balance == bal, "count and wallet unchanged")
	t.eq(Q.spots(s.board, false), tk["stock"], "old goods back in place with rotation")


static func run_switch_off_keeps_trade(t: TestCase) -> void:
	var db := Shop._items()
	var wallet := Wallet.new(500)
	var s := _open(db, wallet, Shop._node(9))
	var g := Q.new(s, {Q.KEY: false})
	var q := g.quote()
	t.eq(String(q["why"]), Q.X_OFF, "switch off: refused")
	t.eq(String(g.confirm(q["ticket"], "o1")["why"]), Q.X_OFF, "confirm refused too")
	var one := Shop._cheapest(s)
	Shop._take(s, one)
	t.check(s.deal() and s.home_board.has_item(one.uid), "plain buying still works")
	t.eq(s.refreshed, 0, "no restock")


static func run_restore(t: TestCase) -> void:
	var db := Shop._items()
	var wallet := Wallet.new(500)
	var node := Shop._node(9)
	var s := _open(db, wallet, node)
	var g := Q.new(s)
	var tk: Dictionary = JSON.parse_string(JSON.stringify(g.quote()["ticket"]))
	t.check(bool(g.confirm(tk, "s1")["ok"]), "restocked")
	var before := g.snapshot()
	node.content = JSON.parse_string(JSON.stringify(node.content))
	var s2 := Shop._shop(db, wallet, node)
	s2.refreshes = 1
	var g2 := Q.new(s2)
	g2.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	var back := g2.after_reopen(before, s2)
	t.check(bool(back["ok"]), "after reload: same count, spots, purse %s" % str(back["diff"]))
	var bal := wallet.balance
	var again := g2.confirm(tk, "s1")
	t.check(bool(again["replay"]) and wallet.balance == bal and s2.refreshed == 1, "after reload: replay, no charge")
	t.eq(String(g2.quote()["why"]), Q.X_USED, "count kept across reload")


static func run_real_revisit(t: TestCase) -> void:
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var found: Dictionary = NodeScreens._seed_with(c, &"shop", kit.items)
	if found.is_empty():
		t.uncovered("no shop next to spawn")
		return
	var f := Support.flow(c, "mod141", 10000.0)
	var run := f.begin(c.chapter, kit, int(found["seed"]))
	if run == null:
		t.check(false, "run started")
		return
	var entry := int(found["entry"])
	var at := int(found["next"])
	f.pick_spawn(entry)
	run.wallet.earn(100000, &"test")
	f.step_to(at)
	var guard := 0
	while f.screen == GameFlow.Screen.EVENT and guard < 5:
		guard += 1
		f.choose_event(0)
	var s1: ShopSession = run.events.current_shop
	t.not_null(s1, "shop opened")
	if s1 == null:
		Support.cleanup("mod141")
		return
	s1.refreshes = 1
	var g := Q.new(s1)
	var counted: Array = [0]
	var on_count := func(what: String, _n: int) -> void:
		if what == "shop_refresh":
			counted[0] += 1
	run.events.counted.connect(on_count)
	var bal := run.wallet.balance
	var a := g.confirm(g.quote()["ticket"], "real")
	t.check(bool(a["ok"]) and run.wallet.balance == bal - s1.refresh_price(), "real shop restocked once")
	t.eq(int(counted[0]), 1, "run counted one restock")
	var before := g.snapshot()
	s1.leave()
	f.step_to(entry)
	f.step_to(at)
	var s2: ShopSession = run.events.current_shop
	t.check(s2 != null and s2 != s1, "shop reopened as a new session")
	if s2 != null:
		var back := g.after_reopen(before, s2)
		t.check(bool(back["ok"]), "reopen keeps count, spots, purse %s" % str(back["diff"]))
		s2.refreshes = 1
		t.eq(String(g.quote()["why"]), Q.X_USED, "reopen does not reset the count")
		t.eq(String(g.confirm(g.quote()["ticket"], "real")["why"]), Q.X_REQ, "same req with the new shop's ticket: refused")
		s2.leave()
	NodeScreens._settle(f)
	Support.cleanup("mod141")
