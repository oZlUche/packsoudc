## 导航稿（docs/plans/2026-12-21-navigation/warehouse.html，作者 12-21）：基地「仓库」页整页 —— 左一块、包架、右一块。
## 回营还有没入库的：左 = 带回来的背包（【置入选中】【一键置入】，[WarehousePanel]），右 = 库存一页。
## 都入库了自动换成双页：左右各一页 10 × 8 并排，双击把一件挪到旁边那页，拖着也行；两边的页签各翻各的，翻到旁边正看的那页 = 两边对调。
## 筛选、快速出售两块一起跟（[method WarehousePages.follow]）；整理的是全部分页，留在正看的页
class_name WarehouseDeck
extends HBoxContainer

const WarehousePanelScript := preload("res://ui/game/warehouse_panel.gd")
const GAP := 14.0
const HEAD_H := 50.0
const FOOT_H := 66.0
const ROW_GAP := 8.0
const TAB_H := 44.0

signal changed()

var flow: GameFlow = null
var panel = null
## 右边那块是主（仓库面板、筛选、出售条都认它），左边那块只在双页时露
var right: WarehousePages = null
var left: WarehousePages = null
var tools: WarehouseTools = null
var strip: SellStrip = null
var _drag: DragLayer = null
var _left_col: VBoxContainer = null
var _right_col: VBoxContainer = null
var _rack_col: VBoxContainer = null
var _rack_scroll: ScrollContainer = null
var _intake_head: HBoxContainer = null
var _intake_count: StonePanel = null
var _left_tabs: HBoxContainer = null
var _left_foot: HBoxContainer = null
var _tools_row: HBoxContainer = null
var _right_tag: Control = null
var _tidy_foot: HBoxContainer = null
var _left_frame: PanelContainer = null
var _right_frame: PanelContainer = null
var _locked: StonePanel = null
var _dual := false
## 包架借出去时那边的高（[method lend_rack]）
var rack_height := 0.0
var _rack_lent := false
## 两边各看着第几页（双页时不会一样）
var _left_at := 0
var _right_at := 0


func setup(p_flow: GameFlow, font: Font, drag: DragLayer, sell_one: Callable, say: Callable) -> WarehouseDeck:
	flow = p_flow
	_drag = drag
	name = "WarehouseDeck"
	UiTheme.spacing(self, int(GAP))
	alignment = BoxContainer.ALIGNMENT_CENTER
	var plan := TechWarehousePages.plan_of(flow.tech_defs)
	_left_col = UiTheme.vbox(int(ROW_GAP))
	add_child(_left_col)
	_rack_col = UiTheme.vbox(0)
	add_child(_rack_col)
	_right_col = UiTheme.vbox(int(ROW_GAP))
	add_child(_right_col)
	# 右：页签一行、格子、整理一行
	var right_head := _head(UiText.t("meta.tab_warehouse"))
	_right_tag = right_head.get_child(0)
	_right_col.add_child(right_head)
	_right_frame = _shelf_frame()
	_right_col.add_child(_right_frame)
	right = _pages(right_head, _right_frame, font, plan)
	# 左：待入库 / 另一页
	_intake_head = _head(UiText.t("wh.incoming"))
	_left_col.add_child(_intake_head)
	_intake_count = StoneKit.tag("", 17)
	_intake_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_intake_head.add_child(_intake_count)
	_left_tabs = _head("")
	_left_col.add_child(_left_tabs)
	_left_frame = _shelf_frame()
	_left_col.add_child(_left_frame)
	left = _pages(_left_tabs, _left_frame, font, plan)
	left.follow(right)
	_locked = StoneKit.slate(24)     # 仓库还只有一页：左边说怎么有第二页
	_locked.name = "NextPage"
	_locked.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_col.add_child(_locked)
	var next_tip := UiTheme.make_label(UiText.t("wh.tab_locked_tip") % [String(plan.get("name", UiText.t("wh.expand_tech"))), 1], 20, StoneKit.TEXT)
	next_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_locked.add_child(next_tip)
	_left_foot = UiTheme.hbox(12)
	_left_foot.custom_minimum_size.y = FOOT_H
	# 带回来的背包（面板），它的包架和整理键拆出来摆
	panel = WarehousePanelScript.new()
	panel.sell_one = sell_one
	panel.setup(flow, font, right, drag)
	panel.changed.connect(func(): changed.emit())
	_left_col.add_child(panel)
	_left_col.add_child(_left_foot)
	_place_rack()
	tools = WarehouseTools.new()
	tools.setup(flow, right)
	_tools_row = UiTheme.hbox(12)
	_right_col.add_child(_tools_row)
	_tools_row.add_child(tools)
	_tidy_foot = UiTheme.hbox(12)
	_tidy_foot.custom_minimum_size.y = FOOT_H
	_right_col.add_child(_tidy_foot)
	_tidy_foot.add_child(panel.tidy_row())
	(panel.tidy_row() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip = SellStrip.new()
	strip.setup(flow, right, say)
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.visible = false
	strip.visibility_changed.connect(func(): panel.tidy_row().visible = not strip.visible)
	_tidy_foot.add_child(strip)
	right.page_changed.connect(func(i: int): _on_page(true, i))
	left.page_changed.connect(func(i: int): _on_page(false, i))
	flow.meta.changed.connect(refresh.call_deferred)
	refresh()
	return self


## 一行：高 [constant HEAD_H]，左头一枚浅石小签（空字 = 不挂）
func _head(title: String) -> HBoxContainer:
	var row := UiTheme.hbox(10)
	row.custom_minimum_size.y = HEAD_H
	if title != "":
		var tag := StoneKit.tag(title, 20)
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tag)
	return row


