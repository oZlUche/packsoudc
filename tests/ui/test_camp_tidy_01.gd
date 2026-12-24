## CAMP-TIDY-01：后勤各页收成三处（[CampPages]、[code]ui/game/meta_screen.gd[/code] 的图标排）
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const Flow := preload("res://tests/run/flow_support.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")


## 各页都开放的一份存档
static func all_open() -> GameFlow:
	var f := W178._flow()
	Flow.pass_tutorials(f)
	open_up(f)
	return f


static func open_up(f: GameFlow) -> void:
	var c := f.meta.commissions
	for who in ["growers", "pantheon", "society", "greylamp"]:
		c.arrived[who] = 1
		f.meta.set_flag(StringName("arrival_seen_" + who), 1)
	c.rep["society"] = 50
	for grant in ["market", "smithy", "tech", "nursery", "alchemy", "canteen"]:
		c.grants[grant] = true
	f.meta.vault.value = 1
	f.meta.boss_kills = 1
	f.meta.extractions = MetaState.FrontStall.OPENS_AT
	f.meta.fair = {"open": true, "n": 1, "seed": 7, "stalls": CampFair.STALLS.slice(0, 6), "done": {}, "told": true}
	if f.characters.is_empty():
		f.characters = GameFlow.load_characters()


static func _red(b: Control) -> int:
	var d := b.get_node_or_null("RedDot") as RedDot
	return d.count if d != null and d.visible else 0


static func _press(b: Button) -> void:
	b.pressed.emit()


static func frame_reach(t: TestCase, root: Window) -> void:
	t.begin("CAMP-TIDY-01 · 每一页从哪儿出发都两下：点【快捷导航】、点那一页；跳转直达；看到哪一页存得住")
	var f := all_open()
	var s: Control = W178._screen(f, root)
	var icons: Dictionary = s.sub_tab_buttons()
	var nav: CampNav = s.camp_nav()
	t.eq(icons.size(), 12, "十二页都在")
	for page: String in CampPages.pages():
		s.show_tab("expedition")
		t.check(not nav.visible, "总览里导航收着")
		_press(s.camp_bar().nav_btn)
		t.check((icons[page] as Button).is_visible_in_tree(), "%s：第一下以后看得见" % page)
		_press(icons[page])
		t.check(s.page() == page and not nav.visible, "第二下到了，导航收起")
		t.eq(icons.keys().filter(func(k: String) -> bool: return (icons[k] as Button).button_pressed), [page], "只有这一页按着")
		s.show_tab("expedition")
		s._commissions.facility_requested.emit(StringName(page))
		t.eq(s.page(), page, "委托跳过来直达")
		s.show_tab("codex")
		s.show_tab(page)
		t.check(s.page() == page and s.shelf_open() == "", "从图鉴那扇窗跳过来，窗收起")
	s.show_tab("vault")
	s.show_tab("puzzles")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items)
	t.eq(back.camp_pages, f.meta.camp_pages, "存得住")
	s.queue_free()
	W178._cleanup()


static func frame_few(t: TestCase, root: Window) -> void:
	t.begin("CAMP-TIDY-01 · 没开放的不列；后来开的当场补上")
	var f := W178._flow()
	Flow.pass_tutorials(f)
	var s: Control = W178._screen(f, root)
	t.eq(s.sub_tab_buttons().keys(), ["market", "smithy", "puzzles"], "只有三页")
	f.meta.boss_kills = 1
	s.show_tab("market")
	t.check(s.sub_tab_buttons().has("gallery"), "打赢首领：陈列室补上")
	t.eq([_red(s.sub_tab_buttons()["gallery"]), _red(s.camp_bar().nav_btn)], [1, 1], "头一次开放：红点，【快捷导航】跟着写")
	s.show_tab("gallery")
	t.eq([_red(s.sub_tab_buttons()["gallery"]), _red(s.camp_bar().nav_btn)], [0, 0], "看过就没")
	s.queue_free()
	W178._cleanup()


