## 270：集市的固定摊（药铺 / 粮铺 / 兵器铺 / 甲胄铺 / 杂货铺）—— UI替换美术 B 格子柜定稿：通用底图 `market/stall`（1100 × 760，浅面）
## + `market/stall.json` 的货格（常规 7 列 × 3 行，大格 5 列 × 2 行，一格一件，非武器原尺寸居中、武器按比例适配，格下金币价签 [PriceTag]）、右上钱牌（金币 + 数）；
## 柜顶不挂摊名（作者 14:56 选 A：左边亮着的摊位键就写着）。多于一页在底图右边外面竖排页签（同仓库的挂牌木签）。格子透明（作者 10-31：集市的物品格子不套框、不画格缝）。
## 买法由持有方给：[member on_buy]（`func(id)`）双击买，[member actions_for]（`func(id) -> Array`）右键菜单
class_name StallView
extends Control

const LAYOUT := "market/stall"
const CLEAR_SEAMS := {"seam_alpha": 0.0, "hi_alpha": 0.0, "empty_alpha": 0.0}
## 页签（同仓库）
const TAB_W := 52.0
const TAB_H := 60.0
const TAB_GAP := 8.0
## 钱牌上的字号（原尺寸）
const FUNDS_FONT := 22

var font: Font = null
var tip: HoverTip = null
var on_buy: Callable = Callable()
var actions_for: Callable = Callable()
var stage: ShelfStage = null
var funds: CoinLabel = null
var tabs: VBoxContainer = null
## 当前页
var page := 0
## 作者 2026-12-05：追踪的科技还缺的材料（道具 id → true），货上画追踪标记；持有方在 [method show_stall] 前设
var tracked: Dictionary = {}

var _defs: Array[ItemDef] = []
var _price_of: Callable = Callable()
var _views: Array[InventoryView] = []
var _prices: Array[PriceTag] = []
var _ids: Array[StringName] = []


const GROUPS := [&"all", &"single", &"dual", &"two", &"pole", &"range", &"staff"]
var filters := HBoxContainer.new()
var category: StringName = &"all"
var _catalogue: Array[ItemDef] = []
var _pages: Array[Array] = []

static func weapon_group(def: ItemDef) -> StringName:
	if def.tags.has(&"ammo") or def.tags.has(&"ranged"):
		return &"range"
	if def.tags.has(&"dual"):
		return &"dual"
	if def.tags.has(&"polearm"):
		return &"pole"
	if def.tags.has(&"staff"):
		return &"staff"
	if def.tags.has(&"two_hand") or (def.tags.has(&"heavy") and not def.tags.has(&"one_hand")):
		return &"two"
	return &"single"


func _init_filters() -> void:
	var selected := StyleBoxFlat.new()
	selected.bg_color = UiPalette.BTN_PRIMARY
	selected.set_corner_radius_all(5)
	filters.add_theme_constant_override("separation", 6)
	stage.add_child(filters)
	for key in GROUPS:
		var b := Button.new()
		b.text = UiText.t("market.filter_" + String(key))
		UiPalette.style_button(b, UiPalette.Tier.MINOR, 16)
		b.custom_minimum_size = Vector2(76, 38)
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		filters.add_child(b)
		b.add_theme_stylebox_override("pressed", selected)
		b.add_theme_stylebox_override("hover_pressed", selected)
		b.add_theme_color_override("font_hover_pressed_color", UiPalette.BTN_PRIMARY_TEXT)
		b.add_theme_color_override("font_pressed_color", UiPalette.BTN_PRIMARY_TEXT)
		b.pressed.connect(select_category.bind(key))


func select_category(key: StringName) -> void:
	if not filters.visible or not GROUPS.has(key):
		return
	if key != &"all" and not _catalogue.any(func(d: ItemDef): return weapon_group(d) == key):
		return
	if key != category:
		page = 0
		category = key
	_update_listing()


