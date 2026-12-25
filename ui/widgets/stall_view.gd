## 270：集市的固定摊（药铺 / 粮铺 / 兵器铺 / 甲胄铺 / 杂货铺）—— UI替换美术 B 格子柜定稿：通用底图 `market/stall`（1100 × 760，浅面）
## + `market/stall.json` 的货格（每个摊都是 7 × 3、一样大；一格一件，放不下的缩小、放得下的照背包原尺寸，不放大；长柄和单手武器斜着摆，作者 12-25；金币价签 [PriceTag] 盖满格子底部）、右上钱牌（金币 + 数）；
## 柜顶不挂摊名（作者 14:56 选 A：左边亮着的摊位键就写着）。超出柜高时按行滚动。左上角的小方块是占格形状，稀有度颜色染满整格。棋盘透明（作者 10-31：集市的物品格子不套框、不画格缝）。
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
	stage.configure(_defs)
	scroll.visible = page_count() > 1
	scroll.set_block_signals(true)
	scroll.max_value = stage.row_count
	scroll.page = stage.row_count - stage.starts[-1]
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
	return ShelfStage.COLS * ShelfStage.ROWS


func page_count() -> int:
	return maxi(1, stage.starts.size())


func show_page(i: int) -> void:
	_show_row(stage.starts[clampi(i, 0, page_count() - 1)])


func _scroll_input(event: InputEvent) -> void:
	if not scroll.visible or not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		scroll.value += 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		stage.accept_event()


func _show_row(row: int) -> void:
	first_row = clampi(row, 0, stage.starts[-1])
	page = stage.starts.bsearch(first_row, false) - 1
	stage.show_rows(first_row)
	scroll.set_value_no_signal(first_row)
	_build_page()


func first_index() -> int:
	return first_row * ShelfStage.COLS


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
		view.idle_tint = false     # 稀有度底色铺满格子，由底图画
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


func slot_rect(slot: int) -> Rect2:
	return stage.slot(slot)


## 竖着摆的货待的地方（设计像素），下面留给价签
func cell_rect(slot: int) -> Rect2:
	var rect := slot_rect(slot)
	return Rect2(rect.position + Vector2(15, 12), rect.size - Vector2(30, 88))


## 斜着摆的货待的地方：柄尾往价签两边的空处伸，价签压在上面
func tilt_rect(slot: int) -> Rect2:
	var rect := slot_rect(slot)
	return Rect2(rect.position + Vector2(13, 13), rect.size - Vector2(26, 67))


## 斜着摆的角度，刃朝右上
const TILT := deg_to_rad(42.0)

## 作者 2026-12-25：长柄和单手武器斜着摆，看得更大。外形偏宽的（剁刀、弯刀）斜了反而更小，没有图的只有色块，都竖着
static func tilted(def: ItemDef) -> bool:
	if not def.tags.has(&"weapon") or not weapon_group(def) in [&"pole", &"single"] or def.shape == null:
		return false
	var cells := def.shape.size_rotated(0)
	return cells.y >= cells.x * 2 and ItemPainter.art_id_of(def) != &""


static var _outlines: Dictionary = {}

## 斜过来以后，图上不透明的部分占多大：以货的中心为原点，单位是背包格
static func tilt_outline(def: ItemDef) -> Rect2:
	if _outlines.has(def.id):
		return _outlines[def.id]
	var cells := Vector2(def.shape.size_rotated(0))
	var points := PackedVector2Array()
	var tex := ItemPainter.art_of(def)
	var img := tex.get_image() if tex != null else null
	if img != null:
		if img.is_compressed():
			img.decompress()
		var art := ItemPainter.art_rect(def, 1.0)
		var full := Vector2(img.get_size())
		for y in range(0, img.get_height(), OUTLINE_STEP):
			for x in range(0, img.get_width(), OUTLINE_STEP):
				if img.get_pixel(x, y).a > 0.3:
					points.append(art.position + Vector2(x, y) / full * art.size - cells * 0.5)
	if points.is_empty():
		points = [-cells * 0.5, cells * 0.5, Vector2(cells.x, -cells.y) * 0.5, Vector2(-cells.x, cells.y) * 0.5]
	var box := Rect2(points[0].rotated(TILT), Vector2.ZERO)
	for p in points:
		box = box.expand(p.rotated(TILT))
	_outlines[def.id] = box
	return box

const OUTLINE_STEP := 2


