## 局外 / 基地（M6，架构文档 8.2；058 第 4 / 7 条）：页签（088 作者定）—— **仓库**（格子、带回来还没清空的背包）与**图鉴**（带出过的道具点亮、
## 记累计件数，停上去看属性；特殊道具另列），后来又加了成就、出售、科技。
## 139（作者定）：开发开关、局外解锁、科技等级、最近几局收进「调试台」抽屉（[DevDrawer]，箭头在右上角）。
## 带回来的背包没清空之前「再来一局」是灰的（作者：提示玩家清空背包再配置）。
##
## 导航稿（docs/plans/2026-12-21-navigation，作者 12-21；12-24「将草图内容用现有的组件实现」）：左列导航没了 —— 顶上一条 [CampBar]
## （【基地】回总览、【快捷导航】下拉 [CampNav]、金币、【系统】、页名），下面整块是当前页：
## 基地总览 = 营地图 [CampMap] + 准备出征 / 回营事项两张卡；仓库 = [WarehouseDeck]；苗圃、炼金两页右边照旧露一块仓库（163 的 [WarehousePages] 与包架）。
## 整屏一层拖拽。背景、按钮、文本框、仓库木架用「家」套件（`assets/ui/home/`）
extends GameScreen

const SettingsScreenScript := preload("res://ui/game/settings_screen.gd")
const EncyclopediaScreenScript := preload("res://ui/game/encyclopedia_screen.gd")
const TechPanelScript := preload("res://ui/game/tech_panel.gd")
const MarketPanelScript := preload("res://ui/game/market_panel.gd")     # 251
const SmithyPanelScript := preload("res://ui/game/smithy_panel.gd")     # 251
const CommissionPanelScript := preload("res://ui/game/commission_panel.gd")     # 336
const NurseryPanelScript := preload("res://ui/game/nursery_panel.gd")     # 342 B3
const StallPanelScript := preload("res://ui/game/stall_panel.gd")     # STALL-01
const AlchemyPanelScript := preload("res://ui/game/alchemy_panel.gd")     # 354
const CanteenPanelScript := preload("res://ui/game/canteen_panel.gd")     # 355
const VaultPanelScript := preload("res://ui/game/vault_panel.gd")     # VAULT-01
const BenchPanelScript := preload("res://ui/game/array_bench_panel.gd")     # BENCH-01
const FairPanelScript := preload("res://ui/game/fair_panel.gd")     # FAIR-01
const PuzzlePanelScript := preload("res://ui/game/puzzle_panel.gd")     # PUZZLE-01
const GalleryPanelScript := preload("res://ui/game/gallery_panel.gd")     # GALLERY-01
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")     # 377
## 图鉴缩略图之间的空隙；一行几个按宽度算（139）
const CODEX_GAP := 8
## 整屏外边距、列之间的空、顶栏和页之间的空
const MARGIN := 24.0
const COL_GAP := 24.0
const BAR_GAP := 12.0
## 右半边标题行的高（「仓库　N 件」与调试台箭头）
const SHELF_HEAD := 44.0
## 268 补充二：包架窄架和仓库木架框之间的空隙
const RACK_GAP := 14.0
## 仓库分页签（挂牌）多高，同开局屏第二页
const SHELF_TAB_H := 60.0
## 右边露一块仓库和包架的页（苗圃收获进仓库、炼金勾素材、小摊摆货）；别的页吃满整宽
const SHELF_TABS := ["alchemy", "stall"]
## 261（作者 14:13）：「图鉴」页签改「书架」—— 两层三格，点开各一扇窗；补充一（作者 16:37）：上 图鉴 / 对局记录 / 特殊道具，
## 下 成就 / 旧背包静物（342 B1：科技搬回一级页签）/ 油灯静物（墨水瓶去掉）。
## 作者 2026-12-10「把百科加到书架里」：旧背包那格改成百科 —— 点开不是书架窗，是整本百科（同系统菜单那本，[method open_shelf]）
const SHELF_CELLS := ["codex", "records", "keepsakes", "achievements", "encyclopedia", ""]
const SHELF_BOOK := "encyclopedia"
const SHELF_WIN := Vector2(1100, 820)
## 264 §三（作者 17:01 定稿）：集市 / 铁匠铺两页换整屏背景（`market/scene`、`smithy/scene`，cover），别的页回基地底图；换时淡入淡出 [constant SCENE_FADE] 秒。
## 有场景图的页不垫粗布
const SCENES := {"market": "market/scene", "smithy": "smithy/scene", "expedition": "market/scene", "nursery": "nursery/scene"}     # 作者 12-24：总览换成 PR 904 重绘的营地，和集市同一张
const SCENE_FADE := 0.25

var _wh = null
## 264：总览右上那张「准备出征」（上回出征、【开始探索】）
var _expedition: ExpeditionBoard = null
## 导航稿：顶栏、快捷导航下拉、营地图、回营事项、仓库页
var _bar: CampBar = null
var _nav: CampNav = null
var _map: CampMap = null
var _todo: CampTodo = null
var _deck: WarehouseDeck = null
var _free_cells: Label = null
## 264 §三：整屏背景那张图、现在铺的是哪张、淡入中的上层
var _home_bg: TextureRect = null
var _home_bg_name := ""
var _bg_fade: TextureRect = null
var _buff_btns: Dictionary = {}
var _unlock_btns: Dictionary = {}
## 119：开发区的科技等级数字框，科技 id → SpinBox（导出包里空）
var _tech_spins: Dictionary = {}
## 页名 → 那一页的控件；`_tab_btns` 页名 → 去那页的键（"expedition" = 顶栏【基地】，别的在快捷导航里）
var _pages: Dictionary = {}
var _tab_btns: Dictionary = {}
var _settings_text_size: StringName = &""
var _tab: String = ""
## 262：设施页（内部归在 "logistics" 下）翻着哪一页，照存档里记的；页名 → 快捷导航里那颗键
var _sub: String = CampPages.FIRST
var _sub_btns: Dictionary = {}
## 261：书架格 → 格上的小牌（按钮）；窗（压暗层）；开着的那扇
var _shelf_view: ShelfView = null
var _shelf_windows: Dictionary = {}
## 各窗的内容等第一次用到再建（[method _fill_shelf]）：窗名 → 建内容的函数（已绑好那块粗布）。
## 图鉴几百格、科技树、成就列表加起来一百多毫秒，每次回基地都提前建好不值
var _shelf_pending: Dictionary = {}
var _shelf_open: String = ""
## 书架百科格开着的那本（作者 2026-12-10）
var _shelf_book: GameScreen = null
var _records: RunRecordsWindow = null
## 图鉴页的缩略图与它的悬浮窗
var _codex_tiles: Array[CodexTile] = []
## 095：异体弹窗
var _variants_popup: Control = null
var _variant_tiles: Array[CodexTile] = []
var _codex_tip: HoverTip = null
## 091：成就页的筛选（"all" / "done" / "todo"）、列表与现在列着的行
var _ach_filter: String = "all"
## 图鉴「全部 / 收藏 / 核心见闻」
var _journal_page: Control
var _item_page: Control
var _codex_filter: String = "all"
var _codex_filter_btns: Dictionary = {}
var _ach_filter_btns: Dictionary = {}
var _ach_list: VBoxContainer = null
var _ach_warn: HeaderTag = null
var _ach_rows: Array = []
## 139：调试台抽屉
var _drawer: DevDrawer = null
var _debug_btn: Button = null
var _codex_grids: Array[GridContainer] = []
## 164：三列与右半边的仓库（整屏的拖拽层是 [member GameScreen._drag]）
var _cols: HBoxContainer = null
var _margin: MarginContainer = null
var _middle: VBoxContainer = null
var _right: VBoxContainer = null
## 268 补充二：右半边 = 包架窄架（[member _rack_col]，贴棋盘左边、与棋盘同顶）+ 仓库那一列
var _rack_col: VBoxContainer = null
var _rack_top: Control = null
var _shelf: WarehousePages = null
var _shelf_frame: PanelContainer = null
var _shelf_title: HeaderTag = null
## 178：「仓库」页没有带回来的棋盘时那一行


func open(payload: Dictionary) -> void:
	_sub = String(payload.get("last_logistics_sub", CampPages.last(flow.meta)))
	var m := flow.meta
	flow.ensure_market()     # 251：有集市却没货（老档、开发区改了级数）先上一次
	flow.sync_commissions()     # 342 B2：够格的剧情自动接上（教程刚走完的三份引导单就在这里接）
	UseRows.follow = follow_use     # USE-01：悬浮窗里点一条用处就翻过去
	tree_exiting.connect(func() -> void:
		if UseRows.follow == follow_use:
			UseRows.follow = Callable())
	_home_bg_name = backdrop_of("expedition")     # 271：进基地第一眼就是出征页 —— 起始底图直接铺它，不要每次进来淡一次
	_home_bg = UiTheme.dress_backdrop(_backdrop(), _home_bg_name, "HomeBackdrop", true)     # 每次回基地都要它：留着不重读（重读一张整屏图约 50 ms）
	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, int(MARGIN))
	add_child(_margin)
	var whole := _vbox(int(BAR_GAP))
	_margin.add_child(whole)
	_bar = CampBar.new()
	whole.add_child(_bar)
	_bar.setup(func(): show_tab("expedition"), func(): _nav.toggle(_bar.nav_btn.get_global_rect()), toggle_system_menu)
	_nav = CampNav.new()
	_nav.picked.connect(show_tab)
	_tab_btns["expedition"] = _bar.back_btn
	_sync_nav()
	_cols = _hbox(int(COL_GAP))
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	whole.add_child(_cols)
	_drag = DragLayer.new()
	_drag.label_font = font

	# 当前页
	_middle = _vbox(10)
	_middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_child(_middle)

	# 右半边：仓库（只在 [constant SHELF_TABS] 露）
	_right = _vbox(8)
	_cols.add_child(_right)
	var right_row := _hbox(int(RACK_GAP))
	_right.add_child(right_row)
	_rack_col = _vbox(0)
	right_row.add_child(_rack_col)
	_rack_top = Control.new()     # 包架的挂牌高出框，这一截让框顶和仓库木架框顶齐平（[method layout] 定高）
	_rack_col.add_child(_rack_top)
	var shelf_col := _vbox(8)
	right_row.add_child(shelf_col)
	var head := _hbox(8)
	head.custom_minimum_size.y = SHELF_HEAD
	shelf_col.add_child(head)
	_shelf_title = HeaderTag.hanging(UiText.t("meta.tab_warehouse"))     # 226 批三：木架顶一块挂牌只写「仓库」，件数与页数进它的悬浮窗（每页件数页签上有）
	_shelf_title.mouse_filter = Control.MOUSE_FILTER_PASS
	head.add_child(_shelf_title)
	if DevGate.on():     # 186：调试台只在开发包里有
		_drawer = DevDrawer.new()
		KeyWalk.aside(_drawer.arrow)
		# 178：箭头钉在屏幕右上（原来在仓库标题行的右端，同一个位置）—— 图鉴 / 成就页收起右半边时它还在
		var arrow_w := _drawer.arrow.get_combined_minimum_size().x
		_drawer.arrow.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_drawer.arrow.offset_left = -MARGIN - arrow_w
		_drawer.arrow.offset_right = -MARGIN
		_drawer.arrow.offset_top = MARGIN
		_drawer.arrow.offset_bottom = MARGIN + SHELF_HEAD
		var arrow_room := Control.new()     # 顶栏右端给箭头留出来
		arrow_room.custom_minimum_size.x = arrow_w
		_bar.add_child(arrow_room)
	_shelf_frame = UiTheme.panel(PanelContainer.new(), -1, UiTheme.PANEL_SHELF)
	_shelf_frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	shelf_col.add_child(_shelf_frame)
	_shelf = WarehousePages.new()
	_shelf.tab_variation = UiTheme.BUTTON_SETUP_TAB     # 乙 石刻：分页签同开局、结算那款挂牌木签
	_shelf.tab_height = SHELF_TAB_H
	_shelf_frame.add_child(_shelf)
	_shelf.setup(m.warehouse, font, _drag, TechWarehousePages.plan_of(flow.tech_defs))
	_drag.register_view(_shelf.view)
	_shelf.view.item_double_clicked.connect(func(_v: ContainerView, uid: int):
		if page() == "stall" and _stall != null:
			_stall.put(uid))     # STALL-01
	_shelf.view.actions_for = func(uid: int) -> Array: return _wh.warehouse_actions(uid, false) if _wh != null else []     # 230
	m.warehouse.changed.connect(_refresh_shelf_title)

	# 导航稿：基地总览 —— 左边营地图，右边准备出征、回营事项
	var home := _hbox(int(COL_GAP))
	home.name = "ExpeditionPage"
	home.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_middle.add_child(home)
	_pages["expedition"] = home
	_map = CampMap.new()
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.picked.connect(show_tab)
	home.add_child(_map)
	var cards := _vbox(16)
	home.add_child(cards)
	_expedition = ExpeditionBoard.new()
	cards.add_child(_expedition)
	_expedition.setup(flow)
	_expedition.supply_requested.connect(open_carry_supply)
	_expedition.again_asked.connect(repeat_trip)
	_expedition.skip_asked.connect(show_skip_tutorial)     # 统一教程 D
	KeyWalk.home(_expedition.start_btn)
	var link_row := HFlowContainer.new()     # 守夜人的信、两个人在聊的、大集：有才露
	link_row.name = "CampNews"
	link_row.add_theme_constant_override("h_separation", 12)
	cards.add_child(link_row)
	_letter_key = UiTheme.make_stone_button(UiText.t("letters.key"), show_letter, false, Vector2.ZERO, 18)     # LETTER-01：有没回的信才露
	_letter_key.name = "LetterKey"
	_letter_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	link_row.add_child(_letter_key)
	_talk_key = UiTheme.make_stone_button(UiText.t("sign.talk"), show_sign_talk, false, Vector2.ZERO, 18)     # SIGN-01：两个人在聊那块牌子
	_talk_key.name = "SignTalkKey"
	_talk_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	link_row.add_child(_talk_key)
	_fair_key = UiTheme.make_stone_button(UiText.t("fair.key"), func(): show_tab("fair"), false, Vector2.ZERO, 18)     # FAIR-01
	_fair_key.name = "FairKey"
	_fair_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	link_row.add_child(_fair_key)
	_flower = preload("res://ui/widgets/window_flower.gd").new()     # LETTER-01：六封都回完，信的位置换成这盆花
	link_row.add_child(_flower)
	_caller_key = preload("res://ui/widgets/caller_figure.gd").new()     # GATE-01：门口站着的那位，点了才说话
	_caller_key.pressed.connect(show_caller)
	_map.add_child(_caller_key)     # 站在营地入口
	_map.gate = _caller_key
	_todo = CampTodo.new()
	_todo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_todo.picked.connect(show_tab)
	cards.add_child(_todo)
	_todo.setup(flow)
	# 导航稿：仓库页 —— 待入库 | 包架 | 库存，都入库了换成两页并排
	_deck = WarehouseDeck.new()
	_deck.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_middle.add_child(_deck)
	_deck.setup(flow, font, _drag, sell, say)
	_pages["warehouse"] = _deck
	_wh = _deck.panel
	_deck.changed.connect(_refresh)
	_wh.home_asked.connect(open_home_tidy.bind(_wh))     # RETURN-01
	_old_pack = OldPackClaim.new()     # P06-2A：包架免费领旅人的旧背包（试验开关关着不露）
	_deck.add_rack_key(_old_pack)
	_old_pack.setup(flow)
	_old_pack.claim_asked.connect(show_old_pack)
	_satchel_key = UiTheme.make_stone_button("", _remake_satchel, false, OldPackClaim.SIZE, OldPackClaim.FONT)     # PAGES-01：弄丢的挎包在包架下面重做
	_satchel_key.name = "SatchelRemake"
	_deck.add_rack_key(_satchel_key)
	_free_cells = _bar.add_reading(UiText.t("wh.free_all"))
	_bar.extras.add_child(_deck.tools.ticket_plate)
	_deck.tools.sell_mode_toggled.connect(set_sell_mode)
	_deck.strip.cancelled.connect(func(): set_sell_mode(false))
	_shelf.refused.connect(_on_pick_refused)
	_deck.right.refused.connect(_on_pick_refused)

	if _drawer != null:
		_build_dev_drawer(m)

	# 336：委托页（粗布上一列阵营键 + 任务卡）
	if _tab_btns.has("commissions"):
		var cm_page := _cloth()
		_commissions = CommissionPanelScript.new()
		_commissions.setup(flow)
		_commissions.changed.connect(_refresh)
		_commissions.facility_requested.connect(func(fac: StringName): show_tab(String(fac)))
		_commissions.reported.connect(_on_reported)
		_commissions.gift_requested.connect(func(fid: StringName): show_gift(fid))     # 389 第七节
		_commissions.hand_in_requested.connect(func(id: StringName): show_hand_in(id))     # 作者 2026-11-27：交货自己挑
		_commissions.choice_requested.connect(func(id: StringName): show_choice(id))     # GUILD-01
		_commissions.case_requested.connect(func(id: StringName): show_case(id))     # ENVOY-01
		_commissions.exhibit_requested.connect(func(): show_exhibit())     # ENVOY-02
		_commissions.road_requested.connect(func(kind: StringName): RoadSheet.open(self, flow, kind))     # DAILY-01
		_commissions.sub_changed.connect(func(_k: String):
			close_guide()
			_commission_guide.call_deferred())
		cm_page.add_child(_commissions)
		_pages["commissions"] = cm_page
	# 图鉴页、成就页（091）
	# 164：中列的页都垫一块粗布（浅底墨字）—— 直接写在背景上，炉火那块亮处看不清
	# 342 B2：没开放的设施点进来看到的说明板（集市 / 铁匠铺 / 科技共用一块）
	_locked = _cloth()
	_locked.name = "LockedFacility"
	_pages["locked"] = _locked
	# 342 B1：科技页 —— 页签头一回打开才建（[method _ensure_tech]）
	_tech_cloth = PanelContainer.new()     # 科技稿：左右两块各有自己的框，外面不再套
	_tech_cloth.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_tech_cloth.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tech_cloth.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_middle.add_child(_tech_cloth)
	_tech_cloth.name = "TechPage"
	_pages["tech"] = _tech_cloth
	_pages["shelf"] = _build_shelf(_middle)     # 261 补充二：石砌壁龛直接立在墙上（透明处是墙），不垫粗布
	_sync_sub_pages()     # 苗圃 / 炼金 / 食堂：开了才建（营地里新开的也补建，测试 v7.55）
	if flow.meta != null and not flow.meta.changed.is_connected(_on_meta_changed):
		flow.meta.changed.connect(_on_meta_changed)     # 测试 v7.55：局外一变（苗圃熟了、委托结案开了设施），页跟着刷
	for pair in [["market", _build_market], ["smithy", _build_smithy]]:
		var cloth := _cloth()
		cloth.add_theme_stylebox_override("panel", StyleBoxEmpty.new())     # 264 §三：场景图上不垫粗布
		(pair[1] as Callable).call(cloth)
		_pages[pair[0]] = cloth
	# 139：抽屉盖在右半边上（后加 = 画在上面），贴右缘、标题行下面
	if _drawer != null:
		_drawer.wrap_contents()
		add_child(_drawer)
		_drawer.dock(MARGIN + SHELF_HEAD + 8.0, MARGIN)
		add_child(_drawer.arrow)
	add_child(_drag)     # 164：整屏一层拖拽，盖在页面上（残影画在最上面）
	_drag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_nav)     # 下拉盖在页面上
	_nav.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_shelf_windows()     # 261：书架的窗盖在最上面，先藏着（342 B1：科技搬出去了，剩四扇）
	resized.connect(layout)
	show_tab(String(payload.get("tab", initial_tab(payload))))
	_refresh()
	_refresh_shelf_title()
	if _nursery != null and payload.has("nursery_plot"):
		_nursery.shown_plot = int(payload["nursery_plot"])
		_nursery.group = StringName(payload.get("nursery_group", "herb"))
		_nursery.refresh()
		_nursery.list_scroll().set_deferred("scroll_vertical", int(payload.get("nursery_scroll", 0)))
	if _commissions != null and payload.has("commission_sub"):
		_commissions.show_sub(String(payload["commission_sub"]))
	if payload.has("warehouse_page"):
		_deck.right.show_page(int(payload["warehouse_page"]))
	if bool(payload.get("system_menu", false)):
		toggle_system_menu()
		var settings_button := _sys_menu.find_child("SystemSettings", true, false) as Control
		if settings_button != null:
			settings_button.grab_focus.call_deferred()
	layout()
	_maybe_tour()
	_maybe_pantheon_arrival()
	_light_news()


