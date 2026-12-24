## COLLECTOR-06 私人商店的投资栏与进货选择：没拿牌不出现；货色对照、累计投入、付一次钱升一级；进货一下换一类
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Acts := preload("res://tests/ui/test_role_actions_01.gd")
const I := preload("res://core/run/roles/collector_invest.gd")
const PREFIX := "collector_invest_ui"


static func frame_invest(t: TestCase, root: Window) -> void:
	t.begin("COLLECTOR-06 · 界面：投资栏与进货选择")
	S.cleanup(PREFIX)
	var game: Variant = Setup._game(root, PREFIX, false)
	var f: GameFlow = game.flow
	f.meta.codex["linen_bolt"] = 1
	f.meta.codex["bandage"] = 1
	var why := Acts.prepare(t, game, &"collector")
	t.eq(why, "", "收藏家正式开局")
	if why == "":
		_check(t, game)
	game.free()
	S.cleanup(PREFIX)


static func _shop(game: Variant) -> Variant:
	var shop: Variant = load("res://ui/game/shop_screen.gd").new()
	shop.flow = game.flow
	shop.font = UiPalette.cjk_font()
	game.add_child(shop)
	shop.open(game.flow.last_payload)
	return shop


static func _check(t: TestCase, game: Variant) -> void:
	var f: GameFlow = game.flow
	var r := f.run
	r.wallet.balance = 20000
	t.eq(f.open_private_shop(), "", "叫店")
	var shop: Variant = _shop(game)
	t.check(shop.find_child("InvestKey", true, false) == null and shop.find_child("OrderKey", true, false) == null, "没拿牌：两个键都没有")
	t.check(not shop.open_invest(), "投资栏打不开")
	shop.free()
	for id: StringName in [I.INVEST, I.DIVIDEND, I.ORDER]:
		LevelModule.of(r).taken[String(id)] = 1
	shop = _shop(game)
	var key := shop.find_child("InvestKey", true, false) as Button
	var order := shop.find_child("OrderKey", true, false) as Button
	t.check(key != null and order != null, "拿了牌：两个键都在")
	if key == null or order == null:
		return
	t.eq(order.text, "进货：不限", "默认不限")
	order.pressed.emit()
	t.eq([order.text, I.order_kind(r)], ["进货：武器", "weapon"], "换成武器，记在这一趟里")
	key.pressed.emit()
	var page: Control = shop.services_page()
	var texts := page.find_child("InvestTable", true, false).get_children().map(func(l: Node) -> String: return (l as Label).text)
	t.eq(texts.slice(7, 14), ["Ⅰ 随行摊", "40", "30", "20", "8", "2", "0"], "现在的货色")
	t.eq(texts.slice(14), ["Ⅱ 铺面", "30", "30", "25", "12", "3", "0"], "投下去的货色")
	var pay := page.find_child("InvestPay", true, false) as Button
	pay.pressed.emit()
	t.eq([r.wallet.balance, I.level(r)], [19500, 1], "付 500，升到 Ⅱ 级")
	page = shop.services_page()
	t.check(page != null and (page.find_child("InvestLine", true, false) as Label).text == "累计投入 500 金 · 头一次到一处分红 3 金", "留在这一页，写累计与分红")
	r.wallet.balance = 100
	shop.close_services()
	shop.open_invest()
	t.check((shop.services_page().find_child("InvestPay", true, false) as Button).disabled, "钱不够：灰着")
	var room: float = shop.size.y - HudHost.bar_height_in(shop.get_tree()) - shop._overlay_frame.outset_top()
	t.check((shop._overlay_frame as Control).get_combined_minimum_size().y <= room, "多了两个键，整块面板还放得进屏幕")
	shop.free()
	r.events.current_shop.leave()
