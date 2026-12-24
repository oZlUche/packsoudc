## 164（作者定）：基地三列 —— 左列页签竖排（178 起五个）（再点一次回「家」）、左下角「再来一局」「回主菜单」（280 起回主菜单在右下）；中列当前页（默认家）；
## 右半边分页仓库（178：图鉴 / 成就页收起），双击按当前页分派（178：仓库 → 置入带回来的背包、出售 → 卖、科技 → 上交、家 / 图鉴 / 成就 → 不做事）；
## 出售 / 科技页不再自己画仓库；「家」套件（背景、木牌按钮、粗布框、木架）接进主题，每张图标了深浅
extends RefCounted

const META := "user://test_164_meta.json"
const SETTINGS := "user://test_164_settings.json"


static func _flow() -> GameFlow:
	var db := ItemDatabase.new()
	db.load_dir()
	var f := GameFlow.new(db, EnemyDatabase.new(), SetDatabase.new(), MetaState.new(GameFlow.load_meta_rules()))
	f.meta_path = META
	f.settings_path = SETTINGS
	f.tech_defs = GameFlow.load_techs()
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


static func _put(f: GameFlow, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id))
	return inst if f.meta.warehouse.try_add(inst) else null


static func frame_layout(t: TestCase, root: Window) -> void:
	t.begin("基地总览重排（12-24）：进来是营地总览，右边【开始探索】；顶上一条横栏，【快捷导航】列全部去处；仓库是自己的一页")
	var f := _flow()
	var screen = _screen(f, root)
	t.eq(screen.tab(), "expedition", "264：默认在出征页")
	t.eq(screen._tab_btns.keys(), ["expedition", "tech", "commissions", "shelf", "warehouse"], "管理：基地总览 / 科技 / 委托 / 书架 / 仓库")
	t.check(not screen.camp_nav().visible, "快捷导航起初收着")
	screen.camp_nav().toggle(Rect2(0, 0, 100, 40))
	t.check(screen.camp_nav().visible, "点【快捷导航】：落下来")
	t.check(screen.escape() and not screen.camp_nav().visible and screen.tab() == "expedition", "Esc 先收导航")
	var start: Button = screen.expedition_board().start_btn
	t.eq(start.theme_type_variation, UiTheme.BUTTON_STONE_PRIMARY, "【开始探索】是主档")
	t.eq(start.text, "开始探索", "264：文案「开始探索」")
	t.check((screen._pages["expedition"] as Control).is_ancestor_of(start), "264：在出征页里")
	(screen._tab_btns["shelf"] as Button).pressed.emit()
	t.eq(screen.tab(), "shelf", "点书架：切过去")
	screen.show_tab("home")
	t.eq(screen.tab(), "expedition", "264：老名字 home = 出征页")
	(screen.camp_map().keys()["market"] as Button).pressed.emit()
	t.eq(screen.page(), "market", "点营地图上的集市：进集市")
	(screen._tab_btns["warehouse"] as Button).pressed.emit()
	t.eq(screen.tab(), "warehouse", "178：「仓库」是自己的一页，不再算家")
	var shelf: WarehousePages = screen.shelf()
	t.check(shelf != null and shelf.is_visible_in_tree(), "仓库页露着分页仓库")
	for k in ["expedition", "shelf", "codex", "achievements", "tech"]:
		screen.show_tab(k)
		t.check(not shelf.is_visible_in_tree() and not screen._right.visible, "178 / 229：%s 页收起仓库" % k)
	screen.queue_free()
	_cleanup()


static func frame_double_click(t: TestCase, root: Window) -> void:
	t.begin("164 · 仓库页双击：还有待入库的 → 进带回来的背包；清完了左右两页 → 挪到旁边那页，锁着的不动")
	ItemInstance.reset_uid_counter()
	var f := _flow()
	f.meta.tech_levels["warehouse"] = 3
	f.derive_techs()
	f.meta.board = GridInventory.new(Vector2i(6, 4), MetaState.BOARD_ID, false)
	f.meta.board.try_add(ItemInstance.create(f.items.get_def(&"knife")))
	var screen = _screen(f, root)
	var deck: WarehouseDeck = screen.warehouse_deck()
	var a := _put(f, &"knife")
	screen.show_tab("warehouse")
	t.check(not deck.dual(), "有待入库的：左边是带回来的背包")
	deck.double_clicked(deck.right.view, a.uid)
	t.check(f.meta.board.has_item(a.uid), "178：进了带回来的背包")
	f.meta.store_all()
	deck.refresh()
	t.check(deck.dual() and deck.left.current() != deck.right.current(), "清完了：左右各一页，不会同一页")
	var from := f.meta.warehouse.page_of(a.uid)
	deck.right.show_page(from)
	t.check(deck.left.current() != from, "右边翻到左边那页：两边对调")
	t.check(deck.double_clicked(deck.right.view, a.uid), "双击")
	t.eq(f.meta.warehouse.page_of(a.uid), deck.left.current(), "挪到左边那页")
	a.set_locked(true)
	t.check(not deck.double_clicked(deck.left.view, a.uid), "锁着的不挪")
	screen.queue_free()
	_cleanup()


static func run_home_art(t: TestCase) -> void:
	t.begin("164 · 家的套件：每张图的 json 写了深浅；粗布框浅、木架深；木牌按钮是九宫格、墨色字；背景铺满")
	var dir := DirAccess.open("res://assets/ui/home/")
	t.not_null(dir, "assets/ui/home 在")
	if dir == null:
		return
	var n := 0
	for f in dir.get_files():
		if f.ends_with(".png"):
			n += 1
			var tone := String(UiTheme.art_meta("home/" + f.get_basename()).get("tone", ""))
			t.check(tone == "dark" or tone == "light", "%s 的 json 写了 tone（%s）" % [f, tone])
	t.eq(n, 12, "十二张图（264 加三张木牌；10-31 删了页签吊牌；271 加出征页场景）")
	t.eq(UiTheme.tone_of(UiTheme.PANEL_HOME_BOX), UiTheme.TONE_LIGHT, "粗布框：浅（墨字）")
	t.eq(UiTheme.tone_of(UiTheme.PANEL_SHELF), UiTheme.TONE_DARK, "木架：深")
	var th := UiTheme.current()
	t.check(th.get_stylebox("normal", UiTheme.BUTTON_HOME) is StyleBoxTexture, "木牌按钮是九宫格")
	t.check(th.get_stylebox("disabled", UiTheme.BUTTON_HOME) is StyleBoxTexture, "禁用态也有图")
	t.eq(th.get_color("font_color", UiTheme.BUTTON_HOME), UiTheme.INK, "浅木墨字")
	t.eq(th.get_font_size("font_size", UiTheme.BUTTON_HOME_PRIMARY), UiTheme.sz(UiTheme.HOME_PRIMARY_SIZE), "再来一局字号大一档")
	var rect := ColorRect.new()
	t.not_null(UiTheme.dress_backdrop(rect, UiTheme.ART_HOME_BG, "HomeBackdrop"), "背景铺上了")
	t.eq((rect.get_node(^"HomeBackdrop") as TextureRect).stretch_mode, TextureRect.STRETCH_KEEP_ASPECT_COVERED, "按比例铺满、多的裁掉")
	rect.free()
	var saved := UiTheme.asset_root
	UiTheme.asset_root = "res://tests/fixtures/no_such_ui/"
	var rect2 := ColorRect.new()
	t.is_null(UiTheme.dress_backdrop(rect2, UiTheme.ART_HOME_BG, "HomeBackdrop"), "没图：不铺背景")
	rect2.free()
	UiTheme.asset_root = saved
