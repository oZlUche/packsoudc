## AREA-01 没有人的集市：正式准备页出发 → 开场一屏 → 摊子上换、直接拿 → 地图上的字和说的那一句
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")


static func frame_street(t: TestCase, root: Window) -> void:
	t.begin("AREA-01 · 准备页没有难度、画出整条街；出发先弹开场；换不够成交不亮；直接拿走后灯灭、说一句")
	var game = Setup._game(root, "empty_market_ui")
	var f: GameFlow = game.flow
	f.meta.grant_unlock(&"main:frozen_ford")
	f.meta.core_clears.append(&"frozen_ford")
	f._go(GameFlow.Screen.MAIN_MENU, {})
	f.new_run()
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"empty_market":
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	t.eq([s._pact_plate.visible, s.needs_spawn()], [false, false], "没有难度，也不用挑出生点")
	t.check(s.preview().levels > 0 and s.preview().rect_frame and s.preview().layout is LineMapLayout, "预览画出整条街")
	s.set_run_seed(7)
	t.check(S.depart(s), "出发")
	var r := f.run
	t.eq([r.chapter.id, f.screen, r.difficulty], [&"empty_market", GameFlow.Screen.EVENT, null], "先弹开场那一屏")
	f.choose_event(0)
	S.settle(f)
	t.eq(f.screen, GameFlow.Screen.MAP, "回到地图")
	var m = game.base()
	t.eq(LanternModule.of(r).marks().size(), 9, "九摊下面都有字")
	f.step_to(8)
	t.eq(f.screen, GameFlow.Screen.SHOP, "踩上摊子就开")
	var shop = game.overlay()
	t.check(shop.npc == null and not shop._pouch.visible and not shop._his_pouch.visible, "没有店主，没有钱袋")
	var key := shop.find_child("GrabKey", true, false) as Button
	t.check(key.disabled and shop._deal_btn.disabled, "什么都没动：两个键都灰")
	var goods: ItemInstance = shop._session.board.items()[0]
	shop.take(goods.uid)
	t.eq([key.disabled, shop._deal_btn.disabled, shop._session.short_side()], [false, true, &"mine"], "拿下一件：能直接拿，不能成交")
	t.check(key.tooltip_text.contains("30%"), "键上写着遇敌概率")
	t.check(shop.grab(), "直接拿走")
	S.settle(f)
	t.eq(f.screen, GameFlow.Screen.MAP, "回到地图")
	t.eq(LanternModule.of(r).take_line(), "", "那一句地图已经说了")
	t.eq(LanternModule.of(r).marks().size(), 8, "灯灭的那摊不写字")
	t.check(m.find_child("GrabKey", true, false) == null, "摊子收了")
	game.free()
	S.cleanup("empty_market_ui")
