## CARGO-01 难带的货，从真实页面走：委托板接下、出征页摆上棋盘、换张图就收走、没地方就说一声，
## 地图上标着收货点，送到弹出来挑一样，结算页有一条
extends RefCounted

const TF := preload("res://tests/ui/test_faction_specialty.gd")
const J := preload("res://tests/run/test_joint_01.gd")
const Result := preload("res://ui/game/result_screen.gd")


static func _open(flow: GameFlow) -> void:
	J._open_all(flow.meta, 25)
	for id: StringName in Cargo.ROWS:
		flow.meta.commissions.arrived[String(Cargo.faction_of(id))] = 0
	for i in flow.chapters.size():
		if flow.chapters[i].id == &"free_mode":
			flow.chapters[i] = TestSupport.on_map(flow.chapters[i], "rest_two_exits")


static func _goods(setup) -> ItemInstance:
	for it: ItemInstance in setup.board.items():
		if Cargo.is_cargo(it):
			return it
	return null


static func frame_board(t: TestCase, root: Window) -> void:
	t.begin("CARGO-01 · 委托板【捎货】：接下、不带了；字不裸，中英都有")
	var game = TF._game(root, {})
	var flow: GameFlow = game.flow
	_open(flow)
	flow._go(GameFlow.Screen.META)
	var meta = game.base()
	meta.show_tab("commissions")
	var p = meta.commission_panel()
	p.show_sub("cargo")
	var key: Control = p.find_child("CargoTake", true, false)
	t.not_null(key, "能接")
	if key != null:
		key.pressed.emit()
	t.check(Cargo.taken(flow.meta), "接下了")
	t.check(p.find_child("CargoDrop", true, false) != null and p.find_child("CargoGo", true, false) != null and p.find_child("CargoTake", true, false) == null, "接了以后换成两个键")
	t.eq(J.Bare.audit(p, "cargo01"), [] as Array[String], "字不裸")
	var drop: Control = p.find_child("CargoDrop", true, false)
	if drop != null:
		drop.pressed.emit()
	t.check(not Cargo.taken(flow.meta) and p.find_child("CargoTake", true, false) != null, "不带了")
	p.last_sub = "story"
	TF._close(game)


static func frame_trip(t: TestCase, root: Window) -> void:
	t.begin("CARGO-01 · 出征页摆着货，换张图就收走；送到弹出来挑一样，掉在地上；结算页一条")
	var game = TF._game(root, {})
	var flow: GameFlow = game.flow
	_open(flow)
	flow.meta.cargo = {"id": "cargo_eggs", "chapter": "free_mode"}
	var setup = TF._setup(game)
	var goods := _goods(setup)
	t.not_null(goods, "棋盘上摆着鸡蛋")
	if goods == null:
		TF._close(game)
		return
	t.check(not setup.carried().has(goods) and not setup.carry_out(goods.uid) and not setup._allow_drop(goods, flow.meta.warehouse), "不算自己带的，进不了仓库")
	var other := -1
	for i in setup._chapters.size():
		if setup._chapters[i].id != &"free_mode" and flow.main_map_open(setup._chapters[i]):
			other = i
	var home: int = setup._chapters.find(setup.chapter())
	if other >= 0:
		setup.choose_chapter(other)
		t.check(_goods(setup) == null, "去别的图不带")
		setup.choose_chapter(home)
		t.not_null(_goods(setup), "换回来又摆上")
	var run := TF._depart(t, game, setup)
	var mod := CargoModule.of(run)
	t.check(mod != null and mod.item() != null, "货进了局")
	if run.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(1)
		TF.Support.skip_opening_pick(game.base(), run)
	t.check(mod.to in [2, 5], "收货点在休息点：%d" % mod.to)
	var map = game.base()
	t.check(map.cargo_sheet() == null, "没到不弹")
	var coins := run.wallet.balance
	t.check(flow.step_to(mod.to), "走到收货点")
	TF.Support.settle(flow)
	map = game.base()
	t.eq([mod.delivered, run.wallet.balance - coins], [true, 90], "送到：声望 25，第二档")
	t.not_null(map.cargo_sheet(), "弹出来")
	if map.cargo_sheet() != null:
		t.eq(range(3).map(func(i: int) -> bool: return map.cargo_sheet().find_child("Pick_%d" % i, true, false) != null), [true, true, true], "三样")
		var id := StringName(String(mod.pool[1]["id"]))
		var n := int(mod.pool[1]["n"])
		var had := run.storage.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id).size()
		map.pick_cargo(1)
		t.check(map.cargo_sheet() == null and not mod.waiting, "挑完收起")
		t.eq(run.storage.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id).size() - had, n, "掉在地上")
	run.force_extract()
	flow.resume()
	t.eq(flow.screen, GameFlow.Screen.RESULT, "→ 结算")
	t.eq([flow.last_cargo["end"], flow.last_cargo["rep"]], ["delivered", 6], "送到，6 声望")
	flow.finish_result()
	setup = TF._setup(game)
	t.check(_goods(setup) == null, "交完就不再摆")
	TF._close(game)


static func frame_room(t: TestCase, root: Window) -> void:
	t.begin("CARGO-01 · 摆不下：说要多大，不挡着出发；腾出来就摆上")
	var game = TF._game(root, {})
	var flow: GameFlow = game.flow
	_open(flow)
	flow.meta.cargo = {"id": "cargo_bell", "chapter": "free_mode"}
	var setup = TF._setup(game)
	setup._hold_refresh += 1
	if _goods(setup) != null:
		setup.board.remove(_goods(setup).uid)
	var fill: Array[ItemInstance] = []
	while true:
		var it := ItemInstance.create(flow.items.get_def(&"flint"), flow.meta.allocate_uid())
		if not setup.board.try_add(it, true):
			break
		fill.append(it)
	setup._hold_refresh -= 1
	setup._sync_cargo()
	t.check(_goods(setup) == null and setup._cargo_short, "摆不下")
	for it in fill:
		setup.board.remove(it.uid)
	setup._sync_cargo()
	t.not_null(_goods(setup), "腾出来就摆上")
	TF._close(game)