#region 新露面的亮一下（PACE-01）
const NEWS_TINT := Color(1.4, 1.25, 1.0)
const NEWS_BEATS := 3
const NEWS_BEAT := 0.45
## 这次回来亮的是哪几颗键（测试看它）
var news_keys: Array[Control] = []


## 走完一趟回来，新露面的在自己的键上亮几下；两样在同一颗键上就一前一后
func _light_news() -> void:
	var waits := {}
	for row in flow.pace_news():
		var key := _news_key(row)
		if key == null:
			continue
		news_keys.append(key)
		var tw := key.create_tween()
		tw.tween_interval(float(waits.get(key, 0.3)))
		waits[key] = float(waits.get(key, 0.3)) + NEWS_BEATS * NEWS_BEAT * 2 + 0.6
		for i in NEWS_BEATS:
			tw.tween_property(key, "self_modulate", NEWS_TINT, NEWS_BEAT)
			tw.tween_property(key, "self_modulate", Color.WHITE, NEWS_BEAT)


## 门口的来客亮他自己；总览上亮营地图那一处，别的页上亮【快捷导航】
func _news_key(row: Dictionary) -> Control:
	var on_map: bool = _map != null and _map.is_visible_in_tree()
	if row["id"] == "callers" and _caller_key != null and on_map:
		return _caller_key
	var where := String(row["camp"])
	if where.begins_with("commission"):
		where = "commissions"
	return _map.keys().get(where, _bar.nav_btn) if on_map else _bar.nav_btn
#endregion


#region 三列与仓库的大小（164）
## 中列一页的底：一块粗布，占满中列
func _build_nursery_page() -> void:     # 342 B3：苗圃页（左田右表，不露仓库；收获进仓库）
	var ns_page := _cloth()     # 作者 2026-11-21 选 B 花槽：不垫粗布
	ns_page.theme_type_variation = UiTheme.PANEL_BARE     # 作者 2026-11-27：农田背景铺满整屏（SCENES["nursery"]），不再只铺中列
	_nursery = NurseryPanelScript.new()
	_nursery.setup(flow, _drag)
	_nursery.changed.connect(_refresh)
	_nursery.said.connect(func(text: String, is_warn: bool):
		if is_warn:
			warn(text)
		else:
			say(text))
	ns_page.add_child(_nursery)
	_pages["nursery"] = ns_page


func _build_alchemy_page() -> void:     # 354：炼金页 —— 仓库挪到左边进勾选模式，右边清单
	var al_page := _cloth()
	al_page.theme_type_variation = UiTheme.PANEL_BARE
	_alchemy = AlchemyPanelScript.new()
	_alchemy.setup(flow, _shelf)
	_alchemy.changed.connect(_refresh)
	_alchemy.said.connect(func(text: String, is_warn: bool):
		if is_warn:
			warn(text)
		else:
			say(text))
	_alchemy.confirm_asked.connect(func(batch: Array[Dictionary], go: Callable): show_precious(batch, go, "alchemy"))
	al_page.add_child(_alchemy)
	_shelf_title.get_parent().add_child(_alchemy.tools)
	_alchemy.tools.visible = false
	_pages["alchemy"] = al_page


func _build_pantheon_page() -> void:     # 377：万神院页（只看：已解锁的神、各档；占位，等 UI设计 的样张 B）
	var pt_page := _cloth()
	_pantheon = PantheonPanelScript.new()
	_pantheon.setup(flow)
	_pantheon.unlocked.connect(_refresh)     # 396：解锁了一座，红点跟着变
	pt_page.add_child(_pantheon)
	_pages["pantheon"] = pt_page


func _build_vault_page() -> void:     # VAULT-01：收藏家宝库
	var vt_page := _cloth()
	_vault = VaultPanelScript.new()
	var tip := HoverTip.new()
	add_child(tip)
	_vault.setup(flow, tip)
	_vault.changed.connect(_refresh)
	_vault.said.connect(func(text: String, is_warn: bool):
		if is_warn:
			warn(text)
		else:
			say(text))
	vt_page.add_child(_vault)
	_pages["vault"] = vt_page


func vault_panel():
	return _vault


func _build_gallery_page() -> void:     # GALLERY-01：陈列室
	var gl_page := _cloth()
	_gallery = GalleryPanelScript.new()
	_gallery.setup(flow)
	_gallery.said.connect(func(text: String, is_warn: bool):
		if is_warn:
			warn(text)
		else:
			say(text))
	var gl_col := _vbox(8)     # RELIC-01：雕像和旧物两页，上面一排牌子切
	gl_page.add_child(gl_col)
	_relic_table = preload("res://ui/game/relic_table.gd").new()
	_relic_table.setup(flow)
	var gl_head := _hbox(8)
	gl_col.add_child(gl_head)
	_gallery.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gl_col.add_child(_gallery)
	gl_col.add_child(_relic_table)
	_gallery_btns.clear()
	for key: String in ["floor", "title"]:
		var b := UiTheme.make_stone_button(UiText.t("relic." + key), show_relics.bind(key == "title"), false, Vector2.ZERO, ACH_FILTER_FONT)
		b.toggle_mode = true
		gl_head.add_child(b)
		_gallery_btns.append(b)
	show_relics(flow.meta.boss_kills == 0)
	_pages["gallery"] = gl_page


## RELIC-01：陈列室切到旧物桌 / 切回雕像
var _relic_table = null
var _gallery_btns: Array[Button] = []


func show_relics(on: bool) -> void:
	_gallery.visible = not on
	_relic_table.visible = on
	_relic_table.refresh()
	for i in 2:
		_gallery_btns[i].set_pressed_no_signal((i == 1) == on)


func relic_table():
	return _relic_table


func gallery_panel():
	return _gallery


func _build_bench_page() -> void:     # BENCH-01：试阵台
	var bn_page := _cloth()
	_bench = BenchPanelScript.new()
	_bench.setup(flow, font)
	_bench.said.connect(func(text: String, is_warn: bool):
		if is_warn:
			warn(text)
		else:
			say(text))
	bn_page.add_child(_bench)
	_pages["bench"] = bn_page


func bench_panel():
	return _bench


func _build_puzzle_page() -> void:     # PUZZLE-01：小题册
	var pz_page := _cloth()
	_puzzles = PuzzlePanelScript.new()
	_puzzles.setup(flow, font)
	_puzzles.said.connect(func(text: String, is_warn: bool):
		if is_warn:
			warn(text)
		else:
			say(text))
	_puzzles.gifted.connect(func(def: ItemDef):
		_camp_gift_page(_gift_icon(def), _label(Names.of(def), 18, UiPalette.rarity_color(def.rarity)), UiText.t("letters.stored"))
		_refresh())
	pz_page.add_child(_puzzles)
	_pages["puzzles"] = pz_page


func puzzle_panel():
	return _puzzles


func _build_fair_page() -> void:     # FAIR-01：营地大集
	var fr_page := _cloth()
	_fair = FairPanelScript.new()
	_fair.setup(flow, font)
	_fair.said.connect(func(text: String, is_warn: bool):
		if is_warn:
			warn(text)
		else:
			say(text))
	_fair.gifted.connect(func(defs: Array):
		var row := _hbox(8)
		for def: ItemDef in defs:
			row.add_child(_gift_icon(def))
		var last: ItemDef = defs[-1]
		_camp_gift_page(row, _label(UiText.t("fair.and").join(defs.map(func(d: ItemDef) -> String: return Names.of(d))), 18, UiPalette.rarity_color(last.rarity) if defs.size() == 1 else UiPalette.FG), UiText.t("letters.stored"))
		_refresh())
	fr_page.add_child(_fair)
	_pages["fair"] = fr_page


func fair_panel():
	return _fair


## 出征页上那枚「逛大集」：大集开着就露。来的那一次说一句，以后不再提
func _sync_fair() -> void:
	if _fair_key == null:
		return
	_fair_key.visible = flow.fair_open()
	if _fair_key.visible and not bool(flow.meta.fair.get("told", false)):
		flow.meta.fair["told"] = true
		flow.save_meta()
		tell(UiText.t("fair.here"))


func _build_canteen_page() -> void:     # 355：食堂页 —— 食材仓库与锅两块盘，整屏那一层拖拽
	var ct_page := _cloth()
	_canteen = CanteenPanelScript.new()
	_canteen.setup(flow, _drag, font)
	_canteen.changed.connect(_refresh)
	ct_page.add_child(_canteen)
	_pages["canteen"] = ct_page


func _build_stall_page() -> void:     # STALL-01：门口的小摊（右边照常露仓库）
	var sl_page := _cloth()
	_stall = StallPanelScript.new()
	_stall.setup(flow, _drag, font)
	_stall.changed.connect(_refresh)
	_stall.said.connect(func(text: String, is_warn: bool):
		if is_warn:
			warn(text)
		else:
			say(text))
	sl_page.add_child(_stall)
	_pages["stall"] = sl_page


func stall_panel():
	return _stall


## 出征一趟回来，小摊卖了东西就说一句
func _tell_stall() -> void:
	if flow.stall_sold.x > 0:
		tell(UiText.t("stall.sold") % [flow.stall_sold.x, flow.stall_sold.y])
	flow.stall_sold = Vector2i.ZERO


## 测试 v7.55：苗圃 / 炼金 / 食堂 / 万神院的键和页 —— 建屏时没开、营地里刚开的，这里补上
const LATE_PAGES := ["nursery", "alchemy", "canteen", "pantheon", "vault", "gallery", "bench", "puzzles", "fair", "stall"]


## 快捷导航、营地图按现在列得出来的补齐
func _sync_nav() -> void:
	_nav.sync(_listed)
	for key in _nav.buttons():
		(_sub_btns if CampNav.is_facility(key) else _tab_btns)[key] = _nav.buttons()[key]
	if _map != null:
		_map.sync(_listed, _opened)


## 这一页现在列不列（切片档只留它那几页；教程没走完没有委托；阵营还没到营地的设施不列）
func _listed(key: String) -> bool:
	if CampNav.is_facility(key):
		return SliceProfile.keeps_tab(flow.profile, "logistics") and _sub_listed(key)
	return SliceProfile.keeps_tab(flow.profile, key) and (key != "commissions" or flow.commissions_visible())


func _opened(key: String) -> bool:
	return not Commissions.opens_known(StringName(key)) or flow.facility_open(StringName(key))


## 去 [param key] 那页的两颗键：快捷导航里的、营地图上的（红点、熟了、可完成都挂这两处）
func _entries(key: String) -> Array[Button]:
	var out: Array[Button] = []
	for from in [_nav.buttons(), _map.keys() if _map != null else {}]:
		if (from as Dictionary).has(key):
			out.append(from[key])
	return out


func _sync_sub_pages() -> void:
	_sync_nav()
	for key in LATE_PAGES:
		if _sub_btns.has(key) and not _pages.has(key):
			match key:
				"nursery":
					_build_nursery_page()
				"alchemy":
					_build_alchemy_page()
				"canteen":
					_build_canteen_page()
				"pantheon":
					_build_pantheon_page()
				"vault":
					_build_vault_page()
				"gallery":
					_build_gallery_page()
				"bench":
					_build_bench_page()
				"puzzles":
					_build_puzzle_page()
				"fair":
					_build_fair_page()
				"stall":
					_build_stall_page()
			(_pages[key] as Control).visible = false


func _cloth() -> PanelContainer:
	var cloth := UiTheme.panel(PanelContainer.new(), -1, UiTheme.PANEL_HOME_BOX)
	cloth.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cloth.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_middle.add_child(cloth)
	return cloth



func warehouse_tools() -> WarehouseTools:
	return _deck.tools


func warehouse_deck() -> WarehouseDeck:
	return _deck


func camp_bar() -> CampBar:
	return _bar


func camp_nav() -> CampNav:
	return _nav


func camp_map() -> CampMap:
	return _map


func camp_todo() -> CampTodo:
	return _todo


#region 268 快速出售模式
## 开 / 关：【快速出售】按下态、出售条露出、右边仓库进勾选模式；关了勾选全清。
## 268 补充二：只改右边仓库的勾选状态 —— 筛选牌照常用、就是出售的筛选；包架、带回来的背包板都不收
func set_sell_mode(on: bool) -> void:
	if on != sell_mode():
		_deck.right.set_select_mode(on)
	_deck.tools.set_sell_mode(on, _deck.strip)


func sell_mode() -> bool:
	return _deck != null and _deck.right.select_mode


func sell_strip() -> SellStrip:
	return _deck.strip


## 点了一件勾不上的：告示说为什么
func _on_pick_refused(item: ItemInstance) -> void:
	if alchemy_mode():     # 354
		say(UiText.t("alchemy.why_" + Alchemy.why_not(item)) % Names.of(item.def))
		return
	say(UiText.t("sell.no_locked" if item.is_locked_by_player() else "sell.no_fav") % Names.of(item.def))
#endregion


func expedition_board() -> ExpeditionBoard:
	return _expedition


#region P06-2A 领取旅人的旧背包
var _old_pack: OldPackClaim = null
var _old_pack_page: Control = null
## PAGES-01：图鉴里的日志页、重做挎包的键、营地送东西的「获得」弹窗
var _log_page: Control = null
var _relics_page: Control = null     # RELIC-01
var _songs_page: VBoxContainer = null     # GATE-01
var _satchel_key: Button = null
var _camp_gift_popup: Control = null
var _letters_page: Control = null
var _yard_page: Control = null
var _letter_key: Button = null
var _fair_key: Button = null
var _flower: Control = null
var _letter_sheet: Control = null
const OLD_PACK_PAD := Vector2i(36, 22)
const OLD_PACK_W := 540.0


func old_pack_claim() -> OldPackClaim:
	return _old_pack


