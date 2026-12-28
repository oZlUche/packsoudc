## 清单 83–85：弹窗、子页开着时，Tab 只在窗里走、回车不动底下、Esc 只关最上面那扇；搜索和战利品按回车 = 全部拾取
extends RefCounted

const T180 := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Acts := preload("res://tests/ui/test_role_actions_01.gd")
const Gambler := preload("res://tests/ui/test_gambler_cards_ui.gd")
const Bet := preload("res://tests/ui/test_gambler_ui.gd")
const PREFIX := "modal_keys_85"


static func _game(root: Window, unlock_all: bool = true) -> Node:
	var game := T180._game(root, PREFIX, unlock_all)
	Support.pass_tutorials(game.flow)
	return game


static func _done(game: Node) -> void:
	NodeTrial.leave(game.flow)
	game.free()
	Support.cleanup(PREFIX)


static func _frames(root: Window, n: int = 3) -> void:
	for i in n:
		await root.get_tree().process_frame


static func _press(root: Window, code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await root.get_tree().process_frame


## 按八下 Tab，每一下都得停在 [param box] 里
static func _tabs(t: TestCase, root: Window, box: Control, what: String) -> void:
	var out: Array[String] = []
	for i in 8:
		await _press(root, KEY_TAB)
		var at := root.gui_get_focus_owner()
		if at == null or not box.is_ancestor_of(at):
			out.append(str(at))
	t.eq(out, [] as Array[String], "%s：Tab 只在窗里走" % what)
	if root.gui_get_focus_owner() != null:
		root.gui_get_focus_owner().release_focus()


static func wait_shop(t: TestCase, root: Window) -> void:
	t.begin("私人商店的小页：Tab 不出去，Esc 只关小页（83、85）")
	t.hold()
	var game := _game(root, false)
	var f: GameFlow = game.flow
	t.eq(Acts.prepare(t, game, &"collector"), "", "开局")
	f.run.wallet.balance = 20000
	f.open_private_shop()
	await _frames(root, 8)
	FirstWindow.shut()
	var s = game.overlay()
	for what: String in ["服务", "拍卖"]:
		if what == "服务":
			s.open_services()
		else:
			s.open_pick(&"auction")
		await _tabs(t, root, s.services_page(), what)
		await _press(root, KEY_ESCAPE)
		t.eq([s.services_page(), f.screen], [null, GameFlow.Screen.SHOP], "%s：Esc 只关小页" % what)
	t.eq(f.run.wallet.balance, 20000, "没花钱")
	await _press(root, KEY_ESCAPE)
	t.eq(f.screen, GameFlow.Screen.MAP, "再按一次才离店")
	_done(game)
	t.release()


static func wait_loot(t: TestCase, root: Window) -> void:
	t.begin("搜索、战利品：回车 = 全部拾取，拿空再按 = 关（84）")
	t.hold()
	for kind: String in ["search", "battle"]:
		var game := _game(root)
		var f: GameFlow = game.flow
		NodeTrial.enter(f, {"kind": kind, "seed": 3} if kind == "search" else {"kind": kind, "id": "raider", "seed": 3})
		if kind == "search":
			f.choose_event(0)
		else:
			f.run.events.smite_pending_battle()
			f._flush()
			for guard in 4:
				if f.screen != GameFlow.Screen.LOOT:
					f.resume()
		await _frames(root, 8)
		FirstWindow.shut()
		var s = game.overlay()
		s.skip_reveal()
		await _frames(root)
		var was: int = f.screen
		t.check(s._quick.visible and s._container.item_count() > 0, "%s：有东西，摆的是快捷键" % kind)
		await _press(root, KEY_ENTER)
		t.eq([s._container.item_count(), f.screen], [0, was], "%s：一下拿空，人还在这一屏" % kind)
		await _press(root, KEY_ENTER)
		t.check(f.screen != was, "%s：再按就关" % kind)
		_done(game)
	t.release()


static func wait_fold(t: TestCase, root: Window) -> void:
	t.begin("改包窗：Tab 不出去，回车不翻页，Esc 只关窗（85）")
	t.hold()
	var game := _game(root)
	var f: GameFlow = game.flow
	f.meta.tech_levels["bag_fold"] = 3
	f.derive_techs()
	var s = game.base()
	s.show_page(1)
	await _frames(root)
	FirstWindow.shut()
	var box: BagFoldBox = null
	for b: ItemInstance in s.board.bags():
		if box == null:
			box = s.open_fold(b.uid)
	t.not_null(box, "开了")
	await _frames(root)
	FirstWindow.shut()     # 头一次来的说明窗也弹了，先收掉
	await _tabs(t, root, box, "改包")
	await _press(root, KEY_ENTER)
	t.eq(s._page, 1, "回车没翻页")
	await _press(root, KEY_ESCAPE)
	t.check(ModalFocus.top_in(s) == null and s._page == 1, "Esc 只关窗")
	_done(game)
	t.release()


static func wait_prebattle(t: TestCase, root: Window) -> void:
	t.begin("战前屏、事件屏的抛包窗（85）")
	t.hold()
	for spec: Dictionary in [{"kind": "battle", "id": "raider"}, {"kind": "search"}]:
		var game := _game(root)
		NodeTrial.enter(game.flow, spec)
		await _frames(root, 8)
		FirstWindow.shut()
		var s = game.overlay()
		var was: int = game.flow.screen
		var stop := root.gui_get_focus_owner()
		var box: Control = s.escape_bag_modal(s.close_escape_bag)
		if spec["kind"] == "battle":
			s._toss_shade = box
		else:
			s._escape_shade = box
		await _tabs(t, root, box, spec["kind"])
		for code: Key in [KEY_ENTER, KEY_SPACE, KEY_1, KEY_B]:
			await _press(root, code)
		t.eq([game.flow.screen, ModalFocus.top_in(s)], [was, box], "回车、空格、数字、B 都没动底下")
		await _press(root, KEY_ESCAPE)
		await _frames(root)
		t.eq([game.flow.screen, ModalFocus.top_in(s), root.gui_get_focus_owner()], [was, null, stop], "Esc 只关窗")
		_done(game)
	t.release()


static func wait_map(t: TestCase, root: Window) -> void:
	t.begin("地图：选牌、背包、暂停、「获得」几扇叠着，键只归最上面那扇")
	t.hold()
	var game := _game(root)
	var f: GameFlow = game.flow
	NodeTrial.enter(f, {"kind": "search"})
	f.choose_event(1)
	await _frames(root, 8)
	FirstWindow.shut()
	var s = game.base()
	while s._coach != null:
		s._coach.next()
		await _frames(root, 1)
	var lv := LevelModule.of(f.run)
	lv.gain(float(lv.rules().total_for(4)) + 1.0, &"test")
	t.check(s.show_level_pick() or s.level_pick_open(), "选牌开了")
	await _frames(root)
	while s._coach != null:
		s._coach.next()
		await _frames(root, 1)
	await _tabs(t, root, s._level_pick, "选牌")
	await _press(root, KEY_B)
	t.check(s.bag_open(), "选牌时 B 照样翻背包")
	await _tabs(t, root, s._bag, "背包")
	await _press(root, KEY_B)
	t.check(not s.bag_open() and s._level_pick != null, "再按 B 只收背包")
	await _press(root, KEY_B)
	await _press(root, KEY_ESCAPE)
	t.check(not s.bag_open() and s._level_pick != null, "Esc 也先收背包，选牌留着（86）")
	await _press(root, KEY_ESCAPE)
	t.check(s._level_pick == null and not s.pause_open(), "再按一次才收选牌")
	s.show_level_pick()
	s.close_level_pick()
	s._gift_queue.append(ItemInstance.create(f.items.get_def(&"knife")))
	s._show_gifts()
	await _tabs(t, root, s.gift_popup(), "获得")
	await _press(root, KEY_B)
	t.check(not s.bag_open(), "「获得」开着：B 不翻背包")
	await _press(root, KEY_ESCAPE)
	t.check(s.gift_popup() == null and not s.pause_open(), "Esc 只关「获得」")
	await _press(root, KEY_ESCAPE)
	t.check(s.pause_open(), "没窗了：Esc 是暂停")
	await _tabs(t, root, s._pause, "暂停")
	s.show_recent()
	await _tabs(t, root, s._recent, "最近记录")
	await _press(root, KEY_ESCAPE)
	t.check(not s.recent_open() and s.pause_open(), "Esc 只关最近记录")
	s.pause_settings()
	await _tabs(t, root, s._pause_settings, "暂停里的设置")
	s.close_pause_settings()
	s.pause_encyclopedia()
	await _tabs(t, root, s._pause_book, "暂停里的百科")
	s.close_pause_encyclopedia()
	s.toggle_pause()
	game.open_codex("")
	await _frames(root)
	await _tabs(t, root, game.codex(), "百科")
	await _press(root, KEY_B)
	t.check(not s.bag_open(), "百科开着：B 不翻背包")
	await _press(root, KEY_ESCAPE)
	t.check(game.codex() == null and not s.pause_open(), "Esc 只关百科")
	_done(game)
	t.release()


static func wait_bet(t: TestCase, root: Window) -> void:
	t.begin("赌徒的押注窗")
	t.hold()
	var game: Variant = Gambler._open(root, [])
	var f: GameFlow = game.flow
	t.check(Support.walk_to(f, Bet._nearest(f.run, &"search"), GameFlow.Screen.EVENT), "走到搜索点")
	await _frames(root, 8)
	FirstWindow.shut()
	var s: Variant = game.overlay()
	s._option_btns[0].pressed.emit()
	await _frames(root)
	t.not_null(s._bet, "先问押不押")
	for c in root.find_children("*", "CoachOverlay", true, false):
		c.free()
	await _tabs(t, root, s._bet, "押注")
	await _press(root, KEY_ESCAPE)
	t.eq([s._bet, f.screen], [null, GameFlow.Screen.EVENT], "Esc 只关窗")
	Gambler._done(game)
	t.release()


static func wait_meta(t: TestCase, root: Window) -> void:
	t.begin("营地：通知、获得、系统菜单、陈列室那张纸")
	t.hold()
	var game := _game(root)
	game.flow.show_meta()
	await _frames(root)
	var s = game.base()
	s.show_tab("commissions")
	FirstWindow.shut()
	if s._arrival != null:
		s._arrival.free()
		s._arrival = null
	s._stone_notice(&"", null, "", [["A", func() -> void: pass, true], [UiText.t("hand_in.cancel"), s.close_hand_in, false]])
	await _tabs(t, root, s._arrival, "通知")
	await _press(root, KEY_ESCAPE)
	t.eq([s._arrival, s._tab], [null, "commissions"], "Esc 只关通知")
	s._camp_gift_page(null, Label.new(), "")
	await _tabs(t, root, s._camp_gift_popup, "获得")
	await _press(root, KEY_ESCAPE)
	t.eq([s._camp_gift_popup, s._tab], [null, "commissions"], "Esc 只关「获得」")
	var sheet: ColorRect = preload("res://ui/game/gallery_sheet.gd").open(s, "", Control.new())
	await _tabs(t, root, sheet, "陈列室")
	await _press(root, KEY_ESCAPE)
	t.eq([ModalFocus.top_in(s), s._tab], [null, "commissions"], "Esc 只关那张纸")
	s.toggle_system_menu()
	await _tabs(t, root, s._sys_menu, "系统菜单")
	await _press(root, KEY_ESCAPE)
	t.eq([s._sys_menu, s._tab], [null, "commissions"], "Esc 只关菜单")
	_done(game)
	t.release()
