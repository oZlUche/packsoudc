## EXTRACT-01：正式准备页出发 → 走到货车旁看见记号 → 搭车、装车、会丢的问一声 → 结算；另一局点信号烟 → 确认 → 接着等 → 结算
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const B := preload("res://tests/ui/test_bunkhouse_ui.gd")
const E := preload("res://tests/run/test_extract_01.gd")
const PREFIX := "extract_01_ui"


static func open(root: Window) -> Node:
	var game = Setup._game(root, PREFIX)
	game.flow.meta.grant_unlock(&"main:sunken_mine")
	game.flow.new_run()
	return game


static func find(t: TestCase, game) -> RunState:
	for v in range(1, 60):
		if E._rolls(v):
			var r := B.depart(t, game, v)
			if not r.wagon.is_empty():
				return r
			game.flow.run.dispose()
			game.flow.new_run()
	return null


static func still(m) -> void:
	m.close_level_pick()
	m.close_rules()
	m._view._hop.clear()
	m._view.finish_land()
	m._sync_station()
	m._sync_ways_out()


## 沿路走到 [param to] 前一步
static func reach(game, to: int) -> void:
	game.flow.run.player_baseline = CombatantBaseline.with_hp(100000)
	game.flow.run.hunters = null
	for i in 20:
		var r: RunState = game.flow.run
		var path := LockedStore._path(r, r.travel.current_id, [to], [])
		if path.size() < 3:
			return
		game.flow.step_to(path[1])
		S.settle(game.flow)


static func frame_wagon(t: TestCase, root: Window) -> void:
	t.begin("EXTRACT-01 · 从准备页走到货车：旁边才看得见，到了能搭，会丢的列出来问，走完进结算")
	var game = open(root)
	var f: GameFlow = game.flow
	var r := find(t, game)
	t.not_null(r, "找到有货车的一局")
	if r == null:
		return
	var at: int = r.wagon.node
	var m = game.base()
	still(m)
	if not r.map.neighbors(r.travel.current_id).has(at):
		t.check(not m._view.store_labels.has(at), "离得远看不见")
	reach(game, at)
	m = game.base()
	still(m)
	t.eq(String(m._view.store_labels.get(at, "")), "货车 · 还停 %d" % RoadWagon.left(r), "走到旁边：记号写还停多久")
	t.check(m._wagon_button == null or not m._wagon_button.visible, "还没到，没有键")
	f.step_to(at)
	S.settle(f)
	m = game.base()
	still(m)
	t.check(m._wagon_button != null and m._wagon_button.visible, "到了亮出「搭车」")
	E.clear(r)
	var bag := E.put(r, &"bag_small", Vector2i.ZERO)
	E.put(r, &"knife", Vector2i.ZERO)
	E.put(r, &"bag_small", Vector2i(3, 0))
	E.put(r, &"iron_ore", Vector2i(3, 0))
	t.check(m.open_wagon(), "打开车厢")
	var w = game.overlay()
	t.check(w is WagonScreen, "车厢屏")
	t.check(w._inv.quick_move(w._inv.board_view, bag.uid) and r.cart.bed.has_item(bag.uid), "双击装上，连包带刀")
	t.check(w._count.text.begins_with("还没装上"), "写着还没装上几件")
	t.check(not w.push() and w.asking() and r.phase == RunState.Phase.ON_MAP, "先列出会丢的，再问")
	w.escape()
	t.check(not w.asking() and f.screen == GameFlow.Screen.WAGON, "再理一理")
	w.to_map()
	t.check(f.screen == GameFlow.Screen.MAP and r.board.has_item(bag.uid) and r.cart == null, "收起：退回背包")
	m = game.base()
	still(m)
	m.open_wagon()
	w = game.overlay()
	w.take_back(-1)
	w._inv.quick_move(w._inv.board_view, bag.uid)
	w.push()
	w.go()
	t.check(f.screen == GameFlow.Screen.RESULT and f.result.is_extracted(), "离开，进结算")
	t.eq(f.result.carried.size(), 2, "只带走包和刀")
	game.free()
	S.cleanup(PREFIX)


static func frame_smoke(t: TestCase, root: Window) -> void:
	t.begin("EXTRACT-01 · 信号烟：带着才有键，确认框写清代价，点着后等满进结算")
	var game = open(root)
	var f: GameFlow = game.flow
	var r := B.depart(t, game, 3)
	r.hunters = null
	var m = game.base()
	var id := E._camp(r)
	E.stand(r, id)
	E.clear(r)
	E.put(r, &"bag_small", Vector2i.ZERO)
	still(m)
	t.check(m._smoke_button == null or not m._smoke_button.visible, "没带烟，没有键")
	E.put(r, &"signal_smoke", Vector2i.ZERO)
	still(m)
	t.check(m._smoke_button != null and m._smoke_button.visible and not m._smoke_button.disabled, "带着就有")
	t.check(m.smoke_act() and m.confirm_open(), "先问一声")
	m.cancel_extract()
	t.check(r.smoke.is_empty() and SignalSmoke.carried(r) != null, "先不点：什么也没少")
	SignalSmoke.light(r)
	still(m)
	t.check(m._smoke_button.text.begins_with("接着等 · 还要 6"), "点着以后换成接着等")
	m.smoke_act()
	t.check(f.screen == GameFlow.Screen.RESULT and f.result.is_extracted(), "等满离开")
	game.free()
	S.cleanup(PREFIX)