## 确认页：说明每档一只、只返还包体；【领取】【先不领】。关着时不开
func show_old_pack() -> void:
	if _old_pack_page != null or flow.old_pack_why() != "":
		return
	var def := flow.items.get_def(P06BagAccess.OLD_PACK)
	var sheet := _shade(0.72, true)
	sheet.name = "OldPackConfirm"
	sheet.z_index = 10
	var panel := _modal_panel(Names.of(def), 28)
	sheet.get_child(0).add_child(panel)
	var col := _vbox(16)
	panel.content.add_child(col)
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, OLD_PACK_PAD.x, OLD_PACK_PAD.y, OLD_PACK_PAD.x, OLD_PACK_PAD.y)
	paper.name = "OldPackBody"
	col.add_child(paper)
	paper.add_child(UiTheme.rich_block(OLD_PACK_W, 16, UiText.t("old_pack.body") % Names.of(def)))
	var keys := _hbox(24)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	var yes := ScrollKey.primary(UiText.t("old_pack.yes"), confirm_old_pack)
	KeyWalk.risky(yes)
	yes.name = "OldPackYes"
	keys.add_child(yes)
	var no := ScrollKey.make(UiText.t("old_pack.no"), close_old_pack)
	no.name = "OldPackNo"
	keys.add_child(no)
	_old_pack_page = sheet


func old_pack_open() -> bool:
	return _old_pack_page != null


## 领：成了说一句放上包架；不成说原因（资格保留）
func confirm_old_pack() -> String:
	close_old_pack()
	var why := flow.claim_old_pack()
	if why == "":
		say(UiText.t("old_pack.done") % Names.of(flow.items.get_def(P06BagAccess.OLD_PACK)))
	else:
		say(OldPackClaim.reason_text(why))
	if _old_pack != null:
		_old_pack.refresh()
	return why


func close_old_pack() -> void:
	if _old_pack_page != null:
		_old_pack_page.queue_free()
		_old_pack_page = null
#endregion


#region 统一教程 D（方案 §8.2）：跳过剩余教程的确认页 —— 列出要补的金币和道具、去向「基地」；取消什么也不动
var _skip: Control = null



func show_skip_tutorial() -> void:
	if _skip != null or flow.tutorial_gate() == null:
		return
	_skip = skip_tutorial_page(confirm_skip_tutorial, close_skip_tutorial)


func skip_tutorial_open() -> bool:
	return _skip != null


func confirm_skip_tutorial() -> void:
	close_skip_tutorial()
	if flow.skip_remaining_tutorials():     # 内含存局外、回基地
		_rebuild_home()     # 游戏测试 v6.38：已经在基地屏时 show_meta 不重摆 —— 准备出征那张卡这里换新


## 「准备出征」那张卡按现在的局外重摆（放在原位）
func _rebuild_home() -> void:
	var board := ExpeditionBoard.new()
	_expedition.get_parent().add_child(board)
	_expedition.get_parent().move_child(board, _expedition.get_index())
	_expedition.queue_free()
	_expedition = board
	_expedition.setup(flow)
	_expedition.supply_requested.connect(open_carry_supply)
	_expedition.again_asked.connect(repeat_trip)
	_expedition.skip_asked.connect(show_skip_tutorial)
	KeyWalk.home(_expedition.start_btn)


func close_skip_tutorial() -> void:
	if _skip != null:
		_skip.queue_free()
		_skip = null
#endregion


#region 377：阵营到营地的通知（作者选 B「牌子亮起」，以后别的阵营、功能解锁也用这一种；占位等 UI设计 的正式图）
const ARRIVAL_SEEN := "arrival_seen_"
var _arrival: Control = null


## 有没有还没通知过的到营地的阵营：万神院，和打赢某个首领才来的几方（北境猎盟、边境使团，字表 `arrive.<阵营>`）
func arrival_due() -> StringName:
	if tour_due():
		return &""
	if flow.pantheon_listed() and flow.meta.flag(StringName(ARRIVAL_SEEN + String(Pantheon.FACTION))) == 0:
		return Pantheon.FACTION
	for f in Commissions.listed_factions() if flow.commissions_visible() else [] as Array[FactionDef]:     # GUILD-01、ENVOY-01
		if f.arrives == Commissions.ARRIVES_CORE and flow.meta.flag(StringName(ARRIVAL_SEEN + String(f.id))) == 0:
			return f.id
	return &""


func _maybe_pantheon_arrival() -> void:
	var fid := arrival_due()
	if fid != &"":
		show_arrival(fid)
	elif not node_news_due().is_empty():
		show_node_news()


## 389：还没通知的声望节点（教程导览、阵营到来先放；没有 = 空）{"faction", "node"}
func node_news_due() -> Dictionary:
	if tour_due() or arrival_due() != &"" or flow.meta.commissions.node_news.is_empty():
		return {}
	return flow.meta.commissions.node_news[0]


## 389 定稿：一个声望节点到了 —— 和阵营到来同一张石刻：阵营牌，下面节点圆章（64，黄铜外发光）加「声望 N」，深石板一句效果，【知道了】
func show_node_news() -> Control:
	var row := node_news_due()
	if _arrival != null or row.is_empty():
		return _arrival
	var f := Commissions.faction(StringName(String(row.get("faction", ""))))
	var n := Commissions.node_of(f, StringName(String(row.get("node", ""))))
	var mid := _hbox(12)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	var medal := RepMedal.make(n, true, flow.faith_defs)
	medal.custom_minimum_size = Vector2(64, 64)
	medal.glow = true
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(medal)
	var lab := UiTheme.make_label(UiText.t("commission.rep") % int(n.get("rep", 0)), 28, UiTheme.STONE_GOLD)
	UiTheme.fixed_color(lab, UiTheme.STONE_GOLD)
	mid.add_child(lab)
	return _stone_notice(f.id if f != null else &"", mid, Commissions.node_text(n, flow.faith_defs, flow.meta.commissions, f),
		[[UiText.t("arrive.ok"), close_node_news, true]])


## 389：关掉这一条节点通知，有下一条接着放
func close_node_news() -> void:
	if _arrival != null:
		_arrival.queue_free()
		_arrival = null
	if not flow.meta.commissions.node_news.is_empty():
		flow.meta.commissions.node_news.pop_front()
	flow.save_meta()
	if not node_news_due().is_empty():
		show_node_news()


## 389 第七节（作者 11-24 16:47）：点某一方的【赠礼】—— 同一张石刻：阵营牌，深石板列这一份里有什么（还可领几份），【领取】【关闭】。
## 领完一份还有就留着窗、刷新份数；领完了关掉
func show_gift(faction_id: StringName) -> Control:
	if _arrival != null:
		return _arrival
	var f := Commissions.faction(faction_id)
	if f == null:
		return null
	var pool: Array[Dictionary] = Commissions.gift_contents(f) if FactionGifts.next_is_old(flow.meta, f) else ([] as Array[Dictionary])
	var lines: PackedStringArray = _gift_rows(f) if pool.is_empty() else (PackedStringArray([UiText.t("gift.head")]) if pool.size() > 1 else PackedStringArray())
	for g in pool:
		if Commissions.is_tag_gift(g):     # 450：按标签随机 —— 几种、几件，和现在这点声望下各档的概率
			var k := Commissions.gift_kinds(g)
			var c := Commissions.gift_count(g)
			lines.append(UiText.t("gift.tag") % [UiText.t("gift.tag_" + String(g["tag"])), _span(k), _span(c)])
			var odds := Commissions.gift_odds(g, flow.meta.commissions.rep_of(f.id), flow.items)
			var bits: PackedStringArray = []
			for i in odds.size():
				if odds[i] > 0.0:
					bits.append(UiText.t("gift.odds") % [UiText.t("tip.rarity_%d" % i), roundi(odds[i] * 100.0)])
			if not bits.is_empty():
				lines.append(UiText.t("gift.odds_join").join(bits))
			continue
		if int(g.get("funds", 0)) > 0:
			lines.append(UiText.t("gift.funds") % int(g["funds"]))
		var id := StringName(String(g.get("item", "")))
		if id != &"":
			var d := flow.items.get_def(id) if flow.items != null else null
			lines.append(UiText.t("gift.item") % [Names.of(d) if d != null else String(id), maxi(1, int(g.get("count", 1)))])
	if lines.is_empty():
		lines.append(UiText.t("gift.empty"))
	lines.append(UiText.t("gift.left") % Commissions.gifts_due(flow.meta, f))
	var keys: Array = [[UiText.t("gift.claim"), func(): claim_gift(faction_id), true], [UiText.t("gift.close"), close_gift, false]]
	_stone_notice(faction_id, null, "\n".join(lines), keys)
	_arrival.name = "GiftNotice"
	var claim := _arrival.find_child("Key_0", true, false) as Button
	if claim != null:
		claim.disabled = Commissions.gifts_due(flow.meta, f) <= 0
	return _arrival


## GIFT-01：下一份会是哪几行里的一行、各多大机会（现在发不出的不列）；万神院开头有一句落款
func _gift_rows(f: FactionDef) -> PackedStringArray:
	var out := PackedStringArray()
	if not FactionGifts.has_rows(f):
		return out
	if f.id == Pantheon.FACTION:
		out.append(FactionGifts.signature(flow.meta))
	out.append(UiText.t("gift.head"))
	var odds := FactionGifts.odds(flow.meta, f, FactionGifts.next_no(flow.meta, f), flow.items)
	for i in odds.size():
		if odds[i] > 0.0:
			out.append(UiText.t("gift.row") % [FactionGifts.row_name(f.gift_rows[i]), roundi(odds[i] * 100.0), FactionGifts.row_text(flow.meta, f.gift_rows[i], flow.items)])
	return out


## 450：「1–2」/「3」
static func _span(r: Vector2i) -> String:
	return str(r.x) if r.x == r.y else "%d–%d" % [r.x, r.y]


## 点【领取】：领一份（存档、刷新红点）。返回 [method Commissions.claim_gift] 的结果
func claim_gift(faction_id: StringName) -> Dictionary:
	var f := Commissions.faction(faction_id)
	var got := Commissions.claim_gift(flow.meta, f, flow.items)
	if bool(got["ok"]):
		flow.save_meta()
	close_gift()
	_refresh()
	if f != null and Commissions.gifts_due(flow.meta, f) > 0:
		show_gift(faction_id)
	if bool(got["ok"]):
		notice_layer().push(UiText.t("gift.got") % FactionGifts.got_text(got, flow.items))
	return got


func close_gift() -> void:
	if _arrival != null:
		_arrival.queue_free()
		_arrival = null


## 作者 2026-11-27：交货窗一行几格、最多露几行（多了在格子区里滚）、一格多大
const HAND_COLS := 5
const HAND_ROWS := 2
const HAND_CELL := Vector2(118, 132)
## 交货窗开着的是哪一份、选中了哪几件（uid，按点的先后）
var _hand_id: StringName = &""
var _hand_sel: Array = []


## 作者 2026-11-27（「不该让我选择上交哪些吗？」）：点【交货】—— 同一张石刻：阵营牌，下面一块格子区摆仓库里这一步收的
## （没锁的，价值低的在前），点一格选上 / 再点取消，最多选到还差的件数；深石板写这一步要什么、已选几件。
## 【交货】（选了才亮，交选中的）、【填满】（减负：按价值最低补满还差的）、【取消】
func show_hand_in(id: StringName) -> Control:
	if _arrival != null and _hand_id != id:
		return _arrival
	var d := Commissions.def(id)
	var s := Commissions.current_stage(flow.meta.commissions, id)
	if d == null or s < 0 or s >= d.stages.size() or d.stages[s].goal != &"hand_in":
		return null
	if _arrival != null:
		_arrival.queue_free()
		_arrival = null
	if _hand_id != id:
		_hand_sel = []
	_hand_id = id
	var choices := Commissions.hand_in_choices(flow.meta, d, s)
	var need := Commissions.hand_in_need(flow.meta, d, s)
	var alive := {}
	for it in choices:
		alive[it.uid] = true
	_hand_sel = _hand_sel.filter(func(u) -> bool: return alive.has(int(u))).slice(0, need)
	var tray := _pick_tray(choices, _hand_sel, {}, HAND_ROWS, toggle_hand_in)
	tray.name = "HandInShelf"
	var st := d.stages[s]
	var text := Names.pick(st.texts, st.text) + "\n" + UiText.t("hand_in.picked") % [_hand_sel.size(), need]
	var keys: Array = [[UiText.t("commission.hand_over"), confirm_hand_in, true], [UiText.t("hand_in.fill"), fill_hand_in, false],
		[UiText.t("hand_in.cancel"), close_hand_in, false]]
	_stone_notice(d.faction, tray, text, keys)
	_arrival.name = "HandInNotice"
	(_arrival.find_child("Key_0", true, false) as Button).disabled = _hand_sel.is_empty()
	(_arrival.find_child("Key_1", true, false) as Button).disabled = _hand_sel.size() >= mini(need, choices.size())
	return _arrival


#region GUILD-01：营地里挑一样
const CHOICE_KEY := Vector2(520, 46)


## 石刻窗：几样各一颗键，深石板写要看什么。选错了板上换成那一样的说法，可以再选；选对了写结果，只留【知道了】
func show_choice(id: StringName, said: String = "") -> Control:
	var d := Commissions.def(id)
	var choice := Commissions.choice_of(flow.meta.commissions, d)
	if choice.is_empty() or (_arrival != null and _arrival.name != &"ChoiceNotice"):
		return _arrival
	_close_choice()
	var col := UiTheme.vbox(8)
	col.name = "Choices"
	col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for o: Dictionary in choice.get("options", []):
		var pick := String(o.get("id", ""))
		var b := UiTheme.make_stone_button(Commissions.words(o), func(): pick_choice(id, pick), false, CHOICE_KEY, 18)
		b.name = "Choice_" + pick
		col.add_child(b)
	var ask := Commissions.words(choice, "ask")
	var facts := CaseFile.evidence(flow.meta.commissions, choice)     # ENVOY-01：裁决前摆出手上的证据
	if not facts.is_empty():
		ask += "\n\n" + "\n".join(Array(facts).map(func(x: String) -> String: return "· " + x))
	_stone_notice(d.faction, col, ask if said == "" else ask + "\n" + said, [[UiText.t("hand_in.cancel"), _close_choice, false]])
	_arrival.name = "ChoiceNotice"
	return _arrival


func pick_choice(id: StringName, pick: String) -> void:
	var d := Commissions.def(id)
	var said := Commissions.words(Commissions.option_of(d, pick), "say")
	if Commissions.choose_check(flow.meta.commissions, d, pick):
		_close_choice()
		_commissions.choose(id, pick)
		if _arrival == null and said != "":
			_stone_notice(d.faction, null, said, [[UiText.t("arrive.ok"), _close_choice, true]])
			_arrival.name = "ChoiceNotice"
	else:
		show_choice(id, said)


func _close_choice() -> void:
	if _arrival != null:
		_arrival.queue_free()
		_arrival = null
#endregion


## ENVOY-01：并排看两份材料，点出对不上的那一处。点错了石板上说一句，纸不收，可以接着看；点对了就结案
func show_case(id: StringName) -> Control:
	var d := Commissions.def(id)
	var s := Commissions.current_stage(flow.meta.commissions, id)
	if _arrival != null or d == null or s < 0 or s >= d.stages.size() or d.stages[s].goal != &"compare":
		return _arrival
	var params := d.stages[s].params
	var sheet := CaseSheet.new(params, CaseFile.seed_of(flow.meta, id))
	_stone_notice(d.faction, sheet, Commissions.words(params, "ask"), [[UiText.t("hand_in.cancel"), _close_choice, false]])
	_arrival.name = "CaseNotice"
	var slate := _arrival.find_child("Slate", true, false).get_child(0) as RichTextLabel
	sheet.picked.connect(func(line: int):
		if bool(_commissions.compare(id, line).get("ok", false)):
			_close_choice()
		else:
			slate.text = UiText.t("case.same") + "\n" + Commissions.words(params, "ask"))
	return _arrival


#region ENVOY-02 借展厅
## 挑中的：押哪件（uid）、借哪件
var _pledge := 0
var _exhibit: StringName = &""


## 押一件换一件：上排是能押的，挑了才摆出同类的三件展品。借着的时候只剩【还掉】
func show_exhibit() -> Control:
	_close_choice()
	var meta := flow.meta
	var col := _vbox(10)
	var keys: Array = [[UiText.t("hand_in.cancel"), _close_choice, false]]
	var text := UiText.t("exhibit.ask")
	if ExhibitHall.borrowed(meta) != &"":
		var held := ExhibitHall.pledged(meta)
		var lent := flow.items.get_def(ExhibitHall.borrowed(meta))
		text = UiText.t("exhibit.now") % [Names.of(held.def) if held != null else "", Names.of(lent)]
		if ExhibitHall.is_out(meta):
			text += "\n" + UiText.t("exhibit.out")
		else:
			keys.push_front([UiText.t("exhibit.back"), return_exhibit, true])
	else:
		var mine := ExhibitHall.pledgeable(meta)
		if mine.is_empty():
			text += "\n" + UiText.t("exhibit.none")
		else:
			_tray_under(col, "Pledge", "exhibit.pledge", mine, [_pledge], func(uid: int):
				_pledge = uid
				_exhibit = &""
				show_exhibit())
			var chosen := meta.warehouse.get_item(_pledge)
			if chosen == null:
				_exhibit = &""
			if chosen != null and ExhibitHall.pledge_why(meta, chosen) == "":
				var shown: Array[ItemInstance] = []
				var drawn: Variant = meta.commissions.perks.get(ExhibitHall.SHOWN)
				var ids := ExhibitHall.offers(meta, flow.items, GridTidy.kind_of(chosen.def))
				if meta.commissions.perks.get(ExhibitHall.SHOWN) != drawn:
					flow.save_meta()     # 新摆出来的一批马上存：退出重进不能重抽
				for id in ids:
					var it := ItemInstance.create(flow.items.get_def(id), 0)
					it.uid = -10 - shown.size()     # 只是摆出来看的，不占编号
					shown.append(it)
				var on: Array = shown.filter(func(i: ItemInstance) -> bool: return i.def.id == _exhibit).map(func(i: ItemInstance) -> int: return i.uid)
				_tray_under(col, "Exhibits", "exhibit.pick", shown, on, func(uid: int):
					_exhibit = shown[-uid - 10].def.id
					show_exhibit())
			if _exhibit != &"":
				text = UiText.t("exhibit.pair") % [Names.of(chosen.def), Names.of(flow.items.get_def(_exhibit))] + "\n" + text
				keys.push_front([UiText.t("exhibit.borrow"), borrow_exhibit, true])
	_stone_notice(ExhibitHall.FACTION, col, text, keys)
	_arrival.name = "ExhibitNotice"
	var tip := HoverTip.new()     # 付出之前看得清是什么：停上去开完整的道具说明
	_arrival.add_child(tip)
	for cell: RecipeCell in col.find_children("Pick_*", "RecipeCell", true, false):
		cell.tooltip_text = ""
		cell.mouse_entered.connect(func():
			var rect := cell.get_global_rect()
			tip.show_kind(cell.def, rect.end, rect, true))
		cell.mouse_exited.connect(tip.hide_tip)
	return _arrival


