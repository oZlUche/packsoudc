## QA-Shop-Enchant / QA-Shop-Eat / QA-Shop-Fuse（排查 Codex 2026-12-14，docs/collaboration/qa/未解决区/）：商店开着时，
## 没成交的东西（他的货 —— 在他棋盘上或你拿着没付；你放上秤的）不许附魔、不许吃、不许合成。服务层统一问
## [method ShopSession.blocks]；界面拖放附魔压上去标红、松手弹回。拒绝时不消耗、不加效果、钱和订单不变；
## 正式买回之后照常能用一次。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const PREFIX := "qa_shop_use"


static func _open(root: Window) -> Dictionary:
	var c := TestSupport.load_content("free_mode", ["loadouts", "events", "faiths", "recipes"])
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
	screen.merchant_view().global_position = Vector2(40, 40)     # 第一帧没排版：手动摆开两块棋盘
	screen._inv.board_view.global_position = Vector2(900, 40)
	return {"screen": screen, "session": session, "flow": f}


static func _add(f: GameFlow, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id))
	return inst if f.run.board.try_add(inst, true) else null


static func _done(o: Dictionary) -> void:
	var screen = o["screen"]
	screen.leave()
	screen.free()
	Support.cleanup(PREFIX)


## 卖掉 [param inst] 成交；[param take] 为 true 再拿回来不付
static func _sell(t: TestCase, o: Dictionary, inst: ItemInstance, take: bool) -> void:
	var screen = o["screen"]
	t.check(screen.offer(inst.uid) and screen.deal(), "卖出 %s" % Names.of(inst.def))
	if take:
		t.check(screen.take(inst.uid), "拿回来不付")
		t.check(screen.pending(inst.uid), "待成交")


static func _center(view: InventoryView, uid: int) -> Vector2:
	var inst := view.inventory.get_item(uid)
	return view.global_position + (Vector2(inst.origin) + Vector2(0.5, 0.5)) * view.cell_px


## 从 [param src] 抓起 [param uid] 压到 [param dst] 上 [param target] 那一件；返回 {hit, dropped}
static func _drag(screen, src: InventoryView, uid: int, dst: InventoryView, target: int) -> Dictionary:
	var drag: DragLayer = screen.drag_layer()
	if dst.inventory.get_item(target) == null or src.inventory.get_item(uid) == null:
		return {"hit": false, "dropped": false}
	var at := _center(dst, target)
	drag._on_grab_requested(src, uid, _center(src, uid) - src.global_position)
	var hit := drag.is_dragging() and drag.drop_view_at(at) == dst
	var dropped := drag.drop_at(at) if drag.is_dragging() else false
	if drag.is_dragging():
		drag.cancel()
	return {"hit": hit, "dropped": dropped}


## 匕首 + 铸牌（嗜血的）；放不下返回空
static func _knife_and_token(f: GameFlow) -> Array:
	var knife := _add(f, &"knife")
	var tok := Forge.make_token(f.items, ItemInstance.create(f.items.get_def(&"knife")), ItemInstance.create(f.items.get_def(&"antler")), ItemInstance.create(f.items.get_def(&"knife")))
	if knife == null or tok == null or not f.run.board.try_add(tok, true):
		return []
	return [knife, tok]


