extends RefCounted

const Nodes := preload("res://tests/ui/test_node_screens.gd")
const Clock := preload("res://ui/game/reveal_clock.gd")


static func run_clock(t: TestCase) -> void:
	t.begin("揭示按真实秒数跨件，保留稀有反馈")
	var end := Clock.step(0.5, 2.0, 0.4, 0, true)
	t.check(end.is_equal_approx(Vector2(1, 0.15)), "普通件余时")
	t.check(Clock.step(0, 1, end.y, 3, true).is_equal_approx(Vector2(0.3, 0)), "稀有件不继承前件倍率")
	t.eq(Clock.step(0, 0, 1, 1, true), Vector2.ONE, "瞬时揭示")
	t.eq(Clock.step(0.5, 1, -1, 0, true), Vector2(0.5, 0), "负时间不倒退")


static func _click(view: LootView) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	var inst := view.inventory.get_item(view.current_uid())
	press.position = view.cell_origin_px(inst.origin + inst.cells()[0]) + Vector2.ONE * view.CELL * 0.5
	view._gui_input(press)


static func frame_explore(t: TestCase, root: Window) -> void:
	t.begin("正式搜索点切速不重复收取代价，不多掷一次遭遇")
	var c := Nodes._content()
	var kit := Nodes._kit(c)
	var found := Nodes._seed_with(c, &"search", kit.items)
	var game = (load(Nodes.GAME) as PackedScene).instantiate()
	game.save_path = "user://test_pace_run.json"
	game.meta_path = "user://test_pace_meta.json"
	game.settings_path = "user://test_pace_settings.json"
	Nodes.Support.cleanup("pace")
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.chapters = [c.chapter] as Array[ChapterDef]
	flow.begin(c.chapter, kit, int(found.seed))
	var map = game.base()
	if map.rules_open():
		map.close_rules()
	map.pick_spawn(int(found.entry))
	flow.run.map.get_node(int(found.next)).content["search_curve"] = [0.0]
	t.check(map.step(int(found.next)), "进入搜索事件")
	game.overlay().proceed()
	var screen = game.overlay()
	t.eq(screen.screen, GameFlow.Screen.SEARCH, "正式搜索")
	var view: LootView = screen.loot_view()
	var session := flow.run.events.current_search
	var snapshot := flow.run.to_dict().duplicate(true)
	var rng_before := session.rng.state
	var first := view.current_uid()
	t.check(view.is_locked(first), "当前件锁住")
	var seconds := view.current_seconds()
	var rate := 4.0 if view.inventory.get_item(first).def.rarity < 2 else 2.0
	_click(view)
	view.advance(seconds * 0.25 / rate)
	t.check(is_equal_approx(view.progress(), 0.25), "点当前件加速")
	_click(view)
	view.advance(seconds * 0.25)
	t.check(is_equal_approx(view.progress(), 0.5), "切回不丢进度")
	t.check(view.is_locked(first), "未完成仍锁住")
	_click(view)
	view.advance(120.0)
	t.check(screen.search_done() and flow.seen_loot.has(first), "完成并记入已见")
	t.check(not view.is_locked(first), "可取走")
	t.eq(session.searches_done, 1, "只搜一次")
	t.eq(session.rng.state, rng_before, "不重复掷骰")
	t.check(flow.run.to_dict() == snapshot, "不重扣时间或更改掉落")
	screen.take_all()
	t.eq(session.haul_box.item_count(), 0, "实际拾取")
	t.check(flow.run.board.has_item(first) or flow.run.storage.has_item(first), "实物已落入背包或地面")
	flow.to_main_menu()
	game.queue_free()
	Nodes.Support.cleanup("pace")


static func frame_reentry(t: TestCase, root: Window) -> void:
	t.begin("揭示回调递归推进和跳过不能重复发奖或结束")
	var db := preload("res://tests/run/test_search_reveal.gd")._items()
	var view := LootView.new()
	root.add_child(view)
	view.inventory = LootPacker.board_of([&"healing_draught", &"knife", &"round_shield"] as Array[StringName], Vector2i(6, 4), db)
	var seen := []
	var done := []
	view.item_revealed.connect(func(uid: int):
		seen.append(uid)
		if seen.size() == 1:
			view.advance(10)
			view.skip())
	view.reveal_finished.connect(func(): done.append(true))
	view.start_reveal()
	_click(view)
	view.advance(60)
	t.eq(seen.size(), 3, "三件只揭示三次")
	t.eq(done.size(), 1, "只结束一次")
	t.check(not view._fast, "下批恢复原速")
	view.free()


static func frame_new_batch(t: TestCase, root: Window) -> void:
	t.begin("结束回调立即启动下一批，旧批剩余时间不能串入")
	var db := preload("res://tests/run/test_search_reveal.gd")._items()
	var view := LootView.new()
	root.add_child(view)
	view.inventory = LootPacker.board_of([&"knife"] as Array[StringName], Vector2i(6, 4), db)
	view.reveal_finished.connect(func():
		view.inventory = LootPacker.board_of([&"round_shield"] as Array[StringName], Vector2i(6, 4), db)
		view.start_reveal(), CONNECT_ONE_SHOT)
	view.start_reveal()
	view.advance(100)
	t.check(view.is_revealing() and view.progress() == 0.0, "新批从零开始")
	view.free()
