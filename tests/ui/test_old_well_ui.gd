## AREA-03 一口旧井：准备页出发 → 开场 → 井口 → 往下、装袋、装桶、拉铃、等 → 黑的那几层只有形状 → 上去看「获得」→ 回营；钟走完挑四格
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")


static func _enter(t: TestCase, root: Window, slot: String) -> Node:
	var game = Setup._game(root, slot)
	var f: GameFlow = game.flow
	f.meta.grant_unlock(&"main:tangled_wood")
	f.meta.core_clears.append(&"tangled_wood")
	f._go(GameFlow.Screen.MAIN_MENU, {})
	f.new_run()
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"old_well":
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.set_run_seed(7)
	t.check(S.depart(s), "出发")
	t.eq(f.screen, GameFlow.Screen.EVENT, "先弹开场")
	f.choose_event(0)
	f.resume()
	t.eq(f.screen, GameFlow.Screen.WELL, "井口")
	return game


static func frame_trip(t: TestCase, root: Window) -> void:
	t.begin("AREA-03 · 走一趟：双击装进布袋、放下；桶拉上去写还要几点钟；黑的那几层看不出名字；上去摆开看")
	var game = _enter(t, root, "old_well_ui")
	var f: GameFlow = game.flow
	var w: WellScreen = game.overlay()
	t.check(w.find_child("Up", true, false) == null and w.find_child("Down", true, false) != null, "井口只能往下")
	t.check(w.down(), "往下")
	w = game.overlay()
	var m := WellModule.of(f.run)
	t.check((w._ring as BaseButton).disabled, "空桶不能拉")
	var a: int = m.ground.items()[0].uid
	t.check(w.swap(m.ground, a) and m.sack.has_item(a), "双击装进布袋")
	t.check(w.swap(m.sack, a) and m.ground.has_item(a), "再双击放下")
	InventoryService.transfer_auto(m.ground, a, m.pail)
	t.check(not (w._ring as BaseButton).disabled, "桶里有东西就能拉")
	t.check(w.ring(), "拉铃")
	w = game.overlay()
	t.eq((w.find_child("PailAway", true, false) as Label).text, UiText.t("well.pail_away") % 2, "写还要两点钟")
	while m.depth() < 7:
		(game.overlay() as WellScreen).down()
	w = game.overlay()
	t.eq((w.find_child("Wet", true, false) as Control).get("cells").size(), 4, "湿了四格")
	t.check(m.ground.items().all(func(i: ItemInstance) -> bool: return Names.of_item(i) == UiText.t("well.shade")), "黑的：都叫看不清")
	var dark: ItemInstance = m.ground.items()[0]
	t.check(w.swap(m.ground, dark.uid), "看不清也能拿")
	t.eq(Names.of_item(m.sack.get_item(dark.uid)), UiText.t("well.shade"), "到了手里还是看不清")
	t.check(w.take_all() and m.ground.item_count() == 0 and (w.find_child("TakeAll", true, false) as BaseButton).disabled, "剩下的一次拿完")
	t.check(w.escape() and f.screen == GameFlow.Screen.MAP, "Esc 看地图")
	f.reopen_node()
	t.check((game.overlay() as WellScreen).up(), "上去")
	w = game.overlay()
	t.eq((w.find_child("Got", true, false) as InventoryView).inventory.item_count(), m.sent.size(), "几件都摆开")
	t.check(not w.escape(), "看完才走")
	(w.find_child("Home", true, false) as Button).pressed.emit()
	var pick := game.overlay() as SidePickScreen
	t.check(pick != null and pick.find_children("Take*", "Button", true, false).size() == 3, "走之前三件里挑一件")
	(pick.find_child("Take1", true, false) as Button).pressed.emit()
	t.not_null(pick.find_child("GiftPopup", true, false), "弹「获得」")
	(pick.find_child("GiftPopup", true, false).find_children("*", "Button", true, false).back() as Button).pressed.emit()
	t.eq([f.screen, f.result.outcome], [GameFlow.Screen.RESULT, &"extracted"], "结算：成功撤离")
	game.free()
	S.cleanup("old_well_ui")


static func frame_keep(t: TestCase, root: Window) -> void:
	t.begin("AREA-03 · 钟走完：点一下抓住，再点一下松手，抓不下的不勾")
	var game = _enter(t, root, "old_well_keep")
	var f: GameFlow = game.flow
	(game.overlay() as WellScreen).down()
	var m := WellModule.of(f.run)
	for i in 4:
		m.sack.try_add(ItemInstance.create(f.items.get_def(&"knife")))
	for i in 13:
		(game.overlay() as WellScreen).wait()
	var w: WellScreen = game.overlay()
	t.eq(m.stage, WellModule.Stage.KEEP, "挑四格")
	var uids := m.loose().map(func(i: ItemInstance) -> int: return i.uid)
	t.eq([w.pick(uids[0]), w.pick(uids[1]), w.pick(uids[2])], [true, true, false], "四格就满")
	t.eq(w._sack_view.selected.size(), 2, "勾了两件")
	t.eq(w._keep_line.text, UiText.t("well.keep") % 0, "还能抓 0 格")
	t.check(w.pick(uids[0]) and w.pick(uids[2]), "松手换一件")
	t.check(w.confirm(), "抓紧")
	w = game.overlay()
	t.eq(m.sent.size(), 2, "带上来两件")
	t.check(w.home(), "回营地")
	game.free()
	S.cleanup("old_well_keep")
