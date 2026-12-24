extends RefCounted

const Support := preload("res://tests/ui/test_run_records_261.gd")


static func frame_navigation(t: TestCase, root: Window) -> void:
	t.begin("UI audit · system modal covers the overview; badges stay with their host")
	var f := Support._flow()
	preload("res://tests/run/flow_support.gd").pass_tutorials(f)
	var screen = Support._screen(f, root)
	screen.toggle_system_menu()
	t.check(screen._sys_menu.get_index() > screen._margin.get_index() or screen._sys_menu.z_index > 0, "system modal covers the expedition action")
	screen.toggle_system_menu()
	t.check(screen.expedition_board().start_btn.is_visible_in_tree(), "closing system modal restores action")
	var host := Button.new()
	screen.add_child(host)
	for count in [0, 1, 24]:
		var dot := RedDot.attach(host, count)
		t.eq(dot.visible, count > 0, "badge preserves count visibility")
		t.eq(dot.z_index, host.z_index, "badge belongs to host layer below later modal")
		t.eq(dot.mouse_filter, Control.MOUSE_FILTER_IGNORE, "badge never intercepts clicks")
		t.eq(host.get_child_count(), 1, "recount does not duplicate badge")
	root.remove_child(screen)
	screen.free()
	Support._cleanup()


static func frame_records(t: TestCase, root: Window) -> void:
	t.begin("UI audit · record items have read-only full definitions and deterministic cleanup")
	var f := Support._flow()
	preload("res://tests/run/flow_support.gd").pass_tutorials(f)
	Support._run(f.meta, 15)
	f.meta.history[0]["items"] = ["knife", "missing_legacy_item"]
	var records := RunRecordsWindow.new()
	root.add_child(records)
	records.setup(f, UiPalette.cjk_font())
	for i in 3:
		records.show_detail(0)
		var tiles := _tiles(records)
		t.eq(tiles.size(), 1, "known item has card, removed definition has placeholder")
		var tile := tiles[0] as CodexTile
		t.eq(tile.focus_mode, Control.FOCUS_ALL, "keyboard can access full name")
		t.check(tile.hovered.has_connections() and tile.pressed.has_connections(), "hover and click open definition")
		tile.hovered.emit(tile)
		t.check(records._item_tip.is_showing(), "hover displays item")
		t.check(records._item_tip.text().contains(Names.of(tile.def)), "full name matches record ID")
		t.eq(records._item_tip._fav_def, null, "history tooltip cannot change favorites")
		tile.unhovered.emit(tile)
		t.check(not records._item_tip.is_showing(), "leaving card closes tooltip")
		tile.pressed.emit(tile)
		t.check(records._item_tip.is_showing(), "click gives equivalent detail access")
		records.hide()
		t.check(not records._item_tip.is_showing(), "closing window releases tooltip even if pinned")
		records.show()
		records.show_list()
		t.check(not records._item_tip.is_showing(), "relisting leaves no tooltip open")
	root.remove_child(records)
	records.free()
	Support._cleanup()


static func _tiles(node: Node) -> Array[CodexTile]:
	var result: Array[CodexTile] = []
	for c in node.get_children():
		if c is CodexTile:
			result.append(c)
		result.append_array(_tiles(c))
	return result


static func frame_nursery(t: TestCase, root: Window) -> void:
	t.begin("UI audit · 苗圃：左田右表在整页宽里放得下，换栏后地还接着拖拽层")
	var f := Support._flow()
	var panel = load("res://ui/game/nursery_panel.gd").new()
	root.add_child(panel)
	panel.setup(f)
	t.check(panel.get_combined_minimum_size().x <= 1700.0, "最窄宽度放得进整页（%s）" % panel.get_combined_minimum_size())
	t.check(panel.field_view.is_inside_tree() and panel.field_view.inventory == f.meta.nursery.field(0), "地在")
	t.eq(panel.list_scroll().horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED, "表不横着滚")
	root.remove_child(panel)
	panel.free()
	Support._cleanup()


static func frame_modal_focus(t: TestCase, root: Window) -> void:
	t.begin("UI audit · modal keyboard focus loops locally and returns to the trigger")
	var trigger := Button.new()
	root.add_child(trigger)
	trigger.grab_focus()
	var modal := VBoxContainer.new()
	root.add_child(modal)
	var first := Button.new()
	var second := Button.new()
	modal.add_child(first)
	modal.add_child(second)
	ModalFocus.open(modal)
	var guard := modal.get_node("ModalFocus") as ModalFocus
	guard.focus_first()
	t.eq(root.gui_get_focus_owner(), first, "initial focus enters modal")
	var ring := first.get_theme_stylebox("focus") as StyleBoxFlat
	t.check(ring != null and not ring.draw_center and ring.shadow_size == 0, "plain button focus ring is a border only, no filled shadow over the button")
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	guard._input(tab)
	t.eq(root.gui_get_focus_owner(), second, "Tab advances inside modal")
	guard._input(tab)
	t.eq(root.gui_get_focus_owner(), first, "Tab wraps without reaching background")
	tab.shift_pressed = true
	guard._input(tab)
	t.eq(root.gui_get_focus_owner(), second, "Shift Tab wraps backwards")
	ModalFocus.close(modal)
	t.eq(root.gui_get_focus_owner(), trigger, "close restores triggering control")
	root.remove_child(modal)
	modal.free()
	root.remove_child(trigger)
	trigger.free()