static func frame_dots(t: TestCase, root: Window) -> void:
	t.begin("CAMP-TIDY-01 · 红点：能领的、做好了等着拿的；看过就没，再多出来又挂；老存档已经开着的不挂")
	var f := all_open()
	var s: Control = W178._screen(f, root)
	var icons: Dictionary = s.sub_tab_buttons()
	t.eq(icons.keys().filter(func(k: String) -> bool: return _red(icons[k]) > 0), ["pantheon"], "头一回打开：只有能解锁一座的万神院")
	s.show_tab("pantheon")
	s.show_tab("expedition")
	f.meta.vault.add_closing("a", 100, 50)
	f.meta.vault.add_closing("b", 100, 50)
	f.meta.funds += 10
	f.sow_crop(0, &"rope_hemp")
	for k in 3:
		Nursery.advance(f.meta, "x%d" % k)
	s._refresh()
	t.check(f.nursery_ripe(), "地熟了")
	t.eq([_red(icons["vault"]), _red(icons["nursery"])], [2, 1], "能领的两份，熟了的一块")
	t.eq(_red(s.camp_bar().nav_btn), 3, "【快捷导航】是合计")
	t.check((icons["nursery"].get_node("RipeMark") as Control).visible, "苗圃那颗挂「可收获」小图")
	s.show_tab("vault")
	t.eq([_red(icons["vault"]), _red(s.camp_bar().nav_btn)], [0, 1], "看过宝库：没了，合计少两份")
	s.show_tab("expedition")
	f.meta.vault.add_closing("c", 100, 50)
	s._refresh()
	t.eq(_red(icons["vault"]), 1, "又多一份：只写新的")
	s.queue_free()
	W178._cleanup()


static func frame_keys(t: TestCase, root: Window) -> void:
	t.begin("CAMP-TIDY-01 · 键盘和手柄：上下在导航里走，确认就换页")
	var f := all_open()
	var s: Control = W178._screen(f, root)
	s.show_tab("smithy")
	var icons: Dictionary = s.sub_tab_buttons()
	_press(s.camp_bar().nav_btn)
	(icons["smithy"] as Button).grab_focus()
	for want: String in ["alchemy", "nursery", "canteen"]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_DPAD_DOWN
		e.pressed = true
		root.push_input(e)
		t.eq(root.gui_get_focus_owner(), icons[want], "手柄往下：%s" % want)
	for pressed in [true, false]:
		var ok := InputEventKey.new()
		ok.keycode = KEY_ENTER
		ok.pressed = pressed
		root.push_input(ok)
	t.eq(s.page(), "canteen", "回车：换到食堂")
	_press(s.camp_bar().nav_btn)
	(icons["canteen"] as Button).grab_focus()
	var up := InputEventKey.new()
	up.keycode = KEY_UP
	up.pressed = true
	root.push_input(up)
	t.eq(root.gui_get_focus_owner(), icons["nursery"], "键盘往上")
	t.check(icons.values().all(func(b: Button) -> bool: return b.text != ""), "每颗都写着名字")
	s.queue_free()
	W178._cleanup()


static func frame_fit(t: TestCase, root: Window) -> void:
	t.begin("CAMP-TIDY-01 · 三档字号、中英文：导航整块在屏幕里，字不裸")
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for tier in [&"small", &"medium", &"large"]:
			UiTheme.with_text_size(tier, func():
				var s: Control = W178._screen(all_open(), root)
				s.show_tab("smithy")
				var need: Vector2 = (s.camp_nav().get_child(0) as Control).get_combined_minimum_size()
				t.check(need.x <= 1800.0 and need.y <= 900.0, "%s %s：%s" % [lang, tier, need])
				t.eq(Bare.audit(s.camp_nav(), "nav"), [] as Array[String], "导航没有裸字")
				s.free())
	UiText.lang = "zh"
	W178._cleanup()


static func run_places(t: TestCase) -> void:
	t.begin("CAMP-TIDY-01 · 各页各归一处，不重不漏；存档里认不得的丢掉")
	var pages := CampPages.pages()
	t.eq(pages.size(), 12, "十二页")
	t.check(pages.all(func(p: String) -> bool: return pages.count(p) == 1 and CampPages.place_of(p) != ""), "各在一处")
	t.eq(CampPages.from_save({"at": "x", "last": {"trade": "smithy", "craft": "alchemy"}, "seen": {"vault": 2.0, "x": 1}}), {"last": {"craft": "alchemy"}, "seen": {"vault": 2}}, "认不得的丢掉")
	t.eq(CampPages.from_save(null), {}, "老存档没有")
