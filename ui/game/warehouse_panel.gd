## 仓库面板（058 第 7 条）：左边是撤离带回来的棋盘（有的话），右边是仓库（163：分页，[WarehousePages]），同一套拖拽；「一键置入」按栏位顺序逐件放，
## 放不下就停在那一件提示；（按钮已去掉，[method discard_board] 留给代码调用）清掉带回来的棋盘。
##
## 109（作者定）：「整理」把仓库**当前页**重排（163；先大后小，占用的聚左上，见 [GridTidy]）；两块格子都能双击快速置入（和局内一样），
## 置入落到哪页仓库就翻到哪页。
##
## 两种用法：
## - 结算屏：[method setup] 只给 flow 与字体 —— 面板自己建仓库分页、自己的拖拽层，格子 60；
## - 基地「家」页（164）：[method setup] 再给基地右半边常驻的 [param shelf] 与整屏的拖拽层 —— 面板只剩带回来的背包和下面两颗按钮，
##   仓库在右半边，跨列拖拽走那一层。
##
## 带回来的棋盘是一块不要求包的格子：包已经不在（只计图鉴），东西位置照旧 —— 作者说的「包统一替换成最大的默认背景包」。
## 225（作者 18:27 定包架）：包也带回来了、照旧铺着（这时棋盘要求包）；最左一列是**包架**（[BagRackView]），
## 「一键置入」货进仓库、包进包架；从棋盘拖空包只能落包架，包架上的包只在包架里挪。
## 268 补充二（作者 10-31 11:25）：基地「仓库」页的包架不在这一列，[method rack_box] 交给 [MetaScreen] 贴在右边仓库棋盘左边；结算页照旧
extends MarginContainer

signal changed()
## RETURN-01：按了【收拾】（由所在的屏弹单子，[method GameScreen.open_home_tidy]）
signal home_asked()
## SETTLE-01【照这样收拾】
signal same_asked()

## 两块格子之间的空隙
const ROW_GAP := 20.0
## 带回来的棋盘最少显示几行（再高就滚）
const BOARD_MIN_ROWS := 6
## 177 补 1.1：一键置入的提示行最多列几个放不下的名字
const STUCK_SHOWN := 3
## 224（作者 15:19：所有棋盘都显示外框和格线）：带回来的背包套素皮带框（`board/frame_player`，和战利品屏右边同一张九宫格），格子离框外沿这么远
const BOARD_FRAME_PAD := 24

var _meta: MetaState = null
var _flow: GameFlow = null
var _font: Font
var _drag: DragLayer
## 163：仓库分页（结算屏自己建；基地是右半边那一块）
var _shelf: WarehousePages = null
var _own_shelf := true
var _board_box: VBoxContainer
## 225：包架（挂牌 + 一列）与它的视图
var _rack_box: Control = null
var _rack_view: BagRackView = null
## 264 §六：包架那一列（结算页是包架；基地「仓库」页只挂筛选牌那一列，[method add_rack_tools]）
var _rack_col: VBoxContainer = null
var _board_view: InventoryView
var _board_scroll: ScrollContainer = null
## 226 批一：最近一句回话（回话本身走告示卷轴；测试读 [method line_text]）
var _last_said := ""
var _store_btn: Button
var _tidy_btn: Button
## 导航稿：【置入选中】（带回来的背包里框选的那几件）与整理那一排（基地里由 [WarehouseDeck] 摆）
var _pick_btn: Button = null
var _tidy_row: HBoxContainer = null
var _home_btn: Button
## SETTLE-01【照这样收拾】（只在结算页）和它一共得多少
var _same_btn: Button = null
var _same_worth: HBoxContainer = null
## 430：整理旁的三枚排法键
var _sort_bar: TidySortBar = null
## 224 / 228：结算屏第二页 —— 仓库连同分页签右对齐、分页签换开局那款木签、「一键置入」「整理」木牌拉到 180 × 67，按钮行间隔 14；在 [method setup] 之前设
var art_buttons := false
## 228：结算第二页木牌小钮的大小与字号（英文「Put all away」小一号）
const RESULT_BUTTON_SIZE := Vector2(180, 67)
const RESULT_BUTTON_FONT := 26
const RESULT_BUTTON_FONT_EN := 22
## 430：结算第二页排法键的宽（三枚一组，比「整理」窄）
const SORT_BUTTON_W := 110.0
## 430：基地「仓库」页排法键的字号（比整理键小一号，三枚并排不撑宽中列）
const SORT_STONE_FONT := 16
## 228：结算第二页仓库分页签（同开局第二页的木签）
const RESULT_TAB_H := 60.0
## 228（美术设计 10-22 01:09）：结算第二页的仓库套木架框，离屏幕右沿、顶上挂钉板各让出这么多
const RESULT_SHELF_RIGHT := 24.0
const RESULT_SHELF_TOP := 16.0
## 224 补充二：带回来的棋盘格子定死这个边长（结算屏 72，同背包窗）；0 = 跟仓库一样大。在 [method setup] 之前设
var board_cell := 0.0
var _buttons: HBoxContainer = null
## 230：悬浮窗「出售」怎么卖一件（`func(uid) -> int`）；基地屏换成自己的（写出售页那一行）。不给 = 直接卖、存档
var sell_one: Callable = Callable()


