## COLLECTOR-03 收藏家【私人商店】界面：正式开局，顶栏「角色操作」里有【私人商店】，点开进商店屏；
## 服务页列护卫 80、医生 300（满体力灰着）；雇护卫扣钱；离店回地图，按钮还在
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Acts := preload("res://tests/ui/test_role_actions_01.gd")
const PS := preload("res://core/run/roles/private_shop.gd")
const PREFIX := "collector_private_shop_ui"


static func frame_private_shop(t: TestCase, root: Window) -> void:
	t.begin("COLLECTOR-03 · 界面：角色操作格的【私人商店】→ 商店屏 → 服务页 → 雇护卫；离店回地图")
	S.cleanup(PREFIX)
	var game: Variant = Setup._game(root, PREFIX, false)
	var f: GameFlow = game.flow
	f.meta.codex["linen_bolt"] = 1
	f.meta.codex["bandage"] = 1
	var why := Acts.prepare(t, game, PS.CHARACTER)
	t.eq(why, "", "收藏家正式开局")
	if why == "":
		_check(t, game)
	game.free()
	S.cleanup(PREFIX)


static func _check(t: TestCase, game: Variant) -> void:
	var f: GameFlow = game.flow
	var r := f.run
	r.wallet.earn(500, &"test")
	var m: Variant = game.base()
	m.hud().arrange()
	var box: HBoxContainer = m.hud_part(&"role_actions")
	var key := box.find_child("PrivateShopKey", true, false) as Button
	t.check(key != null and not key.disabled, "角色操作格里有【私人商店】")
	if key == null:
		return
	t.eq(key.text, "私人商店", "按钮字")
	key.pressed.emit()
	t.eq(f.screen, GameFlow.Screen.SHOP, "点开进了商店屏")
	var shop: Variant = load("res://ui/game/shop_screen.gd").new()     # 屏幕切换要等帧：照 227 的做法直接开一张商店屏
	shop.flow = f
	shop.font = UiPalette.cjk_font()
	game.add_child(shop)
	shop.open(f.last_payload)
	var frame: Control = shop._overlay_frame
	var room: float = shop.size.y - HudHost.bar_height_in(shop.get_tree()) - shop._overlay_frame.outset_top()
	t.check(shop.size.y > 0.0 and frame.get_combined_minimum_size().y <= room, "八行棋盘：整块面板放得进屏幕（高 %.0f / 能放 %.0f），【成交】不掉出去" % [
		frame.get_combined_minimum_size().y, room])
	t.check(shop.refresh_key() != null, "有刷新键（不限次数）")
	var services := shop.find_child("ServicesKey", true, false) as Button
	t.check(services != null, "有服务键")
	if services == null:
		return
	t.check(shop.open_services(), "服务页开了")
	var page: Control = shop.services_page()
	var escort := page.find_child("Service_escort", true, false) as Button
	var doctor := page.find_child("Service_doctor", true, false) as Button
	t.check(escort != null and not escort.disabled, "护卫能雇")
	t.check(doctor != null and doctor.disabled, "满体力：医生灰着")
	var bal := r.wallet.balance
	if escort != null:
		escort.pressed.emit()
	t.eq(bal - r.wallet.balance, 80, "雇护卫扣 80")
	t.check(PS.escort_booked(r), "护卫雇好了")
	t.eq(shop.services_page(), null, "买完服务页收起")
	_picks(t, r, shop)
	shop.queue_free()
	r.events.current_shop.leave()
	t.eq(f.screen, GameFlow.Screen.MAP, "离店回地图")
	m = game.base()
	m.refresh()
	box = m.hud_part(&"role_actions")
	t.check(box.find_child("PrivateShopKey", true, false) != null, "按钮还在")


## COLLECTOR-04：运输列得出东西；情报的小地图点中才扣钱；拍卖会点进去不直接扣钱，请来三件；借包弹「获得」
static func _picks(t: TestCase, r: RunState, shop: Variant) -> void:
	r.wallet.earn(5000, &"test")
	var ore := ItemInstance.create(r.items.get_def(&"copper_ore"))
	r.storage.insert(ore)
	shop.open_services()
	var names: Array = []
	for id in ["escort", "doctor", "courier", "rental", "intel", "clear", "auction"]:
		names.append(shop.services_page().find_child("Service_" + id, true, false) != null)
	t.eq(names, [true, true, true, true, true, true, true], "七项都在")
	t.check((shop.services_page().find_child("Service_clear", true, false) as Button).disabled, "地图上：清场灰着")
	var bal := r.wallet.balance
	(shop.services_page().find_child("Service_auction", true, false) as Button).pressed.emit()
	t.eq(r.wallet.balance, bal, "点进拍卖会：还没扣钱")
	(shop.services_page().find_child("AuctionHold", true, false) as Button).pressed.emit()
	t.eq(bal - r.wallet.balance, 500, "请货扣 500")
	t.check(shop.services_page().find_child("Lot_2", true, false) != null, "三件摆出来了")
	shop.close_services()
	shop.open_pick(&"courier")
	var send := shop.services_page().find_child("Pick_%d" % ore.uid, true, false) as Button
	t.check(send != null and not send.disabled, "矿石能送")
	if send != null:
		send.pressed.emit()
	t.check(not r.storage.has_item(ore.uid), "送走了")
	t.eq(shop.services_page(), null, "小页收起")
	shop.open_pick(&"intel")
	var view := shop.services_page().find_child("IntelMap", true, false) as MapView
	t.check(view != null and not view.pick_ids.is_empty(), "小地图上有能打听的点")
	if view != null and not view.pick_ids.is_empty():
		bal = r.wallet.balance
		view.node_pressed.emit(r.travel.current_id, MOUSE_BUTTON_LEFT, false)
		t.eq(r.wallet.balance, bal, "点别的点不扣钱")
		var id := int(view.pick_ids.keys()[0])
		view.node_pressed.emit(id, MOUSE_BUTTON_LEFT, false)
		t.eq(bal - r.wallet.balance, 100, "点中扣 100")
		t.check(preload("res://core/run/roles/private_services.gd").tip_labels(r).has(id), "图上记着那一件")
	shop.open_services()
	(shop.services_page().find_child("Service_rental", true, false) as Button).pressed.emit()
	t.check(shop.services_page() != null and shop.services_page().name == "GiftPopup", "借包弹「获得」")
	shop.close_services()