func _update_listing() -> void:
	_defs.clear()
	if category != &"all" and not _catalogue.any(func(d: ItemDef): return weapon_group(d) == category):
		category = &"all"
	var counts := {}
	for def in _catalogue:
		var group := weapon_group(def)
		counts[group] = int(counts.get(group, 0)) + 1
		if category == &"all" or group == category:
			_defs.append(def)
	for i in GROUPS.size():
		var b := filters.get_child(i) as Button
		var key: StringName = GROUPS[i]
		b.visible = key == &"all" or counts.has(key)
		b.set_pressed_no_signal(key == category)
	_plan_pages()
	page = clampi(page, 0, page_count() - 1)
	_build_tabs()
	_build_page()


## 货架格与道具占格不同。原尺寸放不下的非武器合并相邻货位，不修改物品数据。
func _plan_pages() -> void:
	_pages = [[]]
	var grid: Dictionary = stage.layout().get("grid", {"cols": 7})
	var cols := int(grid.cols)
	var used := {}
	for def in _defs:
		var span := Vector2i.ONE
		if not def.tags.has(&"weapon") and def.shape != null:
			var shape := def.shape.size_rotated(0)
			span.x = 2 if shape.x > (3 if stage.large else 2) else 1
			span.y = 2 if shape.y > (3 if stage.large else 2) else 1
		var slot := _first_fit(used, span, cols)
		if slot < 0:
			_pages.append([])
			used.clear()
			slot = 0
		for dy in span.y:
			for dx in span.x:
				used[slot + dx + dy * cols] = true
		_pages.back().append({"def": def, "slot": slot, "span": span})


func _first_fit(used: Dictionary, span: Vector2i, cols: int) -> int:
	for slot in per_page():
		if slot % cols + span.x > cols or slot + (span.y - 1) * cols >= per_page():
			continue
		var free := true
		for dy in span.y:
			for dx in span.x:
				if used.has(slot + dx + dy * cols):
					free = false
		if free:
			return slot
	return -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	stage = ShelfStage.new()
	add_child(stage)
	_init_filters()
	funds = CoinLabel.make(0, FUNDS_FONT)
	funds.centered = true
	funds.mouse_filter = Control.MOUSE_FILTER_STOP
	funds.tooltip_text = UiText.t("hud.wallet")
	stage.add_child(funds)
	tabs = UiTheme.vbox(4)
	add_child(tabs)
	resized.connect(_place)


## 摆一个摊：[param defs] 是货单（按顺序），[param price_of] = `func(def) -> int`；换了摊回第一页
func show_stall(defs: Array[ItemDef], price_of: Callable, coins: int, keep_page: bool = false, stall_id: StringName = &"") -> void:
	stage.set_large(stall_id == &"arms" or (stall_id in [&"armor", &"remedy"] and defs.size() <= 10))
	_catalogue = defs
	filters.visible = stall_id == &"arms"
	if not keep_page or not filters.visible:
		category = &"all"
	_price_of = price_of
	funds.amount = coins
	if not keep_page:
		page = 0
	_update_listing()


func per_page() -> int:
	var g: Dictionary = stage.layout().get("grid", {})
	return maxi(1, int(g.get("cols", 7)) * int(g.get("rows", 3)))


func page_count() -> int:
	return maxi(1, _pages.size())


func show_page(i: int) -> void:
	page = clampi(i, 0, page_count() - 1)
	_mark_tabs()
	_build_page()


func _build_tabs() -> void:
	UiTheme.clear_children(tabs)
	tabs.visible = page_count() > 1
	if not tabs.visible:
		return
	for i in page_count():
		var b := Button.new()
		UiPalette.style_button(b, UiPalette.Tier.MINOR, 14)
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(TAB_W, TAB_H)
		b.theme_type_variation = UiTheme.BUTTON_SETUP_TAB
		b.text = WarehousePages.numeral(i)
		b.pressed.connect(show_page.bind(i))
		tabs.add_child(b)
	_mark_tabs()


func _mark_tabs() -> void:
	for i in tabs.get_child_count():
		(tabs.get_child(i) as Button).set_pressed_no_signal(i == page)


