## 棋盘美术（UI替换美术，作者 2026-10-19 19:02 定稿）：容器屏左边按种类换外框、右边背包细皮带框，格缝由棋盘视图画；
## 标题不写字、去掉快速搜索 / 状态行 / 耐力行 / 火漆签旁的回话行；搜索屏右上角最小化 + 关闭圆钮，战利品屏只有最小化（作者 21:16）；「全部拾取」火漆签；面板宽按格子算（8 列背包 + 6 列容器 = 1188）
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SAVE := "user://test_boardart_run.json"
const META := "user://test_boardart_meta.json"
const SETTINGS := "user://test_boardart_settings.json"
const CS := preload("res://ui/game/container_screen.gd")
const KINDS := ["search", "chest_iron", "chest_gold", "corpse", "boss", "player"]


static func run_assets(t: TestCase) -> void:
	t.begin("棋盘美术 · 切图都在：六种外框（九宫格边距、比格子大多少）、宝箱铁条、BOSS 纹章、两颗圆钮与火漆签各三态；layout 浅底")
	var lay := BoardFrame.light_layout()
	t.eq(String(lay.get("tone", "")), "light", "面板浅底（UI 深浅规则）")
	var pieces: Dictionary = lay.get("pieces", {})
	for k in KINDS:
		var piece: Dictionary = pieces.get(k, {})
		var tex := EventImage.load_texture(CS.BOARD_DIR + String(piece.get("file", "")))
		t.check(tex != null, "%s 外框在" % k)
		if tex == null:
			continue
		var m := int(piece.get("margin", 0))
		t.check(m > 0 and tex.get_width() > m * 2 and tex.get_height() > m * 2, "%s 九宫格边距 %d 放得下（%s）" % [k, m, tex.get_size()])
		t.check(float(piece.get("cells_offset", 0)) > CS.FRAME_BLEED, "%s 外框比格子宽" % k)
	for f in ["chest_band_iron", "chest_band_gold", "boss_crest"]:
		t.check(EventImage.load_texture(CS.BOARD_DIR + f + ".png") != null, "%s 在" % f)
	for b in ["take_all", "btn_close", "btn_minimize"]:
		for st in ["", "_hover", "_pressed"]:
			t.check(EventImage.load_texture(CS.BOARD_DIR + b + st + ".png") != null, "%s%s 在" % [b, st])
	var seams: Dictionary = lay.get("cell_seams", {})
	t.check(seams.has("seam") and seams.has("hi"), "格缝的颜色在")


static func run_frame_kind(t: TestCase) -> void:
	t.begin("棋盘美术 · 左边用哪种外框：搜索 藤编；宝箱 稀有及以上金角、以下铁角；战利品 BOSS 黑铁、其余生皮")
	t.eq(CS.frame_kind_of(true, false, 0, false), "search", "搜索")
	t.eq(CS.frame_kind_of(true, true, 0, false), "chest_iron", "普通宝箱")
	t.eq(CS.frame_kind_of(true, true, 1, false), "chest_iron", "优良宝箱")
	t.eq(CS.frame_kind_of(true, true, 2, false), "chest_gold", "稀有宝箱")
	t.eq(CS.frame_kind_of(true, true, 5, false), "chest_gold", "神话宝箱")
	t.eq(CS.frame_kind_of(false, false, 0, false), "corpse", "敌人战利品")
	t.eq(CS.frame_kind_of(false, false, 0, true), "boss", "BOSS 战利品")


