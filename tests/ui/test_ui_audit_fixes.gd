extends RefCounted

const Support := preload("res://tests/ui/test_run_records_261.gd")


static func frame_navigation(t: TestCase, root: Window) -> void:
	t.begin("UI audit · independent group folding preserves page and modal state")
	var f := Support._flow()
	preload("res://tests/run/flow_support.gd").pass_tutorials(f)
	var screen = Support._screen(f, root)
	for group in ["commissions", "logistics", "shelf"]:
		screen.show_tab(group)
		for i in 3:
			var sub: String = screen.sub_tab()
			screen.toggle_group(group)
			t.eq(screen.tab(), group, "fold keeps active group")
			t.eq(screen.sub_tab(), sub, "fold keeps active subpage")
			t.eq(screen._expanded_group, "", "arrow folds")
			screen.toggle_group(group)
			t.eq(screen._expanded_group, group, "arrow expands")
			t.eq(screen.tab(), group, "expand keeps content")
		screen.toggle_group(group)
		screen.toggle_tab(group)
		t.eq(screen._expanded_group, group, "label reopens collapsed active group")
	screen.show_tab("warehouse")
	t.eq(screen._expanded_group, "logistics", "CAMP-TIDY-01: pages without a group show the three camp places")
	t.check(screen.navigation_width() >= screen._nav_content.get_combined_minimum_size().x, "budget uses real navigation minimum")
	screen.show_tab("expedition")
	screen.toggle_system_menu()
	t.check(not screen._new_run_btn.visible, "system modal blocks detached expedition action")
	screen.system_settings()
	t.check(not screen._new_run_btn.visible, "nested settings cannot expose expedition action")
	screen.close_system_settings()
	t.check(not screen._new_run_btn.visible, "returning to system menu keeps background action hidden")
	screen.toggle_system_menu()
	t.check(screen._new_run_btn.visible, "closing system modal restores action")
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
		t.eq(records._item_tip, null, "returning list releases tooltip owner")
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
	t.begin("UI audit · nursery follows assigned width, not its inflated container width")
	var f := Support._flow()
	var panel = load("res://ui/game/nursery_panel.gd").new()
	root.add_child(panel)
	panel.setup(f)
	var view: InventoryView = panel.field_view
	for width in [350.0, 700.0, 350.0]:
		panel._body.size.x = 1000.0
		panel.fit_width(width)
		t.check(panel.get_combined_minimum_size().x <= width, "responsive minimum fits assigned column")
		t.eq(panel._slips.columns, 1 if width < 400 else 3, "columns use budget even when old body is too wide")
		t.eq(panel._field_row.vertical, width < 400, "harvest moves below field in narrow layout")
		t.eq(panel.field_view, view, "resize preserves registered drag target")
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
	t.begin("UI audit · long record columns reflow without shrinking the selected text tier")
	var row := RecordRow.new()
	root.add_child(row)
	row.size = Vector2(700, 44)
	row.setup(["Run 1000", "11-30 18:59", "A long English chapter name", "Andreus", "Extracted", "979 points", "Worth 9999 · 999 coins", "999 steps"], UiPalette.GOOD)
	row._reflow()
	t.check(row.custom_minimum_size.y > 44.0, "long columns add height instead of losing characters")
	for i in row.columns.size():
		t.eq(row.column_size(i), UiTheme.sz(20), "column keeps selected font size")
		t.check(row._paragraph(i).get_size().y + 16.0 <= row.custom_minimum_size.y, "wrapped content fits measured row")
	root.remove_child(row)
	row.free()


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
	screen.toggle_group("logistics")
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
		t.eq(payloads[0]["expanded_group"], "", "collapsed navigation stays collapsed")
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