static func frame_enchant_sold_token(t: TestCase, root: Window) -> void:
	t.begin("QA-Shop-Enchant：卖掉铸牌后从货架直接拖到自己匕首上 / 拿回背包不付再拖 —— 都弹回，不附魔；买回后照常附魔一次")
	var o := _open(root)
	var screen = o["screen"]
	var f: GameFlow = o["flow"]
	var session: ShopSession = o["session"]
	var kt := _knife_and_token(f)
	t.eq(kt.size(), 2, "匕首和铸牌都在棋盘上")
	if kt.size() != 2:
		_done(o)
		return
	var knife: ItemInstance = kt[0]
	var tok: ItemInstance = kt[1]
	_sell(t, o, tok, false)
	var wallet := f.run.wallet.balance
	t.check(ShopSession.blocks(f.run, tok.uid), "卖掉的铸牌：店说没成交（他的）")
	var r := _drag(screen, screen.merchant_view(), tok.uid, screen._inv.board_view, knife.uid)
	t.check(r["hit"], "压在自己的匕首上")
	t.check(not r["dropped"], "货架上的铸牌：弹回")
	t.check(Forge.enchant_of(knife).is_empty(), "匕首没附魔")
	t.check(session.board.has_item(tok.uid), "铸牌还在货架")
	t.check(screen.take(tok.uid), "拿到自己背包（不付）")
	if f.run.board.has_item(tok.uid):
		r = _drag(screen, screen._inv.board_view, tok.uid, screen._inv.board_view, knife.uid)
		t.check(r["hit"] and not r["dropped"], "背包里未付的铸牌：弹回")
	t.check(Forge.enchant_of(knife).is_empty(), "匕首仍没附魔")
	t.eq(screen._inv._stack_veto(tok, knife), UiText.t("shop.no_use"), "说「没成交的不能拿来用」")
	t.check(not screen._inv.drag_layer().enchant_drop.call(tok, f.run.board, knife.uid), "松手提交那一步也拒绝")
	t.check(Forge.enchant_of(knife).is_empty() and (f.run.board.has_item(tok.uid) or f.run.storage.has_item(tok.uid)), "拒绝时铸牌不丢、匕首不变")
	t.eq(f.run.wallet.balance, wallet, "钱包不变")
	# 正式买回 → 照常附魔
	t.check(screen.deal(), "原价买回成交")
	t.check(not ShopSession.blocks(f.run, tok.uid), "买回后：不拦")
	if f.run.board.has_item(tok.uid):
		r = _drag(screen, screen._inv.board_view, tok.uid, screen._inv.board_view, knife.uid)
		t.check(r["hit"], "压在匕首上")
		t.check(not Forge.enchant_of(knife).is_empty(), "买回后附魔成功")
		t.check(not f.run.board.has_item(tok.uid) and not session.board.has_item(tok.uid), "铸牌消耗一次，货架也没有")
	screen.leave()
	t.check(not session.board.has_item(tok.uid), "离店后货架没有这枚铸牌")
	screen.free()
	Support.cleanup(PREFIX)


static func frame_enchant_merchant_knife(t: TestCase, root: Window) -> void:
	t.begin("QA-Shop-Enchant 反向：卖掉匕首后把自己的铸牌拖到商人那把匕首上 —— 弹回，铸牌不丢；上秤未卖的匕首也不行")
	var o := _open(root)
	var screen = o["screen"]
	var f: GameFlow = o["flow"]
	var session: ShopSession = o["session"]
	var kt := _knife_and_token(f)
	if kt.size() != 2:
		t.check(false, "匕首和铸牌放不下")
		_done(o)
		return
	var knife: ItemInstance = kt[0]
	var tok: ItemInstance = kt[1]
	_sell(t, o, knife, false)
	var r := _drag(screen, screen._inv.board_view, tok.uid, screen.merchant_view(), knife.uid)
	t.check(r["hit"], "压在商人的匕首上")
	t.check(not r["dropped"], "弹回")
	t.check(f.run.board.has_item(tok.uid), "铸牌回到自己棋盘")
	t.check(Forge.enchant_of(knife).is_empty(), "商人的匕首没附魔")
	# 自己的匕首只上秤（没卖）：也不许
	var knife2 := _add(f, &"knife")
	if knife2 != null:
		t.check(screen.offer(knife2.uid), "第二把匕首上秤（未成交）")
		t.check(ShopSession.blocks(f.run, knife2.uid), "上秤的：店说没成交")
		r = _drag(screen, screen._inv.board_view, tok.uid, screen.merchant_view(), knife2.uid)
		t.check(r["hit"] and not r["dropped"], "压在秤上的匕首：弹回")
		t.check(Forge.enchant_of(knife2).is_empty(), "秤上的匕首没附魔")
	t.check(f.run.board.has_item(tok.uid), "铸牌还在")
	screen.leave()
	t.check(f.run.board.has_item(tok.uid) and session.board.has_item(knife.uid), "离店：铸牌归自己、卖掉的匕首归商人")
	screen.free()
	Support.cleanup(PREFIX)


