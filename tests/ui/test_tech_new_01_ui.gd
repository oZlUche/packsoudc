## TECH-NEW-01 界面：战前屏的【预演】和【活结】、休息点的【换柄】、出征页的【夹层】带进局里再带回来
extends RefCounted

const J := preload("res://tests/run/test_joint_01.gd")
const Strap := preload("res://tests/ui/test_strap_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "tech_new_01_ui"


## 一局新游戏屏；[param levels] = 已研究的几项
static func open_game(root: Window, levels: Dictionary):
	Support.cleanup(PREFIX)
	var p := Support.paths(PREFIX)
	var game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	Support.pass_tutorials(game.flow)
	game.flow.meta.tech_levels.merge(levels, true)
	game.flow.derive_techs()
	return game


static func close_game(game) -> void:
	game.queue_free()
	Support.cleanup(PREFIX)


static func of_board(board: GridInventory, id: StringName) -> ItemInstance:
	for it: ItemInstance in board.items():
		if it.def.id == id:
			return it
	return null


static func _act(acts: Array, id: StringName) -> ItemActions.Action:
	for a: ItemActions.Action in acts:
		if a.id == id:
			return a
	return null


static func frame_prebattle(t: TestCase, root: Window) -> void:
	t.begin("战前屏：预演两次各写一行、键变灰；活结放下、拿回来，画面跟着变")
	var game = open_game(root, {"rehearsal": 2, "quick_release": 1})
	var f: GameFlow = game.flow
	t.eq(NodeTrial.enter(f, {"kind": "battle", "id": "raider", "items": "broadsword,knife", "seed": 3}), "", "进战前屏")
	var pre = game.overlay()
	var key := pre.find_child("RehearseKey", true, false) as Button
	var rows := pre.find_child("RehearsalRows", true, false) as Label
	t.check(key != null and not key.disabled and key.text.contains("2") and not rows.get_parent().visible, "一开始只有键")
	key.pressed.emit()
	t.check(rows.get_parent().visible and rows.text.contains("大约") and rows.text.count("\n") == 0 and key.text.contains("1"), rows.text)
	var knife := of_board(f.run.board, &"knife")
	var act := _act(pre._inv.board_actions(knife.uid), &"aside")
	t.check(act != null and act.enabled, "短刀能先放地上")
	if act != null:
		act.run.call()
	t.eq(pre._inv.board_view.aside_uid, knife.uid, "棋盘上画着")
	key.pressed.emit()
	t.check(rows.text.count("\n") == 1 and key.disabled, rows.text)
	t.eq(J.Bare.audit(pre, "prebattle"), [], "没有裸字")
	act = _act(pre._inv.board_actions(knife.uid), &"aside")
	act.run.call()
	t.eq(pre._inv.board_view.aside_uid, GridInventory.EMPTY_UID, "拿回来")
	NodeTrial.leave(f)
	close_game(game)


static func frame_rest(t: TestCase, root: Window) -> void:
	t.begin("休息点：有【换柄】键；长矛折短、大剑装柄；没研究时没有键")
	for lv: int in [0, 2]:
		var game = open_game(root, {"spare_handles": lv})
		var f: GameFlow = game.flow
		t.eq(NodeTrial.enter(f, {"kind": "rest", "items": "broadsword,iron_spear", "seed": 3}), "", "进休息点")
		var camp = game.overlay()
		t.eq(camp.find_child("HandleKey", true, false) != null, lv > 0, "%d 级" % lv)
		if lv > 0:
			(camp.find_child("HandleKey", true, false) as Button).pressed.emit()
			var spear := of_board(f.run.board, &"iron_spear")
			var acts := SpareHandle.actions(f.run, spear, func(_why: String) -> void: pass)
			t.eq(acts.size(), 1, "长矛一颗键")
			acts[0].run.call()
			t.eq(spear.cells().size(), 3, "折短了")
			t.check("\n".join(ItemTooltip.haul_lines(spear, f.run.board)).contains("15") or SpareHandle.tip_line(spear).contains("15"), "悬浮窗写着")
		NodeTrial.leave(f)
		close_game(game)


static func frame_bottom(t: TestCase, root: Window) -> void:
	t.begin("出征页：腰包装夹层 → 出发还在 → 战败，夹层里的回仓库，结算页写着")
	var game = open_game(root, {"false_bottom": 2, "warehouse": 2})
	var f: GameFlow = game.flow
	f.new_run()
	var setup = game.base()
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"free_mode":
			setup.choose_chapter(gi)
	setup.show_page(1)
	var board: GridInventory = setup.board
	var bag: ItemInstance = Strap.lay(board, f)[0]
	var ore := ItemInstance.create(f.items.get_def(&"copper_ore"))
	t.check(board.place(ore, Vector2i(0, 0), 0), "放一块矿石")
	var act := _act(setup.item_actions(bag.uid, setup._board_view), &"false_bottom")
	t.check(act != null and act.enabled, "腰包有夹层这颗键")
	if act != null:
		act.run.call()
	t.check(FalseBottom.is_on(bag) and not FalseBottom.has_bonus(bag.def), "装上了，加成没了")
	t.eq(ItemWeight.of_in(ore, board), 0, "二级不算重量")
	f.meta.briefing_seen.append(&"briefing_legion")
	t.check(Support.depart(setup), "出发")
	if f.run != null:
		var out := of_board(f.run.board, &"copper_ore")
		t.check(FalseBottom.bag_on(f.run.board) != null and out != null and FalseBottom.holds(f.run.board, out), "局里还在")
		var had := f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"copper_ore").size()
		f.run.fail(&"time_out")
		f.resume()
		t.eq([f.screen, f.result.tucked if f.result != null else -1], [GameFlow.Screen.RESULT, 1], "结算：夹层带回 1 件")
		t.check(game.base().ledger().rows().any(func(r: Dictionary) -> bool: return r["key"] == "tucked"), "账单写着夹层带回")
		t.eq(f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"copper_ore").size(), had + 1, "进了仓库")
	close_game(game)