## [param p_shelf] / [param drag] 给了 = 基地「家」页（仓库在别处、拖拽层是整屏那一层）
func setup(flow: GameFlow, font: Font, p_shelf: WarehousePages = null, drag: DragLayer = null) -> void:
	_flow = flow
	_meta = flow.meta
	_font = font
	_shelf = p_shelf
	_own_shelf = p_shelf == null
	_drag = drag
	_build()
	_meta.changed.connect(_refresh)
	_meta.warehouse.changed.connect(_refresh)
	_refresh()


func _build() -> void:
	var col := UiTheme.vbox(8)
	add_child(col)
	var row := UiTheme.hbox(int(ROW_GAP))
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)

	_rack_box = BagRackView.boxed(_meta.rack, _font)
	_rack_view = BagRackView.view_in(_rack_box)
	_rack_col = UiTheme.vbox(20)
	row.add_child(_rack_col)
	if _own_shelf:
		_rack_col.add_child(_rack_box)
	_board_box = UiTheme.vbox(6)
	row.add_child(_board_box)

	if _own_shelf:
		if art_buttons:     # 224（作者 16:32）：仓库连同分页签右对齐，带回来的背包仍靠左
			var spacer := Control.new()
			spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(spacer)
		var right := UiTheme.vbox(6)
		row.add_child(right)
		_shelf = WarehousePages.new()
		if art_buttons:     # 228：基地木头库间里的仓库，分页签同开局那款木签，格子套基地那副木架框
			_shelf.tab_variation = UiTheme.BUTTON_SETUP_TAB
			_shelf.tab_height = RESULT_TAB_H
			_shelf.frame_variation = UiTheme.PANEL_SHELF
			var top := Control.new()
			top.custom_minimum_size.y = RESULT_SHELF_TOP - 6.0     # vbox 自带 6 的间距
			right.add_child(top)
		right.add_child(_shelf)
		if art_buttons:
			var edge := Control.new()
			edge.custom_minimum_size.x = RESULT_SHELF_RIGHT
			row.add_child(edge)

	var buttons := UiTheme.hbox(14 if art_buttons else 8)
	_buttons = buttons
	col.add_child(buttons)
	if art_buttons:     # SETTLE-01：结算页先问怎么收拾
		_same_btn = _small_button(UiText.t("settle.same"), same_asked.emit)
		_same_btn.name = "HomeSame"
		buttons.add_child(_same_btn)
		_same_worth = UiTheme.hbox(6)
		_same_worth.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buttons.add_child(_same_worth)
	_store_btn = _small_button(UiText.t("wh.store_all"), store_all)
	if not _own_shelf:     # 导航稿（作者 12-21）：【置入选中】在左、【一键置入】在右
		_pick_btn = _small_button(UiText.t("wh.store_picked"), store_picked)
		buttons.add_child(_pick_btn)
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(gap)
		_store_btn.theme_type_variation = UiTheme.BUTTON_STONE_PRIMARY
	KeyWalk.home(_store_btn, 3)
	_home_btn = _small_button(UiText.t("home.key"), home_asked.emit)     # RETURN-01
	_home_btn.name = "HomeKey"
	_home_btn.tooltip_text = UiText.t("home.key_tip")
	buttons.add_child(_home_btn)
	buttons.add_child(_store_btn)
	_tidy_btn = _small_button(UiText.t("wh.tidy" if _own_shelf else "wh.tidy_all"), tidy)
	_sort_bar = TidySortBar.build(_sort_button, _meta.tidy_sort)     # 430
	_sort_bar.chosen.connect(choose_sort)
	_tidy_row = buttons if _own_shelf else UiTheme.hbox(8)     # 基地「仓库」页：整理那几颗归右边仓库下面（[WarehouseDeck] 摆）
	if _own_shelf:
		buttons.add_child(_tidy_btn)
		buttons.add_child(_sort_bar)
	else:
		_tidy_row.alignment = BoxContainer.ALIGNMENT_END
		_tidy_row.add_child(_sort_bar)
		_tidy_row.add_child(_tidy_btn)

	if _drag == null:
		_drag = DragLayer.new()
		_drag.label_font = _font
		add_child(_drag)     # 容器把它铺满，盖在两块格子上
	_drag.register_view(_rack_view)     # 225
	_rack_view.item_double_clicked.connect(quick_move)
	if not _drag.drop_filter.is_valid():
		_drag.drop_filter = _allow_drop
	if not _drag.drag_started.is_connected(_on_drag_started):
		_drag.drag_started.connect(_on_drag_started)
		_drag.drag_finished.connect(_on_drag_finished)
	if _own_shelf:
		_shelf.setup(_meta.warehouse, _font, _drag, TechWarehousePages.plan_of(_flow.tech_defs))
		_drag.register_view(_shelf.view)
		_shelf.view.item_double_clicked.connect(quick_move)
		_shelf.view.actions_for = func(uid: int) -> Array: return warehouse_actions(uid, true)     # 230
	else:
		_rack_view.actions_for = rack_actions     # 268：基地「仓库」页的包架能卖包（出售页删了）；结算页不卖
	_shelf.page_changed.connect(func(_i: int): _refresh())     # 「整理」只管当前页：翻页了按钮跟着亮灭
	_rebuild_board_view()