func _tray_under(col: Control, node_name: String, key: String, list: Array[ItemInstance], on: Array, pick: Callable) -> void:
	var head := UiTheme.make_label(UiText.t(key), 18, UiTheme.STONE_GOLD)
	UiTheme.fixed_color(head, UiTheme.STONE_GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var tray := _pick_tray(list, on, {}, 2, pick)
	tray.name = node_name
	col.add_child(tray)


func borrow_exhibit() -> String:
	var why := ExhibitHall.borrow(flow.meta, flow.items, _pledge, _exhibit)
	_pledge = 0
	_exhibit = &""
	if why != "":
		warn(why)
	else:
		flow.save_meta()
	show_exhibit()
	return why


func return_exhibit() -> void:
	if not ExhibitHall.is_out(flow.meta):
		ExhibitHall.release(flow.meta)
		flow.save_meta()
	_close_choice()
#endregion


## 交货窗、打造选料窗的格子区（铁匠铺那块深铁框）：[param choices] 一件一格（[RecipeCell]，悬停写名字和价值），
## [param selected] 里的描红框，[param dimmed] 里的（uid → true，别的行挑走了）压灰；一行 [constant HAND_COLS] 格，
## 多于 [param max_rows] 行在框里竖着滚。点一格调 [param on_click]（uid）
func _pick_tray(choices: Array[ItemInstance], selected: Array, dimmed: Dictionary, max_rows: int, on_click: Callable) -> PanelContainer:
	var tray := RecipeCell.shelf()
	tray.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = HAND_COLS
	RecipeCell.space(grid)
	var slots := maxi(HAND_COLS, ceili(choices.size() / float(HAND_COLS)) * HAND_COLS)
	@warning_ignore("integer_division")
	var rows := slots / HAND_COLS
	for i in slots:
		var cell: RecipeCell = null
		if i < choices.size():
			var it := choices[i]
			cell = RecipeCell.make(StringName(str(it.uid)), it.def, Names.of(it.def), HAND_CELL)
			cell.name = "Pick_%d" % it.uid
			cell.selected = selected.has(it.uid)
			cell.lit = not dimmed.has(it.uid)
			cell.tooltip_text = Names.of(it.def) + "\n" + UiText.t("hand_in.value") % ItemValue.of_instance(it)
			var uid := it.uid
			cell.clicked.connect(func(_c: RecipeCell): on_click.call(uid))
		else:
			cell = RecipeCell.blank(HAND_CELL)
		cell.line_right = i % HAND_COLS != HAND_COLS - 1
		@warning_ignore("integer_division")
		cell.line_bottom = i / HAND_COLS != rows - 1
		grid.add_child(cell)
	if rows > max_rows:
		var scroll := ScrollContainer.new()
		scroll.name = "Scroll"
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(HAND_CELL.x * HAND_COLS, HAND_CELL.y * (max_rows + 0.5))
		scroll.add_child(grid)
		tray.add_child(scroll)
	else:
		tray.add_child(grid)
	return tray


## 点一格：没选的选上（满了不再加），选了的取消
func toggle_hand_in(uid: int) -> void:
	if _hand_sel.has(uid):
		_hand_sel.erase(uid)
	else:
		var d := Commissions.def(_hand_id)
		if _hand_sel.size() >= Commissions.hand_in_need(flow.meta, d, Commissions.current_stage(flow.meta.commissions, _hand_id)):
			return
		_hand_sel.append(uid)
	show_hand_in(_hand_id)


## 【填满】：选中的留着，按价值最低补到还差的件数
func fill_hand_in() -> void:
	var d := Commissions.def(_hand_id)
	var s := Commissions.current_stage(flow.meta.commissions, _hand_id)
	var need := Commissions.hand_in_need(flow.meta, d, s)
	for it in Commissions.hand_in_choices(flow.meta, d, s):
		if _hand_sel.size() >= need:
			break
		if not _hand_sel.has(it.uid):
			_hand_sel.append(it.uid)
	show_hand_in(_hand_id)


## 【交货】：交选中的那几件（先关窗，办成了的通知好接着放）。返回 [method GameFlow.report_commission] 的结果
func confirm_hand_in() -> Dictionary:
	var id := _hand_id
	var uids := _hand_sel.duplicate()
	close_hand_in()
	if uids.is_empty() or _commissions == null:
		return {"ok": false, "step": false, "done": false}
	return _commissions.report(id, uids)


func close_hand_in() -> void:
	if _arrival != null:
		_arrival.queue_free()
		_arrival = null
	_hand_id = &""
	_hand_sel = []


## TECH-TREE-03【并排】：两件成品的占格、工钱和用料放在一起，下面一句仓库的料够不够两件都打
func show_compare(a: StringName, b: StringName) -> Control:
	var ra := SmithRecipeDef.find(flow.smith_recipes, a)
	var rb := SmithRecipeDef.find(flow.smith_recipes, b)
	if ra == null or rb == null or _arrival != null:
		return _arrival
	var box: Control = load("res://ui/widgets/compare_box.gd").make(flow, ra, rb)
	_stone_notice(&"", box, box.verdict, [[UiText.t("gift.close"), _close_compare, true]])
	_arrival.name = "CompareNotice"
	return _arrival


func _close_compare() -> void:
	if _arrival != null:
		_arrival.queue_free()
		_arrival = null


## 389 定稿：「委托」两处入口右上的红点 —— 各方可领赠礼的合计（[RedDot]）
func _sync_gift_dot() -> void:
	for b in _entries("commissions"):
		RedDot.attach(b, Commissions.gifts_due_total(flow.meta))
	_sync_done_mark()


## 作者 2026-12-05：有委托能点【完成】—— 跟苗圃一样，「委托」入口挂「可完成」小图
func _sync_done_mark() -> void:
	for b in _entries("commissions"):
		ReadyMark.attach(b, Commissions.finishable_count(flow.meta.commissions) > 0, 24.0, ReadyMark.DONE_ART, UiText.t("commission.done_mark"))


## CAMP-TIDY-01：设施的红点只为三种事挂 —— 能领的（神殿、收藏家）、做好了等着拿的（熟了的地、付过费还没挑的词条）、头一次开放。
## 看过就没，再多出来才又挂；【快捷导航】写合计
func _sync_page_dots() -> void:
	var meta := flow.meta
	CampPages.begin(meta, _sub_btns.keys().filter(_page_open))
	var sum := 0
	for key: String in _sub_btns:
		var due := _due_of(key)
		var opened := _page_open(key)
		if key == page() and is_visible_in_tree():
			CampPages.look(meta, key, due, opened)
		var n := CampPages.dot(meta, key, due, opened)
		for btn in _entries(key):
			RedDot.attach(btn, n)
		sum += n
	RedDot.attach(_bar.nav_btn, sum)


## 这一页开放了没有（列着、又不是「还没开放」的说明板）
func _page_open(key: String) -> bool:
	return _sub_listed(key) and (not Commissions.opens_known(StringName(key)) or flow.facility_open(StringName(key)))


## 这一页有几样等着玩家
func _due_of(key: String) -> int:
	match key:
		"pantheon":
			return Pantheon.chances(flow.meta) if Pantheon.arrived(flow.meta) and flow.can_visit_any() else 0     # v8.75 测试：机会只能用在没落成的神殿上时不挂
		"vault":
			return flow.meta.vault.due()     # VAULT-01：待选的闭展、没领的、能看货的
		"nursery":
			return flow.meta.nursery.ripe_count() if flow.nursery_ripe() else 0
		"smithy":
			return 0 if flow.meta.process_pending.is_empty() else 1     # P05-4：刷新词条付过费，等着挑
	return 0


## 营地的石刻通知（389 定稿：阵营到来、节点到了、赠礼共用）：暗幕 → 浅石格里纹章 72 + 阵营名 30 → [param mid]（可空）
## → 深石板一段字（宽 520）→ 一排键 [[字, 回调, 主键?], ...]（键名 `Key_<序号>`）
func _stone_notice(faction_id: StringName, mid: Control, text: String, keys: Array) -> Control:
	var f := Commissions.faction(faction_id)
	_arrival = _shade(0.72, true)
	_arrival.name = "Arrival"
	_arrival.z_index = 10
	var col := _vbox(16)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_arrival.get_child(0).add_child(col)
	if faction_id != &"":     # 作者 2026-11-27：铁匠铺选料窗不挂阵营牌
		var plate := PanelContainer.new()
		plate.name = "Plate"
		UiTheme.stone(plate, UiTheme.ART_HUD_WELL, 16)
		plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(plate)
		var head := UiTheme.hbox(12)
		head.alignment = BoxContainer.ALIGNMENT_CENTER
		plate.add_child(head)
		head.add_child(load("res://ui/game/commission_panel.gd").emblem(faction_id, 72))
		var title := UiTheme.make_label(Names.of(f) if f != null else String(faction_id), 30, UiTheme.STONE_INK)
		title.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
		UiTheme.fixed_color(title, UiTheme.STONE_INK)
		head.add_child(title)
		UiMotion.fade(plate, UiMotion.enabled(flow.settings), 0.0, 1.0, 0.4)     # 牌子亮起
	if mid != null:
		col.add_child(mid)
	var slate := PanelContainer.new()
	slate.name = "Slate"
	UiTheme.stone(slate, UiTheme.ART_STONE_SLATE, 20)
	slate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(slate)
	slate.add_child(UiTheme.rich_block(520, 16, text))
	var row := _hbox(24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	for i in keys.size():
		var k: Array = keys[i]
		var b := UiTheme.make_stone_button(String(k[0]), k[1] as Callable, bool(k[2]), Vector2(150, 50), 20)
		b.name = "Key_%d" % i
		row.add_child(b)
	return _arrival


## 一方阵营到了营地：它的牌子（徽 + 名字）亮起，下面一句说明，【知道了】（389 定稿：换成石刻，[method _stone_notice]）
func show_arrival(faction_id: StringName) -> Control:
	if _arrival != null:
		return _arrival
	return _stone_notice(faction_id, null, UiText.t("arrive." + String(faction_id)), [[UiText.t("arrive.ok"), func(): close_arrival(faction_id), true]])


## 关掉通知；这份存档这一方以后不再通知
func close_arrival(faction_id: StringName) -> void:
	if _arrival != null:
		_arrival.queue_free()
		_arrival = null
	flow.meta.set_flag(StringName(ARRIVAL_SEEN + String(faction_id)))
	flow.save_meta()
	if not node_news_due().is_empty():     # 389：到来之后接着放声望节点
		show_node_news()


func arrival() -> Control:
	return _arrival
#endregion


#region 统一教程 D3（方案 §5 B2–B9）：第一段教程打完回基地放一次基地导览（入库、仓库、后勤、书架、出征）；可收起，收起了下次进基地再放
const BASE_TOUR := &"base_tour"
var _tour: CoachOverlay = null


## 该不该放：第一段是打完的（跳过的不放）、这个存档没看过
func tour_due() -> bool:
	return TutorialRewards.state_of(flow.meta, &"prologue") == TutorialRewards.COMPLETED and CoachOverlay.due(flow, BASE_TOUR)


## 这一回的步骤：没有带回来的东西就不教入库；这一档没有的页签不提
func tour_steps() -> Array:
	return CoachOverlay.load_steps(BASE_TOUR).filter(func(s: Dictionary) -> bool:
		var target := String(s.get("target", ""))
		if target == "warehouse_page":
			return flow.meta.has_pending_board()
		if target.begins_with("tab_"):
			return target == "tab_expedition" or _listed(target.trim_prefix("tab_"))
		return true)


func _maybe_tour() -> void:
	if tour_due() and is_inside_tree():
		get_tree().process_frame.connect(show_tour, CONNECT_ONE_SHOT)     # 等一帧，页签和木牌摆好了再挖洞


func show_tour() -> bool:
	if _tour != null or not is_inside_tree():
		return false
	_tour = CoachOverlay.run_steps(self, BASE_TOUR, tour_steps(), flow, font, tour_rect)
	if _tour == null:
		return false
	_tour.z_index = 20     # 压在跳过确认页上面
	_tour.closed.connect(func(): _tour = null)
	return true


func tour() -> CoachOverlay:
	return _tour


## 导览目标的全局矩形
func tour_rect(id: StringName) -> Rect2:
	var c: Control = null
	match String(id):
		"warehouse_page":     # FIRST-HOUR-01：只框到【一键置入】那一排，底下的空白留给纸条
			if not _wh.is_visible_in_tree():
				return Rect2()
			var r: Rect2 = _wh.get_global_rect()
			var store: Rect2 = _wh.store_key().get_global_rect()
			return Rect2(r.position, Vector2(r.size.x, store.end.y + 8.0 - r.position.y)) if _wh.store_key().is_visible_in_tree() else r
		"tab_expedition": c = _bar.back_btn if _bar.back_btn.visible else _expedition.start_btn
		_:     # 总览上指营地图那一处，别的页上指【快捷导航】
			c = _map.keys().get(String(id).trim_prefix("tab_")) if _map.is_visible_in_tree() else _bar.nav_btn
	return c.get_global_rect() if c != null and is_instance_valid(c) and c.is_visible_in_tree() else Rect2()
#endregion


## 按屏幕大小排：仓库页自己分左右（[method WarehouseDeck.fit]）；炼金、寄卖摊右半边占屏宽一半，格子按宽高取小（40 ～ 80）
func layout() -> void:
	if _right == null:
		return
	var screen_ := size if size.x > 0.0 and size.y > 0.0 else (get_viewport_rect().size if is_inside_tree() else Vector2(1920, 1080))
	var room := screen_ - Vector2(2.0 * MARGIN, 2.0 * MARGIN + CampBar.HEIGHT + BAR_GAP)
	if _tab == "warehouse":
		_deck.fit(room)
	var half := 0.0
	if _right.visible:
		var need: float = {"stall": 470.0, "alchemy": AlchemyPanelScript.WIDTH}.get(page(), 260.0)
		half = room.x - COL_GAP - need - rack_room()
		if page() != "alchemy":     # 炼金页仓库是主角，占满清单剩下的宽
			half = minf(screen_.x * 0.5 - MARGIN, half)
		var frame := _frame_margins()
		_shelf.fit(half - frame.x, room.y - SHELF_HEAD - 8.0 - frame.y)
		_deck.rack_height = _shelf_frame.get_combined_minimum_size().y
		_deck.fit_rack()
		_rack_top.custom_minimum_size.y = maxf(0.0, SHELF_HEAD + 8.0 - _wh.rack_box().get_child(0).get_combined_minimum_size().y)
		half += rack_room()
		if page() == "alchemy":
			half = 0.0     # 仓库多宽就多宽，剩下的都给清单
	_right.custom_minimum_size.x = half


## 268 补充二：包架窄架连同它和仓库之间的空隙占多宽
func rack_room() -> float:
	return (_rack_col.get_combined_minimum_size().x + RACK_GAP) if _rack_col != null and _rack_col.visible else 0.0


## 当前页的宽（右半边收起时 = 全宽）
func middle_width(p_screen: Vector2) -> float:
	var w := p_screen.x - 2.0 * MARGIN
	return w - _right.custom_minimum_size.x - COL_GAP if _right.visible else w


## 178（待定 2 选 A）：进基地落哪一页 —— 从结算屏回来、带回来的背包还没清空 → 「仓库」页；否则家。
## 342 B2：教程刚走完、还有设施没开 → 委托页的剧情（先去把三份引导单办了）
func initial_tab(payload: Dictionary) -> String:
	if payload.has("tab"):
		return String(payload["tab"])
	if payload.has("result") and flow.meta.has_pending_board():
		return "warehouse"
	if not flow.meta.process_pending.is_empty():
		return "smithy"     # P05-4：上次刷新付了费还没选 —— 回基地直接到铁匠铺刷新页签接着选
	if _commissions != null and Commissions.FACILITIES.any(func(fac: StringName) -> bool: return not flow.facility_open(fac)):
		_commissions.show_sub("story")
		return "commissions"
	return "expedition"


#region 342 B2：没开放的设施
var _locked: PanelContainer = null


## 说明板：「X 还没开放，去委托页办成某方的《某单》」+ 一颗键直达那份剧情
func _fill_locked(facility: StringName) -> void:
	for c in _locked.get_children():
		_locked.remove_child(c)
		c.queue_free()
	var d := Commissions.opener_of(facility)
	var fac := Commissions.faction(d.faction) if d != null else null
	var center := CenterContainer.new()     # 作者 11-23 选 B：底是浅石框，不再铺深木板，纸直接钉在石框上
	UiTheme.set_tone(center, UiTheme.TONE_LIGHT)
	_locked.add_child(center)
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 30, 20, 30, 20)
	paper.name = "LockedPaper"
	UiTheme.set_tone(paper, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	center.add_child(CommissionPanelScript._pinned(paper, "pin_" + String(fac.id) if fac != null else "pin_empty"))
	var col := UiTheme.vbox(14)
	paper.add_child(col)
	var fname := UiText.t(String(CommissionPanelScript.FACILITY_TEXT.get(facility, String(facility))))
	if fac != null:     # 342 B2 A 告示板：纹章 96、锁 + 设施名（大字）、阵营名、一句怎么开
		var em := CommissionPanelScript.emblem(fac.id, 96)
		em.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(em)
	var head := UiTheme.hbox(8)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(CommissionPanelScript._pic("lock", Vector2(28, 28)))
	var big := UiTheme.make_label(fname, 30, CommissionPanelScript.INK)
	big.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	head.add_child(big)
	col.add_child(head)
	if fac != null:
		col.add_child(UiTheme.make_label(Names.of(fac), 18, CommissionPanelScript.INK_DIM))
	col.add_child(UiTheme.make_wrapped(UiText.t("commission.facility_how") % (Names.of(d) if d != null else ""), 18, CommissionPanelScript.INK, 420.0))
	if d != null and _commissions != null:
		var fid := d.faction
		var b := ScrollKey.make(UiText.t("commission.go_story"), func():
			show_tab("commissions")
			_commissions.show_story(fid))
		b.name = "LockedGo"
		col.add_child(b)


func locked_page() -> PanelContainer:
	return _locked


## 【办理】办成：告示卷轴说一句「X 开放了」（老档设施一直开着，不说）
func _on_reported(got: Dictionary) -> void:
	var fac := StringName(String((got.get("got", {}) as Dictionary).get("opens", "")))
	if fac != &"" and flow.meta.commissions.gated:
		tell(UiText.t("commission.opened") % UiText.t(String(CommissionPanelScript.FACILITY_TEXT.get(fac, String(fac)))))
#endregion


## 木架框的左右、上下内边距之和
func _frame_margins() -> Vector2:
	var box := _shelf_frame.get_theme_stylebox("panel") if _shelf_frame != null else null
	if box == null:
		return Vector2.ZERO
	return Vector2(box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT), box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM))