static func frame_eat_unpaid(t: TestCase, root: Window) -> void:
	t.begin("QA-Shop-Eat：卖掉口粮后拿回不付 —— 菜单没有「吃」，直接调也吃不了；买回后能吃一次")
	var o := _open(root)
	var screen = o["screen"]
	var f: GameFlow = o["flow"]
	var session: ShopSession = o["session"]
	var fm := FoodModule.of(f.run)
	var food := _add(f, &"ration")
	t.check(fm != null and food != null, "有食物模块、口粮在棋盘")
	if fm == null or food == null:
		_done(o)
		return
	t.check(FoodModule.can_eat(f.run, food), "自己的口粮能吃")
	_sell(t, o, food, true)
	var wallet := f.run.wallet.balance
	t.check(f.run.board.has_item(food.uid), "未付口粮在自己棋盘")
	t.check(not FoodModule.can_eat(f.run, food), "未付：不能吃")
	var ids: Array = screen._inv.board_actions(food.uid).map(func(a): return a.id)
	t.check(not ids.has(&"eat_food") and not ids.has(&"eat"), "菜单没有吃")
	var entries := fm.entries.size()
	t.check(fm.eat(food).is_empty(), "直接调 eat：吃不了")
	t.check(not screen._inv.eat_food(food), "旧菜单回调：吃不了")
	t.eq(fm.entries.size(), entries, "没加效果")
	t.check(f.run.board.has_item(food.uid), "口粮没被拿走")
	t.eq(f.run.wallet.balance, wallet, "钱包不变")
	t.check(screen.deal(), "买回成交")
	t.check(FoodModule.can_eat(f.run, food), "买回后能吃")
	t.check(screen._inv.eat_food(food), "吃一次")
	t.eq(fm.entries.size(), entries + 1, "加上一条效果")
	screen.leave()
	t.check(not session.board.has_item(food.uid) and not f.run.board.has_item(food.uid), "离店：货架和背包都没有这份口粮")
	screen.free()
	Support.cleanup(PREFIX)


static func frame_eat_flesh_unpaid(t: TestCase, root: Window) -> void:
	t.begin("QA-Shop-Eat：拿着「啖肉吮血」，未付的鳗段不能吃（菜单、直接调都不行）；生命上限不涨")
	var o := _open(root)
	var f: GameFlow = o["flow"]
	var lv := LevelModule.of(f.run)
	var eel := _add(f, &"eel_cut")
	t.check(lv != null and eel != null, "有等级模块、鳗段在棋盘")
	if lv == null or eel == null:
		_done(o)
		return
	lv.taken[BruteRagePerk.EAT] = 1
	t.check(BruteRagePerk.can_eat(f.run, eel), "自己的鳗段能吃")
	_sell(t, o, eel, true)
	var before := float(lv.god_state.get(BruteRagePerk.FLESH_KEY, 0.0))
	t.check(not BruteRagePerk.can_eat(f.run, eel), "未付：不能吃")
	t.check(BruteRagePerk.eat(f.run, eel).is_empty(), "直接调 eat：吃不了")
	t.eq(float(lv.god_state.get(BruteRagePerk.FLESH_KEY, 0.0)), before, "生命上限没涨")
	t.check(f.run.board.has_item(eel.uid) or f.run.storage.has_item(eel.uid), "鳗段还在")
	_done(o)


static func frame_fuse_unpaid(t: TestCase, root: Window) -> void:
	t.begin("QA-Shop-Fuse：卖掉纱布后拿回不付，直接调合成服务（两种顺序）也不合；买回后合一次")
	var o := _open(root)
	var screen = o["screen"]
	var f: GameFlow = o["flow"]
	var session: ShopSession = o["session"]
	var cm := CraftingModule.of(f.run)
	var gauze := _add(f, &"bandage")
	var linen := _add(f, &"linen_bolt")
	t.check(cm != null and gauze != null and linen != null, "有合成模块、纱布和亚麻布卷")
	if cm == null or gauze == null or linen == null:
		_done(o)
		return
	_sell(t, o, gauze, true)
	var wallet := f.run.wallet.balance
	t.check(not bool(cm.fuse(gauze.uid, linen.uid)["ok"]), "纱布压亚麻：不合")
	t.check(not bool(cm.fuse(linen.uid, gauze.uid)["ok"]), "亚麻压纱布：不合")
	t.check(cm.home_of(gauze.uid) != null and cm.home_of(linen.uid) != null, "两件都没被消耗")
	t.eq(f.run.wallet.balance, wallet, "钱包不变")
	t.check(screen.deal(), "买回成交")
	var res := cm.fuse(linen.uid, gauze.uid)
	t.check(bool(res["ok"]), "买回后能合")
	t.check(cm.home_of(gauze.uid) == null and cm.home_of(linen.uid) == null, "两件各消耗一次")
	screen.leave()
	t.check(not session.board.has_item(gauze.uid), "离店：货架上没有那卷纱布")
	screen.free()
	Support.cleanup(PREFIX)


static func run_no_shop(t: TestCase) -> void:
	t.begin("QA-Shop-Use：没开店时 ShopSession.blocks 一律不拦")
	t.check(not ShopSession.blocks(null, 1), "没有一局")
	var run := RunState.new()
	t.check(not ShopSession.blocks(run, 1), "没开店")
