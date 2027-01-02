## 商店按钮换纸卷（UI替换美术，作者 17:39 定丙）：离开 = 普通纸卷键（宽按字撑，最窄 116）；290：刷新、收起、回购删了，「成交」站在天秤座上。
## 作者 2026-10-27 17:13：随身是一块小框（每种一格、带图标、挂价签）；290 起点一格放上秤、成交才卖掉
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "shop_keys"
const NOWHERE := "res://tests/fixtures/__no_such_art__/"


static func _open(root: Window, refreshes: int = 0) -> Dictionary:
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX)
	f.begin(c.chapter, NodeScreens._kit(c), 1)
	f.run.wallet.earn(1000, &"test")
	var econ: EconomyRules = (load(ContentPaths.asset_file("economy_rules", "standard")) as EconomyRules).duplicate()
	econ.belt_picks = 2
	var node := MapNode.new()
	node.content_seed = 17
	f.run.events.economy = econ
	f.run.events._open_shop(node)
	var session := f.run.events.current_shop
	session.belt_grant = func(_sid: StringName, n: int) -> int: return n
	session.refreshes = refreshes
	var screen = load("res://ui/game/shop_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	root.add_child(screen)
	screen.open({"node": node, "session": session})
	return {"screen": screen, "session": session}


static func flow_wallet(screen) -> Wallet:
	return screen.flow.run.wallet


static func frame_scroll_keys(t: TestCase, root: Window) -> void:
	t.begin("商店纸卷键（290）：成交站在秤座上、空桌灰；离开是右上角 ×；随身格带图标和价签，点了上秤描金、成交后压戳；两只钱袋点得着")
	var o := _open(root)
	var screen = o["screen"]
	var session: ShopSession = o["session"]
	var deal: Button = screen.deal_key()
	t.check(deal is ScrollKey, "成交是纸卷键")
	t.eq(deal.text, "成交", "字写「成交」")
	t.check(deal.get_parent() == screen.scale_widget(), "站在天秤上")
	t.check(deal.disabled, "空桌：成交灰")
	t.eq(screen.find_children("*", "Button", true, false).filter(func(b): return (b as Button).text == UiText.t("shop.leave")).size(), 0, "作者 12-05：右下角的「离开」删了")
	var close: Button = screen.close_key
	t.not_null(close, "右上角一颗关闭键")
	if close != null:
		t.check(close.get_parent() == screen.overlay_frame().slots, "关闭键在帐篷标题条右头的槽里")
		t.eq(close.custom_minimum_size, Vector2(GameScreen.CLOSE_SIDE, GameScreen.CLOSE_SIDE), "叉形键")
		t.check(close.tooltip_text != "", "有说明")
	t.check(screen.find_children("*", "Button", true, false).all(func(b): return (b as Button).text not in ["刷新", "收起", "回购"]), "刷新、收起、回购都没了")
	for p: CoinPouch in screen.pouches():
		t.check(not p.clickable, "457：钱袋只显示，点不着（差价自动补）")
	var belt: Array = screen._belt_btns
	t.check(belt.size() > 0, "有随身格")
	if belt.is_empty():
		screen.free()
		Support.cleanup(PREFIX)
		return
	var b0: Control = belt[0]
	var def := BeltSkillDef.find(StringName(String(session.belt_offers[0]["id"])))
	t.check("sold" in b0 and "def" in b0, "随身格是 BeltTile")
	t.eq(b0.def, def, "格里是这件随身技能")
	t.not_null(b0._icon, "画定稿图标")
	var tag := screen._belt_row.get_child(0).get_node_or_null("BeltPrice0") as PriceTag
	t.not_null(tag, "格下挂价签")
	if tag != null:
		t.eq(tag.coin, int(session.belt_offers[0]["price"]), "价签写价钱")
		t.check(not tag.sold, "没卖：不压戳")
	t.check(screen._clear_btn.visible and screen._clear_btn.disabled, "空台撤回键置灰")
	t.eq(screen.toggle_belt(0), "", "点一下：上秤")
	t.check(screen._clear_btn.visible and not screen._clear_btn.disabled, "单件随身也能撤回")
	screen._clear_btn.pressed.emit()
	t.check(session.table_empty() and session.my_coins == 0 and not b0.sold, "撤回随身后清空补差，商品未售")
	t.eq(screen.toggle_belt(0), "", "撤回后还能再次上秤")
	t.check(b0.on_table and not b0.sold, "上秤：描金")
	t.eq(screen.scale_widget().left, int(session.belt_offers[0]["price"]), "左盘写它的价")
	t.eq(session.my_coins, int(session.belt_offers[0]["price"]), "457：自己的钱自动补上差价")
	t.eq(screen.scale_widget().right_coins, session.my_coins, "右盘画上钱")
	t.check(not deal.disabled, "够了：成交亮")
	t.eq(deal.self_modulate, Color.WHITE, "不缺钱：成交不染红")
	t.check(screen.deal(), "成交")
	b0 = screen._belt_btns[0]
	tag = screen._belt_row.get_child(0).get_node_or_null("BeltPrice0") as PriceTag
	t.check(b0.sold and not b0.on_table, "卖掉了：格变灰")
	t.check(tag != null and tag.sold, "卖掉了：价签压已售")
	UiText.lang = "en"
	t.eq(UiText.t("shop.deal"), "Deal", "英文：Deal")
	UiText.lang = "zh"
	screen.free()
	Support.cleanup(PREFIX)


static func frame_scroll_keys_fallback(t: TestCase, root: Window) -> void:
	t.begin("商店纸卷键缺图：退回平板按钮；天秤画铜色占位；随身格卖掉写「已售」")
	var keep := UiTheme.asset_root
	UiTheme.asset_root = NOWHERE
	var o := _open(root)
	var screen = o["screen"]
	t.not_null(screen.scale_widget(), "天秤照画（占位）")
	if not screen._belt_btns.is_empty():
		screen.toggle_belt(0)
		screen.deal()
		var tag := screen._belt_row.get_child(0).get_node_or_null("BeltPrice0") as PriceTag
		t.check(screen._belt_btns[0].sold and tag != null and tag.sold, "随身格卖掉：格变灰、价签写「已售」")
	screen.free()
	UiTheme.asset_root = keep
	Support.cleanup(PREFIX)


## 277 第 4 条「回购」290 起自然成立：这次卖给他的挂你拿到的价，拿回来原价；离开就按正常售价
static func frame_buyback(t: TestCase, root: Window) -> void:
	t.begin("277 / 290 · 回购：卖给他的这次进店挂你拿到的价；拿回来钱回到卖之前；离开清掉")
	var o := _open(root)
	var screen = o["screen"]
	var session: ShopSession = o["session"]
	var run: RunState = screen.flow.run
	var inst: ItemInstance = null
	for it in run.board.items():
		var ii := it as ItemInstance
		if session.refuse_reason(ii) == "" and not ii.def.is_bag:
			inst = ii
			break
	t.not_null(inst, "棋盘上有一件能卖的")
	if inst == null:
		screen.queue_free()
		Support.cleanup(PREFIX)
		return
	var before := run.wallet.balance
	t.check(screen.offer(inst.uid), "放上他的棋盘")
	t.check(screen.pending(inst.uid), "染待成交色")
	var gain := session.right_total()
	t.eq(screen.scale_widget().plate, UiText.t("shop.net_receive") + CoinShort.coin(gain), "显示应收净额")
	t.check(gain > 0, "右盘写收购价")
	t.check(screen.deal(), "成交")
	t.eq(run.wallet.balance, before + gain, "进账")
	t.check(not screen.pending(inst.uid), "色褪了")
	t.eq(session.tag_price(session.board.get_item(inst.uid)), gain, "挂你拿到的价")
	t.check(screen.take(inst.uid), "拿回来")
	t.eq(session.left_total(), gain, "左盘 = 原价")
	t.check(screen.deal(), "成交")
	t.eq(run.wallet.balance, before, "原价买回：钱回到卖之前")
	t.eq(run.trades.size(), 2, "卖出、回购各记一笔")
	t.eq(run.trades.front().sold, [inst.uid], "卖出原件")
	t.eq(run.trades.back().bought, [inst.uid], "买回同一件")
	t.check(run.board.has_item(inst.uid) or run.storage.has_item(inst.uid), "那件回来了（包里或地上）")
	screen.offer(inst.uid)
	screen.deal()
	session.leave()
	t.check(session.resale.is_empty(), "离开商店：清掉")
	screen.queue_free()
	Support.cleanup(PREFIX)


## UI设计 11-07 核 v5.39：头像不被随身格撑成横椭圆；包里放不下的货落在自己这边（天秤右边）
static func frame_badge_and_ground(t: TestCase, root: Window) -> void:
	t.begin("290 · 店主头像保持原宽；买下放不下的货落在天秤右边的地上")
	var o := _open(root)
	var screen = o["screen"]
	var session: ShopSession = o["session"]
	if screen.npc != null:
		t.eq(screen.npc.size_flags_horizontal, Control.SIZE_SHRINK_BEGIN, "头像不横向撑满")
	var run: RunState = screen.flow.run
	var keep := run.board
	var full := GridInventory.new(Vector2i(1, 1), 1, false)     # 包里一格都放不下
	run.board = full
	screen.size = Vector2(1920, 1200)
	for _i in 3:
		screen.notification(Container.NOTIFICATION_SORT_CHILDREN)
	var ware := session.board.items()[0] as ItemInstance
	var spot: Vector2 = screen._ground_spot(ware)
	t.check(ItemStash.has_spot_value(spot), "算得出落点")
	if ItemStash.has_spot_value(spot):
		var vp: Vector2 = screen.get_viewport_rect().size
		t.check(spot.x * vp.x >= screen.scale_widget().get_global_rect().end.x - 0.5, "落点在天秤右边（%.0f）" % (spot.x * vp.x))
	run.board = keep
	screen.free()
	Support.cleanup(PREFIX)


## 290 天秤定稿 A 铜天平（作者 11-07 18:37 挑定）：版式读 json，有图不画底牌，差额牌的字缩到放得下；缺图退回占位版式
static func frame_scale_art(t: TestCase, root: Window) -> void:
	t.begin("290 · 天秤定稿：五张图和版式都在；差额牌的字中英文大号字都放得下")
	var lay := ShopScale.layout()
	t.eq(BalanceScale._v(lay["pivot"]), Vector2(210, 36), "版式读定稿 json")
	for p in ["base", "beam", "pan_left", "pan_right", "coin"]:
		t.not_null(UiTheme.art_cached(ShopScale.ART + p), "有图 scale_%s" % p)
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	var f := UiPalette.cjk_font_bold()
	var status := BalanceScale._rect(lay["controls"]["status"])
	var max_w := status.size.x - 12.0
	for tier in [&"medium", &"large"]:
		UiTheme.set_text_size(tier)
		for lang in ["zh", "en"]:
			UiText.lang = lang
			for key in ["shop.gap_short", "shop.gap_even", "shop.gap_change", "shop.gap_cant_pay", "shop.net_pay", "shop.net_receive", "shop.merchant_short", "shop.net_even"]:
				var words := UiText.t(key)
				var num := "" if key in ["shop.gap_even", "shop.net_even"] else "1000"
				var fs := ShopScale.fit_size(f, words, num, UiTheme.sz(ShopScale.PLATE_FONT), max_w)
				t.check(fs >= ShopScale.MIN_FONT + 1 and ShopScale.coin_text_width(f, words, num, fs) <= max_w,
					"%s / %s：「%s」%d 号放得下" % [tier, lang, words, fs])
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	var o := _open(root)
	var screen = o["screen"]
	var scale: ShopScale = screen.scale_widget()
	scale.size = scale.custom_minimum_size
	t.eq(scale.custom_minimum_size, Vector2(420, 204), "天秤 420 × 204")
	screen.free()
	Support.cleanup(PREFIX)
	var keep := UiTheme.asset_root
	UiTheme.asset_root = NOWHERE
	t.eq(BalanceScale._v(ShopScale.layout()["pivot"]), Vector2(210, 28), "缺图：退回占位版式")
	UiTheme.asset_root = keep


static func frame_net_and_clear(t: TestCase, root: Window) -> void:
	t.begin("商店 · 单买净额、常驻撤回键与余额")
	var o := _open(root, 1)
	var screen = o["screen"]
	var session: ShopSession = o["session"]
	var balance := flow_wallet(screen).balance
	var stock := session.board.items()
	var a: ItemInstance = stock[0]
	var b: ItemInstance = stock[1]
	t.check(screen.take(a.uid), "拿第一件")
	t.eq(screen.scale_widget().plate, UiText.t("shop.net_pay") + CoinShort.coin(session.goods_left()), "显示应付净额")
	t.check(screen._clear_btn.visible and not screen._clear_btn.disabled, "单件也能全部撤回")
	t.check(screen.take(b.uid), "拿第二件")
	t.check(screen._clear_btn.visible and not screen._clear_btn.disabled, "多件也能全部撤回")
	screen._clear_btn.pressed.emit()
	t.check(session.table_empty() and session.active, "撤回后仍在店内")
	t.check(screen._clear_btn.visible and screen._clear_btn.disabled, "撤回后按键常驻置灰")
	t.check(session.board.has_item(a.uid) and session.board.has_item(b.uid), "两件归还商店")
	t.eq(flow_wallet(screen).balance, balance, "未扣款")
	screen.free()
	Support.cleanup(PREFIX)


## 309（v5.85 体验 E05）：头一回进店说一句怎么买，第二回不说。457：钱不够时「成交」变红按不下、店主说一句
static func frame_first_visit_hint(t: TestCase, root: Window) -> void:
	t.begin("309 · 商店首访提示只说一次；457 钱不够：成交变红、店主说一句（换一方才再说）")
	var o := _open(root)
	var screen = o["screen"]
	var session: ShopSession = o["session"]
	t.eq(screen.notice_layer().current_text(), UiText.t("shop.first_visit"), "头一回进店：说怎么买")
	t.check(screen.flow.meta.coach_seen.has(screen.VISIT_HINT_SEEN), "记在局外")
	var hint := UiText.t("shop.first_visit")
	screen.notice_layer().step(10.0)
	t.check(screen.notice_layer().lines().has(hint), "313：过了 10 秒还挂着（普通告示 3 秒就收）")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	screen._input(press)
	t.check(not screen.notice_layer().lines().has(hint), "313：在店里头一回按下鼠标就收")
	var f = screen.flow
	screen.free()
	var again = load("res://ui/game/shop_screen.gd").new()
	again.flow = f
	again.font = UiPalette.cjk_font()
	root.add_child(again)
	again.open({"node": session.node, "session": session})
	t.check(not again._first_visit_hint() and f.meta.coach_seen.count(screen_seen_id()) == 1, "第二回不说")
	t.eq(again.toggle_belt(0), "", "随身一格上秤")
	var price := int(session.belt_offers[0]["price"])
	var w := flow_wallet(again)
	w.spend(w.balance - (price - 1), &"test")
	session.sync()     # 屏是等下一帧再重算，测试直接叫
	var key: Button = again.deal_key()
	t.eq(session.my_coins, price - 1, "钱不够：能放的全放上")
	t.eq(again.scale_widget().plate, UiText.t("shop.gap_short") + CoinShort.coin(1), "差额牌：还差 1")
	t.check(key.disabled, "成交按不下")
	t.eq(key.self_modulate, again.SHORT_TINT, "成交变红")
	var shop_npc: NpcBadge = again.npc
	if shop_npc != null:
		t.check(shop_npc.is_open() and String(shop_npc.last.get("remark", "")).begins_with("short_mine"), "店主说一句「你的钱不够」")
		shop_npc.close()
		session.sync()
		t.check(not shop_npc.is_open(), "同一种不够：不再说")
	w.earn(1, &"test")
	session.sync()
	t.check(not key.disabled and key.self_modulate == Color.WHITE, "钱够了：成交亮、不红")
	again.free()
	Support.cleanup(PREFIX)


static func screen_seen_id() -> String:
	return (load("res://ui/game/shop_screen.gd") as GDScript).get_script_constant_map()["VISIT_HINT_SEEN"]


static func frame_refresh_key(t: TestCase, root: Window) -> void:
	t.begin("319 · 换一批货：没科技没有这把键；有科技是币座键、写价钱、悬停说明；换完一次置灰")
	var o := _open(root)
	t.eq(o["screen"].refresh_key(), null, "没科技：没有换货键")
	(o["screen"] as Node).free()
	Support.cleanup(PREFIX)
	o = _open(root, 1)
	var screen = o["screen"]
	var session: ShopSession = o["session"]
	var key: Button = screen.refresh_key()
	t.check(key is ScrollKey and key.coin, "币座键")
	t.check(key.tooltip_text != "", "悬停有说明")
	t.check(not key.disabled, "能换")
	var cash := flow_wallet(screen).balance
	t.check(screen.restock(), "换了")
	t.eq(flow_wallet(screen).balance, cash - session.refresh_price(), "扣了钱")
	t.check(key.disabled, "换过了置灰")
	t.check(not screen.restock(), "再按不换")
	screen.free()
	Support.cleanup(PREFIX)
