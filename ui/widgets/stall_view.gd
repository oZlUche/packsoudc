## 270：集市的固定摊（药铺 / 粮铺 / 兵器铺 / 甲胄铺 / 杂货铺）—— UI替换美术 B 格子柜定稿：通用底图 `market/stall`（1100 × 760，浅面）
## + `market/stall.json` 的货格（同摊等宽等高，一格一件，非武器原尺寸居中、武器按比例适配，格下金币价签 [PriceTag]）、右上钱牌（金币 + 数）；
## 柜顶不挂摊名（作者 14:56 选 A：左边亮着的摊位键就写着）。超出柜高时按行滚动。格子透明（作者 10-31：集市的物品格子不套框、不画格缝）。
## 买法由持有方给：[member on_buy]（`func(id)`）双击买，[member actions_for]（`func(id) -> Array`）右键菜单
class_name StallView
extends Control

const LAYOUT := "market/stall"
const CLEAR_SEAMS := {"seam_alpha": 0.0, "hi_alpha": 0.0, "empty_alpha": 0.0}
const SCROLL_MARGIN := 60.0
## 钱牌上的字号（原尺寸）
const FUNDS_FONT := 22

var font: Font = null
var tip: HoverTip = null
var on_buy: Callable = Callable()
var actions_for: Callable = Callable()
var stage: ShelfStage = null
var funds: CoinLabel = null
var scroll := VScrollBar.new()
var first_row := 0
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
var _stall_id: StringName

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
		first_row = 0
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
	stage.configure(_stall_id, category, _catalogue)
	var rows := int(stage.layout().grid.rows)
	scroll.visible = page_count() > 1
	scroll.set_block_signals(true)
	scroll.max_value = page_count() * rows
	scroll.page = rows
	scroll.set_block_signals(false)
	_show_row(first_row)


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
	scroll.step = 1
	scroll.custom_step = 1
	scroll.value_changed.connect(func(value: float): _show_row(roundi(value)))
	add_child(scroll)
	stage.gui_input.connect(_scroll_input)
	resized.connect(_place)


## 摆一个摊：[param defs] 是货单（按顺序），[param price_of] = `func(def) -> int`；换了摊回第一页
func show_stall(defs: Array[ItemDef], price_of: Callable, coins: int, keep_page: bool = false, stall_id: StringName = &"") -> void:
	_stall_id = stall_id
	_catalogue = defs
	filters.visible = stall_id == &"arms"
	if not keep_page or not filters.visible:
		category = &"all"
	_price_of = price_of
	funds.amount = coins
	if not keep_page:
		first_row = 0
	_update_listing()


func per_page() -> int:
	var g: Dictionary = stage.layout().get("grid", {})
	return maxi(1, int(g.get("cols", 7)) * int(g.get("rows", 3)))


func page_count() -> int:
	return maxi(1, ceili(float(_defs.size()) / per_page()))


func show_page(i: int) -> void:
	_show_row(clampi(i, 0, page_count() - 1) * int(stage.layout().grid.rows))


func _scroll_input(event: InputEvent) -> void:
	if not scroll.visible or not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		scroll.value += 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		stage.accept_event()


func _show_row(row: int) -> void:
	var rows := int(stage.layout().grid.rows)
	first_row = clampi(row, 0, (page_count() - 1) * rows)
	page = floori(float(first_row) / rows)
	scroll.set_value_no_signal(first_row)
	_build_page()


func first_index() -> int:
	return first_row * int(stage.layout().grid.cols)


func _build_page() -> void:
	for v in _views:
		v.queue_free()
	for p in _prices:
		p.queue_free()
	_views.clear()
	_prices.clear()
	_ids.clear()
	var first := first_index()
	for i in range(first, mini(first + per_page(), _defs.size())):
		var def := _defs[i]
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


## 每个货位都使用同一个步长，空位、翻页及商品尺寸不改变排版。
func slot_rect(slot: int) -> Rect2:
	var grid: Dictionary = stage.layout().grid
	var step := Vector2(grid.w, grid.h) / Vector2(grid.cols, grid.rows)
	var index := Vector2(slot % int(grid.cols), floorf(float(slot) / grid.cols))
	return Rect2(Vector2(grid.x, grid.y) + index * step, step)


func cell_rect(slot: int) -> Rect2:
	var rect := slot_rect(slot)
	return Rect2(rect.position + Vector2(10, 12), rect.size - Vector2(20, 94))


