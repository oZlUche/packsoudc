## QA-Shop-Stack（排查 Codex 2026-12-14，docs/collaboration/qa/QA-Shop-Stack.md）：商店里同种的两摞，一摞没成交（他的货、
## 你拿着没付的、你放上秤的）就不许叠到一起 —— 拿起时不标小锤、压上去标红、松手弹回原处并说一句，不顶替也不吞。
## 卖出 5 枚成交后：正向（他那摞拖到你的 2 枚上）不能白拿回 5 枚；反向（你的 2 枚拖到他那摞上）不能被吞掉。
## 两个方向都走真的拖拽层（抓起 + 松手），再离店、存档、读档核对件数、UID 和两边钱袋。
## 反例：同属玩家的两摞照常叠；正式买回之后照常叠；单价不同的不叠；店外照常叠。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "qa_shop_stack"


static func _open(root: Window) -> Dictionary:
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX)
	f.begin(c.chapter, NodeScreens._kit(c), 1)
	f.run.wallet.earn(1000, &"test")
	var node := MapNode.new()
	node.content_seed = 17
	f.run.events._open_shop(node)
	var session := f.run.events.current_shop
	var screen = load("res://ui/game/shop_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	root.add_child(screen)
	screen.open({"node": node, "session": session})
	# 第一帧还没排版：两块棋盘都在 (0, 0) 叠着。手动摆开（左商人、右自己），拖放按真实坐标命中
	screen.merchant_view().global_position = Vector2(40, 40)
	screen._inv.board_view.global_position = Vector2(900, 40)
	return {"screen": screen, "session": session, "flow": f}


## 一摞 [param n] 枚大地结晶，放进 [param grid] 第一个放得下的格子；放不下返回 null
static func _stack(f: GameFlow, grid: GridInventory, n: int) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(&"earth_crystal"))
	inst.set_stack(n)
	for y in grid.size.y:
		for x in grid.size.x:
			if grid.place(inst, Vector2i(x, y), 0):
				return inst
	return null


static func _center(view: InventoryView, uid: int) -> Vector2:
	var inst := view.inventory.get_item(uid)
	return view.global_position + (Vector2(inst.origin) + Vector2(0.5, 0.5)) * view.cell_px


## 从 [param src] 抓起 [param uid]，在 [param dst] 上 [param target] 那一格的中心松手
static func _drag(screen, src: InventoryView, uid: int, dst: InventoryView, target: int) -> Dictionary:
	var drag: DragLayer = screen.drag_layer()
	if dst.inventory.get_item(target) == null or src.inventory.get_item(uid) == null:
		return {"grabbed": false, "dropped": false}
	var at := _center(dst, target)
	var grab := _center(src, uid)
	drag._on_grab_requested(src, uid, grab - src.global_position)
	var grabbed := drag.is_dragging()
	var hit := drag.drop_view_at(at) == dst
	var dropped := drag.drop_at(at) if grabbed else false
	if drag.is_dragging():
		drag.cancel()
	return {"grabbed": grabbed and hit, "dropped": dropped}


## 全局里这一 UID 有几枚（棋盘、地上、商人棋盘）；没有 0
static func _count(run: RunState, session: ShopSession, uid: int) -> int:
	for home: ItemContainer in [run.board, run.storage, session.board]:
		if home != null and home.has_item(uid):
			return home.get_item(uid).stack_count()
	return 0


static func _crystals(run: RunState, session: ShopSession) -> int:
	var n := 0
	for home: ItemContainer in [run.board, run.storage, session.board]:
		if home == null:
			continue
		for it in home.items():
			var ii := it as ItemInstance
			if ii.def.id == &"earth_crystal":
				n += ii.stack_count()
	return n


## 卖 5 枚成交，留 2 枚 —— 返回 {sold, kept, wallet, purse}
static func _sell_five(t: TestCase, o: Dictionary) -> Dictionary:
	var screen = o["screen"]
	var session: ShopSession = o["session"]
	var f: GameFlow = o["flow"]
	var run := f.run
	for it in run.board.items().duplicate():
		if (it as ItemInstance).def.id == &"earth_crystal":
			run.board.remove((it as ItemInstance).uid)
	var sold := _stack(f, run.board, 5)
	var kept := _stack(f, run.board, 2)
	t.check(sold != null and kept != null, "棋盘上放下两摞大地结晶（5 / 2）")
	if sold == null or kept == null:
		return {}
	t.check(ItemStack.can_merge(sold, kept), "两摞同单价同重量，本来能叠")
	t.check(screen.offer(sold.uid), "5 枚上秤")
	t.check(screen.deal(), "成交")
	t.check(session.board.has_item(sold.uid) and session.is_merchants(sold.uid), "5 枚归商人")
	return {"sold": sold, "kept": kept, "wallet": run.wallet.balance, "purse": session.purse}