## 228：一律木牌（基地「仓库」页与结算第二页同一套 —— 回到家）；结算页拉到 [constant RESULT_BUTTON_SIZE]
func _small_button(text: String, handler: Callable) -> Button:
	if art_buttons:
		return UiTheme.make_home_button(text, handler, false, RESULT_BUTTON_SIZE, RESULT_BUTTON_FONT_EN if UiText.lang == "en" else RESULT_BUTTON_FONT)
	return UiTheme.make_stone_button(text, handler, false, Vector2(0, 50), 19)     # 基地「仓库」页：作者 11-23 选 B 换石刻


## 430：排法键 —— 比整理键窄，同一种料
func _sort_button(text: String, handler: Callable) -> Button:
	if art_buttons:
		return UiTheme.make_home_button(text, handler, false, Vector2(SORT_BUTTON_W, RESULT_BUTTON_SIZE.y), RESULT_BUTTON_FONT_EN if UiText.lang == "en" else RESULT_BUTTON_FONT)
	return UiTheme.make_stone_button(text, handler, false, Vector2.ZERO, SORT_STONE_FONT)


## 430：换排法 —— 记下（存档里），马上按新排法整理一遍
func choose_sort(mode: int) -> void:
	if _meta == null:
		return
	_meta.tidy_sort = clampi(mode, 0, GridTidy.SORT_COUNT - 1)
	if _sort_bar != null:
		_sort_bar.show_mode(_meta.tidy_sort)
	tidy()


## 226 批一：回话 —— 告示卷轴（本地那行字删了）
## 结算页也借它说一句
func say(text: String) -> void:
	_say(text)


func _say(text: String) -> void:
	_last_said = text
	NoticeLayer.post(self, text)


## 最近一句回话（测试看）
func line_text() -> String:
	return _last_said


## SETTLE-01：照上回的做法要卖、要炼的，动手前先写明一共得多少
func _show_same_worth() -> void:
	UiTheme.clear_children(_same_worth)
	if not _same_btn.visible:
		return
	var funds := 0
	var dust := 0
	var piles: Dictionary = HomeTidy.piles(_meta, _flow.tech_defs)["piles"]
	for kind: StringName in piles:
		var got := HomeTidy.worth(_meta, piles[kind], HomeTidy.way_of(_meta, kind, piles[kind], _flow.home_open()), _flow.sell_ratio(), _flow.items)
		funds += int(got["funds"])
		dust += int(got["dust"])
	if funds > 0:
		_same_worth.add_child(CoinLabel.make(funds, 20, UiPalette.FG))
	if dust > 0:
		_same_worth.add_child(preload("res://ui/game/alchemy_panel.gd").dust_icon(24.0))
		_same_worth.add_child(UiTheme.make_label(str(dust), 20, UiPalette.FG))


