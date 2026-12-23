## HIDDEN-03 冰下的路：正式准备页出发 → 搜完入口点 → 先看代价再下去 → 箱子二选一 → 从对岸上来 → 回营图鉴 → 第二局不搜也认得
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "ice_road"


static func frame_road(t: TestCase, root: Window) -> void:
	t.begin("HIDDEN-03 · 从准备页走到冰下：烤箱子一趟、赶紧走一趟，回营记进图鉴，下一局直接认出入口")
	for mode in ["melt", "rush"]:
		var game = Setup._game(root, PREFIX)
		game.flow.meta.grant_unlock(&"main:frozen_ford")
		game.flow.new_run()
		_trip(t, game, mode)
		game.free()
		S.cleanup(PREFIX)


static func depart(t: TestCase, game, value: int) -> RunState:
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"frozen_ford":
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.choose_difficulty(0)
	s.set_run_seed(value)
	if s.needs_spawn():
		s.pick_spawn(s.preview().entry_ids()[0])
	t.check(S.depart(s), "出发")
	S.skip_opening_pick(game.base(), game.flow.run)
	return game.flow.run


## 一直开到有这条路的一局
static func find(t: TestCase, game, from: int) -> RunState:
	for v in range(from, from + 40):
		var r := depart(t, game, v)
		if not r.ice_road.is_empty():
			print("ice seed ", v, " ", r.ice_road)
			return r
		game.flow.run.dispose()
		game.flow.new_run()
	return null


## 走到入口（途中的事都打发掉），再回到地图
static func reach(t: TestCase, game, r: RunState) -> void:
	r.player_baseline = CombatantBaseline.with_hp(100000)
	for i in 20:     # 路上的事件会把人挪走：每一步重新找路
		r = game.flow.run
		var path := LockedStore._path(r, r.travel.current_id, [r.ice_road.node], [])
		if path.size() < 2:
			break
		t.check(game.flow.step_to(path[1]), "走到 %d" % path[1])
		S.settle(game.flow)
	game.base()._drop_level_pick()
	game.base().close_rules()


## 棋子的走动和落地动画当场走完
static func still(m) -> void:
	m.close_level_pick()
	m.close_rules()
	m._view._hop.clear()
	m._view.finish_land()
	m._sync_ice_road()


static func press(m, key: String) -> void:
	var b := m.ice_road_box().find_child(key, true, false) as Button
	if not b.disabled:
		b.pressed.emit()


static func _trip(t: TestCase, game, mode: String) -> void:
	var f: GameFlow = game.flow
	var r := find(t, game, 1)
	t.not_null(r, "找到有这条路的一局")
	if r == null:
		return
	var door: int = r.ice_road.node
	var to: int = r.ice_road.to
	t.check(not r.ice_road.found and IceRoadBox.label(r, door) == "", "没搜之前没有记号")
	reach(t, game, r)
	r = f.run
	var m = game.base()
	t.eq([r.travel.current_id, r.ice_road.found, f.screen], [door, true, GameFlow.Screen.MAP], "搜完：认出入口、回到地图")
	still(m)
	m._sync_station()
	t.check(m._view.store_labels.has(door) and IceRoadBox.label(r, door, true).contains("发黑"), "地图上多一个记号，浮窗写线索")
	var chill := ChillModule.of(r)
	chill.level = 4
	m.open_ice_road()
	var ask: String = m.ice_road_box().find_child("Chill", true, false).text
	t.check(ask.contains("寒意 4 → 5 级，体力 −1") and ask.contains("体力 −2"), "下去之前写明：%s" % ask)
	press(m, "Cancel")
	t.check(m.ice_road_box() == null and not IceRoad.inside(r), "可以先不去")
	chill.level = 1
	m.open_ice_road()
	press(m, "Enter")
	t.check(IceRoad.inside(r) and m.ice_road_box() != null, "下去了，窗开着")
	press(m, "Walk")
	t.eq([r.ice_road.at, chill.level], [IceRoad.CHEST, 2], "走到箱子")
	for i in r.board.items().duplicate():
		if MetaState.keeps(i.def):
			r.board.remove(i.uid)
	if mode == "melt":
		r.board.try_add(ItemInstance.create(r.items.get_def(&"rope_coil")))
	t.check(f.save_and_quit() and f.continue_run(), "在里面存退、续玩")
	r = f.run
	m = game.base()
	still(m)
	t.check(m.ice_road_box() != null, "续玩时窗自己开着")
	if m.ice_road_box() == null:
		return
	if mode == "melt":
		press(m, "Melt_rope_coil")
		t.eq(f.screen, GameFlow.Screen.LOOT, "战利品屏")
		t.eq(String(r.pending_loot.items()[0].def.id), r.ice_road.item, "箱子里那件")
		t.eq(f.take_all_loot(), 1, "收进背包")
		S.settle(f)
		m = game.base()
		still(m)
		t.check(m.ice_road_box() != null and m.ice_road_box().find_child("Melt*", true, false) == null, "回到冰下，箱子已经开过")
	else:
		t.check((m.ice_road_box().find_child("Melt", true, false) as Button).disabled, "没材料：烤不了")
	press(m, "Walk")
	t.eq(ChillModule.of(r).level, 3 if mode == "melt" else 2, "开了箱子照升，赶紧走不升")
	press(m, "Walk")
	press(m, "Depart")
	t.eq(r.travel.current_id, to, "从对岸上来")
	t.check(r.ice_road.done and m.ice_road_box() == null and IceRoadBox.label(r, door) == "", "合上了，记号没了")
	S.settle(f)
	f.run.fail(&"abandon")
	f.resume()
	f.finish_result()
	t.check(MetaSave.read(f.items, f.meta_path).ice_road_learned, "记进存档")
	var camp = game.base()
	camp.open_shelf("codex")
	camp._codex_filter_btns.cores.pressed.emit()
	t.check(camp._journal_page.find_child("IceRoadKnowledge", true, false) != null, "图鉴有一条")
	if mode == "rush":
		return
	f.new_run()
	r = find(t, game, 40)
	t.check(r != null and r.ice_road.found and IceRoadBox.label(r, r.ice_road.node).contains("冰下的路"), "第二局一开始就认得")
