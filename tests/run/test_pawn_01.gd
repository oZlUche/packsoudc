## PAWN-01 押台：一家押、另一家赎，钱数和这一件的全部状态一致；赎不起不动；押着的不在身上；读档不变；行情价不能靠押拿；没押不写键
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/roles/merchant_market.gd")
const PREFIX := "pawn_01"


static func flow() -> GameFlow:
	Support.cleanup(PREFIX)
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX)
	f.begin(c.chapter, NodeScreens._kit(c), 1)
	f.run.wallet.earn(500, &"test")
	return f


static func shop(f: GameFlow, seed_: int) -> ShopSession:
	if f.run.events.current_shop != null:
		f.run.events.current_shop.leave()
	var node := MapNode.new()
	node.content_seed = seed_
	node.content = {"shop_stock": ["leather_armor", "crude_bow"]}
	f.run.events._open_shop(node)
	f.run.events.current_shop.purse = 1000
	return f.run.events.current_shop


static func give(f: GameFlow, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id))
	f.run.storage.admit(inst)
	return inst


static func run_round_trip(t: TestCase) -> void:
	t.begin("PAWN-01 · 一家押、另一家赎：钱数对，品质词条附魔一样不差")
	var f := flow()
	var a := shop(f, 11)
	var sword: ItemInstance = null
	for id in f.items.ids():     # 头一件掷得出词条、台上放得下的
		if sword != null:
			f.run.storage.remove(sword.uid)
		sword = give(f, id)
		if sword.def.shape.size_rotated(0).x <= 3 and sword.def.shape.size_rotated(0).y <= 3 and not ItemAffixes.stamp(sword, 5, "search", f.items).is_empty() and PawnBoard.refuse(a, sword) == "":
			break
	var tok := Forge.make_token(f.items, ItemInstance.create(f.items.get_def(&"knife")), ItemInstance.create(f.items.get_def(&"antler")), ItemInstance.create(f.items.get_def(&"knife")))
	sword.state["enchant"] = Forge.enchant_of(tok).duplicate(true)
	t.check(not ItemAffixes.of(sword).is_empty() and not Forge.enchant_of(sword).is_empty(), "【构造】带词条、带附魔")
	var before := JSON.stringify(sword.state)
	var money := f.run.wallet.balance
	var sell := a.sell_price_of(sword.def, sword)
	var p := PawnBoard.of(f.run)
	t.eq(p.pawn(f.run, a, sword.uid), "", "押得上")
	var got := floori(sell * 0.8)
	t.eq([f.run.wallet.balance - money, a.purse], [got, 1000 - got], "拿收购价八成，从商人钱袋里出")
	t.check(f.run.holder_of(sword.uid) == null and not f.run._owned_now().has(sword), "不在身上")
	t.check(not f.run.board.has_item(sword.uid), "背包里没有它：重量、条件、战斗都只读背包")
	a.leave()
	var text := RunSave.to_text(f.run)
	var back := RunSave.from_text(text, f.items, f.enemies, f.sets)
	t.eq([back.pawn.cash, JSON.parse_string(JSON.stringify(back.pawn.board.to_dict()))], [p.cash, JSON.parse_string(JSON.stringify(p.board.to_dict()))], "读档后押台不变")
	t.eq(RunSave.to_text(back).contains("\"pawn\""), true, "再存还在")
	t.eq(ItemInstance.create(sword.def).uid > sword.uid, true, "编号不撞")
	var b := shop(f, 12)
	t.eq(p.redeem(f.run, b, sword.uid), "", "另一家赎得回")
	var paid := got + ceili(got * 0.1)
	t.eq([f.run.wallet.balance, b.purse], [money + got - paid, 1000 + paid], "多付一成，进这家的钱袋")
	t.check(f.run.holder_of(sword.uid) != null and p.cash.is_empty(), "回到身上")
	t.eq(JSON.stringify(sword.state), before, "这一件的状态一样不差")
	b.leave()
	t.check(not f.run.to_dict().has("pawn"), "台上空了不写键")
	Support.cleanup(PREFIX)


static func run_always_loses(t: TestCase) -> void:
	t.begin("PAWN-01 · 押了再赎一定亏，押也不比卖得多；每一件都算过")
	var f := flow()
	var s := shop(f, 11)
	var bad: Array[String] = []
	for id in f.items.ids():
		var inst := ItemInstance.create(f.items.get_def(id))
		var n := PawnBoard.offer_of(s, inst)
		if n > 0 and (PawnBoard.price_for(n) <= n or n >= s.sell_price_of(inst.def, inst) or n >= s.price_of(inst.def)):
			bad.append(String(id))
	t.check(bad.is_empty(), "不亏的：%s" % [bad])
	t.eq([PawnBoard.price_for(1), PawnBoard.price_for(10), PawnBoard.price_for(11), PawnBoard.price_for(100)], [2, 11, 13, 110], "加一成向上取整")
	Support.cleanup(PREFIX)


