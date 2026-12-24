## STACK-01 叠放工艺的拖放：不选叠放和以前一样；按一下键选叠放、放下就叠；叠不上弹回原处并说原因；换层；开局屏到局里一路叠着
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
const Rules := preload("res://tests/inventory/test_stack_01.gd")
const Drag := preload("res://tests/inventory/test_drag_layer.gd")


static func run_drag(t: TestCase) -> void:
	t.begin("STACK-01 · 拖放：平常拖照旧顶替；选了叠放才叠；叠不上弹回原处；放下就不再选着")
	var c := Rules._content()
	var b := Rules._board(c, 1)
	var view := Drag._view(b, Vector2.ZERO)
	var drag := DragLayer.new()
	drag.stash = ItemStash.new(9, 0)
	drag.register_view(view)
	var shield := Rules._put(c, b, &"round_shield", Vector2i(3, 0))
	var sword := Rules._put(c, b, &"shortsword", Vector2i(0, 0), 1)
	var at := func(cell: Vector2i) -> Vector2: return Drag._center(view, cell)
	var grab := func(cell: Vector2i) -> void: view.grab_requested.emit(view, b.cell_uid(cell), at.call(cell))
	grab.call(Vector2i(0, 0))
	drag.update_preview(at.call(Vector2i(1, 0)))
	t.check(drag.drop_hint.contains(KeyNames.of(InputKeys.STACK)) and drag.drop_hint.contains("圆盾"), "压着能叠的：提示按哪个键（%s）" % drag.drop_hint)
	t.eq(view._preview_victims, [shield.uid] as Array[int], "没选叠放：要顶替它")
	drag.toggle_stacking()
	drag.update_preview(at.call(Vector2i(1, 0)))
	t.check(view.preview_ok() and view._preview_victims.is_empty() and drag.drop_hint.contains("3/4") and drag.drop_hint.contains("1/1"), "选了：绿的，写剩几成、共用几格（%s）" % drag.drop_hint)
	t.check(drag.drop_at(at.call(Vector2i(1, 0))), "放下")
	t.eq([b.shared_count(), BoardStack.lower_of(b, sword.uid), drag.stacking, b.stack_mode], [1, shield, false, false], "叠上了")
	grab.call(Vector2i(3, 0))
	drag.toggle_stacking()
	drag.update_preview(at.call(Vector2i(4, 0)))
	t.check(not view.preview_ok() and drag.drop_hint.contains("圆盾"), "压两格：红的并说原因（%s）" % drag.drop_hint)
	t.check(not drag.drop_at(at.call(Vector2i(4, 0))), "放不下")
	t.eq([b.shared_count(), sword.origin, drag.stash.item_count()], [1, Vector2i(1, 0), 0], "弹回原处，还叠着")
	grab.call(Vector2i(4, 1))
	t.eq([b.shared_count(), b.get_item(sword.uid)], [0, sword], "拿起下面的，上面的不动")
	drag.cancel()
	t.eq(b.shared_count(), 1, "取消：还叠着")
	var act := ItemActions.swap_layers(b, sword.uid)
	t.check(act != null and act.enabled, "有「换层」")
	act.run.call()
	t.eq(BoardStack.lower_of(b, shield.uid), sword, "换过来了")
	b.stack_quota = 0
	grab.call(Vector2i(4, 1))
	drag.toggle_stacking()
	t.check(not drag.stacking, "没研究：按了没用")
	drag.cancel()
	drag.free()
	view.free()


static func frame_flow(t: TestCase, root: Window) -> void:
	t.begin("STACK-01 · 开局屏叠好出征，局里还叠着，打一场按折过的算；存读不变")
	Support.cleanup("stack01")
	var p := Support.paths("stack01")
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	flow.meta.tech_levels.merge({"board_cols": 1, "board_stack": 2})
	flow.derive_techs()
	flow.new_run()
	var setup = game.base()
	for i in flow.characters.size():
		if flow.characters[i].id == &"marcus":
			setup.choose_character(i)
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"stranded_hulk":
			setup.choose_chapter(gi)
			t.check(setup.board.stack_shut, "船骸：不能新叠")
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"free_mode":
			setup.choose_chapter(gi)
	setup.show_page(1)
	var board: GridInventory = setup.board
	t.eq([board.stack_quota, board.stack_shut], [2, false], "二级两格")
	var pair := stack_pair(flow, board)
	t.eq(pair.size(), 2, "叠上了一对")
	if pair.is_empty():
		game.queue_free()
		return
	var ids: Array = setup.item_actions(pair[0].uid, setup._board_view).map(func(a: ItemActions.Action) -> StringName: return a.id)
	t.check(ids.has(&"stack_swap"), "钉住说明有「换层」")
	flow.meta.briefing_seen.append(&"briefing_legion")
	t.check(Support.depart(setup), "出发")
	var run := flow.run
	t.not_null(run, "开了一局")
	if run != null:
		t.eq([run.board.shared_count(), run.board.stack_quota], [1, 2], "局里还叠着")
		var low: ItemInstance = null
		for it: ItemInstance in run.board.items():
			if not run.board.shared_cells(it.uid).is_empty():
				low = it
		t.eq(Rules._nums(run.battle_board(), low)[1], 3.75, "圆盾 5 剩 3.75")
		var back := GridInventory.from_dict(JSON.parse_string(JSON.stringify(run.board.to_dict())), flow.items)
		t.eq([back.shared_count(), JSON.stringify(back.to_dict())], [1, JSON.stringify(run.board.to_dict())], "局里存读")
	game.queue_free()
	Support.cleanup("stack01")


## 仓库里给一把匕首一面圆盾，在棋盘上找一处叠好（[param camp] = 用局外的编号）；返回 [匕首, 盾]
static func stack_pair(flow: GameFlow, board: GridInventory, camp := true) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for id in [&"knife", &"round_shield"]:
		var it := ItemInstance.create(flow.items.get_def(id))
		if camp:
			it.uid = flow.meta.allocate_uid()
		out.append(it)
	for y in board.size.y:
		for x in board.size.x:
			if not board.place(out[1], Vector2i(x, y)):
				continue
			for rot in [1, 0]:
				for v in range(-2, 3):
					for u in range(-3, 3):
						if BoardStack.why(board, out[0], Vector2i(x + u, y + v), rot) == "" and BoardStack.put(board, out[0], Vector2i(x + u, y + v), rot, true):
							return out
			board.remove(out[1].uid)
	return [] as Array[ItemInstance]