static func _shelf_frame() -> PanelContainer:
	var f := UiTheme.panel(PanelContainer.new(), -1, UiTheme.PANEL_SHELF)
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return f


func _pages(tabs: Control, frame: PanelContainer, font: Font, plan: Dictionary) -> WarehousePages:
	var p := WarehousePages.new()
	p.tab_host = tabs
	p.tab_variation = UiTheme.BUTTON_STONE
	p.tab_height = TAB_H
	frame.add_child(p)
	p.setup(flow.meta.warehouse, font, _drag, plan)
	p.tab_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_drag.register_view(p.view)
	p.view.item_double_clicked.connect(double_clicked)
	p.view.actions_for = func(uid: int) -> Array: return _actions(p, uid)
	return p


## 包架：挂牌不动，下面那一列多了就用滚轮滚（草图定稿：不露滚动条、不排序）
## 包架下面再挂一颗偶尔才露的键（领旧背包、重做挎包）
func add_rack_key(key: Control) -> void:
	_rack_col.add_child(key)


func _place_rack() -> void:
	var box: Control = panel.rack_box()
	_rack_col.add_child(box)
	var view: BagRackView = panel.rack_view()
	_rack_scroll = ScrollContainer.new()
	_rack_scroll.name = "RackScroll"
	_rack_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rack_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	box.add_child(_rack_scroll)
	view.reparent(_rack_scroll)
	view.minimum_size_changed.connect(fit_rack)


## 包架最多和旁边那块仓库一样高
func fit_rack() -> void:
	if _rack_scroll != null:
		var want: Vector2 = (panel.rack_view() as Control).get_combined_minimum_size()
		var room := rack_height if _rack_lent else _right_frame.get_combined_minimum_size().y
		_rack_scroll.custom_minimum_size = Vector2(want.x, minf(want.y, room))


## 包架借到 [param host]（苗圃、炼金右边那块仓库旁边）；null = 收回来
func lend_rack(host: Control) -> void:
	_rack_lent = host != null
	var to := host if host != null else _rack_col
	var box: Control = panel.rack_box()
	if box.get_parent() != to:
		box.reparent(to)


## 双页（没有待入库的了）
func dual() -> bool:
	return _dual