static func frame_loot_screen(t: TestCase, root: Window) -> void:
	t.begin("棋盘美术 · 战利品屏：生皮外框包住容器、细皮带框包住背包；两块都画格缝；标题空、只有最小化钮（在最右）；没有状态行、回话行与耐力行；面板按格子算宽高")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var f := Support.flow(c, "boardart")
	f.begin(c.chapter, kit, 1)
	f.pick_spawn(f.run.map.entry_ids[0])
	var box := LootPacker.board_of([&"knife", &"armor"] as Array[StringName], Vector2i(6, 4), f.run.items)
	var screen = load("res://ui/game/container_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	screen.screen = GameFlow.Screen.LOOT
	root.add_child(screen)
	screen.open({"container": box})
	t.eq(screen.frame_kind(), "corpse", "敌人战利品：生皮")
	t.eq(screen.overlay_frame().title(), "", "标题不写字")
	t.check(screen._close_btn == null and screen._minimize_btn != null and screen._minimize_btn.has_art(), "只有最小化钮（原「收起」），有图")
	t.check(screen._minimize_btn.tooltip_text.begins_with("收起"), "最小化钮的说明还是收起那句")
	t.check(screen._take_btn.has_art() and screen._take_btn.text == "", "全部拾取是火漆签（字在图里）")
	t.check(not "_line" in screen, "没有状态行、火漆签旁没有回话行")
	t.check(not screen._inv.hint_sink.is_valid(), "面板的回话（放不下、合成了）不接到屏上")
	t.check(screen._strip != null and screen._strip.get_parent() == screen._stage, "原耐力行换成数值栏（216，摆在「全部拾取」那一行）")
	t.check(not screen._loot.seams.is_empty() and not screen._inv.board_view.seams.is_empty(), "两块棋盘都画格缝")
	var buttons: Array = screen.find_children("*", "Button", true, false).filter(func(b): return (b as Button).text in ["快速搜索", "关闭", "回到地图", "收起", "全部拾取"])
	t.eq(buttons.size(), 0, "原来那排字按钮都没了")
	# 摆位：外框看得见的边离格子 pad，节点再往外多 8 px 透明边
	var lp: float = screen.frame_pad("corpse")
	var pp: float = screen.frame_pad("player")
	t.eq(lp, 32.0, "生皮外框比格子宽 32")
	t.eq(pp, 16.0, "背包外框比格子宽 16")
	var bleed := CS.RIM + CS.FRAME_BLEED * CS.RIM / lp
	t.eq(screen._loot_frame.position, screen._loot_box.position - Vector2(bleed, bleed), "容器外框围着格子")
	t.check(screen._loot_frame.get_rect().size.is_equal_approx(Vector2(6, 4) * screen._loot.cell_px + Vector2(bleed, bleed) * 2.0), "容器外框大小 = 格子 + 两边")
	var board: GridInventory = f.run.board
	var pb := pp + CS.FRAME_BLEED
	t.eq(screen._player_frame.size, Vector2(board.size) * screen._inv.board_view.cell_px + Vector2(pb, pb) * 2.0, "背包外框大小 = 格子 + 两边")
	t.check(screen._loot_frame.get_global_rect().end.x < screen._player_frame.global_position.x, "左右外框分离")
	t.check(not screen._inv.board_view.idle_tint, "搜索屏沿用玩家棋盘底色")
	t.check(not (screen._source_panel is Panel), "左侧仅保留容器自身的框底")
	t.check(screen._pack_panel is Panel and screen._pack_panel.has_theme_stylebox_override("panel"), "右侧背包保留底板")
	t.check(screen._take_btn.get_parent() == screen._stage, "拾取按钮独立于容器底板")
	var left: Rect2 = screen._source_panel.get_rect()
	var right: Rect2 = screen._pack_panel.get_rect()
	t.eq(left.position.y, right.position.y, "双窗顶边对齐")
	t.eq(left.end.y, right.end.y, "双窗底边对齐")
	t.eq(right.position.x - left.end.x, CS.GAP, "双窗独立留缝")
	t.eq(screen._loot.cell_px, screen._inv.board_view.cell_px, "左右同格径")
	t.check(left.encloses(screen._loot_frame.get_rect()), "容器位于左窗")
	t.check(right.encloses(screen._player_frame.get_rect()), "玩家棋盘位于右窗")
	var want := Vector2(right.end.x - left.position.x, left.size.y)
	t.eq(screen.overlay_frame().custom_minimum_size, want, "双窗按实际内容居中")
	var side: Vector2 = screen._minimize_btn.custom_minimum_size
	var off: Vector2 = screen._stage.global_position - screen.overlay_frame().global_position - Vector2(0, CS.DROP)
	t.eq(screen._minimize_btn.position, Vector2(want.x, 0.0) + CS.CLOSE_AT - side * 0.5 - off, "最小化钮在原关闭钮的位置（最右）")
	screen.take_all()
	t.eq(box.item_count(), 0, "全部拾取照旧拿完")
	t.check(not screen._take_btn.visible, "空容器隐藏全部拾取")
	for dims in [Vector2i(3, 2), Vector2i(9, 6), Vector2i(8, 12), Vector2i(11, 12)]:
		var other = CS.new()
		other.flow = f
		other.font = screen.font
		other.screen = GameFlow.Screen.LOOT
		root.add_child(other)
		other.open({"container": GridInventory.new(dims, 0, false)})
		var src: Rect2 = other._source_panel.get_rect()
		var dst: Rect2 = other._pack_panel.get_rect()
		t.eq(other._loot.cell_px, screen._loot.cell_px, "切换 %s 容器不改变格径" % dims)
		t.eq(other._inv.board_view.cell_px, screen._loot.cell_px, "玩家棋盘格径不变")
		t.eq(src.position.y, dst.position.y, "双窗顶端对齐")
		t.eq(other._loot_box.global_position.y, other._inv.board_view.global_position.y, "两块棋盘首行对齐")
		if dims.y == 2:
			t.check(src.size.y < dst.size.y, "小窗独立收高")
		if dims.y == 12:
			t.eq(other._loot_cells_size().y, board.size.y * screen._loot.cell_px, "长容器按玩家行数滚动")
		if dims.x > CS.SOURCE_COLS:
			t.eq(other._loot_box.horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_AUTO, "超宽容器保留横向滚动")
		other.queue_free()
	screen.queue_free()
	Support.cleanup("boardart")


static func frame_boss_screen(t: TestCase, root: Window) -> void:
	t.begin("棋盘美术 · BOSS 战利品：黑铁外框 + 顶上纹章；Esc 照旧不收")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var f := Support.flow(c, "boardart2")
	f.begin(c.chapter, kit, 1)
	f.pick_spawn(f.run.map.entry_ids[0])
	f.run.boss_cleared = true
	var box := LootPacker.board_of([&"knife"] as Array[StringName], Vector2i(4, 3), f.run.items)
	var screen = load("res://ui/game/container_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	screen.screen = GameFlow.Screen.LOOT
	root.add_child(screen)
	screen.open({"container": box})
	t.eq(screen.frame_kind(), "boss", "BOSS：黑铁")
	t.eq(screen.frame_pad("boss"), 36.0, "黑铁外框比格子宽 36")
	t.eq(screen._extras.size(), 1, "一枚纹章")
	t.check(screen._close_btn == null and not screen._minimize_btn.tooltip_text.contains("撤离结算"), "只有最小化钮 = 收起；之后还会问撤不撤离，不写撤离结算（BOSS-STAY-01）")
	f.run.chapter = f.run.chapter.duplicate()
	f.run.chapter.hidden_by_unlock = &"any"     # 【构造】教程：收起就直接结算
	t.check(not screen.escape(), "收起就结算的，Esc 不收（090）")
	screen.queue_free()
	Support.cleanup("boardart2")


static func frame_search_screen(t: TestCase, root: Window) -> void:
	t.begin("棋盘美术 · 搜索屏：藤编外框；右上角只有关闭（回到事件），揭示完也不换（作者 12-10 反复搜索修复）")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var found: Dictionary = NodeScreens._seed_with(c, &"search", kit.items)
	if found.is_empty():
		t.check(false, "找不到带搜索点的种子")
		return
	Support.cleanup("boardart3")
	var game = (load(GAME) as PackedScene).instantiate()
	game.save_path = SAVE
	game.meta_path = META
	game.settings_path = SETTINGS
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.chapters = [c.chapter] as Array[ChapterDef]
	flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	flow.begin(c.chapter, kit, int(found["seed"]))
	var map = game.base()
	if map.rules_open():
		map.close_rules()
	map.pick_spawn(int(found["entry"]))
	map.step(int(found["next"]))
	if game.overlay() != null and game.overlay().screen == GameFlow.Screen.EVENT:
		game.overlay().proceed()     # 「搜索」
	var ov = game.overlay()
	if ov == null or ov.screen != GameFlow.Screen.SEARCH:
		t.uncovered("（这个种子没开出搜索屏：%s）" % str(flow.screen))
	else:
		t.eq(ov.frame_kind(), "search", "搜索：藤编")
		t.is_null(ov._minimize_btn, "搜索屏没有最小化钮")
		t.check(ov._close_btn.has_art() and ov._close_btn.tooltip_text.begins_with("关闭"), "关闭钮 = 原「关闭」")
		var at: Vector2 = ov._close_btn.position
		ov.skip_reveal()
		t.check(ov._close_btn.visible, "揭示完：还是关闭")
		t.eq(ov._close_btn.position, at, "同一个位置（最右）")
		t.check(is_equal_approx(ov._close_btn.size.x, 52.0), "铜圆钮原大 52")
		ov._close_btn.pressed.emit()
		t.check(game.overlay() != null and game.overlay().screen == GameFlow.Screen.EVENT, "关闭 = 回到「再搜 / 走」")
	flow.to_main_menu()
	game.queue_free()
	Support.cleanup("boardart3")