## 现在这页上的仓库（仓库页 = 右边那块主的；测试看）
func shelf() -> WarehousePages:
	return _deck.right if _tab == "warehouse" else _shelf


func drag_layer() -> DragLayer:
	return _drag


func _refresh_shelf_title() -> void:
	if _shelf_title != null:
		_shelf_title.tooltip_text = UiText.t("meta.shelf_title") % [UiText.count(flow.meta.warehouse.item_count(), "unit.item"), UiText.count(flow.meta.warehouse.page_count(), "unit.page")]


#endregion


#region 调试台（139）
## 139：调试台（原来仓库页的右列）。186：整个是开发物 —— 只在开发包里造（[DevGate]）
func _build_dev_drawer(m: MetaState) -> void:
	var right := _drawer.content
	# 150 补 2：头部写着现在的调试模式，点一下切（和设置页那个勾选是同一个开关）
	_debug_btn = _button("", toggle_debug_mode, 13, UiPalette.Tier.MINOR)
	_debug_btn.text = _debug_text()
	right.add_child(_debug_btn)
	# 开发开关：只在开发包显示（200：DevGate，开发版导出也有）。科技给的局外 buff 由「科技」页的等级决定（写进 tech_buffs），不在这里重复开关
	if DevGate.on():
		right.add_child(_label("开发：局外 buff 开关（科技给的在下面「科技等级」里改）", 15, UiPalette.DIM))
		var ids_b: Array = flow.buff_defs.keys()
		ids_b.sort()
		var from_tech := {}
		for t in flow.tech_defs:
			if t.effect is TechRunBuff:
				for tid in (t.effect as TechRunBuff).buffs:
					from_tech[tid] = true
		var any_meta := false
		for id in ids_b:
			var def: RunBuffDef = flow.buff_defs[id]
			if not def.is_meta() or from_tech.has(id):
				continue
			any_meta = true
			var bid: StringName = id
			var b := _button("%s　%s" % [def.display_name, def.summary()], func(): toggle_buff(bid), 13, UiPalette.Tier.MINOR)
			b.toggle_mode = true
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.set_pressed_no_signal(m.active_buffs.has(bid))
			_buff_btns[bid] = b
			right.add_child(b)
		if not any_meta:
			right.add_child(_label("（没有局外 buff 的内容）", 12, UiPalette.DIM))
	# 局外解锁（069，占位开关）：难度定义里要求的解锁 id 各一个开关；085：章节通关给的解锁也列（关掉 = 教程重新顶上）
	var unlock_ids: Array[StringName] = [Pact.UNLOCK]     # 466：旧进阶逐档的解锁不再读，只留铜板这一个
	for d in flow.difficulties:
		if d.requires_unlock != &"" and not String(d.requires_unlock).begins_with("ascension_") and not unlock_ids.has(d.requires_unlock):
			unlock_ids.append(d.requires_unlock)
	for c in flow.chapters:
		if c.grants_unlock != &"" and not unlock_ids.has(c.grants_unlock):
			unlock_ids.append(c.grants_unlock)
	if not unlock_ids.is_empty():
		right.add_child(_label("开发：局外解锁开关", 15, UiPalette.DIM))
		for uid in unlock_ids:
			var names: Array[String] = []
			if uid == Pact.UNLOCK:
				names.append("难度加点")
			for d in flow.difficulties:
				if d.requires_unlock == uid:
					names.append("难度：" + d.display_name)
			for c in flow.chapters:
				if c.grants_unlock == uid:
					names.append("通关：" + c.display_name)
				elif c.requires_unlock == uid:
					names.append("开放：" + c.display_name)
			var key: StringName = uid
			var ub := _button("%s　%s" % [uid, "、".join(names)], func(): toggle_unlock(key), 13, UiPalette.Tier.MINOR)
			ub.toggle_mode = true
			ub.alignment = HORIZONTAL_ALIGNMENT_LEFT
			ub.set_pressed_no_signal(m.has_unlock(key))
			_unlock_btns[key] = ub
			right.add_child(ub)
	# 119：开发区手改进度表（存档的 tech_levels）—— 每个科技一个数字框，玩家版里没有
	if DevGate.on() and not flow.tech_defs.is_empty():
		right.add_child(_label("科技等级　开发：直接改存档里点到几级（0 = 没点亮），效果跟着重算", 15, UiPalette.DIM))
		var grid := GridContainer.new()
		grid.columns = 2     # 139：抽屉窄，一行一个科技
		grid.add_theme_constant_override("h_separation", 12)
		right.add_child(grid)
		for t in flow.tech_defs:
			var tid: StringName = t.id
			grid.add_child(_label(Names.of(t), 13, UiPalette.FG))
			var spin := SpinBox.new()
			spin.min_value = 0
			spin.max_value = t.max_level()
			spin.step = 1
			spin.rounded = true
			spin.set_value_no_signal(TechService.level(m, tid))
			spin.value_changed.connect(func(v: float): set_tech_level(tid, int(v)))
			_tech_spins[tid] = spin
			grid.add_child(spin)
	right.add_child(_label("最近几局", 15, UiPalette.DIM))
	var log_ := _log_box(13)
	for h in m.history:
		var extracted := String(h.get("outcome", "")) == "extracted"
		log_.append_text("[color=#%s]%s[/color]　走了 %d 步　打赢 %d　%s\n" % [
			(UiPalette.GOOD if extracted else UiPalette.HP).to_html(false), "撤离" if extracted else "战败",
			int(h.get("steps", 0)), int(h.get("battles_won", 0)),
			"%d 件、值 %d 币、带出 %d 币" % [(h.get("items", []) as Array).size(), int(h.get("value", 0)), int(h.get("balance", 0))] if extracted else ""])
	if m.history.is_empty():
		log_.append_text("[color=#8b93a1]还没有打过[/color]")
	log_.fit_content = true     # 抽屉自己滚，日志按内容撑高
	right.add_child(log_)


## 150 补 2：调试模式开关（存盘）
func toggle_debug_mode() -> bool:
	flow.settings.debug_mode = not flow.settings.debug_mode
	flow.save_settings()
	if _debug_btn != null:
		_debug_btn.text = _debug_text()
	return flow.settings.debug_mode


func _debug_text() -> String:
	return "调试模式：%s（地图上的事件日志）" % ("开" if flow.settings.debug_mode else "关")


func dev_drawer() -> DevDrawer:
	return _drawer


## 点箭头：开 / 关。返回开着没
func toggle_dev_drawer() -> bool:
	return _drawer.toggle() if _drawer != null else false
#endregion


#region 科技（110）
var _tech = null
var _tech_cloth: PanelContainer = null


func _build_tech(root: Control) -> Control:
	_tech = TechPanelScript.new()
	_tech.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tech.setup(flow, font)
	_tech.changed.connect(_refresh)
	_tech.confirm_asked.connect(show_precious)
	root.add_child(_tech)
	return _tech


## 科技稿：要交的材料里有史诗以上的，先问一声 —— 只列会交掉的几样（图标、名字、× 几、库存变成几），默认停在【取消】
## [param where]：哪一页问的（字表 `<页>.precious`、`<页>.precious_yes`）
func show_precious(batch: Array[Dictionary], go: Callable, where: String = "tech") -> Control:
	if _arrival != null:
		return _arrival
	var card := StoneKit.slate(20)
	card.name = "Precious"
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var col := UiTheme.vbox(8)
	card.add_child(col)
	var total := 0
	for b in batch:
		var def := b["def"] as ItemDef
		total += int(b["n"])
		var row := UiTheme.hbox(12)
		row.custom_minimum_size = Vector2(480, 44)
		var icon := ForgeDrawer.MatIcon.new()
		icon.def = def
		icon.custom_minimum_size = Vector2(40, 40)
		row.add_child(icon)
		var ink := UiPalette.rarity_color(def.rarity)
		var name_ := UiTheme.fixed_color(UiTheme.make_label(Names.of(def), 19, ink), ink)
		name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_)
		for text: String in ["×%d" % int(b["n"]), "%d → %d" % [int(b["own"]), int(b["own"]) - int(b["n"])]]:
			var l := UiTheme.fixed_color(UiTheme.make_label(text, 19, StoneKit.TEXT), StoneKit.TEXT)
			l.custom_minimum_size.x = 90.0
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(l)
		col.add_child(row)
	_stone_notice(&"", card, UiText.t(where + ".precious"), [[UiText.t("hand_in.cancel"), close_precious, false],
		[UiText.t(where + ".precious_yes") % (total if where == "tech" else _shelf.selected.size()), func():
			close_precious()
			go.call(), true]])
	_arrival.name = "PreciousNotice"
	KeyWalk.home(_arrival.find_child("Key_0", true, false) as Button)
	KeyWalk.risky(_arrival.find_child("Key_1", true, false) as Button)
	return _arrival


func close_precious() -> void:
	if _arrival != null and _arrival.name == &"PreciousNotice":
		_arrival.queue_free()
		_arrival = null


func _ensure_tech() -> void:
	if _tech != null or _tech_cloth == null:
		return
	var col := _vbox(0)
	_tech_cloth.add_child(col)
	_build_tech(col)


## 科技页（测试看）
func tech_panel():
	_ensure_tech()
	return _tech
#endregion


#region 集市、铁匠铺（251）
var _market = null
var _smithy = null


func _build_market(root: Control) -> Control:
	_market = MarketPanelScript.new()
	_market.setup(flow, font)
	_market.changed.connect(_refresh)
	_market.nursery_requested.connect(open_nursery_plot)
	_market.expedition_requested.connect(_return_from_carry_supply)
	root.add_child(_market)
	return _market


## Q119：从集市心愿的来源地块进入原后勤苗圃页，并选中对应地块。
func open_nursery_plot(plot: int) -> void:
	show_tab("nursery")
	var panel: Object = nursery_panel() as Object
	if panel != null:
		panel.call("show_plot", plot)


#region STEWARD-01 照上回再来
## 点过【照上回再来】、正在先收带回来的东西；翻去别的页就算了
var _again := false


func repeat_trip() -> void:
	if _again_ready():
		flow.new_run(true)
		return
	show_tab("warehouse")
	_again = true
	say(UiText.t("again.clear_first"))


## 带回来的收完了、待入库的也放进去了
func _again_ready() -> bool:
	if not flow.meta.reward_pending.is_empty():
		flow.meta.store_pending()
	return not flow.meta.has_pending_board() and flow.meta.reward_pending.is_empty()


func _go_again() -> void:
	if not _again or not is_inside_tree() or _drag.is_dragging() or not _again_ready():
		return
	_again = false
	flow.new_run(true)
#endregion


## Q119：从出征页直接打开集市本次补给清单。
func open_carry_supply() -> void:
	if _expedition == null or not _expedition.can_offer_carry_supply():
		return
	show_tab("market")
	if _market != null:
		_market.open_carry_supply()


## Q119：从本次补给返回后切换回出征页，并按最新状态重建入口。
func _return_from_carry_supply() -> void:
	show_tab("expedition")
	if _expedition != null:
		_expedition.refresh_supply_entry()


func _build_smithy(root: Control) -> Control:
	_smithy = SmithyPanelScript.new()
	_smithy.setup(flow, font)
	_smithy.changed.connect(_refresh)
	_smithy.compare_requested.connect(func(a: StringName, b: StringName) -> void: show_compare(a, b))     # TECH-TREE-03
	root.add_child(_smithy)
	return _smithy


## 336：委托页（没列这一页 = null）
var _commissions = null
## 342 B3：苗圃页（垦户社没来 = null）
var _nursery = null
var _stall = null
## 354：炼金页（协会没到 50 声望 = null）
var _alchemy = null
var _canteen = null
var _pantheon = null
var _vault = null
var _gallery = null
var _bench = null
var _puzzles = null
var _fair = null


func nursery_panel():
	return _nursery


func alchemy_panel():
	return _alchemy


func canteen_panel():
	return _canteen


func pantheon_panel():
	return _pantheon


## 354：右边仓库正在炼金的勾选里
func alchemy_mode() -> bool:
	return _shelf != null and _shelf.select_mode and _shelf.select_rule.is_valid()


## 342 B3：苗圃里有熟的 —— 苗圃两处入口的字后面挂一个「可收获」小图（作者 2026-11-21 选 2 芽加金星），
## 悬停写「可收获」；不弹窗
func _sync_ripe_mark() -> void:
	for b in _entries("nursery"):
		ReadyMark.attach(b, flow.nursery_ripe(), 24.0, "nursery/ripe_mark", UiText.t("nursery.ripe"), "RipeMark")
	if _nursery != null:
		_nursery.refresh()
	if _pantheon != null:
		_pantheon.refresh()     # 377


## 342 B3：垦户社到营地了没有
func _growers_here() -> bool:
	return flow.commissions_visible() and Commissions.present(flow.meta.commissions, Commissions.faction(&"growers"))


func commission_panel():
	return _commissions


## 测试看
func market_panel():
	return _market


func smithy_panel():
	return _smithy


## 后勤这一格现在列不列
func _sub_listed(key: String) -> bool:
	match key:
		"nursery":
			return _growers_here()     # 342 B3：垦户社还没来营地，不列
		"alchemy":
			return flow.alchemy_listed()     # 354：协会到 50 声望前不列
		"canteen":
			return flow.canteen_listed()     # 355：灰灯不在营地（教程、切片）不列
		"pantheon":
			return flow.pantheon_listed()     # 377：万神院还没来营地，不列
		"vault":
			return flow.vault_listed()     # VAULT-01：没和收藏家往来过，不列
		"gallery":
			return flow.gallery_listed()     # GALLERY-01：还没打赢过核心，不列
		"bench":
			return flow.bench_listed()     # BENCH-01：协会到 50 声望前不列
		"puzzles":
			return flow.puzzles_listed()     # PUZZLE-01
		"fair":
			return flow.fair_open()     # FAIR-01：只在大集那一趟
		"stall":
			return flow.stall_open()     # STALL-01：成功撤离 5 次才有桌子
	return true


## 测试看：快捷导航里的设施键
func sub_tab_buttons() -> Dictionary:
	return _sub_btns


## 这一处（[constant CampPages.PLACES]）现在列着的几页
func pages_in(place: String) -> Array:
	return CampPages.PLACES[place].filter(func(key: String) -> bool: return _sub_btns.has(key))
#endregion


#region 出售（091；268：出售页删了，一键出售在仓库页工具列 [WarehouseTools]，卖包在包架悬浮窗 [method WarehousePanel.sell_bag]）
## 成就筛选木牌的字号
const ACH_FILTER_FONT := 16


## 卖掉仓库里的一件；返回得了多少（没这件 -1）
func sell(uid: int) -> int:
	var inst := flow.meta.warehouse.get_item(uid)
	var name_ := Names.of(inst.def) if inst != null else ""
	var got := flow.sell_item(uid)
	if got >= 0:
		say(UiText.t("meta.sold_one") % name_ + CoinShort.coin(got))     # 226 批一：卖出回话走告示卷轴
	return got