static func frame_modal_focus_scroll_key(t: TestCase, root: Window) -> void:
	t.begin("UI audit · scroll keys keep their scroll art when they hold modal focus (system menu, author 12-03)")
	var modal := VBoxContainer.new()
	root.add_child(modal)
	var key := ScrollKey.make("返回主菜单", func(): pass)
	modal.add_child(key)
	modal.add_child(ScrollKey.make("设置", func(): pass))
	ModalFocus.open(modal)
	(modal.get_node("ModalFocus") as ModalFocus).focus_first()
	t.eq(root.gui_get_focus_owner(), key, "first scroll key takes focus")
	t.eq(key.get_theme_stylebox("focus"), key.get_theme_stylebox("hover"), "focused scroll key lights up as its own hover scroll")
	root.remove_child(modal)
	modal.free()


static func frame_record_text(t: TestCase, root: Window) -> void:
	t.begin("UI audit · long record entries reflow without shrinking the selected text tier")
	var cols := ["Run 1000", "11-30 18:59", "A long English chapter name", "Andreus", "Defeated · lost to the core after a long fight", "979 points"]
	var row := RunRecordsWindow.entry_of(cols, func(): pass)
	var short := RunRecordsWindow.entry_of(["Run 1", "11-30 18:59", "", "", "Extracted", "9 points"], func(): pass)
	for r: Button in [row, short]:
		root.add_child(r)
		r.size = Vector2(300, 44)
		r.notification(CanvasItem.NOTIFICATION_DRAW)     # 按键画的时候才按现宽折行（平时下一帧自己画）
	t.check(row.autowrap_mode != TextServer.AUTOWRAP_OFF and not row.clip_text, "long entries wrap, never clip")
	t.check(row.get_minimum_size().y > short.get_minimum_size().y, "long entries add height instead of losing characters")
	t.eq(row.get_theme_font_size("font_size"), short.get_theme_font_size("font_size"), "entry keeps selected font size")
	for r: Button in [row, short]:
		root.remove_child(r)
		r.free()


static func frame_settings_remake(t: TestCase, root: Window) -> void:
	t.begin("UI audit · text-size changes rebuild explicit fonts while preserving base session selection")
	var keep_settings := GameSettings.new()
	keep_settings.text_size = UiTheme.text_size
	keep_settings.bg_theme = UiPalette.bg_theme
	var f := Support._flow()
	f.settings = GameSettings.new()
	preload("res://tests/run/flow_support.gd").pass_tutorials(f)
	var screen = Support._screen(f, root)
	screen.show_tab("smithy")
	var payloads: Array[Dictionary] = []
	screen.remake_requested.connect(func(payload: Dictionary): payloads.append(payload))
	screen.toggle_system_menu()
	screen.system_settings()
	var settings = screen._sys_settings
	var guard: Node = settings.get_node("ModalFocus")
	settings.set_text_size(&"large" if f.settings.text_size != &"large" else &"medium")
	t.eq(settings.get_node_or_null("ModalFocus"), guard, "settings content rebuild retains its modal focus guard")
	screen.close_system_settings()
	t.eq(payloads.size(), 1, "changed explicit font size requests exactly one reconstruction")
	if not payloads.is_empty():
		t.eq(payloads[0]["tab"], "smithy", "current facility survives reconstruction")
		t.check(payloads[0]["system_menu"], "settings returns to system menu")
	root.remove_child(screen)
	screen.free()
	Support._cleanup()
	UiPalette.apply(keep_settings)


static func frame_recipe_caption(t: TestCase, root: Window) -> void:
	t.begin("UI audit · recipe names wrap at readable size and disabled names retain contrast")
	var cell := RecipeCell.make(&"test", null, "Moonblessed Silver Longsword", Vector2(170, 170), 0.55)
	root.add_child(cell)
	cell.size = Vector2(170, 170)
	var plate := cell.plate_rect()
	var paragraph := cell.name_paragraph(plate.size.x - 8.0 * cell._k)
	t.check(paragraph.get_size().y <= plate.size.y, "two-line caption stays within name plate")
	t.check(cell.art_rect().end.y < plate.position.y, "caption does not overlap item art")
	t.check(UiTheme.contrast(RecipeCell.INK_OFF, RecipeCell.PLATE_OFF) >= 4.5, "disabled recipe name remains readable")
	root.remove_child(cell)
	cell.free()
