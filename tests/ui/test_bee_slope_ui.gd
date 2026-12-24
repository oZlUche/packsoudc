## AREA-04 蜂坡：准备页出发 → 开场 → 走到箱前 → 掀蜂脾、拿东西、放回、冒烟、盖上 → 坡下摆开看 → 回营；蜂全飞出来换一页
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")


static func _enter(t: TestCase, root: Window, slot: String) -> Node:
	var game = Setup._game(root, slot)
	var f: GameFlow = game.flow
	f.meta.grant_unlock(&"main:thunder_ridge")
	f.meta.core_clears.append(&"thunder_ridge")
	f._go(GameFlow.Screen.MAIN_MENU, {})
	f.new_run()
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"bee_slope":
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.set_run_seed(7)
	t.check(S.depart(s), "出发")
	t.eq(f.screen, GameFlow.Screen.EVENT, "先弹开场")
	f.choose_event(0)
	f.resume()
	f.run.board.try_add(ItemInstance.create(f.items.get_def(&"bag_leather")))
	return game


static func _walk(f: GameFlow, to: int) -> void:
	var metric := MapMetric.new(f.run.map)
	while f.run.travel.current_id != to:
		if f.screen == GameFlow.Screen.BEES:
			f.bee_close()
		var next := -1
		for id: int in f.run.map.neighbors(f.run.travel.current_id):
			if next < 0 or metric.steps(id, to) < metric.steps(next, to):
				next = id
		if not f.step_to(next):
			return


static func frame_trip(t: TestCase, root: Window) -> void:
	t.begin("AREA-04 · 走一趟：压着的拿不走；双击蜂脾放到盖上、再双击放回；露全了双击装包；烟、盖上；坡下摆开看")
	var game = _enter(t, root, "bee_slope_ui")
	var f: GameFlow = game.flow
	_walk(f, 1)
	var m := BeeModule.of(f.run)
	var w: BeeScreen = game.overlay()
	var h := m.hive()
	t.check(w._puff.disabled, "火气 0，烟是灰的")
	t.check(not w._paper.visible, "没有纸")
	t.check(not w.take(h.best), "压着的拿不走")
	t.check(not w._drag.grab_filter.call(h.items.get_item(h.best), h.items), "拖也拖不动")
	var comb: int = h.combs.items()[0].uid
	t.check(w.move_comb(comb) and h.lid.has_item(comb), "放到盖上")
	t.eq([m.fire, w._puff.disabled], [1, false], "火气 1，能冒烟了")
	t.check(w.move_comb(comb) and h.combs.has_item(comb), "放回箱里")
	t.eq(m.fire, 0, "退了")
	t.check(not w._may_drop(h.combs.get_item(comb), f.run.board), "蜂脾不进背包")
	t.check(not w._may_drop(f.run.board.items()[0], h.items), "背包里的不进箱")
	for over: ItemInstance in h.over_of(h.items.get_item(h.best)):
		w.move_comb(over.uid)
	var id := h.items.get_item(h.best).def.id
	t.check(w.take(h.best), "露全了就拿走")
	t.eq(m.taken, [id] as Array[StringName], "装了包")
	t.check(w.puff() and m.smoke == 1, "冒烟")
	t.check(w.shut() and f.screen == GameFlow.Screen.MAP, "盖上回地图")
	_walk(f, 7)
	w = game.overlay()
	h = m.hive()
	for over: ItemInstance in h.over_of(h.items.get_item(h.best)):
		w.move_comb(over.uid)
	t.check(w._paper.visible and m.signed != "" and w._paper.text.contains(m.signed), "第七箱露出那张纸：%s" % w._paper.text)
	t.check(w.escape() and f.screen == GameFlow.Screen.MAP, "Esc 看地图")
	_walk(f, 0)
	w = game.overlay()
	t.check(w.find_child("Got", true, false) != null, "摆开看")
	(w.find_child("Home", true, false) as BaseButton).pressed.emit()
	t.eq([f.screen, f.result.outcome], [GameFlow.Screen.RESULT, &"extracted"], "结算：成功撤离")
	game.free()
	S.cleanup("bee_slope_ui")


static func frame_flee(t: TestCase, root: Window) -> void:
	t.begin("AREA-04 · 蜂全飞出来：换成跑下坡那一页，只剩回营地")
	var game = _enter(t, root, "bee_slope_flee")
	var f: GameFlow = game.flow
	_walk(f, 1)
	var m := BeeModule.of(f.run)
	m.fire = 9
	(game.overlay() as BeeScreen).move_comb(m.hive().combs.items()[0].uid)
	var w: BeeScreen = game.overlay()
	t.eq(m.stage, BeeModule.Stage.FLED, "跑了")
	t.check(w.find_child("Fled", true, false) != null and w.find_child("Got", true, false) == null, "什么也没拿到就不摆")
	t.check(not w.escape(), "收不起来")
	t.check(w.home(), "回营地")
	t.eq(f.result.outcome, &"extracted", "算撤离")
	game.free()
	S.cleanup("bee_slope_flee")