## 224：按钮那一行（结算屏把「继续」靠右放进来）
func button_row() -> HBoxContainer:
	return _buttons


## 带回来的棋盘换了（置入完了、丢了、新的一局带回来）就重画那一块
func _rebuild_board_view() -> void:
	# 审查 A3：旧视图先从拖拽层撤登记 —— 只 queue_free 的话拖拽层还拿着它，之后拖仓库里的东西会碰到已释放的视图、卡在「正在拖」
	if _board_view != null and _drag != null:
		_drag.unregister_view(_board_view)
	UiTheme.clear_children(_board_box)
	_board_view = null
	_board_scroll = null
	if _meta.board == null:
		_board_box.visible = false
		return
	_board_box.visible = true
	_board_view = InventoryView.make(_meta.board, _font)
	_board_view.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if board_cell > 0.0:
		_board_view.cell_px = board_cell
	else:
		_board_view.cell_px = _shelf.view.cell_px if _shelf != null and _shelf.view != null else InventoryView.CELL     # 139：和仓库一样大
	_board_scroll = ScrollBox.wrap(_board_view, BOARD_MIN_ROWS)     # 带回来的棋盘也可能很高：竖向滚动
	_board_scroll.set_meta("tight", true)
	ScrollBox.set_rows(_board_scroll, _board_view, BOARD_MIN_ROWS)
	var frame := framed(_board_scroll, "BoardFrame")
	BoardFrame.mark(_board_view, frame)     # 224 / 227：皮带框 + 浅色格缝（同背包窗）
	frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_board_box.add_child(frame)
	BoardNine.hold(frame, _board_view, frame.get_theme_stylebox("panel").content_margin_left)     # 255 补充一：按九格定宽，窄的居中
	_drag.register_view(_board_view)
	_board_view.item_double_clicked.connect(quick_move)     # 视图每次新建，信号跟着重接
	_board_view.actions_for = board_actions     # 230


## 把 [param child] 套进带回来的背包那款皮带框（224：素皮带框九宫格，四边 54、中段平铺；格子缩进 [constant BOARD_FRAME_PAD]）。224 补充二：结算第一页的保险箱也用它
static func framed(child: Control, frame_name: String) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.name = frame_name
	frame.add_theme_stylebox_override("panel", BoardFrame.box("player", false))
	frame.add_child(child)
	return frame


## 164：带回来的背包的格子边长（基地按中列宽和右边仓库一起算）
func set_board_cell(c: float) -> void:
	if _board_view != null:
		_board_view.cell_px = c
		ScrollBox.set_rows(_board_scroll, _board_view, maxi(BOARD_MIN_ROWS, _meta.board.size.y if _meta.board != null else 0))


func board_view() -> InventoryView:
	return _board_view


## 225：包架的视图
func rack_view() -> BagRackView:
	return _rack_view


## 268 补充二：包架（挂牌 + 一列）；基地「仓库」页没放进面板，由 [MetaScreen] 挂到右边
func rack_box() -> Control:
	return _rack_box


## 225：包架那一列（基地是筛选牌那一列）连同和棋盘的间隔占多宽（基地按中列宽算带回来背包的格子时扣掉）
func rack_room() -> float:
	return (_rack_col.get_combined_minimum_size().x + ROW_GAP) if _rack_col != null else 0.0


## 导航稿：整理那一排（排法三枚 + 【整理全部分页】）
func tidy_row() -> HBoxContainer:
	return _tidy_row


## 264 §六：有没有带回来的棋盘（没有时基地「仓库」页的粗布缩成一根窄布）
func has_board() -> bool:
	return _meta.board != null


## 统一教程 C：从带回来的背包拖进仓库 = 教学动作「入库」做过了
var _dragging_from_board := false


func _on_drag_started(_uid: int) -> void:
	_dragging_from_board = _meta.board != null and _drag != null and _drag.source() == _meta.board


func _on_drag_finished(uid: int, dropped: bool) -> void:
	if dropped and _dragging_from_board and _meta.warehouse.has_item(uid):
		_flow.note_action(GameFlow.ACTION_STORE)
	_dragging_from_board = false