static func run_refusals(t: TestCase) -> void:
	t.begin("PAWN-01 · 押不了的、赎不起的，一分钱一件东西都不动")
	var f := flow()
	var s := shop(f, 11)
	var p := PawnBoard.of(f.run)
	var good := s.board.items()[0] as ItemInstance
	t.eq(PawnBoard.refuse(s, good), UiText.t("pawn.unpaid"), "他的货没付钱不能押")
	var knife := give(f, &"shortsword")
	knife.state[ItemInstance.ISSUED_KEY] = "trial"
	t.eq(p.pawn(f.run, s, knife.uid), UiText.t("act.issued"), "借来的不能押")
	knife.state.erase(ItemInstance.ISSUED_KEY)
	s.purse = 1
	t.eq(p.pawn(f.run, s, knife.uid), UiText.t("pawn.purse"), "商人的钱不够")
	s.purse = 1000
	p.pawn(f.run, s, knife.uid)
	f.run.wallet.spend(f.run.wallet.balance, &"test")
	t.check(p.redeem(f.run, s, knife.uid) != "" and p.board.has_item(knife.uid), "赎不起，还押着")
	var at := knife.origin
	p.board.remove(knife.uid)
	f.run.storage.admit(knife)
	t.check(String(p.sync(f.run, s)["why"]) != "" and p.board.has_item(knife.uid) and knife.origin == at, "硬拖出来也放回原位")
	t.eq([f.run.wallet.balance, p.cash.size()], [0, 1], "钱没动")
	var n := 0
	while p.board.find_first_fit(knife.def, true)["found"] and n < 9:
		n += 1
		p.pawn(f.run, s, give(f, &"shortsword").uid)
	t.eq(p.pawn(f.run, s, give(f, &"shortsword").uid), UiText.t("pawn.full"), "摆不下就押不了")
	Support.cleanup(PREFIX)


static func run_table_open(t: TestCase) -> void:
	t.begin("PAWN-01 · 秤上摆着东西也能押，存档只改钱袋")
	var f := flow()
	var s := shop(f, 11)
	var good := s.board.items()[0] as ItemInstance
	InventoryService.transfer_auto(s.board, good.uid, f.run.storage)
	s.sync()
	var sword := give(f, &"shortsword")
	PawnBoard.of(f.run).pawn(f.run, s, sword.uid)
	t.check(s.taken.has(good.uid) and not s.given.has(sword.uid), "秤上的货没变")
	t.eq(int(s.node.content["shop"]["purse"]), s.purse, "钱袋记下了")
	t.eq((s.node.content["shop"]["board"]["items"] as Array).size(), 1 + s.board.item_count(), "货架那份没被写坏")
	t.check(s.deal(), "照样成交")
	Support.cleanup(PREFIX)


static func run_rules_hold(t: TestCase) -> void:
	t.begin("PAWN-01 · 行情价押不出来，不占名额；押和赎不算赚钱花钱")
	var f := flow()
	var s := shop(f, 11)
	var sword := give(f, &"shortsword")
	var plain := PawnBoard.offer_of(s, sword)
	s.market = M.new()
	t.eq(PawnBoard.offer_of(s, sword), plain, "按平常收购价")
	s.market = null
	var ledger := JSON.stringify(f.run.exhibit)
	var p := PawnBoard.of(f.run)
	p.pawn(f.run, s, sword.uid)
	p.redeem(f.run, s, sword.uid)
	t.eq(JSON.stringify(f.run.exhibit), ledger, "收藏家的账没变")
	t.check(f.run.trades.is_empty(), "不记成买卖")
	Support.cleanup(PREFIX)


static func run_leave(t: TestCase) -> void:
	t.begin("PAWN-01 · 没赎就离开：东西没了；打倒首领直接走的结算页记一笔，战败和放弃不记")
	var f := flow()
	var s := shop(f, 11)
	var sword := give(f, &"shortsword")
	PawnBoard.of(f.run).pawn(f.run, s, sword.uid)
	s.leave()
	f.run.end_reason = &"boss"
	var r := RunResult.estimate(f.run, true)
	t.eq([r.pawn_lost, r.destinations.has(sword.uid)], [1, false], "首领倒下直接走")
	t.eq(RunResult.estimate(f.run, false).pawn_lost, 0, "战败不提")
	f.run.end_reason = &"extract"
	t.eq(RunResult.estimate(f.run, true).pawn_lost, 0, "撤离框里已经提过")
	Support.cleanup(PREFIX)