## 把一件货摆进它的格子：只缩小，不超过背包里的原尺寸
func _fit(view: InventoryView, def: ItemDef, slot: int) -> void:
	var lean := tilted(def)
	var design := tilt_rect(slot) if lean else cell_rect(slot)
	var k := stage.scale_factor()
	var box := Rect2(stage.at(design.position), design.size * k)
	var shape := tilt_outline(def) if lean else Rect2(Vector2(view.inventory.size) * -0.5, view.inventory.size)
	view.cell_px = maxf(1.0, minf(InventoryView.CELL, minf(box.size.x / shape.size.x, box.size.y / shape.size.y)))
	view.size = view.get_combined_minimum_size()
	view.pivot_offset = view.size * 0.5
	view.rotation = TILT if lean else 0.0
	view.position = (box.get_center() - shape.get_center() * view.cell_px - view.size * 0.5).round()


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
	if filters.visible:
		filters.size = filters.get_combined_minimum_size()
		filters.position = stage.at(Vector2(40, 78))
		filters.scale = Vector2.ONE * minf(k, 575 * k / maxf(filters.size.x, 1))
	for j in _views.size():
		var price := _prices[j]
		var cell := stage.pocket(j)
		var fit := 1.0
		for _i in 2:     # 货名折成两行会变高：按新高再配一遍
			fit = minf(k, 70.0 * k / price.size.y)
			price.max_w = floorf(cell.size.x * k / fit)
			price.min_w = price.max_w
		price.scale = Vector2.ONE * fit
		_fit(_views[j], _defs[first_index() + j], j)
		price.position = stage.at(Vector2(cell.position.x, cell.end.y)) - Vector2(0, price.size.y * fit)     # 盖满格子底部
	stage.move_child(stage.marks, -1)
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
		_layout.grid = {"cols": COLS, "rows": ROWS, "x": 40, "y": TOP, "w": INNER_WIDTH, "h": INNER_HEIGHT}
		marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marks.draw.connect(_draw_marks)
		add_child(marks)


	## 每个摊都是这么多格（底图画的就是 7 × 3）
	const COLS := 7
	const ROWS := 3
	const INNER_WIDTH := 1020.0
	## 柜子上沿（顶棚和横梁）、底座的高
	const TOP := 160.0
	const BASE := 15.0

	## 柜子里的高，每个摊都一样，切换时不移动横梁和钱牌。两行最高的甲胄放得下，底座落在整屏底边以内（比自己的矩形往下多伸一点）。
	const INNER_HEIGHT := 605.0


	func interior() -> Rect2:
		return Rect2(at(Vector2(40, TOP)), Vector2(INNER_WIDTH, INNER_HEIGHT) * scale_factor())


	func origin() -> Vector2:
		return Vector2(super.origin().x, 0.0)


	## 占格小方块的边长和间距（设计像素）
	const MARK := 5.0
	const MARK_PITCH := 6.0
	const MARK_INK := Color("4a3020")
	const MARK_EDGE := Color("f3e6c8")
	## 稀有度颜色染多深
	const TINT := 0.6

	## 占格形状画在货上面、价签下面
	var marks := Control.new()
	var row_count := 0
	## 每页从第几行开始
	var starts: Array[int] = [0]
	var _defs: Array[ItemDef] = []
	var _first := 0


	func configure(defs: Array[ItemDef]) -> void:
		_defs = defs
		row_count = ceili(float(defs.size()) / COLS)
		starts.assign(range(0, maxi(1, row_count), ROWS))


	func show_rows(first: int) -> void:
		_first = first * COLS
		queue_redraw()
		marks.queue_redraw()


	func slot(slot_index: int) -> Rect2:
		var extent := Vector2(INNER_WIDTH / COLS, INNER_HEIGHT / ROWS)
		return Rect2(Vector2(40, TOP) + Vector2(slot_index % COLS, floori(float(slot_index) / COLS)) * extent, extent)


	## 这一格画出来的框（设计像素），格和格之间露出柜子的木头
	func pocket(slot_index: int) -> Rect2:
		var rect := slot(slot_index)
		return Rect2(rect.position + Vector2(4, 3), rect.size - Vector2(8, 8))


	## 这一格摆的货，空格 → null
	func _good(slot_index: int) -> ItemDef:
		var i := _first + slot_index
		return _defs[i] if i < _defs.size() else null


	## 货缩小以后看不出原来占几格，左上角画出形状
	func _draw_marks() -> void:
		var k := scale_factor()
		for i in COLS * ROWS:
			var def := _good(i)
			if def == null or def.shape == null:
				continue
			var from := at(slot(i).position + Vector2(14, 14))
			for ink in [MARK_EDGE, MARK_INK]:
				for c in def.cells_rotated(0):
					var box := Rect2(from + Vector2(c) * MARK_PITCH * k, Vector2.ONE * MARK * k)
					marks.draw_rect(box.grow(k) if ink == MARK_EDGE else box, ink)


	func _draw() -> void:
		var texture := UiTheme.art_cached(_bg)
		if texture == null:
			return
		var k := scale_factor()
		# 保留顶棚和横梁，柜体和底座独立于商品行数。
		draw_texture_rect_region(texture, Rect2(origin(), Vector2(1100, 140) * k), Rect2(0, 0, 1100, 140))
		var body := interior()
		var start := body.position - Vector2(40, 20) * k
		var h := body.size.y + 20 * k
		draw_texture_rect_region(texture, Rect2(start, Vector2(40 * k, h)), Rect2(0, 140, 40, 580))
		draw_texture_rect_region(texture, Rect2(start + Vector2(body.size.x + 40 * k, 0), Vector2(40 * k, h)), Rect2(1060, 140, 40, 580))
		draw_texture_rect_region(texture, Rect2(start + Vector2(40 * k, 0), Vector2(body.size.x, h)), Rect2(183, 166, 5, 170))
		draw_texture_rect_region(texture, Rect2(start + Vector2(0, h), Vector2(body.size.x + 80 * k, BASE * k)), Rect2(0, 720, 1100, 40))
		for i in COLS * ROWS:
			var rect := pocket(i)
			_draw_pocket(texture, Rect2(at(rect.position), rect.size * k), 40 * k, _good(i))


	## 稀有度颜色乘在整格的纹理上，边框一起染，不留米色边
	func _draw_pocket(texture: Texture2D, box: Rect2, band: float, def: ItemDef) -> void:
		var tint := Color.WHITE.lerp(UiPalette.rarity_color(def.rarity), TINT) if def != null else Color.WHITE
		var upper := Vector2(box.size.x, box.size.y - band)
		draw_texture_rect_region(texture, Rect2(box.position, upper), Rect2(44, 161, 138, 122), tint)
		draw_texture_rect_region(texture, Rect2(box.position + Vector2(0, upper.y), Vector2(upper.x, band)), Rect2(44, 283, 138, 57), tint)