func refresh() -> void:
	if panel == null:
		return
	var was := _dual
	_dual = not flow.meta.has_pending_board()
	var two := flow.meta.warehouse.page_count() > 1
	_intake_head.visible = not _dual
	panel.visible = not _dual
	_left_tabs.visible = _dual
	_left_frame.visible = _dual and two
	_locked.visible = _dual and not two
	_right_tag.visible = not _dual     # 双页时两边页签自己写着第几页
	_left_foot.visible = _dual
	if _dual != was or tools.get_parent() == null:
		tools.reparent(_left_foot if _dual else _tools_row)
	_tools_row.visible = not _dual
	if _dual and two and (not was or right.current() == left.current()):
		if right.current() == 0:
			right.show_page(1)
		left.show_page(0 if right.current() != 0 else 1)
	if flow.meta.board != null:
		var bags := 0
		var haul: Array[ItemInstance] = flow.meta.haul()
		for it in haul:
			bags += 1 if BagRack.holds(it.def) else 0
		(_intake_count.get_node("Text") as Label).text = UiText.t("wh.incoming_n") % [haul.size() - bags, bags]
	if _dual != was:
		_fit()


## 一边翻到了旁边正看的那页：旁边换成这边原来那页（对调）
func _on_page(on_right: bool, i: int) -> void:
	var was := _right_at if on_right else _left_at
	if on_right:
		_right_at = i
	else:
		_left_at = i
	if _dual and i >= 0 and _left_at == _right_at and flow.meta.warehouse.page_count() > 1:
		(left if on_right else right).show_page(was if was != i else (0 if i != 0 else 1))


## 双击：还有待入库的 → 摆回带回来的背包；双页 → 挪到旁边那页
func double_clicked(view: ContainerView, uid: int) -> bool:
	if not _dual:
		return panel.quick_move(view, uid)
	var from := flow.meta.warehouse.page_of(uid)
	var to := _left_at if from == _right_at else _right_at
	if from < 0 or from == to or flow.meta.warehouse.page_count() < 2:
		return false
	var it := flow.meta.warehouse.get_item(uid)
	if it.is_locked_by_player() or not InventoryService.transfer_auto(flow.meta.warehouse.page(from), uid, flow.meta.warehouse.page(to)):
		NoticeLayer.post(self, UiText.t("wh.page_no_room") % Names.of(it.def))
		return false
	changed.emit()
	return true


func _actions(p: WarehousePages, uid: int) -> Array:
	var out: Array = panel.warehouse_actions(uid, not _dual)
	if _dual and flow.meta.warehouse.page_count() > 1:
		out.push_front(ItemActions.make(&"quick", UiText.t("act.other_page"), func(): double_clicked(p.view, uid)))
	return out


## 全部分页还空几格、一共几格
func free_cells() -> Vector2i:
	var w := flow.meta.warehouse
	var free := 0
	for page in w.pages:
		free += page.free_cell_count()
	return Vector2i(free, w.size.x * w.size.y * w.page_count())


var _room := Vector2.ZERO


## 按整页 [param room] 定两块格子多大：左右等宽，两块一样大
func fit(room: Vector2) -> void:
	_room = room
	_fit()


func _fit() -> void:
	if _room.x <= 0.0 or panel == null:
		return
	fit_rack()
	var rack_w := _rack_col.get_combined_minimum_size().x
	var side := floorf((_room.x - rack_w - 2.0 * GAP) * 0.5)
	_left_col.custom_minimum_size.x = side
	_right_col.custom_minimum_size.x = side
	tools.fit(side)
	TextFit.shrink_line(panel.tidy_row(), side)
	var box := _right_frame.get_theme_stylebox("panel")
	var pad := Vector2(box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT), box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM))
	var feet := FOOT_H + ROW_GAP + (0.0 if _dual else FOOT_H + ROW_GAP)
	var h := _room.y - HEAD_H - ROW_GAP - feet - pad.y
	var c := right.fit(side - pad.x - 8.0, h)
	left.fit(side - pad.x - 8.0, h)
	_locked.custom_minimum_size.y = c * flow.meta.warehouse.size.y + pad.y
	if flow.meta.board != null:
		var cols := maxi(CharacterDef.BOARD_MAX_W, flow.meta.board.size.x)
		panel.set_board_cell(minf(c, floorf((side - 2.0 * panel.BOARD_FRAME_PAD - 8.0) / float(cols))))
	fit_rack()
