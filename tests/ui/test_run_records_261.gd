## 261（作者 14:13）：「图鉴」页签改书架 —— 图鉴 / 对局记录 / 特殊道具 / 成就各占一格、各开一扇窗；
## 对局记录留最近 20 场，可收藏（收藏的不删，最多 19 场，永远给最新一局留一个位置）；详情只在调试模式写地图种子
extends RefCounted

const META := "user://test_261_meta.json"
const SETTINGS := "user://test_261_settings.json"
const MIDDLE := Vector2(1308, 952)


static func _flow() -> GameFlow:
	var db := ItemDatabase.new()
	db.load_dir()
	var f := GameFlow.new(db, EnemyDatabase.new(), SetDatabase.new(), MetaState.new(GameFlow.load_meta_rules()))
	f.meta_path = META
	f.settings_path = SETTINGS
	f.tech_defs = GameFlow.load_techs()
	f.chapters = GameFlow.load_chapters()
	f.characters = GameFlow.load_characters()
	f.achievement_defs = GameFlow.load_achievements()
	return f


static func _screen(f: GameFlow, root: Window) -> Control:
	var screen = load("res://ui/game/meta_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	screen.screen = GameFlow.Screen.META
	root.add_child(screen)
	screen.open({})
	return screen


static func _cleanup() -> void:
	MetaSave.remove(META)
	GameSettings.remove(SETTINGS)


static func _run(m: MetaState, value: int, extracted := true) -> void:
	var r := RunResult.new()
	r.outcome = &"extracted" if extracted else &"defeated"
	r.reason = &"extract" if extracted else &"vitality_depleted"
	r.chapter_id = &"free_mode"
	r.value = value
	r.steps = 10 + value % 7
	r.run_seed = 1000 + value
	r.ended_at = 1700000000 + value * 60
	r.scale_id = &"medium"
	m.absorb(r)


static func run_trim_and_pins(t: TestCase) -> void:
	t.begin("261 · 对局记录：留 20 场，超了删最旧的未收藏；收藏最多 19 场；存读往返")
	var m := MetaState.new(GameFlow.load_meta_rules())
	for i in 21:
		_run(m, i + 1)
	t.eq(m.history.size(), MetaState.HISTORY_MAX, "21 局只留 20 条")
	t.eq(int(m.history[0]["run_no"]), 21, "最新的在最前（第 21 局）")
	t.eq(int(m.history[-1]["run_no"]), 2, "最旧的第 1 局删了")
	t.check(not bool(m.history[0]["pinned"]), "新的一条没收藏")
	var p := MetaState.new(GameFlow.load_meta_rules())
	for i in 19:
		_run(p, i + 1)
	var pinned_ok := true
	for i in 19:
		pinned_ok = p.pin_run(i, true) and pinned_ok
	t.check(pinned_ok, "19 条都收藏得上")
	t.eq(p.pinned_count(), MetaState.PIN_MAX, "收藏了 19 场")
	_run(p, 20)
	_run(p, 21)
	t.eq(p.history.size(), MetaState.HISTORY_MAX, "收藏 19 + 未收藏 2 → 留 20")
	t.eq(int(p.history[0]["run_no"]), 21, "最新那局在")
	var nos := p.history.map(func(h): return int(h["run_no"]))
	t.check(not nos.has(20), "删的是最旧的未收藏那条（第 20 局）")
	t.eq(p.pinned_count(), 19, "收藏的一条没删")
	t.check(not p.pin_run(0, true), "收藏第 20 场：按不下去")
	t.check(p.pin_run(1, false) and p.pin_run(0, true), "取消一个再收藏就行")
	t.check(not p.pin_run(99, true), "下标不对：false")
	var db := ItemDatabase.new()
	db.load_dir()
	var back := MetaState.from_dict(p.to_dict(), db, GameFlow.load_meta_rules())
	t.eq(back.history, p.history, "存读往返（收藏、第几局都在）")
	# 游戏测试 v4.63：261 前记的局没有 run_no —— 按总局数倒推，不写「第 0 局」
	var old := p.to_dict()
	old["runs"] = 7
	var rows: Array = old["history"]
	old["history"] = rows.slice(0, 3)
	for row in old["history"]:
		(row as Dictionary).erase("run_no")
	var back2 := MetaState.from_dict(old, db, GameFlow.load_meta_rules())
	t.eq(back2.history.map(func(h): return int(h["run_no"])), [7, 6, 5], "老档：第 7 / 6 / 5 局")


static func frame_shelf(t: TestCase, root: Window) -> void:
	t.begin("261 · 书架：两层三格在中列里（补充一：上 图鉴 / 对局记录 / 特殊道具，下 成就 / 空格 / 静物；342 B1 科技搬走），前四格各翻一页（和壁龛同一块地方），小牌写数；老名字 codex / achievements 也开书架上的窗")
	var f := _flow()
	_run(f.meta, 300)
	var screen = _screen(f, root)
	screen.show_tab("shelf")
	t.eq(screen.tab(), "shelf", "书架页")
	t.eq(screen._shelf_pending.size(), 4, "四扇窗只有外壳：内容等第一次打开才建（每次回基地都全建一遍要一百多毫秒）")
	var btns: Dictionary = screen.shelf_buttons()
	t.eq(screen.SHELF_CELLS, ["codex", "records", "keepsakes", "achievements", "encyclopedia", ""], "六格顺序（作者 12-10：第五格旧背包改百科）")
	var view: ShelfView = screen.shelf_view()
	t.eq(btns.keys(), ["codex", "records", "keepsakes", "achievements", "encyclopedia"], "前五格能点（油灯静物不可点）")
	var page: Control = screen._pages["shelf"]
	var need: Vector2 = page.get_combined_minimum_size()
	t.check(need.x <= MIDDLE.x and need.y <= MIDDLE.y, "书架 %s 放得进中列 %s" % [need, MIDDLE])
	t.eq(view.tag_text("records"), UiText.t("shelf.records") % 1, "对局记录的小牌写场数")
	t.eq(view.tag_text(""), "", "静物没有小牌")
	for k in ["shelf.codex", "shelf.records", "shelf.keepsakes", "shelf.achievements"]:
		t.check(not String(UiText.TEXT[k]["en"]).contains(":"), "英文书架小牌写法统一、不带冒号（%s）" % k)     # 复测：「Run records: 0」
	for key in btns:
		if key == "encyclopedia":
			continue     # 不是书架窗，下面单测
		(btns[key] as Button).pressed.emit()
		t.eq(screen.shelf_open(), key, "点 %s：开那扇窗" % key)
		var win: Control = screen.shelf_window(key)
		t.check(win != null and win.is_visible_in_tree(), "%s 窗看得见" % key)
		t.check(not view.visible and win.get_parent() == view.get_parent(), "%s 页和壁龛同一块地方，翻开时壁龛让开" % key)
		t.check((screen._bar.tab_keys[key] as Button).button_pressed and screen._bar.tabs.visible, "顶栏的 %s 页签亮着" % key)
	t.check(screen._shelf_pending.is_empty(), "四扇窗都开过：内容都建了")
	var tiles_n: int = screen.codex_tiles().size()
	screen.open_shelf("codex")
	t.eq(screen.codex_tiles().size(), tiles_n, "再开一次不重建")
	t.check(screen.escape() and screen.shelf_open() == "" and screen.tab() == "shelf" and view.visible and not screen._bar.tabs.visible, "Esc 先回总览")
	(btns["encyclopedia"] as Button).pressed.emit()
	var book: GameScreen = screen.shelf_book()
	t.check(screen.shelf_open() == "encyclopedia" and book != null and book.is_visible_in_tree(), "点百科格：开整本百科")
	t.eq(book.get_script(), screen.EncyclopediaScreenScript, "是百科屏（同系统菜单那本）")
	t.eq(view.tag_text("encyclopedia"), UiText.t("menu.encyclopedia"), "百科格的小牌只写「百科」")
	t.check(screen.escape() and screen.shelf_book() == null and screen.shelf_open() == "" and screen.tab() == "shelf", "Esc 关百科回书架")
	screen.show_tab("warehouse")
	screen.show_tab("encyclopedia")
	t.check(screen.tab() == "shelf" and screen.shelf_book() != null, "show_tab(encyclopedia) = 书架 + 开百科")
	screen.shelf_book().call("go_back")
	t.check(screen.shelf_book() == null and screen.shelf_open() == "", "百科的「返回」关掉回书架")
	screen.show_tab("achievements")
	t.check(screen.tab() == "shelf" and screen.shelf_open() == "achievements", "老名字 achievements → 书架 + 成就窗")
	screen.show_tab("tech")
	t.check(screen.tab() == "tech" and screen.shelf_open() == "", "342 B1：tech 是一级页签，不再开书架窗")
	t.check(screen.tech_panel() != null and screen.tech_panel().is_visible_in_tree(), "科技页看得见")
	screen.show_tab("expedition")
	t.eq(screen.shelf_open(), "", "换页签关窗")
	screen.free()
	_cleanup()


static func frame_shelf_art(t: TestCase, root: Window) -> void:
	t.begin("261 补充二 · 石砌壁龛：件和摆位读 layout.json；图鉴 / 成就按进度取档、悬停换提亮图，对局记录一张、第五格空着、第六格油灯；特殊道具每件一根柱，拿到过的摆道具图")
	var f := _flow()
	var screen = _screen(f, root)
	screen.show_tab("shelf")
	var view: ShelfView = screen.shelf_view()
	t.eq(view.cell_keys(), screen.SHELF_CELLS, "layout 的六格和 SHELF_CELLS 同序")
	t.eq(view.custom_minimum_size, Vector2(1308, 952), "整座 1308 × 952（shelf_body）")
	t.check(screen._pages["shelf"].get_combined_minimum_size().x <= MIDDLE.x and screen._pages["shelf"].get_combined_minimum_size().y <= MIDDLE.y, "整座放得进中列")
	t.check(not screen._pages["shelf"] is PanelContainer, "壁龛直接立在墙上，不垫粗布")
	t.not_null(UiTheme.art_cached("home/shelf/shelf_body"), "壁龛底图在")
	t.not_null(UiTheme.art_cached("home/tabs/tab_shelf"), "书架页签图标在")
	t.eq(view.cell_rect("codex"), Rect2(30, 60, 400, 400), "图鉴格照 layout")
	for key in ["codex", "records", "keepsakes", "achievements", "encyclopedia"]:
		t.eq((view.buttons()[key] as Button).get_rect(), view.cell_rect(key), "%s 整格是按钮" % key)
	t.eq(view.piece_name("codex"), "codex_t0", "图鉴没亮：t0")
	t.eq(view.piece_name("codex", true), "codex_t0_hover", "悬停换提亮图")
	t.eq(view.piece_name("records"), "records", "对局记录不分档：一张")
	t.eq(view.piece_name("encyclopedia"), "encyclopedia", "作者 12-10：第五格百科（一张，不分档）")
	t.eq(view.piece_name("encyclopedia", true), "encyclopedia_hover", "百科悬停换提亮图")
	t.not_null(UiTheme.art_cached("home/shelf/encyclopedia"), "百科格的图在")
	t.eq(view._piece_of(view._cells[5], false), "lamp", "第六格油灯")
	var ids := f.items.ids(true)
	@warning_ignore("integer_division")
	for i in ids.size() / 2:
		f.meta.codex[String(ids[i])] = 1
	f.meta.tech_levels[String(f.tech_defs[0].id)] = 1
	screen._refresh()
	@warning_ignore("integer_division")
	t.eq(view.piece_name("codex"), "codex_t%d" % ShelfView.tier_of(ids.size() / 2, ids.size()), "图鉴亮一半：t2")
	t.eq(view.piece_name("codex"), "codex_t2", "一半 = t2")
	var keeps: Array = f.items.keepsake_ids()
	t.check(keeps.size() >= 2, "特殊道具 %d 件" % keeps.size())
	var cell := view.cell_rect("keepsakes")
	var n := keeps.size()
	var first: Rect2 = view.column_rect(cell, 0, n)[0]
	if n == 2:
		t.eq(Vector2(first.get_center().x, first.end.y), cell.position + Vector2(110, 397), "两件：第一根柱中线在格左 + 110、柱底在格上 + 397")
		t.eq((view.column_rect(cell, 1, n)[0] as Rect2).get_center().x, cell.position.x + 290, "第二根在格左 + 290")
	for k in n:
		t.check(cell.encloses(view.column_rect(cell, k, n)[0]), "第 %d 根柱在格里" % k)
	f.meta.grant_keepsake(StringName(String(keeps[0])))
	screen._refresh()
	t.eq(view._keepsakes.size(), n, "每件一根柱")
	t.check(bool(view._keepsakes[0][1]) and not bool(view._keepsakes[1][1]), "拿到第一件：第一根有东西、第二根空")
	t.eq(view.tag_text("keepsakes"), UiText.t("shelf.keepsakes") % [1, n], "小牌 1 / %d" % n)
	var tex := ShelfView.item_art(view._keepsakes[0][0])
	t.not_null(tex, "柱顶摆它自己的道具图")
	if tex != null:
		var spot: Array = view.column_rect(cell, 0, n)
		var at := view.keepsake_item_rect(spot[0], spot[1], tex)
		t.check(at.size.x <= ShelfView.ITEM_BOX + 0.5 and at.size.y <= ShelfView.ITEM_BOX + 0.5 and maxf(at.size.x, at.size.y) >= ShelfView.ITEM_BOX - 0.5, "等比缩进 128 见方（%s）" % at.size)
		t.eq(at.end.y, (spot[0] as Rect2).end.y - ShelfView.COL_SEAT, "不透明部分的底边落在柱底往上 208")
		t.check(absf(at.get_center().x - (spot[0] as Rect2).get_center().x) < 0.5, "水平居中")
	var five: Array = view.column_rect(cell, 0, 5)
	t.check(float(five[1]) < 1.0 and cell.encloses(view.column_rect(cell, 4, 5)[0]), "五件时柱子按柱距缩、还在格里")
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for tier in [&"small", &"medium", &"large"]:
			UiTheme.with_text_size(tier, func():
				screen._refresh()
				var font := UiPalette.cjk_font_bold()
				for key in ["codex", "records", "keepsakes", "achievements", "encyclopedia"]:
					var w := font.get_string_size(view.tag_text(key), HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.sz(ShelfView.TAG_SIZE)).x + ShelfView.TAG_PAD
					t.check(w <= view.cell_rect(key).size.x, "%s %s：%s 的纸签 %.0f 宽不出格" % [lang, tier, key, w]))
	UiText.lang = "zh"
	screen._refresh()
	screen.free()
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for tier in [&"small", &"medium", &"large"]:
			UiTheme.with_text_size(tier, func():
				var sc: Control = _screen(f, root)
				sc.show_tab("shelf")
				sc.size = Vector2(1600, 1000)
				sc.layout()
				_settle(sc)
				var v: ShelfView = sc.shelf_view()
				var r := v.get_global_rect()
				t.check(r.end.x <= 1600.0 - sc.MARGIN + 0.5 and r.end.y <= 1000.0 - sc.MARGIN + 0.5 and r.position.x >= sc.MARGIN - 0.5 and r.position.y >= sc.MARGIN + CampBar.HEIGHT, "%s %s：整座书架在中列里（%s）" % [lang, tier, r])
				t.check(v.scale.x > 0.85, "%s %s：缩得不多（%.2f）" % [lang, tier, v.scale.x])
				sc.free())
	UiText.lang = "zh"
	_cleanup()


static func _settle(c: Control) -> void:
	for i in 3:
		for n in c.find_children("*", "Container", true, false):
			(n as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)


static func frame_records_window(t: TestCase, root: Window) -> void:
	t.begin("261 · 对局记录窗：从新到旧一行一局、星 = 收藏；左边列着、右边是点着的那局，翻开停在最新一局；种子只在调试模式写")
	var f := _flow()
	for i in 3:
		_run(f.meta, 100 * (i + 1), i != 1)
	var screen = _screen(f, root)
	screen.open_shelf("records")
	var win: RunRecordsWindow = screen.records_window()
	t.eq(win.row_count(), 3, "三局三行")
	var cols: Array = win.row_columns(0)
	t.eq(cols[0], UiText.t("records.run_no") % 3, "第一行是最新的第 3 局")
	t.check(String(cols[4]).begins_with(UiText.t("records.outcome_extracted")), "结局：撤离")
	t.check(String(win.row_columns(1)[4]).contains(UiText.t("records.reason_vitality_depleted")), "战败写原因")
	t.check(win.toggle_pin(1) and bool(f.meta.history[1]["pinned"]), "点星：收藏")
	t.eq(win.head_text(), UiText.t("records.count") % [3, MetaState.HISTORY_MAX, 1, MetaState.PIN_MAX], "表头：场数与收藏数")
	t.check(win.toggle_pin(1) and not bool(f.meta.history[1]["pinned"]), "再点：取消")
	f.settings.debug_mode = false
	win.show_detail(0)
	t.eq(win.detail_index(), 0, "开详情")
	t.check(win.detail_text().contains(UiText.t("records.detail_out")), "详情有带出那行")
	t.check(not win.detail_text().contains(UiText.t("records.seed")), "非调试：没有种子")
	win.show_list()
	t.eq(win.detail_index(), 0, "重列：停在最新一局")
	if DevGate.on():
		f.settings.debug_mode = true
		win.show_detail(0)
		t.check(win.detail_text().contains(UiText.t("records.seed")) and win.detail_text().contains(str(1300)), "调试模式：写种子（%s）" % win.detail_text())
		t.not_null(win._copy_btn, "旁边有复制键")
		f.meta.history[0].erase("scale")
		win.show_detail(0)
		t.check(not win.detail_text().strip_edges().ends_with("/"), "老记录没规模：种子行不留半截「/」（%s）" % win.detail_text())
		f.settings.debug_mode = false
	screen.free()
	_cleanup()



static func run_shelf_tiers(t: TestCase) -> void:
	t.begin("261 补充一 · 书架物件五档：tier = clampi(floori(done × 5 / total), 0, 4)；total 0 → t0")
	t.eq(ShelfView.tier_of(0, 100), 0, "0 → t0")
	t.eq(ShelfView.tier_of(19, 100), 0, "19% → t0")
	t.eq(ShelfView.tier_of(20, 100), 1, "20% → t1")
	t.eq(ShelfView.tier_of(79, 100), 3, "79% → t3")
	t.eq(ShelfView.tier_of(80, 100), 4, "80% → t4")
	t.eq(ShelfView.tier_of(100, 100), 4, "100% → t4")
	t.eq(ShelfView.tier_of(3, 0), 0, "分母 0 → t0")
	t.eq(ShelfView.tier_of(20, 20), 4, "对局记录满 20 场 → t4")