#endregion


#region 成就页（091，作者定）
## 成就页：每枚一行 —— 名字、解锁途径、进度、完成给什么；「全部 / 已解锁 / 未解锁」切
func _build_achievements(root: Control) -> Control:
	var page_ := _vbox(8)
	page_.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(page_)
	var head := _hbox(8)
	page_.add_child(head)
	for pair in [["all", "meta.all"], ["done", "meta.ach_filter_done"], ["todo", "meta.ach_filter_todo"]]:
		var key: String = pair[0]
		var b := UiTheme.make_stone_button(UiText.t(pair[1]), func(): show_achievement_filter(key), false, Vector2.ZERO, ACH_FILTER_FONT)     # 乙 石刻：木牌，选中 = 按下的那块
		b.toggle_mode = true
		_ach_filter_btns[key] = b
		head.add_child(b)
	_ach_warn = HeaderTag.new(UiText.t("meta.ach_unlock_all_on"))     # 226 批三：「全部解锁开着」改一枚警示签；「完成 N / N」进「全部」钮
	_ach_warn.visible = false
	head.add_child(_ach_warn)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = 300
	page_.add_child(scroll)
	_ach_list = _vbox(8)
	_ach_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_ach_list)
	show_achievement_filter("all")
	return page_


## 切「全部 / 已解锁 / 未解锁」（"all" / "done" / "todo"）并重列
func show_achievement_filter(key: String) -> void:
	_fill_shelf("achievements")
	if not _ach_filter_btns.has(key):
		key = "all"
	_ach_filter = key
	for k in _ach_filter_btns:
		(_ach_filter_btns[k] as Button).set_pressed_no_signal(k == key)
	_fill_achievements()


## 现在列着的：[{id, done}]（测试看）
func achievement_rows() -> Array:
	_fill_shelf("achievements")
	return _ach_rows.duplicate()


func _fill_achievements() -> void:
	if _ach_list == null:
		return
	UiTheme.clear_children(_ach_list)
	_ach_rows.clear()
	var m := flow.meta
	var total := flow.achievement_defs.size()
	var done_n := 0
	for def in flow.achievement_defs:
		if m.has_achievement(def.id):
			done_n += 1
	if _ach_warn != null:
		_ach_warn.visible = flow.settings != null and flow.settings.unlock_all
	if _ach_filter_btns.has("all"):
		(_ach_filter_btns["all"] as Button).text = UiText.t("meta.ach_all_count") % [done_n, total]
	if total == 0:
		return     # 226 批二：空态的字删了
	for def in flow.achievement_defs:
		var done := m.has_achievement(def.id)
		if _ach_filter == "done" and not done or _ach_filter == "todo" and done:
			continue
		_ach_rows.append({"id": def.id, "done": done})
		_ach_list.add_child(_achievement_row(def, done))


func _achievement_row(def: AchievementDef, done: bool) -> Control:
	var m := flow.meta
	var panel := _panel(10)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := _vbox(4)
	panel.add_child(col)
	var secret := def.hidden and not done
	var head := _hbox(12)
	col.add_child(head)
	head.add_child(_label((UiText.t("meta.secret") if secret else Names.of(def)), 22, UiPalette.GOOD if done else UiPalette.FG))
	var status := ""
	if done:
		var t := m.achievement_time(def.id)
		status = UiText.t("meta.ach_done") + (UiText.t("meta.ach_done_date") % Time.get_date_string_from_unix_time(t) if t > 0 else "")
	elif secret:
		status = UiText.t("meta.ach_not_done")
	else:
		status = UiText.t("meta.ach_progress") % def.progress_text(m)
	head.add_child(_label(status, 18, UiPalette.GOOD if done else UiPalette.DIM))
	col.add_child(_wrapped(UiText.t("meta.ach_how") % (UiText.t("meta.secret") if secret else Names.description_of(def)), 20, UiPalette.FG, 700))
	var opens: Array[String] = []
	for g in def.grants:
		opens.append_array(flow.unlock_names(g))
		if flow.unlock_names(g).is_empty():
			opens.append(UiText.t("meta.unlock_id") % g)
	col.add_child(_wrapped(UiText.t("meta.ach_grants") % (UiText.t("hud.buff_sep").join(opens) if not opens.is_empty() else UiText.t("meta.ach_badge_only")), 18, UiPalette.DIM, 700))
	return panel
#endregion


## 088 / 089：图鉴页 —— 跟棋盘的格子无关：所有能获得的道具按稀有度排成**缩略图网格**（一行几个按宽度算，139；能上下滚），
## 带出过的亮着（右上角写累计件数），没获得的灰的；停在一格上开悬浮窗看属性。特殊道具另起一段
func _build_codex(root: Control) -> Control:
	var m := flow.meta
	var page_ := _vbox(8)
	page_.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(page_)
	var ids: Array = flow.items.ids(true)     # 091：锁着的也列（灰的，写着怎么解锁）
	if not flow.faith_open():     # 377：万神院没来，图鉴不列信物、赐福版这类信仰道具
		ids = ids.filter(func(i: StringName) -> bool: return not flow.items.get_def(i).has_faith())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var da := flow.items.get_def(a)
		var db := flow.items.get_def(b)
		return da.rarity < db.rarity if da.rarity != db.rarity else String(a) < String(b))
	# 095（作者定）：派生的赐福版并进原件那一格（ids() 本来就不列赐福版），格子叠影 + 角标，点开弹异体列表
	# 226 批二：说明行（「图鉴　带出过的点亮 N / N……」）删了
	# 265：「全部 / 收藏」两块木牌（同成就页那一排）
	var head := _hbox(8)
	page_.add_child(head)
	for pair in [["all", "meta.all"], ["fav", "meta.codex_fav"]]:
		var key: String = pair[0]
		var b := UiTheme.make_stone_button(UiText.t(pair[1]), func(): show_codex_filter(key), false, Vector2.ZERO, ACH_FILTER_FONT)
		b.toggle_mode = true
		_codex_filter_btns[key] = b
		head.add_child(b)
	var title := UiText.pick({"zh":"核心见闻", "en":"Core encounters"})
	var journal := UiTheme.make_stone_button(title, show_codex_filter.bind("cores"), false, Vector2.ZERO, ACH_FILTER_FONT)
	journal.toggle_mode = true
	head.add_child(journal)
	_codex_filter_btns["cores"] = journal
	var view := preload("res://ui/widgets/core_journal.gd").new()
	view.setup(flow)
	if flow.meta.library_learned:
		var knowledge := Label.new()
		knowledge.name = "LibraryKnowledge"
		knowledge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		knowledge.text = preload("res://ui/game/inverted_library_view.gd").journal()
		view.get_child(0).add_child(knowledge)
	if flow.meta.loft_learned:
		var loft := Label.new()
		loft.name = "LoftKnowledge"
		loft.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		loft.text = StillLoftBox.journal()
		view.get_child(0).add_child(loft)
	if flow.meta.ice_road_learned:
		var ice := Label.new()
		ice.name = "IceRoadKnowledge"
		ice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ice.text = IceRoadBox.journal()
		view.get_child(0).add_child(ice)
	if flow.meta.bunkhouse_learned:
		var bunks := Label.new()
		bunks.name = "BunkhouseKnowledge"
		bunks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bunks.text = BunkhouseBox.journal()
		view.get_child(0).add_child(bunks)
	if flow.meta.cloud_learned:
		var cloud := Label.new()
		cloud.name = "CloudKnowledge"
		cloud.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cloud.text = CloudStationBox.journal()
		view.get_child(0).add_child(cloud)
	if flow.meta.root_house_learned:
		var house := Label.new()
		house.name = "RootHouseKnowledge"
		house.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		house.text = RootHouseBox.journal()
		view.get_child(0).add_child(house)
	if flow.meta.rolling_hold_learned:
		var hold := Label.new()
		hold.name = "RollingHoldKnowledge"
		hold.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hold.text = RollingHoldBox.journal()
		view.get_child(0).add_child(hold)
	_journal_page = view
	page_.add_child(view)
	_log_page = preload("res://ui/widgets/log_pages_view.gd").new()     # PAGES-01：巡路员的日志
	_log_page.call("setup", flow)
	page_.add_child(_log_page)
	var log_key := UiTheme.make_stone_button(UiText.t("pages.title"), show_codex_filter.bind("pages"), false, Vector2.ZERO, ACH_FILTER_FONT)
	log_key.toggle_mode = true
	head.add_child(log_key)
	_codex_filter_btns["pages"] = log_key
	_relics_page = preload("res://ui/widgets/relics_view.gd").new()     # RELIC-01：旧物差哪几块、在哪张图
	_relics_page.call("setup", flow)
	page_.add_child(_relics_page)
	var relic_key := UiTheme.make_stone_button(UiText.t("relic.title"), show_codex_filter.bind("relics"), false, Vector2.ZERO, ACH_FILTER_FONT)
	relic_key.toggle_mode = true
	head.add_child(relic_key)
	_codex_filter_btns["relics"] = relic_key
	_letters_page = preload("res://ui/widgets/letters_view.gd").new()     # LETTER-01：守夜人的信
	_letters_page.call("setup", flow)
	page_.add_child(_letters_page)
	var letters_btn := UiTheme.make_stone_button(UiText.t("letters.title"), show_codex_filter.bind("letters"), false, Vector2.ZERO, ACH_FILTER_FONT)
	letters_btn.toggle_mode = true
	head.add_child(letters_btn)
	_codex_filter_btns["letters"] = letters_btn
	_songs_page = UiTheme.vbox(18)     # GATE-01：唱曲的唱过的几段
	page_.add_child(_songs_page)
	var songs_btn := UiTheme.make_stone_button(UiText.t("gate.songs"), show_codex_filter.bind("songs"), false, Vector2.ZERO, ACH_FILTER_FONT)
	songs_btn.toggle_mode = true
	head.add_child(songs_btn)
	_codex_filter_btns["songs"] = songs_btn
	_yard_page = preload("res://ui/widgets/yard_notes.gd").new()     # YARD-01：院子里见过的动静
	_yard_page.call("setup", flow)
	page_.add_child(_yard_page)
	var yard_btn := UiTheme.make_stone_button(UiText.t("yard.title"), show_codex_filter.bind("yard"), false, Vector2.ZERO, ACH_FILTER_FONT)
	yard_btn.toggle_mode = true
	head.add_child(yard_btn)
	_codex_filter_btns["yard"] = yard_btn
	var scroll := UiTheme.vscroll()
	_item_page = scroll
	scroll.custom_minimum_size.y = 300
	page_.add_child(scroll)
	var inner := _vbox(10)
	scroll.add_child(inner)
	var grid := GridContainer.new()
	grid.add_theme_constant_override("h_separation", CODEX_GAP)
	grid.add_theme_constant_override("v_separation", CODEX_GAP)
	inner.add_child(grid)
	_codex_grids.append(grid)
	for id in ids:
		var def := flow.items.get_def(id)
		var tile := _codex_tile_for(def)
		grid.add_child(tile)
		_codex_tiles.append(tile)
	show_codex_filter("all")
	if not m.changed.is_connected(_refilter_codex):
		m.changed.connect(_refilter_codex)     # 收藏变了：「收藏」档跟着增减
	fit_codex_to_width(SHELF_WIN.x)     # 进树之前先给个列数，布局好了按真宽度重算
	scroll.resized.connect(func(): fit_codex_to_width(scroll.size.x))
	return page_


## 265：图鉴切「全部 / 收藏」（"all" / "fav"）：收藏档只露收藏了的种类（异体并在原件格里，任一收藏就露）
func show_codex_filter(key: String) -> void:
	_fill_shelf("codex")
	if not _codex_filter_btns.has(key):
		key = "all"
	_journal_page.visible = key == "cores"
	_log_page.visible = key == "pages"
	_letters_page.visible = key == "letters"
	_relics_page.visible = key == "relics"
	if key == "relics":
		_relics_page.call("refresh")
	if key == "letters":
		_letters_page.call("refresh")
	(_codex_filter_btns["letters"] as Button).visible = WatchLetters.came(flow.meta) > 0     # 一封没来过就不列
	_item_page.visible = not key in ["cores", "pages", "letters", "relics", "songs", "yard"]
	_songs_page.visible = key == "songs"
	(_codex_filter_btns["songs"] as Button).visible = GateCallers.songs(flow.meta) > 0
	if key == "songs":
		UiTheme.clear_children(_songs_page)
		for i in GateCallers.songs(flow.meta):
			_songs_page.add_child(UiTheme.make_wrapped(UiText.pick(GateCallers.SONGS[i]), 20, UiPalette.FG, 700.0))
	_yard_page.visible = key == "yard"
	if key == "yard":
		_yard_page.call("refresh")
	(_codex_filter_btns["yard"] as Button).visible = not flow.meta.yard.seen.is_empty()     # 一样没见过就不列
	_codex_filter = key
	for k in _codex_filter_btns:
		(_codex_filter_btns[k] as Button).set_pressed_no_signal(k == key)
	_refilter_codex()


func codex_filter() -> String:
	return _codex_filter


func _refilter_codex() -> void:
	if _codex_grids.is_empty():
		return
	for tile in (_codex_grids[0] as GridContainer).get_children():
		var t := tile as CodexTile
		t.visible = _codex_filter != "fav" or t.variants.any(func(v): return v != null and ItemFavorites.has((v as ItemDef).id)) or (t.def != null and ItemFavorites.has(t.def.id))


## 特殊道具（088）：不进背包、不能生成，拿到过的点亮。261：原来在图鉴页底下一段，搬进书架上自己那一格的窗
func _build_keepsakes(root: Control) -> Control:
	var m := flow.meta
	var page_ := _vbox(8)
	page_.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(page_)
	var keeps: Array = flow.items.keepsake_ids()
	keeps.sort()
	var kgrid := UiTheme.grid(_codex_grids[0].columns, CODEX_GAP)
	page_.add_child(kgrid)
	_codex_grids.append(kgrid)
	for id in keeps:
		var def := flow.items.get_def(id)
		var tile := CodexTile.new(def, m.has_keepsake(id), 0, font)
		_wire_tile(tile)
		kgrid.add_child(tile)
		_codex_tiles.append(tile)
	return page_


## 139：图鉴一行放几个 —— 让缩略图占满 [param width]（扣掉竖滚动条），至少一个
static func codex_columns_for(width: float) -> int:
	return maxi(1, floori((width - 14.0 + CODEX_GAP) / (CodexTile.SIZE.x + CODEX_GAP)))


func fit_codex_to_width(width: float) -> void:
	_fill_shelf("codex")
	var cols := codex_columns_for(width)
	for g in _codex_grids:
		g.columns = cols


func codex_columns() -> int:
	_fill_shelf("codex")
	return _codex_grids[0].columns if not _codex_grids.is_empty() else 0


## 095：一件（含它的异体）的格子：原件在前、各神的赐福版按 id 排；任一点亮格子就亮
func _codex_tile_for(def: ItemDef) -> CodexTile:
	var m := flow.meta
	var variants: Array[ItemDef] = [def]
	var faith := flow.faith_open()
	for vid in flow.items.variants_of(def.id):
		var v := flow.items.get_def(vid)
		if vid != def.id and v != null and (faith or not v.has_faith()):
			variants.append(v)
	var any_lit := false
	var tile := CodexTile.new(def, m.codex_lit(def.id), m.codex_count(def.id), font)
	for v in variants:
		var on := m.codex_lit(v.id)
		any_lit = any_lit or on
		tile.variant_lit.append(on)
		tile.variant_counts.append(m.codex_count(v.id))
	tile.variants = variants
	tile.lit = any_lit
	tile.mask_name = not flow.names_revealed()     # 作者 10-26：没点亮的写「？」，悬浮窗同样
	_wire_tile(tile)
	tile.pressed.connect(func(t: CodexTile): show_variants(t))
	return tile


## 图鉴格的悬浮接线：停上去显示说明、离开就藏
func _wire_tile(tile: CodexTile) -> void:
	tile.hovered.connect(_on_tile_hovered)
	tile.unhovered.connect(func(_t: CodexTile): _codex_tip.release())


## 095：点开一格：有异体就弹出列表（原件、蛮神版、日神版……各一小格，点亮的亮着），再点关闭 / 别处关掉
func show_variants(tile: CodexTile) -> void:
	close_variants()
	if tile == null or tile.variant_count() == 0:
		return
	var box := UiTheme.panel(PanelContainer.new(), 10, UiTheme.PANEL_TOOLTIP)     # 作者 11-04：浮在书架上的窗要实底 —— 深色凹槽底（PanelDark）中间是透的，换悬浮窗底
	box.name = "VariantsPopup"
	var col := _vbox(6)
	box.add_child(col)
	col.add_child(_label(UiText.t("meta.variants_title") % [tile.shown_name(), tile.variants_lit(), tile.variants.size()], 14, UiPalette.FG))
	var row := _hbox(8)
	col.add_child(row)
	_variant_tiles.clear()
	for i in tile.variants.size():
		var v: ItemDef = tile.variants[i]
		var vt := CodexTile.new(v, tile.variant_lit[i] if i < tile.variant_lit.size() else false, tile.variant_counts[i] if i < tile.variant_counts.size() else 0, font)
		vt.mask_name = tile.mask_name
		_wire_tile(vt)
		var cell := _vbox(2)
		cell.add_child(_label(_variant_kind(v), 11, UiPalette.DIM))
		cell.add_child(vt)
		row.add_child(cell)
		_variant_tiles.append(vt)
	col.add_child(_button(UiText.t("meta.close"), close_variants, 12, UiPalette.Tier.MINOR))
	add_child(box)
	box.position = variants_spot(tile.get_global_rect(), box.get_combined_minimum_size(), get_viewport_rect().size)
	_variants_popup = box