func _build_page() -> void:
	for v in _views:
		v.queue_free()
	for p in _prices:
		p.queue_free()
	_views.clear()
	_prices.clear()
	_ids.clear()
	stage.merged.clear()
	for entry in _pages[page]:
		if entry.span != Vector2i.ONE:
			stage.merged.append(entry)
	stage.queue_redraw()
	for entry in _pages[page]:
		var def: ItemDef = entry.def
		var grid := GridInventory.new(def.shape.size_rotated(0) if def.shape != null else Vector2i.ONE, 0, false)
		grid.place(ItemInstance.create(def, 0), Vector2i.ZERO, 0)
		var view := InventoryView.make(grid, font)
		var id := def.id
		view.item_double_clicked.connect(func(_v: ContainerView, _uid: int): if on_buy.is_valid(): on_buy.call(id))
		view.actions_for = func(_uid: int) -> Array: return actions_for.call(id) if actions_for.is_valid() else []
		stage.add_child(view)
		view.idle_tint = true     # 作者 2026-12-05：货下面铺稀有度底色（只铺货占的格，格缝照旧不画）
		BoardFrame.mark(view, stage, CLEAR_SEAMS)     # 格子透明：底图的格子柜就是底（227 守门认它）
		var price_n: int = _price_of.call(def) if _price_of.is_valid() else 0
		var price := PriceTag.coins(price_n)
		price.title = Names.of(def)     # 作者 2026-12-05：价签上写货名
		price.poor = funds.amount < price_n
		view.tracked_ids = tracked
		stage.add_child(price)
		_views.append(view)
		_prices.append(price)
		_ids.append(id)
		if tip != null:
			tip.watch(view)
	_place()


## 一格的矩形（设计像素）：第 c 列 r 行
func cell_rect(slot: int) -> Rect2:
	var g: Dictionary = stage.layout().get("grid", {})
	var cols := int(g.get("cols", 7))
	var rows := int(g.get("rows", 3))
	var cell := float(g.get("cell", 110))
	var cw := float(g.get("w", 1020)) / cols
	var rh := float(g.get("h", 560)) / rows
	var entry: Dictionary = _pages[page][slot]
	var span: Vector2i = entry.span
	var index: int = entry.slot
	var c := index % cols
	@warning_ignore("integer_division")
	var r := index / cols
	# 价签尺寸受字体影响，按实际高度留位，商品与价签均落在本行内。
	var top := float(g.get("cell_top", 14))
	var tag_height := _prices[slot].size.y * _prices[slot].scale.y if slot < _prices.size() else 0.0
	var gap := float(stage.layout().get("price_gap", 4))
	var height := maxf(1, minf(cell, rh - top - gap - 6 - tag_height / maxf(stage.scale_factor(), 0.01)))
	var width := minf(cell, cw - 20)
	if not entry.def.tags.has(&"weapon"):
		top = 5 if not stage.large else top
		height = rh * span.y - top - gap - 5 - tag_height / maxf(stage.scale_factor(), 0.01)
		width = cw * span.x - 10
	return Rect2(float(g.get("x", 40)) + c * cw + (cw * span.x - width) * 0.5, float(g.get("y", 160)) + r * rh + top, width, height)


