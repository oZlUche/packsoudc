## RULE-RUN-01 界面：出征页选规矩、带着守不了的出不了门；一路带进局里；拖出去被拦并说原因；地图上那颗键点开就能放弃；陈列室的墙
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
const Core := preload("res://tests/run/test_rule_run_01.gd")
const Link := preload("res://tests/run/test_link_01.gd")
const Drag := preload("res://tests/inventory/test_drag_layer.gd")


static func run_drag(t: TestCase) -> void:
	t.begin("RULE-RUN-01 · 拖放：拿了的往地上放弹回原处并说原因；定了的挪不动；同名第二件放不进；没规矩时照旧")
	var c := Link._content()
	for rule: StringName in [BoardVow.NO_DROP, BoardVow.STILL, BoardVow.EACH_ONCE, &""]:
		var b := Core._board(rule, c)
		if rule == &"":
			b.vow = null
		var view := Drag._view(b, Vector2.ZERO)
		var drag := DragLayer.new()
		drag.stash = ItemStash.new(9, 0)
		drag.drop_outside_to_stash = true
		drag.register_view(view)
		var said: Array[String] = []
		drag.fuse_refused.connect(func(x: String) -> void: said.append(x))
		var knife := Core._make(c, &"knife")
		b.try_add(knife)
		var home := knife.origin
		var at := func(cell: Vector2i) -> Vector2: return Drag._center(view, cell)
		view.grab_requested.emit(view, knife.uid, at.call(home))
		var out := drag.drop_at(Vector2(3000, 3000))
		t.eq([out, b.has_item(knife.uid)], [rule != BoardVow.NO_DROP, rule == BoardVow.NO_DROP], "%s：往外放" % rule)
		t.eq(said.size(), 1 if rule == BoardVow.NO_DROP else 0, "%s：说原因（%s）" % [rule, said])
		if out:
			InventoryService.transfer_auto(drag.stash, knife.uid, b)
		said.clear()
		view.grab_requested.emit(view, knife.uid, at.call(knife.origin))
		var moved := drag.drop_at(at.call(home + Vector2i(1, 0)))
		t.eq([moved, said.size()], [rule != BoardVow.STILL, 1 if rule == BoardVow.STILL else 0], "%s：包里挪" % rule)
		t.check(b.has_item(knife.uid), "%s：没丢" % rule)
		drag.free()
		view.free()


static func frame_flow(t: TestCase, root: Window) -> void:
	t.begin("RULE-RUN-01 · 出征页：打赢过核心才有这一条；选了带着两只包出不了门；选好出发带进局里；地图上点开放弃就解除；陈列室有一面墙")
	Support.cleanup("rule01ui")
	var p := Support.paths("rule01ui")
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	flow.new_run()
	game.base().show_page(2)
	t.check(not game.base()._extras.row_ids().has(&"rule"), "没打赢过核心：没有这一条")
	flow.to_main_menu()
	flow.meta.core_clears.append(&"free_mode")
	flow.new_run()
	var setup = game.base()
	for i in flow.characters.size():
		if flow.characters[i].id == &"marcus":
			setup.choose_character(i)
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	setup.show_page(2)
	setup.open_extras(true)
	t.check(setup._extras.row_ids().has(&"rule"), "有「立个规矩」")
	t.eq(setup._extras.find_children("rule_*", "", true, false).size(), 5, "五条")
	var bags: Array = setup.board.bags()
	t.eq(bags.filter(func(b: ItemInstance) -> bool: return not b.is_pinned()).size(), 2, "马库斯带着两只包")
	setup.choose_rule(BoardVow.ONE_BAG)
	t.check(setup.can_depart().contains(UiText.t("rule.start_one_bag")) or setup.needs_spawn(), "一只包：带着两只出不了门")
	t.check(setup.rule_why(BoardVow.ONE_BAG) != "", "写着原因")
	setup.choose_rule(BoardVow.STILL)
	t.eq([setup.rule_now(), setup.rule_why(BoardVow.STILL)], [BoardVow.STILL, ""], "换一条")
	if setup.needs_spawn():
		setup.pick_spawn(setup.preview().entry_ids()[0])
	setup.show_page(1)
	flow.meta.briefing_seen.append(&"briefing_legion")
	t.check(Support.depart(setup), "出发")
	var run := flow.run
	t.not_null(run, "开了一局")
	if run != null:
		t.eq([RuleRunModule.rule_of(run), run.board.vow.rule], [BoardVow.STILL, BoardVow.STILL], "带进局里")
		if run.phase == RunState.Phase.PICK_SPAWN:
			flow.pick_spawn(run.map.entry_ids[0])
		var map = game.base()
		map._sync_rule()
		var key: Button = map.find_child("RuleKey", true, false)
		t.check(key != null and key.visible and key.text == BoardVow.name_of(BoardVow.STILL), "地图上写着守哪一条")
		run.install_module(RoadSketchModule.new())
		map._sync_sketch()
		map._way_key = ScrollKey.make(UiText.t("waymark.key"), func(): pass)
		map._add_row_key(map._way_key)
		t.check(map._way_key.get_rect().end.x < key.position.x and key.get_rect().end.x < map._sketch.position.x, "【问路】、规矩、【拓印】从右往左各占各的（CHK-1225-192）")
		var right: float = map._sketch.get_rect().end.x
		map._sketch.hide()
		t.eq(key.get_rect().end.x, right, "【问路】收起，规矩马上补到最右")
		map.ask_rule()
		t.not_null(map.rule_page(), "点开")
		map.give_up_rule()
		t.eq([RuleRunModule.rule_of(run), run.board.vow, key.visible, map.rule_page()], [&"", null, false, null], "放弃：马上解除，键收起")
	var panel := preload("res://ui/game/gallery_panel.gd").new()
	flow.meta.rule_marks[String(BoardVow.STILL)] = [{"who": "marcus", "map": "free_mode", "steps": 23, "run": "1"}]
	panel.rule_mode = true
	root.add_child(panel)
	panel.setup(flow)
	var wall := panel.find_child("RuleWall", true, false)
	t.eq(wall.get_child_count() if wall != null else 0, 5, "五列")
	var cut: Control = wall.get_node("rule_still_hands/Marks")
	cut.size = Vector2(80, 150)
	var ends: Array[Vector2] = cut.ends(0)
	t.check(cut._get_tooltip((ends[0] + ends[1]) * 0.5).contains("马库斯") and cut._get_tooltip((ends[0] + ends[1]) * 0.5).contains("23"), "停在划痕上：谁、几步")
	t.eq(cut._get_tooltip(Vector2(2, 140)), "", "空处不说")
	panel.queue_free()
	game.queue_free()
	Support.cleanup("rule01ui")