## 异体窗放哪：格子下面放得下就放下面，放不下翻到格子上面；左右夹在屏内（游戏测试 11-04：下排格子点开出屏、【关闭】只露一半 —— 以前按固定 400×200 夹）
static func variants_spot(tile: Rect2, pop: Vector2, p_screen: Vector2) -> Vector2:
	const GAP := 6.0
	var y := tile.end.y + GAP
	if y + pop.y > p_screen.y:
		y = tile.position.y - GAP - pop.y
	return Vector2(clampf(tile.position.x, 0.0, maxf(0.0, p_screen.x - pop.x)), clampf(y, 0.0, maxf(0.0, p_screen.y - pop.y)))


func close_variants() -> void:
	if _variants_popup != null:
		_variants_popup.queue_free()
		_variants_popup = null
	_variant_tiles.clear()


func variants_open() -> bool:
	return _variants_popup != null


func variant_tiles() -> Array[CodexTile]:
	return _variant_tiles


## 「原件」/「蛮神版」……
func _variant_kind(def: ItemDef) -> String:
	if def == null or not def.is_blessed():
		return UiText.t("meta.variant_base")
	var fid := FaithTags.id_of_tag(def.faith_tag())
	var fd: FaithDef = flow.faith_defs.get(fid, null) if flow.faith_defs != null else null
	return UiText.t("meta.variant_blessed") % (Names.of(fd) if fd != null else String(fid))


## 停在一格上：点亮的开完整的道具说明；没获得的只写名字与「未获得」
func _on_tile_hovered(tile: CodexTile) -> void:
	if _codex_tip == null or tile.def == null:
		return
	var at := tile.global_position + Vector2(tile.size.x, 0)
	if tile.lit:
		_codex_tip.show_kind(tile.def, at, tile.get_global_rect())     # 作者 10-26：贴着格子摆；265：右上角收藏丝带
	elif tile.def.requires_unlock != &"" and not flow.unlocked(tile.def.requires_unlock):
		# 091：锁着的写怎么解锁（哪一枚成就）
		var ach := flow.achievement_granting(tile.def.requires_unlock)
		var how := UiText.t("meta.codex_how_ach") % [Names.of(ach), Names.description_of(ach)] if ach != null else UiText.t("meta.unlock_id") % tile.def.requires_unlock
		_codex_tip.show_text(UiText.t("meta.codex_locked_tip") % [tile.shown_name(), how], at)
	else:
		_codex_tip.show_text(UiText.t("meta.codex_unseen_tip") % tile.shown_name(), at)


func codex_tiles() -> Array[CodexTile]:
	_fill_shelf("keepsakes")
	return _codex_tiles


#region 书架（261）
## 书架页：261 补充二 C 石砌壁龛整座（[ShelfView]，件和摆位读 layout.json）；前五格各开一扇窗，最后一格是静物油灯
func _build_shelf(root: Control) -> Control:
	var holder := Control.new()     # 1308 × 952 是 1600 宽时中列的整块；左列变宽（英文、大字号）中列窄了就整座等比缩，居中
	holder.name = "ShelfHolder"
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	_shelf_view = ShelfView.new()
	_shelf_view.open_requested.connect(open_shelf)
	holder.add_child(_shelf_view)
	holder.resized.connect(_fit_shelf_view)
	_refresh_shelf_labels()
	return holder


func _fit_shelf_view() -> void:
	var holder := _shelf_view.get_parent() as Control
	var body := _shelf_view.custom_minimum_size
	var k := minf(1.0, minf(holder.size.x / body.x, holder.size.y / body.y))
	_shelf_view.size = body
	_shelf_view.scale = Vector2.ONE * k
	_shelf_view.position = ((holder.size - body * k) * 0.5).floor()


## 格上小牌写什么：图鉴 40 / 153、对局记录 N 场、特殊道具 N / N、成就 N / N、百科（不计数）
func shelf_label(key: String) -> String:
	var p := shelf_progress(key)
	match key:
		SHELF_BOOK:
			return UiText.t("menu.encyclopedia")
		"records":
			return UiText.t("shelf.records") % p[0]
		"codex", "keepsakes", "achievements":
			return UiText.t("shelf." + key) % p
	return ""


## 261 补充一：这一格的进度 [分子, 分母] —— 图鉴 已点亮 / 全部道具；对局记录 场数 / 20；特殊道具 拿到过 / 全部；
## 成就 完成 / 全部
func shelf_progress(key: String) -> Array:
	var m := flow.meta
	match key:
		"codex":
			return [m.codex.size(), flow.items.ids(true).size()]
		"records":
			return [m.history.size(), MetaState.HISTORY_MAX]
		"keepsakes":
			var keeps: Array = flow.items.keepsake_ids()
			return [keeps.filter(func(id): return m.has_keepsake(id)).size(), keeps.size()]
		"achievements":
			var done := 0
			for def in flow.achievement_defs:
				if m.has_achievement(def.id):
					done += 1
			return [done, flow.achievement_defs.size()]
	return [0, 0]


## 格上纸签与物件档跟着进度改（科技窗里刚点亮一个、对局记录多一局 …）
func _refresh_shelf_labels() -> void:
	if _shelf_view == null:
		return
	for key in SHELF_CELLS:
		if key != "":
			_shelf_view.set_cell(key, shelf_progress(key), shelf_label(key))
	_shelf_view.set_keepsakes(flow.items.keepsake_ids().map(func(id) -> Array: return [flow.items.get_def(StringName(String(id))), flow.meta.has_keepsake(id)]))


## 书架前五格的按钮（透明，盖在格上）
func shelf_buttons() -> Dictionary:
	return _shelf_view.buttons() if _shelf_view != null else {}


func shelf_view() -> ShelfView:
	return _shelf_view


## 四扇窗：压暗的底 + 居中一块石板（1100 × 820），标题 + 右上「关」；内容照原来那几页
func _build_shelf_windows() -> void:
	_shelf_windows.clear()
	for pair in [["codex", _build_codex], ["records", _build_records], ["keepsakes", _build_keepsakes], ["achievements", _build_achievements]]:
		var key: String = pair[0]
		var shade := ColorRect.new()
		shade.name = "ShelfWindow_" + key
		shade.z_index = 10
		shade.color = Color(0.04, 0.05, 0.07, OVERLAY_SHADE)
		shade.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(shade)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shade.gui_input.connect(func(e: InputEvent):     # 点窗外 = 关
			if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
				close_shelf())
		var center := CenterContainer.new()
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.add_child(center)
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var frame := OverlayFrame.new(16)
		frame.custom_minimum_size = SHELF_WIN
		frame.set_title(UiText.t("shelf.title_" + key))
		frame.add_slot(KeyWalk.aside(UiTheme.make_stone_button(UiText.t("meta.close"), close_shelf)))
		center.add_child(frame)
		var cloth := UiTheme.panel(PanelContainer.new(), -1, UiTheme.PANEL_HOME_BOX)     # 窗里垫原来那块粗布（浅底墨字），内容照旧
		cloth.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cloth.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frame.content.add_child(cloth)
		_shelf_pending[key] = (pair[1] as Callable).bind(cloth)
		shade.visible = false
		_shelf_windows[key] = shade
	_codex_tip = HoverTip.new()     # 图鉴、信物两扇窗共用的悬浮窗，压在窗上面
	add_child(_codex_tip)


## 把 [param key] 那扇窗的内容建出来（建过了什么也不做）。开窗、测试读窗里的东西之前都先过这里
func _fill_shelf(key: String) -> void:
	if not _shelf_pending.has(key):
		return
	if key == "keepsakes":
		_fill_shelf("codex")     # 信物窗的网格跟着图鉴窗的列数走（_codex_grids[0] 一直是图鉴那块）
	var build: Callable = _shelf_pending[key]
	_shelf_pending.erase(key)
	build.call()


func _build_records(root: Control) -> Control:
	_records = RunRecordsWindow.new()
	_records.setup(flow, font)
	root.add_child(_records)
	return _records


func records_window() -> RunRecordsWindow:
	_fill_shelf("records")
	return _records


## 开书架上一格的窗（"codex" / "records" / "keepsakes" / "achievements"）；不在书架页就先切过去。
## "encyclopedia"（作者 2026-12-10）：开整本百科，盖在基地上，「返回」/ Esc 关掉回书架
func open_shelf(key: String) -> void:
	if not _shelf_windows.has(key) and key != SHELF_BOOK:
		return
	if _tab != "shelf":
		show_tab("shelf")
	close_shelf()
	_shelf_open = key
	if key == SHELF_BOOK:
		var book = EncyclopediaScreenScript.new()
		book.screen = GameFlow.Screen.ENCYCLOPEDIA
		book.flow = flow
		book.font = font
		book.back = close_shelf
		book.z_index = 10
		_shelf_book = book
		add_child(book)
		book.open({})
		ModalFocus.open(_shelf_book)
		return
	_fill_shelf(key)
	if key == "codex":
		show_codex_filter(_codex_filter)     # LETTER-01：窗只建一次，来了新信这里补上
	(_shelf_windows[key] as Control).visible = true
	if key == "records" and _records != null:
		_records.show_list()
	ModalFocus.open(_shelf_windows[key])


func close_shelf() -> void:
	if _shelf_book != null:
		ModalFocus.close(_shelf_book)
		_shelf_book.queue_free()
		_shelf_book = null
	elif _shelf_open != "":
		ModalFocus.close(_shelf_windows[_shelf_open])
	close_variants()
	if _codex_tip != null:
		_codex_tip.release()
	for k in _shelf_windows:
		(_shelf_windows[k] as Control).visible = false
	_shelf_open = ""


func shelf_open() -> String:
	return _shelf_open


## 书架上开着的那本百科（没开 null；测试看）
func shelf_book() -> GameScreen:
	return _shelf_book


func shelf_window(key: String) -> Control:
	_fill_shelf(key)
	return _shelf_windows.get(key, null)
#endregion


## 切页："expedition"（出征，默认；264 前叫家，"home" 留作别名）/ "warehouse" / "tech" / "logistics" / "shelf"；261：老名字 "codex" / "achievements" = 书架 + 开那扇窗。
## 262：分页名 "market" / "smithy" = 后勤 + 那个分页；"logistics" 落上次看的分页。268："sell"（出售页删了）落仓库页。
## 178：图鉴 / 成就页收起右半边的仓库（翻到的那页不变）
## 264 §三：中列这一页该铺哪张整屏背景（集市 / 铁匠铺 / 出征用自己的场景图，别的页基地底图）
static func backdrop_of(page_name: String) -> String:
	return String(SCENES.get(page_name, UiTheme.ART_HOME_BG))


## 整屏背景换成 [param art_name]：淡入淡出（上面叠一张新图从透明到不透明，满了换给底图）；不淡（测试）当场换
func _swap_backdrop(art_name: String) -> void:
	if _home_bg == null or _home_bg_name == art_name:
		return
	_home_bg_name = art_name
	var tex := UiTheme.art(art_name)
	if _bg_fade != null and is_instance_valid(_bg_fade):
		_bg_fade.queue_free()
	if not GameDirector.fades_allowed or not is_inside_tree():
		_home_bg.texture = tex
		return
	var top := _home_bg.duplicate() as TextureRect
	top.texture = tex
	top.modulate.a = 0.0
	_home_bg.get_parent().add_child(top)
	_bg_fade = top
	var tw := top.create_tween()     # 游戏测试 v6.43：连切页签时上一张还在淡入就被换掉 —— 补间绑在它身上，跟着它一起停，回调不碰已释放的 top
	tw.tween_property(top, "modulate:a", 1.0, SCENE_FADE)
	tw.tween_callback(func():
		_home_bg.texture = tex
		top.queue_free())


## 现在铺的整屏背景（测试看）
func backdrop_name() -> String:
	return _home_bg_name


func show_tab(p_name: String) -> void:
	if _shelf_windows.has(p_name) or p_name == SHELF_BOOK:
		show_tab("shelf")
		open_shelf(p_name)
		return
	close_shelf()
	_again = false
	var was := page()
	if p_name == "sell":
		p_name = "warehouse"
	if p_name != "warehouse" and sell_mode():
		set_sell_mode(false)     # 268：离开仓库页就退出售模式
	_sync_sub_pages()     # 测试 v7.55：营地里刚开的设施，键和页补上再切
	_nav.close()
	if p_name.begins_with("commission_"):     # 委托页 + 那个子页
		if _commissions != null:
			_commissions.show_sub(p_name.trim_prefix("commission_"))
		p_name = "commissions"
	if CampPages.PLACES.has(p_name):     # CAMP-TIDY-01：三处 = 那一处上回看的页
		p_name = CampPages.last_in(flow.meta, p_name, pages_in(p_name))
	if _sub_btns.has(p_name):
		_sub = p_name
		p_name = "logistics"
	if not (_pages.has(p_name) or p_name == "logistics"):
		p_name = "expedition"
	var shown := _sub if p_name == "logistics" else p_name
	if Commissions.opens_known(StringName(shown)) and not flow.facility_open(StringName(shown)):
		_fill_locked(StringName(shown))     # 342 B2：没开放 —— 入口照常，页里换成说明板
		shown = "locked"
	if _shelf != null and _alchemy != null and (shown == "alchemy") != alchemy_mode():     # 354：进炼金页勾素材，离开清掉
		_shelf.set_select_mode(shown == "alchemy", AlchemyPanelScript.rule() if shown == "alchemy" else Callable())
	if shown == "tech":
		_ensure_tech()
	if _tab != "" and shown != was:
		KeyWalk.anew()
		close_guide()
		notice_layer().clear_replies()     # 游戏测试 v4.34：上一页的告示（「买不了：钱不够」）不跟到下一页
	_tab = p_name
	_swap_backdrop(backdrop_of(shown))
	for key in _pages:
		(_pages[key] as Control).visible = key == shown
	if shown == "bench" and _bench != null:
		_bench.resync()     # BENCH-01：别的页动过仓库，按现在有的重摆
	if shown == "puzzles" and _puzzles != null:
		_puzzles.resync()
	if shown == "fair" and _fair != null:
		_fair.resync()
	if shown == "stall" and _stall != null:
		_stall.resync()     # STALL-01：锁、收藏、食材仓库可能变过
	if _right != null:
		_right.visible = SHELF_TABS.has(shown)
		_cols.move_child(_right, 0 if shown == "alchemy" else 1)     # 炼金定稿：左仓右单
		if _alchemy != null:
			_alchemy.tools.visible = shown == "alchemy"
		_deck.lend_rack(_rack_col if shown == "stall" else null)     # 炼金不炼包，不摆包架
		_rack_col.visible = shown == "stall"
	_nav.mark(page())
	_bar.show_page(UiText.t("meta.camp_title" if p_name == "expedition" else CampNav.text_key(page())), p_name == "expedition")
	_bar.extras.visible = p_name == "warehouse"
	if p_name == "logistics":
		CampPages.look(flow.meta, _sub, _due_of(_sub), _page_open(_sub))
	_sync_page_dots()
	if shown == "commissions" and _commissions != null:
		_commission_guide.call_deferred()
	elif shown in ["nursery", "alchemy", "canteen"]:
		var key := "guide." + shown
		say_once(StringName(key), UiText.t(key), "camp_facilities")
	layout.call_deferred()     # 中列换了页，最窄宽度可能变了


func _commission_guide() -> void:
	if page() != "commissions" or not flow.commissions_visible():
		return
	match _commissions.sub():
		"story":
			say_once(&"guide_commission_story", UiText.t("guide.story"), "commissions")
		"regular":
			if not NoticeBoard.posted(flow.meta.commissions).is_empty():
				say_once(&"guide_commission_regular", UiText.t("guide.regular"), "commissions")


## USE-01：翻到一处用处 —— 那一页、那一项（[ItemUses] 的种类和编号）
func follow_use(kind: StringName, id: StringName) -> void:
	match kind:
		ItemUses.SMITHY, ItemUses.CHARM:
			show_tab("smithy")
			_smithy.jump_to(id)
		ItemUses.TECH:
			show_tab("tech")
			tech_panel().select(id)
		ItemUses.CANTEEN, ItemUses.BREW:
			show_tab("canteen")
			if page() == "canteen":
				_canteen.show_brew(kind == ItemUses.BREW)
				if kind == ItemUses.CANTEEN and id != &"":
					_canteen.reveal_menu(int(String(id)))
		ItemUses.ALCHEMY:
			show_tab("alchemy")
		ItemUses.COMMISSION:
			var d := Commissions.def(id)
			show_tab("commission_story" if d != null and Commissions.is_story(d) else "commission_regular")
			_commissions.reveal(id)
		ItemUses.CARGO:
			show_tab("commission_cargo")


## KEYS-01：按键翻页，照快捷导航的次序：总览、设施、管理
func key_page(by: int) -> bool:
	var order: Array = ["expedition"] + _nav.order()
	var at := order.find(page()) + by
	if at < 0 or at >= order.size():
		return false
	show_tab(order[at])
	return true


func tab() -> String:
	return _tab


## 262：后勤里翻着的分页（不在后勤 = 空串）
func sub_tab() -> String:
	return _sub if _tab == "logistics" else ""


## 中列现在是哪一页（后勤 = 它的分页）
func page() -> String:
	return _sub if _tab == "logistics" else _tab


