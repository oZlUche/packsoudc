## QA-Shop-Bag（排查 Codex 2026-12-14，docs/collaboration/qa/未解决区/QA-Shop-Bag.md）：拿过来没付钱的包、你往里装了东西，
## 撤单（单撤、离店、直接存档）时先把里面的倒回你这边，再把包交回 —— 同一 UID 只在一边；内容物守恒；没成交不扣钱。
## 反例：空包照常撤；正常成交只扣一次，包和里面的都归你。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "qa_shop_bag"


static func _open(root: Window) -> Dictionary:
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX)
	f.begin(c.chapter, NodeScreens._kit(c), 1)
	f.run.wallet.earn(1000, &"test")
	var node := MapNode.new()
	node.content_seed = 17
	f.run.events._open_shop(node)
	var session := f.run.events.current_shop
	# 货架只摆一只药草囊（商人的）
	session.board.clear()
	var pouch := ItemInstance.create(f.items.get_def(&"herb_pouch"))
	session.board.place(pouch, Vector2i(0, 0), 0)
	session._commit_owned()
	var screen = load("res://ui/game/shop_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	root.add_child(screen)
	screen.open({"node": node, "session": session})
	return {"screen": screen, "session": session, "flow": f, "pouch": pouch}


## 拿过来，往里装一卷纱布；返回纱布（装不进去 null）
static func _take_and_fill(t: TestCase, o: Dictionary) -> ItemInstance:
	var screen = o["screen"]
	var f: GameFlow = o["flow"]
	var pouch: ItemInstance = o["pouch"]
	t.check(screen.take(pouch.uid), "拿过来（未付）")
	t.check(f.run.board.has_item(pouch.uid), "药草囊进了自己的棋盘")
	if not f.run.board.has_item(pouch.uid):
		return null
	var gauze := ItemInstance.create(f.items.get_def(&"bandage"))
	for c in pouch.def.cells_rotated(pouch.rotation):
		if f.run.board.place(gauze, pouch.origin + c, 0):
			break
	t.eq(f.run.board.bag_of(gauze.uid), pouch.uid, "纱布装进了药草囊")
	t.check(not f.run.board.contents_of(pouch.uid).is_empty(), "包不空")
	return gauze if f.run.board.bag_of(gauze.uid) == pouch.uid else null


## 这个 UID 在几处（自己棋盘、地上、商人棋盘）
static func _homes(run: RunState, session: ShopSession, uid: int) -> int:
	var n := 0
	for home: ItemContainer in [run.board, run.storage, session.board if session != null else null]:
		if home != null and home.has_item(uid):
			n += 1
	return n


static func _check_returned(t: TestCase, o: Dictionary, gauze: ItemInstance, wallet: int, purse: int, label: String) -> void:
	var f: GameFlow = o["flow"]
	var session: ShopSession = o["session"]
	var pouch: ItemInstance = o["pouch"]
	t.check(session.board.has_item(pouch.uid), label + "：药草囊回到商人棋盘")
	t.eq(_homes(f.run, session, pouch.uid), 1, label + "：药草囊只在一边")
	t.check(f.run.board.has_item(gauze.uid) or f.run.storage.has_item(gauze.uid), label + "：纱布留在自己这边")
	t.eq(_homes(f.run, session, gauze.uid), 1, label + "：纱布只在一处")
	t.check(not session.board.has_item(gauze.uid), label + "：纱布没跟着包走")
	t.eq(f.run.wallet.balance, wallet, label + "：钱包不变")
	t.eq(session.purse, purse, label + "：商人钱袋不变")
	t.check(session.taken.is_empty() and session.given.is_empty(), label + "：桌上空了")


## 存档、读档：同一 UID 不会两边都有
static func _reload(t: TestCase, o: Dictionary, gauze: ItemInstance, wallet: int, label: String) -> void:
	var f: GameFlow = o["flow"]
	var pouch: ItemInstance = o["pouch"]
	t.check(f.save(), label + "：存档")
	t.check(f.continue_run(), label + "：读档")
	var run := f.run
	var shop := run.events.current_shop if run.events != null else null
	t.check(not run.board.has_item(pouch.uid) and not run.storage.has_item(pouch.uid), label + "：读档后玩家没有药草囊")
	t.check(run.board.has_item(gauze.uid) or run.storage.has_item(gauze.uid), label + "：读档后纱布还在")
	if shop != null:
		t.check(shop.board.has_item(pouch.uid), label + "：读档后药草囊在商人那边")
	t.eq(run.wallet.balance, wallet, label + "：读档后钱包不变")


static func frame_save_with_filled_pouch(t: TestCase, root: Window) -> void:
	t.begin("QA-Shop-Bag：未付的药草囊装了纱布、直接存档 —— 包回商人、纱布留下、UID 不两边都有；存读后照样")
	var o := _open(root)
	var screen = o["screen"]
	var f: GameFlow = o["flow"]
	var session: ShopSession = o["session"]
	var wallet := f.run.wallet.balance
	var purse := session.purse
	var gauze := _take_and_fill(t, o)
	if gauze == null:
		screen.free()
		Support.cleanup(PREFIX)
		return
	session.cancel_table()     # 存档前就是这一步（GameFlow.save）
	_check_returned(t, o, gauze, wallet, purse, "整桌撤单")
	screen.free()
	_reload(t, o, gauze, wallet, "直接存档")
	Support.cleanup(PREFIX)


static func frame_withdraw_filled_pouch(t: TestCase, root: Window) -> void:
	t.begin("QA-Shop-Bag：未付的药草囊装了纱布、单件撤回 —— 成功；纱布倒回自己棋盘")
	var o := _open(root)
	var screen = o["screen"]
	var f: GameFlow = o["flow"]
	var session: ShopSession = o["session"]
	var wallet := f.run.wallet.balance
	var purse := session.purse
	var gauze := _take_and_fill(t, o)
	if gauze == null:
		screen.free()
		Support.cleanup(PREFIX)
		return
	t.check(screen.withdraw(o["pouch"].uid), "单撤成功")
	_check_returned(t, o, gauze, wallet, purse, "单撤")
	screen.leave()
	_check_returned(t, o, gauze, wallet, purse, "单撤后离店")
	screen.free()
	_reload(t, o, gauze, wallet, "单撤后存读")
	Support.cleanup(PREFIX)


static func frame_leave_board_full(t: TestCase, root: Window) -> void:
	t.begin("QA-Shop-Bag：自己棋盘塞满时离店 —— 纱布落到地上，包回商人，UID 唯一")
	var o := _open(root)
	var screen = o["screen"]
	var f: GameFlow = o["flow"]
	var session: ShopSession = o["session"]
	var wallet := f.run.wallet.balance
	var purse := session.purse
	var gauze := _take_and_fill(t, o)
	if gauze == null:
		screen.free()
		Support.cleanup(PREFIX)
		return
	var filler := 0
	while filler < 200:
		var x := ItemInstance.create(f.items.get_def(&"bandage"))
		if not f.run.board.try_add(x, true):
			break
		filler += 1
	t.check(f.run.board.find_first_fit(gauze.def, true)["found"] == false, "棋盘塞满了")
	screen.leave()
	_check_returned(t, o, gauze, wallet, purse, "塞满离店")
	t.check(f.run.storage.has_item(gauze.uid), "纱布落在地上")
	screen.free()
	Support.cleanup(PREFIX)


static func frame_empty_and_deal(t: TestCase, root: Window) -> void:
	t.begin("QA-Shop-Bag 反例：空包照常撤；装了纱布后正常成交只扣一次，包和纱布都归自己")
	var o := _open(root)
	var screen = o["screen"]
	var f: GameFlow = o["flow"]
	var session: ShopSession = o["session"]
	var pouch: ItemInstance = o["pouch"]
	var wallet := f.run.wallet.balance
	t.check(screen.take(pouch.uid), "空包拿过来")
	t.check(screen.withdraw(pouch.uid), "空包撤回")
	t.check(session.board.has_item(pouch.uid) and _homes(f.run, session, pouch.uid) == 1, "空包回商人")
	var price := session.price_of(pouch.def)
	var gauze := _take_and_fill(t, o)
	if gauze == null:
		screen.free()
		Support.cleanup(PREFIX)
		return
	t.check(screen.deal(), "成交")
	t.eq(f.run.wallet.balance, wallet - price, "只扣一次包价")
	t.check(not session.is_merchants(pouch.uid), "包归自己")
	t.check(f.run.board.has_item(pouch.uid) and f.run.board.bag_of(gauze.uid) == pouch.uid, "纱布还在包里")
	screen.leave()
	t.check(f.run.board.has_item(pouch.uid) and not session.board.has_item(pouch.uid), "离店：包留在自己这边")
	t.eq(f.run.wallet.balance, wallet - price, "离店不再扣")
	screen.free()
	Support.cleanup(PREFIX)
