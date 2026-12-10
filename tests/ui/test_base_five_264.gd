## 264（作者 2026-10-29 16:43「按推荐来」）：基地 —— 出征页（军功碑 + 上回出征 + 军需 + 【开始探索】，页签第一、默认选中、单选，Esc 两段）、
## 书架次级菜单（五颗小键 = 开那扇窗，窗开着按下）、仓库页左边工具列（筛选牌压灰不匹配的格、页签写匹配数；账牌三数；没棋盘时窄布）
extends RefCounted

const Records := preload("res://tests/ui/test_records_board_260.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func _flow() -> GameFlow:
	var f := Records._flow()
	f.difficulties = GameFlow.load_difficulties()
	Support.pass_tutorials(f)     # 统一教程 D：教程没通时这块木牌换成教程木牌（test_unified_tutorial_d）；这里看的是通了之后的样子
	return f


static func frame_expedition_page(t: TestCase, root: Window) -> void:
	t.begin("264 §二 · 出征页：第一个页签、默认选中；碑在左、上回出征 / 军需两块木牌与【开始探索】在右；单选；Esc 别页回出征、出征呼出系统菜单（作者 11-27，右下回主菜单删了）")
	var f := _flow()
	var screen = Records._screen(f, root)
	t.eq(screen._tab_btns.keys()[0], "expedition", "出征是第一个页签")
	t.eq((screen._tab_btns["expedition"] as Button).text, "出征", "页签写「出征」")
	t.eq(screen.tab(), "expedition", "默认选中")
	var page: Control = screen._pages["expedition"]
	var board: ExpeditionBoard = screen.expedition_board()
	t.check(page.is_ancestor_of(screen._stele) and page.is_ancestor_of(board), "碑与木牌都在出征页")
	t.check(page is HBoxContainer and screen._stele.get_parent().get_index() < board.get_parent().get_index(), "碑在左、木牌在右（一行）")
	t.eq(board.start_btn.text, "开始探索", "【开始探索】")
	t.eq(board.start_btn.theme_type_variation, UiTheme.BUTTON_STONE_PRIMARY, "主档（石刻深石板）")
	t.check(board.start_btn.custom_minimum_size == ExpeditionBoard.START, "作者 11-28：和开局屏【继续】一样大（12-06 放大到 290 × 150）")
	t.check(board.last_plate.custom_minimum_size == Vector2(560, ExpeditionBoard.LAST_H), "上回出征框 560 宽")
	var view_end: Vector2 = root.get_visible_rect().end
	t.check(board.start_btn.get_global_rect().end.distance_to(view_end - Vector2.ONE * ExpeditionBoard.START_INSET) < 1.0, "作者 11-28：钉在屏幕右下角，和开局屏【继续】同一个位置")
	t.check(board.find_children("*", "HeaderTag", true, false).all(func(h): return (h as HeaderTag).text != "军需"), "383：军需牌删了")
	var left: Control = (screen._tab_btns["expedition"] as Button).get_parent()
	var keys: Array = left.find_children("*", "Button", true, false).filter(func(b): return (b as Button).is_visible_in_tree()).map(func(b): return (b as Button).text)
	t.check(not keys.has("再来一局") and not keys.has("开始探索") and not keys.has("回主菜单"), "左列只剩页签（%s）" % [keys])
	t.check(screen.get_node_or_null("MainMenuButton") == null, "作者 11-27：右下「回主菜单」删了")
	t.check(not screen._right.visible, "出征页收起右半边（碑 + 木牌要整个中列）")
	var full: Vector2 = root.get_visible_rect().size
	t.check(page.get_combined_minimum_size().x <= screen.middle_width(full), "碑 + 木牌放得进中列（%.0f ≤ %.0f）" % [page.get_combined_minimum_size().x, screen.middle_width(full)])
	t.eq(board.last_lines(), [] as Array[String], "没出征过：上回出征写「尚无」")
	t.eq(Bare.audit(page, "expedition"), [] as Array[String], "出征页没有裸字")
	screen.toggle_tab("expedition")
	t.eq(screen.tab(), "expedition", "再点选中的不动")
	var on_icon := UiTheme.art_cached("home/tabs/tab_expedition_on")
	t.check(on_icon != null and (screen._tab_btns["expedition"] as Button).icon == on_icon, "作者 11-23 选 B：选中的页签（深石板）换金色图标")
	t.eq((screen._tab_btns["warehouse"] as Button).icon, UiTheme.art_cached("home/tabs/tab_warehouse"), "没选中的照旧墨色图标")
	# 作者 11-23 选 B（UI设计 基地例图 1）：浅石框 + 一枚浅石小签「上回出征」+ 深石板卡
	var frame_box := board.last_plate.get_theme_stylebox("panel") as StyleBoxTexture
	t.check(frame_box != null and frame_box.texture == UiTheme.art_cached(UiTheme.ART_STONE_FRAME), "浅石框")
	var tags: Array = board.find_children("StoneTag", "PanelContainer", true, false)
	t.check(tags.size() == 1 and ((tags[0] as Node).get_node("Text") as Label).text == "上回出征", "标题是一枚浅石小签")
	var card := board.last_plate.find_child("Card", true, false) as PanelContainer
	t.check(card != null and (card.get_theme_stylebox("panel") as StyleBoxTexture).texture == UiTheme.art_cached(UiTheme.ART_STONE_SLATE), "里面一块深石板卡")
	# 264 §三：集市 / 铁匠铺换整屏背景，别的页回基地底图；这两页不垫粗布
	var exp_bg := "home/scene_expedition" if UiTheme.art("home/scene_expedition") != null else UiTheme.ART_HOME_BG
	t.eq(screen.backdrop_name(), exp_bg, "271：出征页铺自己的场景图（图在时；缺图回基地底图）：%s" % exp_bg)
	for pair in [["market", "market/scene"], ["smithy", "smithy/scene"], ["warehouse", UiTheme.ART_HOME_BG]]:
		screen.show_tab(pair[0])
		t.eq(screen.backdrop_name(), pair[1], "%s 页的背景" % pair[0])
	t.check((screen._pages["market"] as Control).get_theme_stylebox("panel") is StyleBoxEmpty, "集市页不垫粗布")
	t.check(not ((screen._pages["warehouse"] as Control).get_theme_stylebox("panel") is StyleBoxEmpty), "仓库页照旧粗布")
	screen.show_tab("warehouse")
	t.eq(screen.backdrop_name(), UiTheme.ART_HOME_BG, "回仓库：基地底图")
	t.check(screen.escape() and screen.tab() == "expedition", "Esc：别页回出征页")
	board.start_btn.pressed.emit()
	t.check(f.screen in [GameFlow.Screen.SETUP, GameFlow.Screen.MAP], "按【开始探索】出发（开局屏；教程没通直接进图）")
	screen.free()
	var g := _flow()
	var s2 = Records._screen(g, root)
	t.check(s2.escape() and s2.system_menu_open(), "作者 11-27：出征页 Esc 呼出系统菜单，不直接回主菜单")
	var sys_keys: Array = (s2.get_node("SystemMenu") as Control).find_children("*", "ScrollKey", true, false).map(func(b): return (b as Button).text)
	t.eq(sys_keys, ["返回主菜单", "设置", "百科"], "系统菜单三项")
	t.eq(Bare.audit(s2.get_node("SystemMenu"), "system_menu"), [] as Array[String], "系统菜单没有裸字")
	s2.system_settings()
	t.check(s2.system_settings_open() and s2.escape() and not s2.system_settings_open() and s2.system_menu_open(), "设置嵌在系统菜单里，Esc 回系统菜单")
	s2.system_encyclopedia()
	t.check(s2.system_encyclopedia_open() and s2.escape() and not s2.system_encyclopedia_open() and s2.system_menu_open(), "百科嵌在系统菜单里，Esc 回系统菜单")
	t.check(s2.escape() and not s2.system_menu_open(), "再 Esc 关掉系统菜单")
	s2.toggle_system_menu()
	((s2.get_node("SystemMenu") as Control).find_children("*", "ScrollKey", true, false)[0] as Button).pressed.emit()
	t.eq(g.screen, GameFlow.Screen.MAIN_MENU, "【返回主菜单】回主菜单")
	s2.free()
	Records._cleanup()


static func frame_last_and_supplies(t: TestCase, root: Window) -> void:
	t.begin("264 §二 · 上回出征（角色肖像 + 名、地图 · 规模、难度）；383：军需牌删了，随身技能挪到开局配道具页")
	var f := _flow()
	var ch: CharacterDef = f.characters[0]
	var chapter: ChapterDef = f.chapters[0]
	for c in f.chapters:
		if c.id == &"free_mode":
			chapter = c
	f.meta.last_character = ch.id
	f.meta.set_flag(&"last_map", chapter.order + 1)
	var opts: Array[Dictionary] = chapter.map_source.scale_options() if chapter.map_source != null else [] as Array[Dictionary]
	if not opts.is_empty():
		f.meta.set_flag(&"last_scale", 1)
	var hard: DifficultyDef = null
	for d in f.difficulties:
		if d.level > 0 and (hard == null or d.level < hard.level):
			hard = d
	if hard != null:
		f.meta.set_flag(&"last_difficulty", hard.level)
	f.meta.belt_grants = {&"smoke_bomb": 2}
	var buff := load(ContentPaths.asset_file("run_buffs", "tech_pack_1")) as RunBuffDef
	if buff != null:
		f.buff_defs[buff.id] = buff
		f.meta.tech_buffs.append(buff.id)
	var screen = Records._screen(f, root)
	var board: ExpeditionBoard = screen.expedition_board()
	var lines := board.last_lines()
	t.eq(lines[0] if lines.size() > 0 else "", Names.of(ch), "第一行：角色名")
	var portraits: Array = board.last_plate.find_children("*", "PortraitSlot", true, false)
	t.check(portraits.size() == 1 and (portraits[0] as PortraitSlot).custom_minimum_size == Vector2(72, 72), "肖像小框 72")
	t.check(lines.size() > 1 and lines[1].begins_with(Names.of(chapter)), "第二行：地图（%s）" % [lines[1] if lines.size() > 1 else ""])
	if not opts.is_empty():
		t.check(lines[1].ends_with(String(opts[0]["display_name"])), "· 规模")
	if hard != null:
		t.check(lines.size() > 2 and lines[2].begins_with(Names.of(hard)), "第三行：难度（%s）" % [lines[2] if lines.size() > 2 else ""])
	t.check(board.find_children("*", "", true, false).filter(func(n): return n is BeltGrantSlot).is_empty(), "383：出征页不再列随身技能圆槽")
	t.eq(Bare.audit(screen._pages["expedition"], "expedition"), [] as Array[String], "没有裸字")
	screen.free()
	Records._cleanup()


static func frame_shelf_sub_tabs(t: TestCase, root: Window) -> void:
	t.begin("264 §四 · 书架次级菜单：选中书架时滑出四颗小键（图鉴 / 对局记录 / 特殊道具 / 成就；342 B1 科技搬成页签）；点一颗开那扇窗、按下；关窗弹起；点书架格同步")
	var f := Records._flow()
	f.achievement_defs = GameFlow.load_achievements()
	var screen = Records._screen(f, root)
	var subs: Dictionary = screen.sub_tab_buttons("shelf")
	t.eq(subs.keys(), ["codex", "records", "keepsakes", "achievements", "encyclopedia"], "五颗，书架格的顺序（作者 12-10 加百科）")
	t.eq((subs["achievements"] as Button).text, "成就", "字不带计数")
	t.check(not (subs["codex"] as Button).is_visible_in_tree(), "不在书架：收着")
	screen.toggle_tab("shelf")
	t.check(subs.values().all(func(b: Button) -> bool: return b.is_visible_in_tree()), "选中书架：露出来")
	t.check(not screen.sub_tab_buttons()["market"].is_visible_in_tree(), "后勤的小键收着")
	(subs["achievements"] as Button).pressed.emit()
	t.check(screen.tab() == "shelf" and screen.shelf_open() == "achievements", "点成就：书架 + 成就窗")
	t.check((subs["achievements"] as Button).button_pressed and not (subs["codex"] as Button).button_pressed, "成就那颗按下")
	screen.close_shelf()
	t.check(not (subs["achievements"] as Button).button_pressed, "关窗：弹起")
	(screen.shelf_view().buttons()["records"] as Button).pressed.emit()
	t.check(screen.shelf_open() == "records" and (subs["records"] as Button).button_pressed, "点书架格开窗：小键同步按下")
	(subs["encyclopedia"] as Button).pressed.emit()
	t.check(screen.shelf_book() != null and (subs["encyclopedia"] as Button).button_pressed and not (subs["records"] as Button).button_pressed, "点百科小键：开百科、按下")
	screen.close_shelf()
	screen.show_tab("warehouse")
	t.check(not (subs["records"] as Button).is_visible_in_tree() and not (subs["records"] as Button).button_pressed, "换页签：收起、弹起")
	var left: Control = (screen._tab_btns["shelf"] as Button).get_parent()
	screen.show_tab("shelf")
	t.eq(Bare.audit(left, "shelf264"), [] as Array[String], "左列没有裸字")
	var h := left.get_combined_minimum_size().y
	t.check(h <= 1000.0 - 2.0 * screen.MARGIN, "左列放得下（%.0f）" % h)
	screen.free()
	Records._cleanup()


static func frame_warehouse_tools(t: TestCase, root: Window) -> void:
	t.begin("264 §六 · 仓库页左边：包架下面筛选牌（标签 / 稀有度 / 清除）压灰不匹配的格、页签写匹配数；账牌（件数 / 总价值 / 空格）；没棋盘时窄布")
	ItemInstance.reset_uid_counter()
	var f := Records._flow()
	var knife := ItemInstance.create(f.items.get_def(&"knife"), f.meta.allocate_uid())
	var ore := ItemInstance.create(f.items.get_def(&"iron_ore"), f.meta.allocate_uid())
	var plank := ItemInstance.create(f.items.get_def(&"hardwood_plank"), f.meta.allocate_uid())
	for inst in [knife, ore, plank]:
		f.meta.warehouse.try_add(inst, true)
	var screen = Records._screen(f, root)
	screen.show_tab("warehouse")
	var tools: WarehouseTools = screen.warehouse_tools()
	t.not_null(tools, "有工具列")
	t.check(not "_tab_mark" in screen and not ResourceLoader.exists("res://assets/ui/home/tab_mark.png"), "作者 10-31：选中页签不挂五角小木牌")
	t.check(screen._wh._rack_col.is_ancestor_of(tools) and not screen._wh._rack_col.is_ancestor_of(screen._wh.rack_box()), "268 补充二：筛选牌那一列在中列，包架挪去右边仓库旁")
	t.eq(tools.filter_plate.custom_minimum_size, Vector2(228, 150), "筛选牌 228 × 150")
	t.check(not tools.find_children("*", "HeaderTag", true, false).any(func(h): return h.text == "账目" or h.text == "Ledger"), "作者 10-31：没有账目栏")
	t.eq((tools.filter_plate.get_theme_stylebox("panel") as StyleBoxTexture).texture, UiTheme.art_cached(UiTheme.ART_STONE_FRAME), "作者 11-23 选 B：浅石框")
	var shelf: WarehousePages = screen.shelf()
	t.check(not shelf.filtering() and tools.clear_btn.disabled, "起手不筛，「清除」灰")
	var ore_tag: StringName = &""
	for tg in ore.def.tags:
		if not knife.def.tags.has(tg) and f.meta.sell_tags().has(tg):
			ore_tag = tg
			break
	t.check(ore_tag != &"", "找到一个矿石有、刀没有的标签（%s）" % ore_tag)
	tools.set_filter(ore_tag, -1)
	t.check(shelf.filtering() and not tools.clear_btn.disabled, "筛上了，「清除」亮")
	t.check(shelf.matches(ore) and not shelf.matches(knife), "矿石合、刀不合")
	t.check(shelf.view.dim_filter.is_valid(), "格子按筛选压灰")
	var expect := [knife, ore, plank].filter(func(it): return shelf.matches(it)).size()
	t.eq(shelf.match_count(0), expect, "页签数 = 匹配件数")
	t.check(shelf.tab(0).text.ends_with(UiText.t("wh.tab_count") % expect), "页签第二行写匹配数（%s）" % shelf.tab(0).text.replace("\n", " "))
	tools.set_filter(&"", 0)
	t.eq(shelf.filter_rarity, 0, "稀有度上限")
	tools.clear()
	t.check(not shelf.filtering() and not shelf.view.dim_filter.is_valid(), "清除：不筛、不压灰")
	t.eq(shelf.match_count(0), 3, "页签回到全部件数")
	screen.layout()
	t.check(screen._wh_page.size.x <= screen.WH_NARROW + 60.0, "没带回来的棋盘：窄布（%.0f）" % screen._wh_page.size.x)
	t.eq(Bare.audit(screen._pages["warehouse"], "warehouse264"), [] as Array[String], "仓库页没有裸字")
	screen.free()
	var g := Records._flow()
	g.meta.board = GridInventory.new(Vector2i(6, 4), MetaState.BOARD_ID, false)
	g.meta.board.try_add(ItemInstance.create(g.items.get_def(&"knife"), g.meta.allocate_uid()))
	var s2 = Records._screen(g, root)
	s2.show_tab("warehouse")
	t.eq(s2._wh_page.size_flags_horizontal, Control.SIZE_EXPAND_FILL, "有带回来的棋盘：粗布铺满")
	s2.free()
	Records._cleanup()


static func run_last_character_round_trip(t: TestCase) -> void:
	t.begin("264 §2.4 · MetaState.last_character 存读往返；老存档没有 = 空")
	var db := ItemDatabase.new()
	db.load_dir()
	var m := MetaState.new(GameFlow.load_meta_rules())
	t.eq(m.last_character, &"", "起手空")
	m.last_character = &"marcus"
	var back := MetaState.from_dict(m.to_dict(), db, GameFlow.load_meta_rules())
	t.eq(back.last_character, &"marcus", "存读往返")
	var old := m.to_dict()
	old.erase("last_character")
	t.eq(MetaState.from_dict(old, db, GameFlow.load_meta_rules()).last_character, &"", "老存档：空")
