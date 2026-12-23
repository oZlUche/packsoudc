## HIDDEN-04 老班房：正式准备页出发 → 搜完入口点 → 进班房 → 装车推走 / 工具柜 → 出口 → 回营图鉴 → 第二局不搜也认得
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "bunkhouse"


static func frame_bunkhouse(t: TestCase, root: Window) -> void:
	t.begin("HIDDEN-04 · 从准备页走到班房：矿车一趟、工具柜一趟，回营记进图鉴，下一局直接认出入口")
	for mode in ["cart", "tools"]:
		var game = Setup._game(root, PREFIX)
		game.flow.meta.grant_unlock(&"main:sunken_mine")
		game.flow.new_run()
		_trip(t, game, mode)
		game.free()
		S.cleanup(PREFIX)


static func depart(t: TestCase, game, value: int) -> RunState:
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"sunken_mine":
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


## 一直开到有班房的一局
static func find(t: TestCase, game, from: int) -> RunState:
	for v in range(from, from + 40):
		var r := depart(t, game, v)
		if not r.bunkhouse.is_empty():
			print("bunk seed ", v, " ", r.bunkhouse)
			return r
		game.flow.run.dispose()
		game.flow.new_run()
	return null


## 走到入口（途中的事都打发掉），再回到地图
static func reach(t: TestCase, game, r: RunState) -> void:
	r.player_baseline = CombatantBaseline.with_hp(100000)
	for i in 20:     # 路上的事件会把人挪走：每一步重新找路
		r = game.flow.run
		var path := LockedStore._path(r, r.travel.current_id, [r.bunkhouse.node], [])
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
	m._sync_bunkhouse()


static func press(m, key: String) -> void:
	var b := m.bunkhouse_box().find_child(key, true, false) as Button
	if not b.disabled:
		b.pressed.emit()


static func _trip(t: TestCase, game, mode: String) -> void:
	var f: GameFlow = game.flow
	var r := find(t, game, 1)
	t.not_null(r, "找到有班房的一局")
	if r == null:
		return
	var door: int = r.bunkhouse.node
	t.check(not r.bunkhouse.found and BunkhouseBox.label(r, door) == "", "没搜之前没有记号")
	reach(t, game, r)
	r = f.run
	var m = game.base()
	t.eq([r.travel.current_id, r.bunkhouse.found, f.screen], [door, true, GameFlow.Screen.MAP], "搜完：认出入口、回到地图")
	still(m)
	m._sync_station()
	t.check(m._view.store_labels.has(door) and BunkhouseBox.label(r, door, true).contains("挂钩"), "地图上多一个记号，浮窗写线索")
	t.check(m.bunkhouse_do(&"enter") and m.bunkhouse_box() != null, "进去，窗开着")
	press(m, "Spot1")
	var side := "Spot2" if mode == "cart" else "Spot3"
	press(m, side)
	t.check(f.save_and_quit() and f.continue_run(), "在里面存退、续玩")
	r = f.run
	m = game.base()
	still(m)
	t.check(m.bunkhouse_box() != null, "续玩时窗自己开着")
	if m.bunkhouse_box() == null:
		return
	if mode == "cart":
		m = _cart(t, game)
		r = f.run
	else:
		var want: String = r.bunkhouse.items[2]
		press(m, "Take2")
		t.eq([f.screen, String(r.pending_loot.items()[0].def.id)], [GameFlow.Screen.LOOT, want], "战利品屏，就是挑的那件")
		t.eq(f.take_all_loot(), 1, "收进背包")
		S.settle(f)
		m = game.base()
		still(m)
	press(m, "Spot1")
	t.check((m.bunkhouse_box().find_child("Spot3" if mode == "cart" else "Spot2", true, false) as Button).disabled, "另一边锁着")
	press(m, side)
	press(m, "Spot4")
	var to := Bunkhouse.exit_node(r)
	press(m, "Depart")
	t.eq(r.travel.current_id, to if to >= 0 else door, "从出口回到大图")
	t.check(r.bunkhouse.done and m.bunkhouse_box() == null and BunkhouseBox.label(r, door) == "", "合上了，记号没了")
	S.settle(f)
	f.run.fail(&"abandon")
	f.resume()
	f.finish_result()
	t.check(MetaSave.read(f.items, f.meta_path).bunkhouse_learned, "记进存档")
	var camp = game.base()
	camp.open_shelf("codex")
	camp._codex_filter_btns.cores.pressed.emit()
	t.check(camp._journal_page.find_child("BunkhouseKnowledge", true, false) != null, "图鉴有一条")
	if mode == "tools":
		return
	f.new_run()
	r = find(t, game, 40)
	t.check(r != null and r.bunkhouse.found and BunkhouseBox.label(r, r.bunkhouse.node).contains("老班房"), "第二局一开始就认得")


## 装车屏：放、拒收、取回、收起、推走。返回回到的地图屏
static func _cart(t: TestCase, game) -> Variant:
	var f: GameFlow = game.flow
	var r := f.run
	for i in r.board.items().duplicate():
		if MetaState.keeps(i.def):
			r.board.remove(i.uid)
	var ore := ItemInstance.create(r.items.get_def(&"iron_ore"))
	var rope := ItemInstance.create(r.items.get_def(&"rope_coil"))
	var tower := ItemInstance.create(r.items.get_def(&"tower_shield"))
	r.board.try_add(ore)
	r.board.try_add(rope)
	r.storage.insert(tower)
	var target: int = Bunkhouse.cart_target(r).node
	press(game.base(), "Load")
	t.eq(f.screen, GameFlow.Screen.CART, "装车屏开了")
	var s: CartScreen = game._overlay
	t.check((s.find_child("Push", true, false) as Button).disabled, "空车推不了")
	t.check((s.find_child("Where", true, false) as Label).text.contains("免费撤离点"), "写着送到哪")
	s._inv.quick_move(s._inv.board_view, ore.uid)
	s._inv.quick_move(s._inv.board_view, rope.uid)
	t.eq(r.cart.bed.item_count(), 2, "双击放进车斗")
	t.check(s.why_text(tower).contains("太大"), "塔盾：%s" % s.why_text(tower))
	t.check(s.take_back(rope.uid) and r.board.has_item(rope.uid), "拿得回来")
	s.to_map()
	t.check(f.screen == GameFlow.Screen.MAP and r.cart == null and r.board.has_item(ore.uid), "收起：退回背包")
	still(game.base())
	press(game.base(), "Load")
	s = game._overlay
	s._inv.quick_move(s._inv.board_view, ore.uid)
	t.check(s.push() and f.screen == GameFlow.Screen.MAP, "推下去，回地图")
	t.check(f.save_and_quit() and f.continue_run(), "存退续玩")
	r = f.run
	still(game.base())
	t.eq(NodeStorageModule.of(r).stored_at(target).map(func(i: ItemInstance) -> int: return i.uid), [ore.uid], "矿石在免费撤离点")
	t.check((game.base().bunkhouse_box().find_child("Load", true, false) as Button).disabled, "不能再推")
	return game.base()