## 225：落点规则 —— 包架上的包只在包架里挪（不上带回来的棋盘）；进包架的只能是包（[BagRack] 自己也会拒）
func _allow_drop(inst: ItemInstance, target: ItemContainer) -> bool:
	if inst == null:
		return false
	if _drag != null and _drag.source() == _meta.rack:
		return target == _meta.rack
	return target != _meta.rack or BagRack.holds(inst.def)


## 仓库分页（结算屏自己的，基地是右半边那块）
func shelf() -> WarehousePages:
	return _shelf


## 仓库当前页的视图
func warehouse_view() -> InventoryView:
	return _shelf.view if _shelf != null else null


func store_key() -> Button:
	return _store_btn


## 一键置入的提示行。177 补 1.1：放不下的跳过了，列出卡住的名字（最多三个，多的写「等」）
static func store_text(got: Dictionary) -> String:
	var line := UiText.t("wh.stored") % int(got["moved"])
	var names: Array = got.get("stuck_names", [])
	if names.is_empty() and String(got.get("stuck", "")) != "":
		names = [String(got["stuck"])]
	if names.is_empty():
		return line
	var shown := UiText.t("hud.buff_sep").join(PackedStringArray(names.slice(0, STUCK_SHOWN)))
	if names.size() > STUCK_SHOWN:
		shown = UiText.t("wh.and_more") % shown
	return line + UiText.t("wh.stuck") % [int(got["left"]), shown]


#region 公开动作
func store_all() -> Dictionary:
	var got := _flow.store_all()
	if int(got["moved"]) > 0 or int(got["left"]) > 0:
		_say(store_text(got))
	changed.emit()
	return got


## 导航稿：把带回来的背包里选中的那几件放进仓库 / 包架；返回放进了几件
func store_picked() -> int:
	var n := 0
	if _board_view != null:
		for uid in _board_view.selected_uids():
			if quick_move(_board_view, uid):
				n += 1
	return n


func discard_board() -> void:
	_flow.discard_board()
	_say(UiText.t("wh.board_cleared"))
	changed.emit()


## 109：整理仓库（302 起整个仓库一起排，不动带回来的棋盘 —— 那块是玩家摆的阵）。排不开就原样不动
func tidy() -> bool:
	if _meta == null or _meta.warehouse == null:
		return false
	var ok := GridTidy.tidy_all(_meta.warehouse.pages, _meta.tidy_sort)     # 430：按记住的排法；302：整个仓库一起整理，不只这一页；留在当前页
	if _meta.warehouse.item_count() > 1:
		_say(UiText.t("wh.tidied") if ok else UiText.t("wh.tidy_failed"))
	changed.emit()
	return ok


## 109：双击快速置入 —— 带回来的棋盘 → 仓库（按页序落，落到哪页翻到哪页）；仓库 → 带回来的棋盘（有的话；局外平时没有，双击不做事）
func quick_move(view: ContainerView, uid: int) -> bool:
	var from := view.container() if view != null else null
	var inst := from.get_item(uid) if from != null else null
	if inst == null or from == _meta.board and inst.is_pinned():     # 随身包要还，留在原位
		return false
	var ok := false
	if from == _meta.board and BagRack.holds(inst.def):     # 225：包 → 包架（空包才行）
		ok = not _meta.board.is_bag_with_contents(uid) and _meta.board.remove(uid) != null and _meta.put_bag(inst)
		if not ok:
			_say(UiText.t("rack.has_contents") % Names.of(inst.def))
	elif from == _meta.board:
		ok = InventoryService.transfer_auto(_meta.board, uid, _meta.warehouse)
		if not ok:
			_say(UiText.t("setup.no_room_warehouse") % Names.of(inst.def))
		else:
			_flow.note_action(GameFlow.ACTION_STORE)     # 统一教程 C
			if _shelf != null:
				_shelf.show_item(uid)
	elif _meta.warehouse.owns(from) and _meta.board != null:
		ok = InventoryService.transfer_auto(_meta.warehouse, uid, _meta.board)
		if not ok:
			_say(UiText.t("wh.board_no_room") % Names.of(inst.def))
	if ok:
		changed.emit()
	return ok
#endregion


