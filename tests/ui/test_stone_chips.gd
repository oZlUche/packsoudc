## 乙 石刻小控件（UI替换美术 kit，作者 18:27 选乙）落在设置屏：选项签 `StoneChip`（选中 = chip_on，宽按粗体留，底色签带色样）、
## 开关行（chip_normal 拉满、左头印）、音量步进件 `StoneStepper`（[−][音效 80%][+]）；滚动条全局换 `kit/sb_*`
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const TechTree := preload("res://tests/meta/test_tech_tree.gd")
const PREFIX := "stone_chips"


static func frame_settings_stone(t: TestCase, root: Window) -> void:
	t.begin("乙 石刻：设置屏的选项签、开关行、音量步进件；滚动条用石槽")
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX)
	f.settings = GameSettings.new()
	var screen = load("res://ui/game/settings_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	root.add_child(screen)
	screen.open({})
	var chips: Array = screen._mode_btns.values() + screen._cursor_btns.values() + screen._bg_btns.values()
	t.check(chips.all(func(b: Button) -> bool: return b is StoneChip and b.toggle_mode), "窗口 / 光标 / 底色都是石签、可切换")
	var on: StoneChip = screen._mode_btns["windowed"]
	t.check(on.button_pressed and (on.get_theme_stylebox("pressed") as StyleBoxTexture).texture == UiTheme.art_cached("kit/chip_on"), "选中用 chip_on")
	t.eq(on.get_combined_minimum_size().y, StoneChip.HEIGHT, "签高 40")
	var bold_w := UiPalette.cjk_font_bold().get_string_size(on.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.sz(StoneChip.FONT_SIZE)).x
	t.check(absf(on.get_combined_minimum_size().x - (bold_w + 2.0 * StoneChip.PAD_X)) <= 1.0, "宽 = 粗体字宽 + 38")
	var bg: StoneChip = screen._bg_btns.values()[0]
	t.check(bg.swatch.a > 0.0, "底色签带色样")
	t.eq((bg.get_theme_stylebox("normal") as StyleBoxTexture).content_margin_left, StoneChip.PAD_X + StoneChip.SWATCH_ROOM, "字往右让出色样")
	var toggles: Array = [screen._auto_close_btn, screen._fades_btn, screen._unlock_all_btn]
	t.check(toggles.all(func(b: Button) -> bool: return b is StoneChip and b.check), "三个开关行是石签开关")
	t.eq((screen._fades_btn.get_theme_stylebox("pressed") as StyleBoxTexture).texture, UiTheme.art_cached("kit/chip_normal"), "开关行开着底也是平的（看左头印）")
	var sfx: StoneStepper = screen._sfx
	t.check(sfx != null and sfx.plate.text == UiText.t("settings.sfx_volume") % roundi(f.settings.sfx_volume * 100.0), "读数写在步进件石牌上（%s）" % (sfx.plate.text if sfx != null else ""))
	if sfx != null:
		var before := sfx.plate.text
		sfx.minus.pressed.emit()
		t.check(sfx.plate.text != before, "点「−」读数跟着变（%s）" % sfx.plate.text)
		t.eq(sfx.minus.custom_minimum_size, Vector2(36, 36), "钮 36 × 36")
	var sb := ThemeDB.get_default_theme().get_stylebox("grabber", "VScrollBar") as StyleBoxTexture
	t.check(sb != null and sb.texture == UiTheme.art_cached("kit/sb_grab_normal"), "竖滚动条把手是石刻")
	var slider := StoneSlider.new()
	var groove := slider._box("kit/slider_groove_h", 14.0)
	t.check(groove != null and groove.texture != UiTheme.art_cached("kit/sb_groove_h"), "作者 12-10：带入现金拖条用自己的石槽，不跟滚动条共用")
	slider.free()
	screen.free()
	Support.cleanup(PREFIX)


## QA-Trial-Viewport P3：普通态用宋体画、选中态用粗体画，留宽要够两态里宽的那个（大字「探 1」宋体比粗体宽 1 像素）
static func frame_chip_both_weights(t: TestCase, root: Window) -> void:
	t.begin("石签：小、中、大三档下「探 1/2/3」普通态和选中态的字都放得下")
	var keep_size := UiTheme.text_size
	for tier in [&"small", &"medium", &"large"]:
		UiTheme.set_text_size(tier)
		for s in ["探 1", "探 2", "探 3", "窗口"]:
			var b: StoneChip = StoneChip.make(s, func() -> void: pass)
			root.add_child(b)
			var fs := b._font_size()
			var regular := UiPalette.cjk_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var bold := UiPalette.cjk_font_bold().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var inner := b.get_combined_minimum_size().x - b.get_theme_stylebox("normal").get_margin(SIDE_LEFT) - StoneChip.PAD_X
			t.check(inner >= maxf(regular, bold), "%s「%s」内宽 %d ≥ 宋体 %d、粗体 %d" % [tier, s, inner, regular, bold])
			t.check(inner <= maxf(regular, bold) + 1.0, "%s「%s」不多留（内宽 %d）" % [tier, s, inner])
			b.free()
	UiTheme.set_text_size(keep_size)


## 二线 12-16 报：签宽按粗体留、平时用常规体画，常规体的数字和空格宽 1 像素，签刚好最小宽时末尾的词被裁掉（「只缺 1」少了「1」）
static func frame_chip_regular_tail(t: TestCase, root: Window) -> void:
	t.begin("石签：宽按粗体留、平时常规体画 —— 常规体比粗体宽时整句照画不裁，粗体选中态与放得下的签照旧居中限宽")
	var keep_size := UiTheme.text_size
	var texts := ["只缺 1", "先 1 层后 10 层", "实回 10", "生命已满", "Missing only 1", "1 stack, then 10"]
	var wider := 0
	for size_id in ["small", "medium", "large"]:
		UiTheme.set_text_size(StringName(size_id))
		UiTheme.refresh()
		var fs := UiTheme.sz(StoneChip.FONT_SIZE)
		for text in texts:
			var regular := UiPalette.cjk_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var bold := UiPalette.cjk_font_bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if regular > bold:
				wider += 1
			for kind in ["chip", "toggle"]:
				var b: StoneChip = StoneChip.make(text, func() -> void: pass) if kind == "chip" else StoneChip.toggle(text, func() -> void: pass)
				root.add_child(b)
				b.size = b.get_combined_minimum_size()
				var at := b.text_layout()
				var tag := "%s %s「%s」平时（常规 %.0f、粗体 %.0f、签宽 %.0f）" % [size_id, kind, text, regular, bold, b.size.x]
				t.check(at["font"] == UiPalette.cjk_font(), tag + "：用常规体")
				t.check(float(at["width"]) < 0.0 or float(at["width"]) >= regular, tag + "：不限宽或限宽放得下整句")
				t.check(float(at["x"]) >= 0.0 and float(at["x"]) + regular <= b.size.x, tag + "：整句在签里")
				var left := b.get_theme_stylebox("normal").get_margin(SIDE_LEFT)
				if kind == "chip" and regular <= b.size.x - left - StoneChip.PAD_X:
					t.check(at["align"] == HORIZONTAL_ALIGNMENT_CENTER and is_equal_approx(float(at["x"]), left), tag + "：放得下照旧居中限宽")
				if kind == "chip":
					b.set_pressed_no_signal(true)
					var on := b.text_layout()
					t.check(on["font"] == UiPalette.cjk_font_bold() and on["align"] == HORIZONTAL_ALIGNMENT_CENTER and is_equal_approx(float(on["width"]), b.size.x - left - StoneChip.PAD_X), tag.replace("平时", "选中") + "：粗体照旧居中限宽")
				b.free()
		var e: StoneChip = StoneChip.entry(texts[0], func() -> void: pass)
		root.add_child(e)
		e.size = Vector2(60, StoneChip.ENTRY_HEIGHT)
		var ea := e.text_layout()
		t.check(is_equal_approx(float(ea["width"]), 60.0 - StoneChip.ENTRY_TEXT_X - 8.0), "%s 目录条照旧限宽（长标题本来就裁）" % size_id)
		e.free()
	t.check(wider > 0, "样本里确有常规体比粗体宽的（%d 个），不然这条测不到" % wider)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()


static func frame_base_stone(t: TestCase, root: Window) -> void:
	t.begin("乙 石刻：基地 —— 筛选牌两个下拉是木牌框 + 箭头 + 浅纸弹出单、一键出售主档木牌、成就筛选木牌、科技节点木牌 + 选中圈、升级主档木牌、图鉴浅格")
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX + "b", 10000.0)
	var screen = load("res://ui/game/meta_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	screen.screen = GameFlow.Screen.META
	root.add_child(screen)
	screen.open({})
	var tools: WarehouseTools = screen.warehouse_tools()     # 268：出售页删了，一键出售在仓库页工具列（两个下拉 = 筛选牌那对）
	for ob: OptionButton in [tools.rarity_pick, tools.tag_pick]:
		t.check(ob.theme_type_variation == UiTheme.BUTTON_STONE and ob.get_theme_icon("arrow") == UiTheme.art_cached("kit/drop_arrow"), "下拉：浅石框 + 石刻箭头")
		var panel := ob.get_popup().get_theme_stylebox("panel") as StyleBoxTexture
		t.check(panel != null and panel.texture == UiTheme.art_cached("kit/popup"), "弹出单是浅纸")
	t.eq(tools.quick_btn.theme_type_variation, UiTheme.BUTTON_STONE_PRIMARY, "268：快速出售 = 主档")
	t.eq(screen._shelf.tab_variation, UiTheme.BUTTON_SETUP_TAB, "仓库分页签是开局那款挂牌木签")
	t.eq(screen._shelf._tabs[0].custom_minimum_size.y, 60.0, "挂牌高 60")
	t.eq(screen._shelf._tabs[0].get_theme_color("font_disabled_color"), UiTheme.SETUP_TAB_LOCKED_INK, "锁着的页名提亮")
	screen.open_shelf("achievements")
	t.eq(screen._ach_filter_btns.size(), 3, "成就窗开了才建：三块筛选木牌")
	for b: Button in screen._ach_filter_btns.values():
		t.check(b.theme_type_variation == UiTheme.BUTTON_STONE and b.toggle_mode, "成就筛选「%s」是石刻键、可切换" % b.text)
	var tree := TechTreeView.new()
	root.add_child(tree)
	var defs: Array[TechDef] = [TechTree._tech("a"), TechTree._tech("b", ["a"])]
	tree.setup(f.meta, defs, UiPalette.cjk_font())
	tree.select(&"a")
	var box := tree.node_button(&"a").get_theme_stylebox("normal") as StyleBoxTexture
	t.check(box != null and box.texture == UiTheme.art_cached("home/btn_wood"), "可点亮的节点是木牌")
	var locked := tree.node_button(&"b").get_theme_stylebox("normal") as StyleBoxTexture
	t.check(locked != null and locked.texture == UiTheme.art_cached("home/btn_wood_disabled"), "锁住的是灰木牌")
	t.check(tree.find_child("SelRing", false, false) != null, "选中圈那层在最上面")
	tree.free()
	t.eq(screen.tech_panel()._action.theme_type_variation, UiTheme.BUTTON_STONE_PRIMARY, "升级 = 主档")
	screen.show_tab("codex")
	t.check(not screen.codex_tiles().is_empty() and CodexTile._box(CodexTile.CELL_ART, 16.0).texture != null, "图鉴格有浅亚麻格底")
	screen.free()
	Support.cleanup(PREFIX + "b")


static func frame_altar_stele(t: TestCase, root: Window) -> void:
	t.begin("乙 青石碑：神坛整扇窗是碑 —— 碑身石板、山墙嵌神徽、石基、深槽标题带浅字；祭品台的框摆在石祭台台面上")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var f := Support.flow(c, PREFIX + "a")
	if f.faith_defs.is_empty():
		f.faith_defs = FaithDef.load_all()
	f.begin(c.chapter, kit, 1)
	f.pick_spawn(f.run.map.entry_ids[0])
	Support.follow(f.run, &"brute")
	var screen = load("res://ui/game/altar_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	root.add_child(screen)
	screen.open({"node": f.run.current_node()})
	var frame: OverlayFrame = screen.overlay_frame()
	t.eq(frame.skin, OverlayFrame.SKIN_STELE, "皮是青石碑")
	t.check(frame.get_theme_stylebox("panel") is SlabStyle, "碑身 = 板身平铺 + 板边九宫格")
	t.eq(UiTheme.tone_at(frame), UiTheme.TONE_DARK, "深底浅字")
	t.eq(frame.emblem, UiTheme.art_cached("faith/brute"), "山墙石窝里是蛮神的神徽")
	t.eq(frame.outset_top(), 70.0, "山墙伸出窗顶 70")
	t.eq(frame.outset_bottom(), 56.0, "石基伸出窗底 56")
	t.check(frame.band and frame.title_label.get_theme_color("font_color") == Color("eef2f3"), "标题带是深槽、字浅色")
	var stand: Control = screen.find_child("AltarTable", true, false)
	t.check(stand != null and stand.custom_minimum_size == Vector2(344, 438), "石祭台定尺寸 344 × 438")
	var table_frame := screen._table_view.get_parent() as BoardFrame
	t.check(table_frame != null and table_frame.get_parent() == stand and table_frame.position == Vector2(36, 86), "祭品台的框在台面上 (36, 86)")
	t.check(BoardFrame.framed(screen._table_view), "祭品台照旧有框和格缝")
	t.check(not screen.head_text().contains("%s　%s" % [Names.of(f.run.active_faith()), Names.of(f.run.active_faith())]), "标题里神名只写一次（%s）" % screen.head_text())
	t.check(screen.notice_cap() == 1 and screen.notice_beside() > 186.0, "告示只留一卷、挪到碑顶右边（v4.02 复测：卷压住神徽）")
	screen.say("一")
	t.check(screen.notice_layer()._col.offset_left > 186.0, "卷从碑顶右沿外起排")
	UiText.lang = "en"
	t.eq(UiText.tn("log.offered", 1) % [1, "X", 4], "Offered 1 item to X: XP +4", "英文单数")
	UiText.lang = "zh"
	f.run.faith_power.add_points(&"brute", 120)     # 372：第二道门槛 117
	for b: Button in screen._action_btns:
		t.eq((b as StoneChip)._colors["disabled"], screen.STELE_DISABLED_INK, "碑面上的灰签用浅字")
	screen.free()
	Support.cleanup(PREFIX + "a")


static func frame_altar_convert(t: TestCase, root: Window) -> void:
	t.begin("396 神坛上的【改信】：开了才有这一行；下拉里是解锁了的另几位神；改完神徽跟着换、一局只能一次")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var f := Support.flow(c, PREFIX + "c")
	if f.faith_defs.is_empty():
		f.faith_defs = FaithDef.load_all()
	f.begin(c.chapter, kit, 1)
	f.pick_spawn(f.run.map.entry_ids[0])
	Support.follow(f.run, &"brute")
	var screen = load("res://ui/game/altar_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	root.add_child(screen)
	screen.open({"node": f.run.current_node()})
	t.check(screen.find_child("Convert", true, false) == null, "没开改信：不列")
	screen.free()
	f.run.faith_convert = true
	f.run.faith_temples = [&"brute", &"sun"] as Array[StringName]
	screen = load("res://ui/game/altar_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	root.add_child(screen)
	screen.open({"node": f.run.current_node()})
	var key: Button = screen.find_child("Convert", true, false)
	var pick: OptionButton = screen.find_child("ConvertPick", true, false)
	t.check(key != null and not key.disabled, "改信的石签亮着")
	t.check(pick != null and pick.item_count == 1 and pick.get_item_text(0) == Names.of(f.faith_defs[&"sun"]), "下拉里只有日神")
	t.check(screen.convert_to() != "" and f.run.selected_faith == &"sun", "改奉日神")
	t.eq(screen.overlay_frame().emblem, UiTheme.art_cached("faith/sun"), "神徽换成日神的")
	key = screen.find_child("Convert", true, false)
	t.check(key != null and key.disabled and key.tooltip_text == UiText.t("altar.convert_used"), "改过了：灰着，写一局一次")
	screen.free()
	Support.cleanup(PREFIX + "c")
