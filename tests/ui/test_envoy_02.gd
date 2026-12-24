## ENVOY-02 · 界面：声望页开借展厅、押一件借一件、出征页自动摆上；撤离、战败、局丢了都原样还；店里代订和取货
extends RefCounted

const F := preload("res://tests/ui/test_faction_specialty.gd")
const E1 := preload("res://tests/ui/test_envoy_01.gd")
const M := preload("res://tests/meta/test_envoy_01.gd")
const M2 := preload("res://tests/meta/test_envoy_02.gd")


static func _small(flow: GameFlow) -> void:
	var small := {"at": 0}     # 写定摆出来的几件：挑占格最少的，新手包也放得下
	for k: int in ExhibitHall.KINDS:
		var ids := ExhibitHall.pool(flow.items, k)
		ids.sort_custom(func(a: StringName, b: StringName) -> bool:
			var ca := flow.items.get_def(a).shape.cells_rotated(0).size()
			var cb := flow.items.get_def(b).shape.cells_rotated(0).size()
			return ca < cb or (ca == cb and String(a) < String(b)))
		small[str(k)] = ids.slice(0, 3)
	flow.meta.commissions.perks[ExhibitHall.SHOWN] = small


static func _borrow(t: TestCase, game, kind: int) -> ItemInstance:
	var flow: GameFlow = game.flow
	var mine: ItemInstance = M2._store(flow, M2._first(flow, kind))
	_small(flow)
	flow.show_meta()
	var s = game.base()
	if s._arrival != null:
		s.close_arrival(M.ENVOY)
	s.show_exhibit()
	s._pledge = mine.uid
	s.show_exhibit()
	t.eq(s._arrival.find_child("Exhibits", true, false).find_children("Pick_*", "", true, false).size(), 3, "三选一")
	s._exhibit = ExhibitHall.offers(flow.meta, flow.items, kind)[0]
	t.eq(s.borrow_exhibit(), "", "借到")
	s._close_choice()
	return mine


static func frame_key(t: TestCase, root: Window) -> void:
	t.begin("ENVOY-02 · 声望页：50 声望才有【借展厅】；押不出东西时写明；还掉")
	var game = E1._game(root, 49)
	var s = E1._camp(game)
	t.check(s._commissions.rep_row(Commissions.faction(M.ENVOY)).find_child("ExhibitKey", true, false) == null, "49 没有")
	game.flow.meta.commissions.rep["envoy"] = 50
	s._commissions.show_sub("reputation")
	s._commissions.rebuild()
	t.check(s._commissions.rep_row(Commissions.faction(M.ENVOY)).find_child("ExhibitKey", true, false) != null, "50 有")
	s.show_exhibit()
	t.check((s._arrival.find_child("Slate", true, false).get_child(0) as RichTextLabel).get_parsed_text().contains(UiText.t("exhibit.none")), "没有能押的")
	s._close_choice()
	var mine := _borrow(t, game, 0)
	s = game.base()
	s.return_exhibit()
	t.eq([ExhibitHall.borrowed(game.flow.meta), mine.is_bonded()], [&"", false], "还掉")
	F._close(game)


static func frame_trip(t: TestCase, root: Window) -> void:
	t.begin("ENVOY-02 · 押武器撤离、押甲战败：展品自动摆上，不能卖不能丢；结束后押的那件逐字段一样，展品不进仓库、不记带出")
	for kind: int in [0, 1]:
		var game = E1._game(root, 50, M.EARLY)
		var flow: GameFlow = game.flow
		var mine := _borrow(t, game, kind)
		var plain := mine.to_dict()
		(plain["state"] as Dictionary).erase(ItemInstance.PLEDGED_KEY)
		var lent := ExhibitHall.borrowed(flow.meta)
		var setup = F._setup(game)
		t.check(setup._exhibit() != null and setup._exhibit().def.id == lent, "摆上棋盘")
		t.check(not setup.carry_in(mine.uid), "押着的带不了")
		var run: RunState = F._depart(t, game, setup)
		var on: Array = run.board.items().filter(LoanCase.is_exhibit)
		t.eq(on.size(), 1, "进局")
		t.check(ExhibitHall.is_out(flow.meta) and on[0].is_locked_by_player(), "记着在外面，锁着")
		var result: RunResult = F._end(t, game, kind == 0)
		t.check(result.reclaimed_items.any(LoanCase.is_exhibit) and not result.lost_items.any(LoanCase.is_exhibit), "收回，不算遗失")
		var now: ItemInstance = flow.meta.warehouse.get_item(mine.uid)
		t.eq(JSON.stringify(now.to_dict()), JSON.stringify(ItemInstance.from_dict(plain, flow.items).to_dict()), "逐字段一样")
		t.check(not flow.meta.warehouse.items().any(LoanCase.is_exhibit) and ExhibitHall.borrowed(flow.meta) == &"", "展品没留下")
		F._close(game)


static func frame_lost_run(t: TestCase, root: Window) -> void:
	t.begin("ENVOY-02 · 带着展品的那一局没了：回营地就还；换到不能带东西的图收走；放不下写原因")
	var game = E1._game(root, 50, M.EARLY)
	var flow: GameFlow = game.flow
	var mine := _borrow(t, game, 0)
	var setup = F._setup(game)
	setup._hold_refresh += 1
	setup.board.remove(setup._exhibit().uid)
	t.eq(setup.can_depart(), UiText.t("exhibit.no_room"), "没摆上不能出发")
	setup._hold_refresh -= 1
	setup._refresh()
	t.check(setup._exhibit() != null, "有位置就摆回来")
	F._depart(t, game, setup)
	RunSave.remove(flow.save_path)
	flow._reset_run()
	flow.show_meta()
	t.eq([ExhibitHall.borrowed(flow.meta), flow.meta.warehouse.get_item(mine.uid).is_bonded()], [&"", false], "还了")
	F._close(game)


static func frame_shop(t: TestCase, root: Window) -> void:
	t.begin("ENVOY-02 · 店里：商人的货上多一颗【代订】；订了收起；再进店有【取货】，东西落在地上")
	var game = E1._game(root, 75, M.EARLY)
	var flow: GameFlow = game.flow
	var run: RunState = F._depart(t, game, F._setup(game))
	run.wallet.earn(5000, &"test")
	var shops: Array = M.Licence._shops(run.map, run.travel.current_id)
	run.travel.current_id = shops[0]
	run.events._open_shop(run.map.get_node(shops[0]))
	flow._flush()
	var screen = game.overlay()
	var o := AdvanceOrderModule.of(run)
	var goods: ItemInstance = screen._session.board.items().filter(o.offered)[0]
	var keys: Array = screen._merchant_actions(goods.uid)
	t.eq([keys.size(), keys[1].enabled], [2, true], "两颗")
	t.check(screen.book(goods.uid) != "", "订下")
	screen.leave()
	flow._flush()
	run.events._open_shop(run.map.get_node(shops[0]))
	flow._flush()
	screen = game.overlay()
	t.check(E1._press(screen, "CollectKey"), "有【取货】")
	t.check(run.storage.items().has(goods) and not screen._collect_btn.visible, "在地上，键收起")
	F._close(game)