## 离店、存档、读档；核对两边件数、UID 和钱袋没动
static func _leave_and_reload(t: TestCase, o: Dictionary, s: Dictionary, label: String) -> void:
	var screen = o["screen"]
	var session: ShopSession = o["session"]
	var f: GameFlow = o["flow"]
	var sold: ItemInstance = s["sold"]
	var kept: ItemInstance = s["kept"]
	screen.leave()
	t.check(session.taken.is_empty() and session.given.is_empty(), label + "：离店后没有悬空的待成交")
	t.eq(_count(f.run, session, kept.uid), 2, label + "：玩家仍是那 2 枚")
	t.eq(_count(f.run, session, sold.uid), 5, label + "：商人仍是那 5 枚")
	t.check(session.board.has_item(sold.uid), label + "：5 枚在商人棋盘")
	t.eq(_crystals(f.run, session), 7, label + "：总数 7，不多不少")
	t.eq(f.run.wallet.balance, int(s["wallet"]), label + "：钱包只算首笔")
	t.eq(session.purse, int(s["purse"]), label + "：商人钱袋只算首笔")
	screen.free()
	t.check(f.save(), label + "：存档")
	t.check(f.continue_run(), label + "：读档")
	var run := f.run
	var shop := run.events.current_shop if run.events != null else null
	var mine := 0
	for home: ItemContainer in [run.board, run.storage]:
		for it in home.items():
			var ii := it as ItemInstance
			if ii.def.id == &"earth_crystal":
				mine += ii.stack_count()
				t.check(ii.uid != sold.uid, label + "：读档后玩家手里没有已卖出的那一摞")
	t.eq(mine, 2, label + "：读档后玩家 2 枚")
	t.eq(run.wallet.balance, int(s["wallet"]), label + "：读档后钱包不变")
	if shop != null:
		t.check(not shop.board.has_item(kept.uid), label + "：读档后商人那边没有玩家的 2 枚")


static func frame_forward_blocked(t: TestCase, root: Window) -> void:
	t.begin("QA-Shop-Stack 正向：卖出 5 枚后把商人那摞拖到自己 2 枚上 —— 不叠、不顶替，弹回去说一句；离店存读仍是 2 / 5")
	var o := _open(root)
	var screen = o["screen"]
	var s := _sell_five(t, o)
	if s.is_empty():
		screen.free()
		Support.cleanup(PREFIX)
		return
	var sold: ItemInstance = s["sold"]
	var kept: ItemInstance = s["kept"]
	var inv = screen._inv
	t.check(not inv._fuse_partner(sold, kept) and not inv._fuse_partner(kept, sold), "小锤不标：没成交的不算搭档")
	t.eq(inv._stack_veto(sold, kept) if inv.has_method("_stack_veto") else "", UiText.t("shop.no_stack"), "压上去：说「没成交的不能叠」")
	var r := _drag(screen, screen.merchant_view(), sold.uid, inv.board_view, kept.uid)
	t.check(r["grabbed"], "抓得起商人那摞")
	t.check(not r["dropped"], "松手没落下（弹回）")
	var session: ShopSession = o["session"]
	t.eq(_count(o["flow"].run, session, kept.uid), 2, "玩家那摞还是 2")
	t.eq(_count(o["flow"].run, session, sold.uid), 5, "商人那摞还是 5")
	t.check(session.board.has_item(sold.uid), "弹回商人棋盘")
	t.check(session.taken.is_empty(), "没挂成待成交")
	_leave_and_reload(t, o, s, "正向")
	Support.cleanup(PREFIX)


static func frame_reverse_blocked(t: TestCase, root: Window) -> void:
	t.begin("QA-Shop-Stack 反向：把自己 2 枚拖到商人那摞上 —— 不被吞，弹回去；离店存读仍是 2 / 5")
	var o := _open(root)
	var screen = o["screen"]
	var s := _sell_five(t, o)
	if s.is_empty():
		screen.free()
		Support.cleanup(PREFIX)
		return
	var sold: ItemInstance = s["sold"]
	var kept: ItemInstance = s["kept"]
	var inv = screen._inv
	var session: ShopSession = o["session"]
	var r := _drag(screen, inv.board_view, kept.uid, screen.merchant_view(), sold.uid)
	t.check(r["grabbed"], "抓得起自己那摞")
	t.check(not r["dropped"], "松手没落下（弹回）")
	t.eq(_count(o["flow"].run, session, kept.uid), 2, "玩家那摞还是 2")
	t.eq(_count(o["flow"].run, session, sold.uid), 5, "商人那摞还是 5，没变 7")
	t.check(o["flow"].run.board.has_item(kept.uid), "弹回自己棋盘")
	t.check(session.given.is_empty(), "没挂成待成交")
	_leave_and_reload(t, o, s, "反向")
	Support.cleanup(PREFIX)


