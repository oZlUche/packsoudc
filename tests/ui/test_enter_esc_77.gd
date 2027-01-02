## 清单 77–80：键盘停在一颗键上，回车只按那颗键；窗弹着，Esc 只关窗、回车不动底下那一屏
extends RefCounted

const T180 := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "enter_esc_77"


static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	return e


static func _game(root: Window) -> Node:
	var game := T180._game(root, PREFIX)
	Support.pass_tutorials(game.flow)
	return game


static func _done(game: Node) -> void:
	game.free()
	Support.cleanup(PREFIX)


static func frame_setup(t: TestCase, root: Window) -> void:
	t.begin("出征页：停在键上回车不翻页；鼠标点过的照旧翻；说明窗弹着不翻")
	var game := _game(root)
	var s = game.base()
	var stop := s.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled and b.focus_mode == Control.FOCUS_ALL)[0] as Button
	stop.grab_focus()
	s._unhandled_key_input(_key(KEY_ENTER))
	t.eq(s._page, 0, "停在键上：不翻页")
	stop.grab_focus(true)
	s._unhandled_key_input(_key(KEY_ENTER))
	t.eq(s._page, 1, "鼠标点过的：照旧【继续】")
	s.show_page(0)
	stop.release_focus()
	game.flow.meta.coach_seen.clear()
	FirstWindow.shut()
	FirstWindow.offer(s, game.flow, &"layout_book")
	t.check(FirstWindow.showing(), "说明窗弹着")
	s._unhandled_key_input(_key(KEY_ENTER))
	t.eq(s._page, 0, "底下不翻页")
	FirstWindow.shut()
	_done(game)


static func frame_meta(t: TestCase, root: Window) -> void:
	t.begin("营地：路单、确认窗开着，Esc 只关窗，人留在原来那一页；再按才退")
	var game := _game(root)
	game.flow.show_meta()
	var s = game.base()
	s.show_tab("commissions")
	FirstWindow.shut()
	RoadSheet.open(s, game.flow, SameRoad.DAY)
	t.check(game.escape() and NoticeModal.top_on(s) == null, "路单关了")
	t.eq(s._tab, "commissions", "页面没动")
	var hit := [0]
	NoticeModal.open(s, "", "", [["", func() -> void: hit[0] += 1, true]])
	t.check(game.escape() and NoticeModal.top_on(s) == null, "确认窗关了")
	t.eq([s._tab, hit[0]], ["commissions", 0], "页面没动，也没当成点了")
	game.escape()
	t.eq(s._tab, "expedition", "没窗了：退回总览")
	_done(game)


static func frame_prebattle(t: TestCase, root: Window) -> void:
	t.begin("战前屏：弹着窗、停在键上，回车都不开战")
	var game := _game(root)
	NodeTrial.enter(game.flow, {"kind": "battle", "id": "raider"})
	var s = game.overlay()
	NoticeModal.open(s, "", "", [["", Callable(), true]])
	game._shortcut_input(_key(KEY_ENTER))
	t.eq(game.overlay(), s, "弹着窗：不开战")
	t.check(game.escape() and NoticeModal.top_on(s) == null and game.overlay() == s, "Esc 只关窗")
	var stop := s.find_child("RemedyPolicy", true, false) as Button
	stop.grab_focus()
	game._shortcut_input(_key(KEY_ENTER))
	t.eq(game.overlay(), s, "停在【用药】上：不开战")
	stop.release_focus()
	game._shortcut_input(_key(KEY_ENTER))
	t.eq(game.overlay().screen, GameFlow.Screen.BATTLE, "没停在键上：照旧开战")
	NodeTrial.leave(game.flow)
	_done(game)


static func frame_focus_back(t: TestCase, root: Window) -> void:
	t.begin("关窗还焦点：鼠标开的不亮框，键盘开的照旧（69）")
	for mouse: bool in [true, false]:
		var b := Button.new()
		var w := Control.new()
		root.add_child(b)
		root.add_child(w)
		b.grab_focus(mouse)
		ModalFocus.open(w)
		b.release_focus()
		ModalFocus.close(w)
		t.eq([b.has_focus(), b.has_focus(true)], [true, not mouse], "鼠标开的 %s" % mouse)
		w.free()
		b.free()


static func _press(root: Window, code: Key) -> void:
	for down: bool in [true, false]:
		var e := _key(code)
		e.pressed = down
		Input.parse_input_event(e)
		await root.get_tree().process_frame


static func wait_map_dish(t: TestCase, root: Window) -> void:
	t.begin("地图背包里弹着「换掉这一道？」：B 不收背包，【吃】照样算数（81）")
	t.hold()
	var game := _game(root)
	NodeTrial.enter(game.flow, {"kind": "search"})
	game.flow.choose_event(1)
	for i in 5:
		await root.get_tree().process_frame
	FirstWindow.shut()
	var s = game.base()
	while s._coach != null:
		s._coach.next()
		await root.get_tree().process_frame
	var foods: Array[ItemInstance] = []
	for id: StringName in [&"cliff_wing", &"ration"]:
		foods.append(ItemInstance.create(game.flow.items.get_def(id)))
		game.flow.run.board.try_add(foods[-1], true)
	await _press(root, KEY_B)
	s.bag_panel().eat_food(foods[0])
	s.bag_panel().eat_food(foods[1])
	await _press(root, KEY_B)
	t.check(s.bag_open() and NoticeModal.top_on(s) != null, "背包和窗都还开着")
	(NoticeModal.top_on(s) as NoticeModal).key(UiText.t("dish.swap_yes")).pressed.emit()
	t.check(not game.flow.run.board.has_item(foods[1].uid), "吃：换掉了")
	await _press(root, KEY_B)
	t.check(not s.bag_open(), "没窗了：B 照旧收背包")
	NodeTrial.leave(game.flow)
	_done(game)
	t.release()


static func wait_notice_tab(t: TestCase, root: Window) -> void:
	t.begin("询问窗弹着：回车不按底下的键，Tab 只在窗里走，关窗回到原来那颗（82）")
	t.hold()
	var game := _game(root)
	NodeTrial.enter(game.flow, {"kind": "battle", "id": "raider"})
	await root.get_tree().process_frame
	FirstWindow.shut()
	var s = game.overlay()
	var under := s.find_child("RemedyPolicy", true, false) as Button
	under.grab_focus()
	var was := under.text
	var hit := [0]
	var box := NoticeModal.open(s, "", "", [["A", func() -> void: hit[0] += 1], ["B", func() -> void: hit[0] += 10, true]])
	await _press(root, KEY_ENTER)
	t.eq([under.text, hit[0], NoticeModal.top_on(s)], [was, 0, box], "没停在键上：回车什么也不做")
	var seen: Array[bool] = []
	for i in 5:
		await _press(root, KEY_TAB)
		seen.append(box.is_ancestor_of(root.gui_get_focus_owner()))
	t.check(false not in seen, "五下 Tab 都在窗里")
	await _press(root, KEY_ENTER)
	t.eq([hit[0], NoticeModal.top_on(s), under.text], [1, null, was], "回车按的是窗里那颗")
	t.check(under.has_focus(), "回到原来那颗键")
	NodeTrial.leave(game.flow)
	_done(game)
	t.release()