#region 230 悬浮窗按钮
## 带回来的背包上一件：置入仓库 / 收进包架（包）→ 锁定
func board_actions(uid: int) -> Array:
	var inst := _meta.board.get_item(uid) if _meta.board != null else null
	if inst == null or inst.is_pinned():
		return []
	var bag := BagRack.holds(inst.def)
	var quick := ItemActions.make(&"quick", UiText.t("act.to_rack" if bag else "act.store"), func(): quick_move(_board_view, uid))
	if bag and _meta.board.is_bag_with_contents(uid):
		ItemActions.disable(quick, UiText.t("act.bag_full"))
	var out := [quick, ItemActions.lock(inst, _meta.board, _saved)]
	var half := _drag.fold_action(_meta.board, inst, _saved)
	if half != null:
		out.append(half)
	return out


## 仓库里一件：（[param with_quick] 且有带回来的背包时）摆上背包 → 锁定 | 锁定同类 → 出售 | 出售同类
func warehouse_actions(uid: int, with_quick: bool) -> Array:
	var inst := _meta.warehouse.get_item(uid)
	if inst == null:
		return []
	var out: Array = []
	if with_quick and _meta.board != null:
		out.append(ItemActions.make(&"quick", UiText.t("act.to_board"), func(): quick_move(_shelf.view, uid)))
	var page := _shelf.current_page() if _shelf != null else null
	var into: ItemContainer = _meta.warehouse
	if page != null and page.has_item(uid):
		into = page
	out.append(ItemActions.lock(inst, into, _saved))
	out.append(ItemActions.lock_same(inst, _meta.warehouse, _saved))
	var seller := sell_one if sell_one.is_valid() else _sell
	var price_of := func(i: ItemInstance) -> int: return MetaState.sell_price_of(i, _flow.sell_ratio())
	out.append(ItemActions.sell(inst, price_of.call(inst), seller))
	out.append(ItemActions.sell_same(inst, _meta.warehouse, price_of, seller))
	var half := _drag.fold_action(into as GridInventory, inst, _saved) if _drag != null else null
	if half != null:
		out.append(half)
	return out


## 268：包架上一只：出售 N 币（双击仍是置入）
func rack_actions(uid: int) -> Array:
	var inst := _meta.rack.get_item(uid)
	if inst == null:
		return []
	var price := MetaState.sell_price_of(inst, _flow.sell_ratio())
	if PackRules.is_paired(inst.def):     # BAG-PACK-01：两只一起卖，写两只的钱；落单的卖不掉
		var twin := _meta.rack_twin(uid)
		if twin == null:
			return []
		price += MetaState.sell_price_of(twin, _flow.sell_ratio())
	return [ItemActions.sell(inst, price, sell_bag)]


## 225：卖包架上的一只；返回得了多少（没这只 -1）。268：从出售页搬来
func sell_bag(uid: int) -> int:
	var inst := _meta.rack.get_item(uid)
	var name_ := Names.of(inst.def) if inst != null else ""
	var got := _flow.sell_bag(uid)
	if got >= 0:
		_say(UiText.t("meta.sold_one") % name_ + CoinShort.coin(got))     # 11-04：钱画金币；手上多少钱看钱袋，不再写
		changed.emit()
	return got


func _sell(uid: int) -> int:
	var got := _flow.sell_item(uid)
	if got >= 0:
		changed.emit()
	return got


## 锁了 / 解了：存档、重画
func _saved() -> void:
	_flow.save_meta()
	if _shelf != null and _shelf.view != null:
		_shelf.view.queue_redraw()
	if _board_view != null:
		_board_view.queue_redraw()
#endregion


func _refresh() -> void:
	if _meta.board == null and _board_view != null or _meta.board != null and (_board_view == null or _board_view.inventory != _meta.board):
		_rebuild_board_view()
	var pending := _meta.has_pending_board()
	_store_btn.disabled = not pending
	_home_btn.visible = HomeTidy.ready(_meta) or not _flow.home_done.is_empty()     # RETURN-01：做完了留着，离开前还能退回
	if _same_btn != null:
		_same_btn.visible = HomeTidy.ready(_meta) and _flow.home_done.is_empty()
		_show_same_worth()
	_store_btn.visible = _meta.board != null     # 178：没有带回来的背包就不摆「一键置入」（基地「仓库」页只剩整理）
	_tidy_btn.disabled = _meta.warehouse == null or _meta.warehouse.item_count() <= 1     # 302：按整个仓库
	if _sort_bar != null:
		_sort_bar.show_mode(_meta.tidy_sort)     # 430：排法键不跟着整理键灰掉 —— 空仓库也能先选好排法

