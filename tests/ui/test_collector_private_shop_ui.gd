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
	shop.queue_free()
	r.events.current_shop.leave()
	t.eq(f.screen, GameFlow.Screen.MAP, "离店回地图")
	m = game.base()
	m.refresh()
	box = m.hud_part(&"role_actions")
	t.check(box.find_child("PrivateShopKey", true, false) != null, "按钮还在")