func _place() -> void:
	if size.x <= 0.0:
		return
	stage.position = Vector2.ZERO
	stage.size = Vector2(maxf(0.0, size.x - SCROLL_MARGIN), size.y)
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
		var cr := cell_rect(j)
		price.max_w = floorf(slot_rect(j).size.x - 12)
		price.scale = Vector2.ONE * minf(k, 70.0 * k / price.size.y)
		var box := Rect2(stage.at(cr.position), cr.size * k)
		var view := _views[j]
		var shape := view.inventory.size
		var def := _defs[first_index() + j]
		var weapon := def.tags.has(&"weapon")
		view.cell_px = maxf(1.0, floorf(minf(box.size.x / shape.x, box.size.y / shape.y))) if weapon else InventoryView.CELL
		view.size = view.get_combined_minimum_size()
		view.position = Vector2(box.get_center().x - view.size.x * 0.5, box.end.y - view.size.y)
		if not weapon:
			view.position = (box.get_center() - view.size * 0.5).round()
		price.position = Vector2(box.get_center().x - price.size.x * price.scale.x * 0.5, box.end.y + gap)
	for p in _prices:
		stage.move_child(p, -1)
	var interior := stage.interior()
	scroll.position = Vector2(interior.end.x + 2 * k, interior.position.y)
	scroll.size = Vector2(20 * k, interior.size.y)


## 测试看
func views() -> Array[InventoryView]:
	return _views


func prices() -> Array[PriceTag]:
	return _prices


func ids() -> Array[StringName]:
	return _ids


## 只重排内柜。复制布局，避免影响其他摊位或共享的美术元数据。
class ShelfStage extends MarketStage:
	func _init() -> void:
		super("market/stall", "market/stall")
		_layout = _layout.duplicate(true)


	## 以最高的甲胄柜给所有固定摊统一预留底边，切换时不移动横梁和钱牌。
	const ARMOR_ROW := 338.0
	const INNER_HEIGHT := ARMOR_ROW * 2.0
	const INNER_WIDTH := 1020.0

	func interior() -> Rect2:
		return Rect2(at(Vector2(40, 160)), Vector2(INNER_WIDTH, INNER_HEIGHT) * scale_factor())


	func origin() -> Vector2:
		var base := super.origin()
		var height := (160.0 + INNER_HEIGHT + 40.0 + 16.0) * scale_factor()
		base.y = clampf(size.y - height, 0.0, maxf(0, base.y))
		return base


	## 以全摊货单确定最小尺寸，不让本页的某件商品单独撑大一个货位。
	func configure(stall_id: StringName, filter: StringName, catalogue: Array[ItemDef]) -> void:
		var step := Vector2(144, 216)
		match stall_id:
			&"remedy": step.x = 126
			&"armor": step.y = ARMOR_ROW
			&"arms":
				step = Vector2(168 if filter == &"pole" else 204, 280)
		for def in catalogue:
			if not def.tags.has(&"weapon") and def.shape != null:
				var span := Vector2(def.shape.size_rotated(0)) * InventoryView.CELL
				step = step.max(span + Vector2(24, 96))
		var rows := maxi(1, floori(INNER_HEIGHT / step.y))
		# 每侧柜柱占 40，先按最宽商品和价签计算整列数，再均分余宽。
		var cols := maxi(1, floori(INNER_WIDTH / step.x))
		step.x = maxf(step.x, INNER_WIDTH / cols)
		if stall_id == &"remedy" and catalogue.size() <= cols:
			rows = 1
		_layout.grid = {"cols": cols, "rows": rows, "x": (1100 - cols * step.x) * 0.5,
			"y": 160, "w": cols * step.x, "h": rows * step.y}
		queue_redraw()


	func _draw() -> void:
		var texture := UiTheme.art_cached(_bg)
		if texture == null:
			return
		var grid: Dictionary = _layout.grid
		var bounds := to_local_rect(grid)
		var step := bounds.size / Vector2(grid.cols, grid.rows)
		var k := scale_factor()
		# 保留顶棚和横梁，柜体和底座独立于商品行数。
		draw_texture_rect_region(texture, Rect2(origin(), Vector2(1100, 140) * k), Rect2(0, 0, 1100, 140))
		var body := interior()
		var start := body.position - Vector2(40, 20) * k
		var h := body.size.y + 20 * k
		draw_texture_rect_region(texture, Rect2(start, Vector2(40 * k, h)), Rect2(0, 140, 40, 580))
		draw_texture_rect_region(texture, Rect2(start + Vector2(body.size.x + 40 * k, 0), Vector2(40 * k, h)), Rect2(1060, 140, 40, 580))
		draw_texture_rect_region(texture, Rect2(start + Vector2(40 * k, 0), Vector2(body.size.x, h)), Rect2(183, 166, 5, 170))
		draw_texture_rect_region(texture, Rect2(start + Vector2(0, h), Vector2(body.size.x + 80 * k, 40 * k)), Rect2(0, 720, 1100, 40))
		for y in grid.rows:
			for x in grid.cols:
				_draw_slot(texture, bounds.position + Vector2(x, y) * step, step, k)


	func _draw_slot(texture: Texture2D, origin_px: Vector2, extent: Vector2, k: float) -> void:
		var pos := origin_px + Vector2(4, 1) * k
		var w := extent.x - 8 * k
		var h := extent.y - 62 * k
		draw_texture_rect_region(texture, Rect2(pos, Vector2(w, h)), Rect2(44, 161, 138, 122))
		draw_texture_rect_region(texture, Rect2(pos + Vector2(0, h), Vector2(w, 54 * k)), Rect2(44, 283, 138, 57))