static func frame_pending_taken_blocked(t: TestCase, root: Window) -> void:
	t.begin("QA-Shop-Stack：拿过来没付钱的那摞已在自己背包里，也不许和自己的叠；离店撤单照常把它退回")
	var o := _open(root)
	var screen = o["screen"]
	var s := _sell_five(t, o)
	if s.is_empty():
		screen.free()
		Support.cleanup(PREFIX)
		return
	var sold: ItemInstance = s["sold"]
	var kept: ItemInstance = s["kept"]
	var inv = screen._inv
	var session: ShopSession = o["session"]
	var run: RunState = o["flow"].run
	t.check(screen.take(sold.uid), "拿过来（未付）")
	t.check(screen.pending(sold.uid), "待成交")
	t.check(run.board.has_item(sold.uid) or run.storage.has_item(sold.uid), "在自己这边")
	t.check(not inv._fuse_partner(sold, kept) and not inv._fuse_partner(kept, sold), "不算搭档")
	if run.board.has_item(sold.uid):
		var r := _drag(screen, inv.board_view, kept.uid, inv.board_view, sold.uid)
		t.check(r["grabbed"] and not r["dropped"], "自己那摞压到未付那摞上：弹回")
		r = _drag(screen, inv.board_view, sold.uid, inv.board_view, kept.uid)
		t.check(r["grabbed"] and not r["dropped"], "未付那摞压到自己那摞上：弹回")
	t.eq(_count(run, session, kept.uid), 2, "玩家那摞还是 2")
	t.eq(_count(run, session, sold.uid), 5, "未付那摞还是 5")
	_leave_and_reload(t, o, s, "未付撤单")
	Support.cleanup(PREFIX)


static func frame_normal_stacks_still_merge(t: TestCase, root: Window) -> void:
	t.begin("QA-Shop-Stack 反例：自己的两摞照常叠；正式买回之后照常叠；单价不同不叠")
	var o := _open(root)
	var screen = o["screen"]
	var f: GameFlow = o["flow"]
	var run := f.run
	var session: ShopSession = o["session"]
	var inv = screen._inv
	for it in run.board.items().duplicate():
		if (it as ItemInstance).def.id == &"earth_crystal":
			run.board.remove((it as ItemInstance).uid)
	var a := _stack(f, run.board, 3)
	var b := _stack(f, run.board, 4)
	t.check(a != null and b != null, "两摞自己的")
	if a == null or b == null:
		screen.free()
		Support.cleanup(PREFIX)
		return
	t.check(inv._fuse_partner(a, b), "自己的两摞：算搭档（小锤）")
	t.eq(inv._stack_veto(a, b) if inv.has_method("_stack_veto") else "", "", "不拦")
	var r := _drag(screen, inv.board_view, a.uid, inv.board_view, b.uid)
	t.check(r["grabbed"], "抓起")
	t.eq(_count(run, session, b.uid), 7, "叠成 7")
	t.check(not run.board.has_item(a.uid), "源那摞并进去了")
	# 卖出再正式买回：之后照常叠
	var c := _stack(f, run.board, 2)
	t.check(screen.offer(b.uid) and screen.deal(), "卖出 7")
	t.check(screen.take(b.uid) and screen.deal(), "原价买回成交")
	t.check(not screen.pending(b.uid) and not session.is_merchants(b.uid), "买回后归玩家")
	if c != null and run.board.has_item(b.uid):
		t.check(inv._fuse_partner(c, b), "买回后：算搭档")
		r = _drag(screen, inv.board_view, c.uid, inv.board_view, b.uid)
		t.eq(_count(run, session, b.uid), 9, "买回后叠成 9")
	# 单价不同：不叠，也不走商店拦截那句
	var d := _stack(f, run.board, 1)
	if d != null and run.board.has_item(b.uid):
		d.state["value"] = 9999
		t.check(not ItemStack.can_merge(d, b), "单价不同：不能叠")
		t.eq(inv._stack_veto(d, b) if inv.has_method("_stack_veto") else "", "", "不是商店拦的那种")
	screen.leave()
	screen.free()
	Support.cleanup(PREFIX)


static func run_outside_shop(t: TestCase) -> void:
	t.begin("QA-Shop-Stack 反例：店外没有商店过滤，同种两摞照常算搭档、不拦")
	var panel = load("res://ui/game/inventory_panel.gd").new()
	var x := ItemInstance.new()
	t.eq(panel._stack_veto(x, x), "", "空过滤：不拦")
	t.check(panel._fusable(x), "空过滤：都许")
	panel.free()