## 090：Esc = 返回上一级 —— 在别的页先回出征页（264 前是家）；出征页呼出系统菜单（作者 2026-11-27，原来直接回主菜单）。
## 系统菜单开着：先关它里面嵌的设置 / 百科，再关菜单
func escape() -> bool:
	if _sys_book != null:
		close_system_encyclopedia()
		return true
	if _sys_settings != null:
		return _sys_settings.escape()
	if _sys_menu != null:
		toggle_system_menu()
		return true
	if home_sheet() != null:     # RETURN-01
		close_home_tidy()
		return true
	if caller_sheet() != null:     # GATE-01：合上，人还在
		close_caller()
		return true
	if _talk_sheet != null:     # SIGN-01
		close_sign_talk()
		return true
	if _letter_sheet != null:     # LETTER-01：合上，信留着
		close_letter()
		return true
	if _arrival != null and _arrival.name == &"PreciousNotice":
		close_precious()
		return true
	if _nav.visible:
		_nav.close()
		return true
	if sell_mode():     # 268：先退出售模式
		set_sell_mode(false)
		return true
	if _pantheon != null and _pantheon.escape():
		return true
	if _shelf_open != "":
		close_shelf()
		return true
	if page() == "smithy" and _smithy.visible and _smithy.escape():     # 先收选料、再收详情
		return true
	if _tab != "expedition":
		show_tab("expedition")
		return true
	toggle_system_menu()
	return true


#region 作者 2026-11-27：基地的系统菜单（Esc 呼出）—— 【返回主菜单】【设置】【百科】；和地图暂停菜单同一套石板窗 + 纸卷键
var _sys_menu: Control = null
var _sys_settings: Control = null
var _sys_book: Control = null


func toggle_system_menu() -> void:
	if _sys_menu != null:
		close_system_settings()
		close_system_encyclopedia()
		ModalFocus.close(_sys_menu)
		_sys_menu.queue_free()
		_sys_menu = null
		return
	notice_layer().clear_replies()
	_sys_menu = _shade(0.72, true)
	_sys_menu.name = "SystemMenu"
	_sys_menu.z_index = 10
	var panel := _modal_panel(UiText.t("meta.system_title"), 28)
	_sys_menu.get_child(0).add_child(panel)
	var col := _vbox(12)
	panel.content.add_child(col)
	col.add_child(ScrollKey.make(UiText.t("meta.system_main_menu"), flow.to_main_menu))
	var settings_button := ScrollKey.make(UiText.t("map.pause_settings"), system_settings)
	settings_button.name = "SystemSettings"
	KeyWalk.home(settings_button)
	col.add_child(settings_button)
	col.add_child(ScrollKey.make(UiText.t("map.pause_encyclopedia"), func(): system_encyclopedia()))
	ModalFocus.open(_sys_menu)


func system_menu_open() -> bool:
	return _sys_menu != null


## 设置嵌进系统菜单：它的「返回」回系统菜单
func system_settings() -> void:
	if _sys_menu == null or _sys_settings != null:
		return
	_settings_text_size = flow.settings.text_size
	_sys_settings = _embed_in_system(SettingsScreenScript, GameFlow.Screen.SETTINGS, {}, close_system_settings)


func close_system_settings() -> void:
	if _sys_settings == null:
		return
	ModalFocus.close(_sys_settings)
	_sys_settings.queue_free()
	_sys_settings = null
	refresh_backdrop()     # 设置里可能换了底色
	if flow.settings.text_size != _settings_text_size:
		# 自绘字号和控件覆写不会随主题自动改，保留会话选择再重建基地。
		remake_requested.emit({"tab": _sub if _tab == "logistics" else _tab, "warehouse_page": _deck.right.current(), "last_logistics_sub": _sub,
			"commission_sub": _commissions.sub() if _commissions != null else "story",
			"nursery_plot": _nursery.shown_plot if _nursery != null else 0,
			"nursery_group": String(_nursery.group) if _nursery != null else "herb",
			"nursery_scroll": _nursery.list_scroll().scroll_vertical if _nursery != null else 0, "system_menu": true})


func system_settings_open() -> bool:
	return _sys_settings != null


## 百科嵌进系统菜单（同设置的嵌法）
func system_encyclopedia(p_page: String = "") -> void:
	if _sys_menu == null or _sys_book != null:
		return
	_sys_book = _embed_in_system(EncyclopediaScreenScript, GameFlow.Screen.ENCYCLOPEDIA, {"page": p_page} if p_page != "" else {}, close_system_encyclopedia)


func close_system_encyclopedia() -> void:
	if _sys_book != null:
		ModalFocus.close(_sys_book)
		_sys_book.queue_free()
		_sys_book = null


func system_encyclopedia_open() -> bool:
	return _sys_book != null


func _embed_in_system(script: GDScript, screen_id: int, payload: Dictionary, on_close: Callable) -> GameScreen:
	var s = script.new()
	s.screen = screen_id
	s.flow = flow
	s.font = font
	s.back = on_close
	_sys_menu.add_child(s)
	s.open(payload)
	ModalFocus.open(s)
	return s
#endregion


## 带回来的背包还没清空那句（仓库入口的悬浮窗）
func pending_text() -> String:
	if not flow.meta.has_pending_board():
		return ""
	return UiText.t("meta.pending") % flow.meta.board.item_count()


func toggle_buff(id: StringName) -> bool:
	var on := flow.toggle_meta_buff(id)
	if _buff_btns.has(id):
		(_buff_btns[id] as Button).set_pressed_no_signal(on)
	return on


## 119 开发区：改某个科技的级数（数字框与测试都走它）。返回实际的级数（夹在 0 ～ 满级）
func set_tech_level(id: StringName, level: int) -> int:
	var lv := flow.dev_set_tech_level(id, level)
	if _tech_spins.has(id):
		(_tech_spins[id] as SpinBox).set_value_no_signal(lv)
	return lv


## 开发区的科技等级数字框（测试看）；导出包里没有，返回 null
func tech_level_spin(id: StringName) -> SpinBox:
	return _tech_spins.get(id, null)


func toggle_unlock(id: StringName) -> bool:
	var on := flow.toggle_unlock(id)
	if _unlock_btns.has(id):
		(_unlock_btns[id] as Button).set_pressed_no_signal(on)
	return on


## 只在看得见时跟着刷（藏着的、要拆的不刷，回来时 open 会再刷一次）
func _on_meta_changed() -> void:
	if is_queued_for_deletion() or not is_visible_in_tree():
		return
	_refresh()


## 叠层撤掉、又回到营地（回营短事件合上）
func refresh() -> void:
	_refresh()
	_show_camp_gift()


func _remake_satchel() -> void:
	if flow.remake_satchel():
		refresh()


func _refresh_satchel_key() -> void:
	if _satchel_key == null:
		return
	_satchel_key.visible = LogPages.lost(flow.meta, flow.items)
	if not _satchel_key.visible:
		return
	_satchel_key.text = UiText.t("pages.remake") % [Names.of(flow.items.get_def(LogPages.SATCHEL)), LogPages.REMAKE_FUNDS]
	_satchel_key.disabled = flow.meta.funds < LogPages.REMAKE_FUNDS
	_satchel_key.tooltip_text = UiText.t("pages.no_funds") if _satchel_key.disabled else ""


## 在营地直接给的东西：弹「获得」，写明放哪儿了
func _show_camp_gift() -> void:
	var inst := flow.camp_gift
	flow.camp_gift = null
	if inst == null and flow.cat_left != null:     # GATE-01
		_gifts_page([flow.cat_left] as Array[ItemDef], UiText.t("gate.cat"))
		flow.cat_left = null
		return
	if inst == null and flow.road_gift != null:     # DAILY-01
		_gifts_page([flow.road_gift] as Array[ItemDef], UiText.t("road.name_week"))
		flow.road_gift = null
		return
	if inst == null or inst.def == null:
		return
	var icon := _gift_icon(inst.def, ItemPainter.variant_of(inst))
	_camp_gift_page(icon, _label(Names.of(inst.def), 18, UiPalette.rarity_color(inst.def.rarity)), UiText.t("card_gift.on_rack"))


func _gift_icon(def: ItemDef, variant: StringName = &"") -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = ItemPainter.art_of(def, 56.0, variant)
	icon.custom_minimum_size = Vector2(56, 56)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.visible = icon.texture != null     # 还没画图的不留空格
	return icon


## 「获得」小窗：一行图（可空）加名字，下面一行放哪儿了（可空）
func _camp_gift_page(icon: Control, title: Control, note_text: String) -> void:
	close_camp_gift()
	_camp_gift_popup = _shade(0.6, true)
	_camp_gift_popup.name = "CampGift"
	_camp_gift_popup.z_index = 10
	var panel := _modal_panel(UiText.t("card_gift.title"), 20)
	panel.custom_minimum_size.x = 360
	_camp_gift_popup.get_child(0).add_child(panel)
	var col := _vbox(10)
	panel.content.add_child(col)
	var row := _hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if icon != null:
		row.add_child(icon)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	col.add_child(row)
	if note_text != "":
		var note := _label(note_text, 14, UiPalette.DIM)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(note)
	var ok := _button(UiText.t("arrive.ok"), close_camp_gift, 14)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ok)


#region GATE-01 营地门口有人（[GateCallers]）
var _caller_key: Button = null
var _caller_sheet = null


func _sync_caller() -> void:
	if _caller_key != null:
		_caller_key.call("show_who", flow.caller())


## 他说什么、能怎么答（ui/game/caller_sheet.gd）；合上不答也行，再出征他就走了
func show_caller() -> Control:
	if caller_sheet() == null and flow.caller() != &"":
		_caller_sheet = _shade(0.72, true)
		_caller_sheet.name = "CallerSheet"
		_caller_sheet.z_index = 10
		var body = preload("res://ui/game/caller_sheet.gd").new()
		body.setup(flow)
		var panel := _modal_panel(GateCallers.name_of(flow.caller()), 24)
		panel.add_slot(KeyWalk.aside(UiTheme.make_stone_button(UiText.t("meta.close"), close_caller)))
		_caller_sheet.get_child(0).add_child(panel)
		panel.content.add_child(body)
		body.done.connect(_caller_done)
		ModalFocus.open(_caller_sheet)
	return caller_sheet()


func caller_sheet() -> Control:
	return _caller_sheet if _caller_sheet != null and is_instance_valid(_caller_sheet) and not _caller_sheet.is_queued_for_deletion() else null


func close_caller() -> void:
	if caller_sheet() != null:
		ModalFocus.close(_caller_sheet)
		_caller_sheet.queue_free()
	_caller_sheet = null


## 结清了：合上；给了东西就弹「获得」
func _caller_done(got: Array[ItemDef], funds: int) -> void:
	close_caller()
	if funds > 0:
		_camp_gift_page(null, CoinLabel.make(funds, 26), "")
	elif not got.is_empty():
		_gifts_page(got, UiText.t("letters.stored"))
	_refresh()


func _gifts_page(got: Array[ItemDef], note: String) -> void:
	var row := _hbox(14)
	for def in got:
		var one := _vbox(4)
		one.alignment = BoxContainer.ALIGNMENT_END     # 没有图的，名字跟别的对齐
		var icon := _gift_icon(def)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		one.add_child(icon)
		one.add_child(_label(Names.of(def), 17, UiPalette.rarity_color(def.rarity)))
		row.add_child(one)
	_camp_gift_page(null, row, note)
#endregion


#region LETTER-01 守夜人的信（[WatchLetters]）
const LETTER_W := 620.0


## 出征页上那枚信键：有没回的信才露，挂红点；六封都回完了换成那盆花
func _sync_letter() -> void:
	if _letter_key == null:
		return
	_talk_key.visible = RoadSigns.talk_waiting(flow.meta) != ""
	RedDot.attach(_talk_key, 1 if _talk_key.visible else 0)
	var due := WatchLetters.waiting(flow.meta) >= 0
	_letter_key.visible = due
	RedDot.attach(_letter_key, 1 if due else 0)
	if _tab_btns.has("expedition"):     # 进营地有时先停在别的页
		var dot := RedDot.attach(_tab_btns["expedition"] as Button, 1 if due else 0)
		dot.keep_in = true
		dot._place()
	_flower.visible = WatchLetters.bloomed(flow.meta)


## SIGN-01：看见过对方牌子的两个角色，回营多说的那一句，每对一次
var _talk_key: Button = null
var _talk_sheet: Control = null


func show_sign_talk() -> void:
	if _talk_sheet != null:
		return
	var says := flow.hear_sign_talk()
	_sync_letter()
	if says.is_empty():
		return
	_talk_sheet = _shade(0.72, true)
	_talk_sheet.name = "SignTalk"
	_talk_sheet.z_index = 10
	var panel := _modal_panel(UiText.t("sign.talk"), 24)
	panel.add_slot(UiTheme.make_stone_button(UiText.t("meta.close"), close_sign_talk))
	_talk_sheet.get_child(0).add_child(panel)
	var col := _vbox(18)
	panel.content.add_child(col)
	for s: Array in says:
		var one := _vbox(4)
		one.add_child(_label(s[0], 17, StoneKit.BRASS))
		one.add_child(UiTheme.make_wrapped(s[1], 20, StoneKit.TEXT, LETTER_W))
		col.add_child(one)
	ModalFocus.open(_talk_sheet)


func close_sign_talk() -> void:
	if _talk_sheet != null:
		ModalFocus.close(_talk_sheet)
		_talk_sheet.queue_free()
		_talk_sheet = null


## 打开等着回的那封：信写在纸上，下面两种回法；合上不回也行，信留着
func show_letter() -> Control:
	var at := WatchLetters.waiting(flow.meta)
	if at < 0 or _letter_sheet != null:
		return _letter_sheet
	_letter_sheet = _shade(0.72, true)
	_letter_sheet.name = "LetterSheet"
	_letter_sheet.z_index = 10
	var panel := _modal_panel(UiText.t("letters.to"), 24)
	panel.add_slot(KeyWalk.aside(UiTheme.make_stone_button(UiText.t("meta.close"), close_letter)))
	_letter_sheet.get_child(0).add_child(panel)
	var col := _vbox(16)
	panel.content.add_child(col)
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, OLD_PACK_PAD.x, OLD_PACK_PAD.y, OLD_PACK_PAD.x, OLD_PACK_PAD.y)
	col.add_child(paper)
	var text := UiTheme.rich_block(LETTER_W, 19, WatchLetters.text_of(flow.meta, at))
	text.name = "LetterText"
	paper.add_child(text)
	var says := WatchLetters.replies_of(at)
	for i in says.size():
		var key := UiTheme.make_stone_button(says[i], reply_letter.bind(i), false, Vector2(CHOICE_KEY.x, 50), 19)
		key.name = "Reply_%d" % i
		key.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(key)
	ModalFocus.open(_letter_sheet)
	return _letter_sheet


func close_letter() -> void:
	if _letter_sheet != null:
		ModalFocus.close(_letter_sheet)
		_letter_sheet.queue_free()
		_letter_sheet = null


## 寄出去：信合上，弹「获得」
func reply_letter(pick: int) -> void:
	close_letter()
	var got := flow.reply_letter(pick)
	if got.is_empty():
		return
	if got["flower"]:
		_camp_gift_page(preload("res://ui/widgets/window_flower.gd").new(), _label(UiText.t("letters.flower"), 18, UiPalette.FG), "")
	elif got["def"] != null:
		var def: ItemDef = got["def"]
		var title := Names.of(def) if int(got["n"]) == 1 else "%s ×%d" % [Names.of(def), int(got["n"])]
		_camp_gift_page(_gift_icon(def), _label(title, 18, UiPalette.rarity_color(def.rarity)), UiText.t("letters.stored"))
	else:
		_camp_gift_page(null, CoinLabel.make(int(got["funds"]), 26), "")
	_refresh()
#endregion


func close_camp_gift() -> void:
	if _camp_gift_popup != null:
		_camp_gift_popup.queue_free()
		_camp_gift_popup = null
		if flow.cat_left != null:     # GATE-01：上一件看完了，接着是猫的
			_show_camp_gift()


func _refresh() -> void:
	if _again:
		_go_again.call_deferred()     # STEWARD-01：等这一下放完再走
	_refresh_satchel_key()
	_refresh_shelf_labels()
	if _expedition != null:
		_expedition.refresh_supply_entry()
	_bar.funds.amount = flow.meta.funds
	var free := _deck.free_cells()
	_free_cells.text = UiText.t("wh.free_n") % [free.x, free.y]
	_todo.refresh()
	# 090：带回来的没清不再拦，只提示（开局屏里到地上，出发就没了）
	for b in _entries("warehouse"):
		b.tooltip_text = pending_text()
	_sync_sub_pages()     # 测试 v7.55
	_tell_stall()     # STALL-01
	_sync_ripe_mark()     # 342 B3（苗圃页也一起刷：熟了【收获】跟着亮）
	_sync_gift_dot()     # 389 第七节
	_sync_page_dots()     # CAMP-TIDY-01
	_sync_letter()     # LETTER-01
	_sync_fair()     # FAIR-01
	_sync_caller()     # GATE-01
	if _alchemy != null:
		_alchemy.refresh()     # 354
	if _canteen != null:
		_canteen.refresh()     # 355
	for id in _tech_spins:     # 119：科技页点亮 / 升级了，开发区的数字框跟上
		(_tech_spins[id] as SpinBox).set_value_no_signal(TechService.level(flow.meta, id))
