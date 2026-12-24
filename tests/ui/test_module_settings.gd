extends RefCounted

const Settings := preload("res://ui/game/settings_screen.gd")
const Pawn := preload("res://tests/ui/test_pawn_184.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "module_panel"


static func frame_visibility(t: TestCase, root: Window) -> void:
	t.begin("模块面板 · 玩家版即使存着调试开关也没有入口，开发版不依赖地图调试显示")
	var f := GameFlow.new()
	f.settings_path = Support.paths(PREFIX).settings
	for player in [true, false]:
		DevGate.force_player = player
		f.settings.debug_mode = player
		var settings := Settings.new()
		settings.flow = f
		root.add_child(settings)
		settings.open({})
		if player:
			settings._show_modules(true)
			t.check(settings._modules_tab == null and settings._modules == null, "玩家版不构造面板")
		else:
			t.not_null(settings._modules_tab, "开发版有模块页")
			settings._modules_tab.pressed.emit()
			var panel := settings._modules
			var roster := RunModules.standard()
			roster.append_array([HunterMechanic.new(), ErosionMechanic.new()])
			t.eq(panel._buttons.size(), roster.size(), "覆盖所有标准和难度模块")
			for m in roster:
				var mid: StringName = m.switch_id()
				var toggle := panel._buttons[mid] as Button
				t.check(toggle != null and toggle.button_pressed, "%s 默认允许" % mid)
				var row := toggle.get_parent()
				t.check((row.get_child(2) as Label).text.length() > 8 and (row.get_child(3) as Label).text.length() > 20, "%s 两种说明常显" % mid)
			panel._buttons[&"hunters"].pressed.emit()
			t.eq(GameSettings.load_from(f.settings_path).module_switches.get("hunters"), false, "未开局也能保存")
			var path := f.settings_path
			f.settings_path = "user://missing_panel_dir/unwritable.json"
			panel._buttons[&"wear"].pressed.emit()
			t.check(panel._buttons[&"wear"].button_pressed and panel._feedback.text.contains("Save failed"), "保存失败回滚并提示")
			f.settings_path = path
		settings.free()
	DevGate.force_player = false
	Support.cleanup(PREFIX)


static func frame_pause_panel(t: TestCase, root: Window) -> void:
	t.begin("模块面板 · 从局中暂停菜单切换，当前局和磁盘同步，Esc 逐层返回")
	var game = Pawn._map(root, PREFIX)
	var map = game.base()
	var f: GameFlow = game.flow
	if map.screen != GameFlow.Screen.MAP:
		t.check(false, "进入地图")
		game.queue_free()
		Support.cleanup(PREFIX)
		return
	map.toggle_pause()
	map.pause_settings()
	var settings := map._pause_settings as Settings
	settings._modules_tab.pressed.emit()
	var panel := settings._modules
	var original := WearModule.of(f.run)
	var button := panel._buttons[&"wear"] as Button
	button.pressed.emit()
	t.check(not button.button_pressed and WearModule.of(f.run) == null, "点击立即暂停")
	t.check(panel._states[&"wear"].text.contains("Paused"), "标记已暂停")
	t.eq(GameSettings.load_from(f.settings_path).module_switches.get("wear"), false, "无需离开设置即可读到关闭值")
	t.not_null(HonorModule.of(f.run), "军功仍在运行")
	button.pressed.emit()
	t.check(button.button_pressed and WearModule.of(f.run) == original, "恢复原实例")
	t.eq(GameSettings.load_from(f.settings_path).module_switches.get("wear"), true, "恢复也自动保存")
	t.check(map.escape() and settings._scroll.visible and not panel.visible, "Esc 回常规设置")
	t.check(map.escape() and not map.settings_open() and map.pause_open(), "再次 Esc 回暂停菜单")
	var run := f.run
	game.queue_free()
	if run != null:
		run.dispose()
	Support.cleanup(PREFIX)