func _place() -> void:
	if size.x <= 0.0:
		return
	var tab_w := TAB_W + TAB_GAP
	stage.position = Vector2.ZERO
	stage.size = Vector2(maxf(0.0, size.x - tab_w), size.y)
	var k := stage.scale_factor()
	var lay := stage.layout()
	var fr := stage.to_local_rect(lay.get("funds", {}))
	funds.position = fr.position
	funds.size = fr.size
	funds.font_size = maxi(12, roundi(UiTheme.sz(FUNDS_FONT) * k))
	var gap := float(lay.get("price_gap", 4)) * k
	if filters.visible:
		filters.size = filters.get_combined_minimum_size()
		filters.position = stage.at(Vector2(40, 78))
		filters.scale = Vector2.ONE * minf(k, 575 * k / maxf(filters.size.x, 1))
	for j in _views.size():
		var price := _prices[j]
		var compact := not stage.large
		price.scale = Vector2.ONE * (minf(1, 54 * k / price.size.y) if compact else 1.0)
		var cr := cell_rect(j)
		var box := Rect2(stage.at(cr.position), cr.size * k)
		var view := _views[j]
		var shape := view.inventory.size
		var def: ItemDef = _pages[page][j].def
		var weapon := def.tags.has(&"weapon")
		view.cell_px = maxf(1.0, floorf(minf(box.size.x / shape.x, box.size.y / shape.y))) if weapon else InventoryView.CELL
		view.size = view.get_combined_minimum_size()
		view.position = Vector2(box.get_center().x - view.size.x * 0.5, box.end.y - view.size.y)
		if not weapon:
			view.position = (box.get_center() - view.size * 0.5).round()
		price.max_w = floorf(float((lay.get("grid", {}) as Dictionary).get("w", 1020)) / maxf(1.0, float((lay.get("grid", {}) as Dictionary).get("cols", 7))) * k) - 4.0
		price.position = Vector2(box.get_center().x - price.size.x * price.scale.x * 0.5, box.end.y + gap)
	for p in _prices:
		stage.move_child(p, -1)
	var d := stage.design_size() * k
	tabs.position = stage.origin() + Vector2(d.x + TAB_GAP, float((lay.get("grid", {}) as Dictionary).get("y", 160)) * k)


## 测试看
func views() -> Array[InventoryView]:
	return _views


func prices() -> Array[PriceTag]:
	return _prices


func ids() -> Array[StringName]:
	return _ids


## 只重排内柜。复制布局，避免影响其他摊位或共享的美术元数据。
class ShelfStage extends MarketStage:
	var standard: Dictionary
	var large := false
	var merged: Array = []

	func _init() -> void:
		super("market/stall", "market/stall")
		_layout = _layout.duplicate(true)
		standard = _layout.get("grid", {}).duplicate()

	func set_large(enabled: bool) -> void:
		if enabled == large:
			return
		large = enabled
		var grid := standard.duplicate()
		if large:
			grid.merge({"cols": 5, "rows": 2, "cell": 210}, true)
		_layout["grid"] = grid
		queue_redraw()

	func _draw() -> void:
		super._draw()
		if not large and merged.is_empty():
			return
		var texture := UiTheme.art_cached(_bg)
		if texture == null:
			return
		var bounds := to_local_rect(standard)
		var grid: Dictionary = _layout.grid
		var step := bounds.size / Vector2(grid.cols, grid.rows)
		var k := scale_factor()
		# 取原柜格间的木色和单格纸面。上下分段绘制，价签下方的纸面高度保持不变。
		if large:
			draw_texture_rect_region(texture, bounds, Rect2(183, 166, 5, 170))
			for y in grid.rows:
				for x in grid.cols:
					_draw_slot(texture, bounds.position + Vector2(x, y) * step, step, k)
		for entry in merged:
			var start := Vector2(int(entry.slot) % int(grid.cols), floorf(float(entry.slot) / grid.cols))
			var area := Rect2(bounds.position + start * step, Vector2(entry.span) * step)
			draw_texture_rect_region(texture, area, Rect2(183, 166, 5, 170))
			_draw_slot(texture, area.position, area.size, k)

	func _draw_slot(texture: Texture2D, origin_px: Vector2, extent: Vector2, k: float) -> void:
		var pos := origin_px + Vector2(4, 1) * k
		var w := extent.x - 8 * k
		var h := extent.y - 62 * k
		draw_texture_rect_region(texture, Rect2(pos, Vector2(w, h)), Rect2(44, 161, 138, 122))
		draw_texture_rect_region(texture, Rect2(pos + Vector2(0, h), Vector2(w, 54 * k)), Rect2(44, 283, 138, 57))
