## 作者 12-25：选牌页只摆牌，顶上一排等级；选牌时点背包钮或按 B 能打开背包，再点一次收起，牌不变
extends RefCounted

const PREFIX := "user://test_level_page"


static func _click(root: Window, at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e, true)


static func frame_bag_while_picking(t: TestCase, root: Window) -> void:
	t.begin("选牌页 · 记录册；背包钮能开能收，栏上别的键挡着")
	var game = load("res://ui/game/game.tscn").instantiate()
	game.save_path = PREFIX + "_run.json"
	game.meta_path = PREFIX + "_meta.json"
	game.settings_path = PREFIX + "_settings.json"
	root.add_child(game)
	var flow: GameFlow = game.flow
	for f in DirAccess.get_files_at("res://data/authoring/coach"):
		flow.meta.coach_seen.append(f.get_basename())
	t.eq(NodeTrial.enter(flow, {"kind": "search"}), "", "站到搜索点")
	flow.choose_event(1)
	for c in game.get_children():
		if c.is_queued_for_deletion():
			c.free()     # 同一帧里就要点，走掉的那屏不等到帧尾
	var map = game.base()
	var lv := LevelModule.of(flow.run)
	lv.gain(float(lv.rules().total_for(4)) + 1.0, &"test")
	t.check(map.show_level_pick() or map.level_pick_open(), "开选牌")
	var panel: LevelPickPanel = map.level_pick_panel()
	t.check(panel.journal and not panel.steps.visible, "普通升级翻开记录册，不摆等级排")
	t.check(LevelPickPanel.CARD_W * 3.0 >= LevelPickPanel.PAGE_ROW.x * 0.8 and LevelPickPanel.CARD_H >= LevelPickPanel.PAGE_ROW.y * 0.7, "三张牌撑满页面中间")
	var page: Vector2 = panel._cards.get_child(0).get_global_rect().position
	var book := (map._level_pick.get_node("PickBackdrop") as PickBackdrop).frame
	var tall := book.content.get_theme_constant("margin_bottom")
	panel._point(panel._cards.get_child(0))
	panel.sort_children.emit()
	t.check(panel._side.visible and book.content.get_theme_constant("margin_bottom") == tall, "弹出悬浮说明，书页高度不变")
	panel._point(null)
	t.eq(panel._cards.get_child(0).get_global_rect().position, page, "牌不挪")
	var offer := lv.offer().duplicate()
	var bar: Control = map._hud_host.widget(&"hud_bar")
	var knob: Vector2 = (bar.call("end_key", &"right") as Control).get_global_rect().get_center()
	_click(root, (bar.call("end_key", &"left") as Control).get_global_rect().get_center())
	t.check(map._pause == null, "菜单钮挡着")
	_click(root, knob)
	t.check(map.bag_open(), "点背包钮打开背包")
	_click(root, knob)
	t.check(not map.bag_open() and map.level_pick_open(), "再点一次收起，选牌页还在")
	t.eq(lv.offer(), offer, "牌不变")
	flow.to_main_menu()
	game.queue_free()
	NodeTrial.remove_saves(flow)
