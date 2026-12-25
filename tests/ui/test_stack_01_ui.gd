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


## 左上角一只皮包，圆盾上叠着小刀；旁边再放几只空皮包
static func _table(c: Object, full: bool) -> Array:
	var b := GridInventory.new(Vector2i(9, 9), RunState.BOARD_ID, true)
	b.stack_quota = 4
	for at: Vector2i in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(3, 3), Vector2i(0, 5)]:
		Rules._put(c, b, &"bag_leather", at)
	var shield := Rules._put(c, b, &"round_shield", Vector2i(0, 1))
	var knife := Rules._put(c, b, &"knife", Vector2i(0, 0), 0, true)
	if full:
		while b.try_add(ItemInstance.create(c.items.get_def(&"ration"))):
			pass
	return [b, shield, knife]


static func _look(b: GridInventory) -> Dictionary:
	var out := {}
	for it: ItemInstance in b.items():
		out[it.uid] = [it.origin, it.rotation, it.state.duplicate(true)]
	return out


static func run_drop_back(t: TestCase) -> void:
	t.begin("STACK-01 · 清单 36：拖着有叠放的包、叠在上面的那件，在放不下的地方松手，都回原位、照旧叠着，一件不少")
	var c := Rules._content()
	for ground: bool in [false, true]:
		for full: bool in [false, true]:
			for lead: bool in [true, false]:     # 拖包 / 拖小刀
				for to: Vector2i in [Vector2i(8, 8), Vector2i(4, 1)]:
					if not lead and to != Vector2i(8, 8):
						continue
					var got := _table(c, full)
					var b: GridInventory = got[0]
					var view := Drag._view(b, Vector2.ZERO)
					var drag := DragLayer.new()
					if ground:
						drag.stash = ItemStash.new(9, 0)
					drag.register_view(view)
					var was := _look(b)
					var uid: int = b.bag_at(Vector2i.ZERO) if lead else (got[2] as ItemInstance).uid
					view.grab_requested.emit(view, uid, Drag._center(view, Vector2i.ZERO))
					var word := "%s，%s，%s，松手在 %s" % ["包" if lead else "小刀", "有地面" if ground else "没地面", "塞满" if full else "有空", to]
					t.check(drag.is_dragging() and not drag.drop_at(Drag._center(view, to)), word)
					t.eq([_look(b), BoardStack.lower_of(b, (got[2] as ItemInstance).uid), drag.is_dragging()], [was, got[1], false], word)
					t.check(not ground or drag.stash.item_count() == 0, "没掉到地上")
					drag.free()
					view.free()


static func run_swap_back(t: TestCase) -> void:
	t.begin("STACK-01 · 有叠放的包换掉别的包，换下来的那只再放回：一件不少，叠放照旧；没处放就整个退回")
	var c := Rules._content()
	for ground: bool in [false, true]:
		for tight: bool in [false, true]:
			var got := _table(c, false)
			var b: GridInventory = got[0]
			if tight:     # 只剩这几只包的地方，换下来的那只没处放
				for y in 9:
					for x in 9:
						if b.bag_at(Vector2i(x, y)) == GridInventory.EMPTY_UID:
							b.set_blocked(Vector2i(x, y), true)
			var view := Drag._view(b, Vector2.ZERO)
			var drag := DragLayer.new()
			if ground:
				drag.stash = ItemStash.new(9, 0)
			drag.register_view(view)
			var was := _look(b)
			var uid := b.bag_at(Vector2i.ZERO)
			view.grab_requested.emit(view, uid, Drag._center(view, Vector2i.ZERO))
			t.check(drag.drop_at(Drag._center(view, Vector2i(1, 0))) == drag.is_dragging(), "换得下就拿着换下来的那只")
			drag.cancel()
			var after := _look(b)
			var left: int = drag.stash.item_count() if ground else 0
			t.eq([after.size() + left, BoardStack.lower_of(b, (got[2] as ItemInstance).uid)], [was.size(), got[1]], "一件不少，还叠着（%s，%s）" % ["有地面" if ground else "没地面", "挤" if tight else "空"])
			if tight and not ground:
				t.eq(after, was, "没处放：整个退回")
			drag.free()
			view.free()


static func run_swap_two(t: TestCase) -> void:
	t.begin("STACK-01 · 清单 37：上面压着两件时【换层】灰掉、写原因；选中哪一件都一样")
	var c := Rules._content()
	var b := Rules._board(c, 4)
	var hide := Rules._put(c, b, &"beast_hide", Vector2i(1, 1))
	var tops: Array[ItemInstance] = []
	for at: Vector2i in hide.cells():
		if tops.size() < 2:
			var it := Rules._put(c, b, &"ration", hide.origin + at, 0, true)
			if it != null:
				tops.append(it)
	t.eq(tops.size(), 2, "两份口粮各压一格")
	var was := _look(b)
	for it: ItemInstance in [hide] + tops:
		var act := ItemActions.swap_layers(b, it.uid)
		t.check(act != null and not act.enabled and act.reason == UiText.t("stack.why_pair"), "灰掉、有原因")
		t.check(not BoardStack.swap(b, it.uid), "换不了")
	t.eq(_look(b), was, "什么也没动")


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
