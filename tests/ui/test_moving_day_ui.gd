## AREA-02 帮人搬家：准备页出发 → 开场 → 门口的纸条 → 屋里搬上车、放回去 → 结账页挑报酬、弹「获得」→ 回营
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")


static func frame_day(t: TestCase, root: Window) -> void:
	t.begin("AREA-02 · 从准备页走到结账：双击搬上车、放回屋里叹一口气、纸条当场打勾、挑报酬弹「获得」、回营")
	var game = Setup._game(root, "moving_day_ui")
	var f: GameFlow = game.flow
	f.meta.grant_unlock(&"main:sunken_mine")
	f.meta.core_clears.append(&"sunken_mine")
	f._go(GameFlow.Screen.MAIN_MENU, {})
	f.new_run()
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"moving_day":
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.set_run_seed(7)
	t.check(S.depart(s), "出发")
	t.eq(f.screen, GameFlow.Screen.EVENT, "先弹开场")
	f.choose_event(0)
	f.resume()
	t.eq(f.screen, GameFlow.Screen.MOVING, "门口看见纸条")
	var w: MovingScreen = game.overlay()
	t.check(w.find_child("Cart", true, false) != null and w.find_child("Room", true, false) == null, "门口只有板车")
	t.eq(w._note_rows.size(), 4, "四条")
	t.check(w.leave(), "接着走")
	t.eq(f.screen, GameFlow.Screen.MAP, "回到地图")
	t.eq(MapNodeStyle.key_of(f.run.map.get_node(1)), &"search_room", "地图上写的是屋子")
	f.step_to(1)
	w = game.overlay()
	var m := MovingModule.of(f.run)
	m.notes = ["bed", "seat", "his", "nest"]
	var first: ItemInstance = m.ground().items()[0]
	t.check(w.swap(m.ground(), first.uid), "搬上车")
	t.eq([m.cart.item_count(), m.ground().item_count(), m.sighed], [1, 2, false], "车上一件、屋里两件")
	t.check(w.swap(m.cart, first.uid) and m.sighed, "放回去，屋主叹了口气")
	t.check(w._load.visible, "没装够半车，写着还差多少")
	m.cart.place(ItemInstance.create(HouseThings.def("bed")), Vector2i.ZERO)
	m.cart.place(ItemInstance.create(HouseThings.def("wardrobe")), Vector2i(4, 0))
	m.cart.place(ItemInstance.create(HouseThings.def("lamp")), Vector2i(3, 0))
	t.eq([m.load_cells(), w._load.visible, m.done_notes().size()], [15, false, 3], "装够了，三条")
	w = game.overlay()
	w.leave()
	f.step_to(0)
	w = game.overlay()
	t.check((w._note_rows["bed"] as Label).text.begins_with("✓"), "做到的打勾")
	t.check(not f.moving_go(), "没结账走不了")
	t.check(w.depart(), "出发")
	w = game.overlay()
	t.check(m.tally and w.find_child("Drawers", true, false) != null, "结账页给三件挑")
	for i in 3:
		t.check(w.pick(0), "挑第 %d 件" % (i + 1))
		var gift := w.find_child("GiftPopup", true, false)
		t.not_null(gift, "弹「获得」")
		(gift.find_children("*", "Button", true, false).back() as Button).pressed.emit()
		gift.free()
	t.check(w.find_child("GiftNone", true, false) != null, "挑完问要不要没上车的")
	w.take_gift("")
	var home := w.find_child("Home", true, false) as Button
	t.not_null(home, "可以走了")
	home.pressed.emit()
	t.eq([f.screen, f.result.outcome], [GameFlow.Screen.RESULT, &"extracted"], "结算：成功撤离")
	game.free()
	S.cleanup("moving_day_ui")
