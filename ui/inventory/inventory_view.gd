## 一个 [GridInventory] 的可视化。
##
## 全部内容在 [method _draw] 里重画，不使用子节点表示物品 —— 这直接落实了
## 架构原则 1.2「从状态完整重建视图」：容器发 changed 就 queue_redraw，
## 不存在需要与真实状态对账的增量视图状态。
##
## 拖拽本身不在这里处理，见 [DragLayer]。本类只负责「告诉外面哪一件被按下了」
## 以及「按要求显示一个落点预览」。
##
## 只画**空间**容器。地上是个列表，见 [StashView]。
class_name InventoryView
extends ContainerView

## 139：格子边长变了（基地屏按宽度放大仓库）
signal cell_px_changed
## 268：勾选模式里单击了一件（勾 / 取消由持有方定）
signal item_picked(view: InventoryView, uid: int)
## BAG-FIELD-01：点了包右上角的记号
signal bag_mark_pressed(view: InventoryView, uid: int)
## MAP06-B：点了一格根须；点到别处发 (−1, −1)。没人接的屏上，点根须就是点它底下的包
signal root_pressed(cell: Vector2i)

## 根须长到几步算老（画深色），点中的那一片描边
var root_old := 6
var root_picked: Array[Vector2i] = []:
	set(v):
		root_picked = v
		queue_redraw()

## 087（作者定）：格子放大
const StarGrid := preload("res://core/run/star_grid.gd")
const StarItems := preload("res://core/inventory/star_items.gd")
const CELL := 60.0

const COLOR_BG := Color("1b1e24")
const COLOR_CELL := Color("272b33")
const COLOR_BLOCKED := Color("14161a")
## 棋盘上尚未被任何包覆盖的格子：明显比空格更暗，一眼看出「这里还不能用」
const COLOR_UNUSABLE := Color("15171c")
const COLOR_BAG_FILL := Color("2f3542")
const COLOR_BAG_EDGE := Color("5d6577")
const COLOR_GRID := Color("343943")
const COLOR_BORDER := Color("4a515e")
const COLOR_TEXT := Color("e6e9ef")
## 201：休眠的信仰道具有图时压到 55 % 灰
const DORMANT_ART := Color(0.55, 0.55, 0.55)
const COLOR_OK := Color(0.35, 0.85, 0.45, 0.35)
const COLOR_BAD := Color(0.9, 0.3, 0.3, 0.35)
## 放得下，但会把别人顶出来。必须和「放不下」区分开 —— 都画成红的，
## 玩家会以为这一下没生效；都画成绿的，东西就会不声不响地被挤走。
const COLOR_DISPLACE := Color(0.95, 0.72, 0.25, 0.38)
## STACK-01：被压住的格
const COLOR_COVERED := Color(0.05, 0.05, 0.08, 0.62)
## 即将被顶出来的那几件，描一圈边，让人看清代价
const COLOR_VICTIM := Color(0.98, 0.62, 0.25)
## 239 → 作者 10-27：拿起时占格不描框，整格铺一层淡的稀有度色（格与格之间不留缝）；包只铺一层更淡的包灰
const FOOTPRINT_INSET := 0.0
const FOOTPRINT_FILL := 0.26
## 拖拽时淡化棋盘上的其他道具，手中道具和包底保持原强度。
const RESIDENT_FILL := FOOTPRINT_FILL * 0.6
const FOOTPRINT_BAG_FILL := 0.12
const FOOTPRINT_IDLE_FILL := 0.45     # 299：平时每格垫的稀有度底色（画在图下面）；作者 12-05 嫌暗分不清，12% → 45%
## 白档（普通）的占格层用带点灰的白 —— 纯白铺在浅色棋盘上看不出来（作者 10-27）
const FOOTPRINT_WHITE := Color("b3afa6")
## 所有棋盘视图都在这一组里（点中一件时整组重画）
const GROUP := &"inventory_views"

## 中文标签需要系统字体，Godot 内置字体不含 CJK 字形。
@export var label_font: Font

var inventory: GridInventory:
	set = set_inventory
## 139：这块视图自己的格子边长（默认 [constant CELL]）。基地屏的仓库按可用宽度放大；拖拽层对着视图算落点时读它
var cell_px: float = CELL:
	set(v):
		if is_equal_approx(cell_px, v):
			return
		cell_px = v
		if inventory != null:
			custom_minimum_size = Vector2(inventory.size) * cell_px
			size = custom_minimum_size
		cell_px_changed.emit()
		queue_redraw()

var _preview_cells: Array[Vector2i] = []
## MARCUS-03：授勋位（军功牌指着的一格）。拖东西经过这块棋盘时描一圈金框；返回 (-1, -1) = 不画。由背包面板按角色和牌接上
var award_slot: Callable
## 拿着要用授勋位的牌没有：有才在军功牌上画箭头。和上面那个一起接
var award_on: Callable
const COLOR_AWARD := Color("e8c46a")
var _preview_origin: Vector2i = Vector2i.ZERO
var _preview_valid: bool = false
var _preview_on: bool = false
## 本次落点会顶掉的物品 uid
var _preview_victims: Array[int] = []
## 合法但有代价：顶人或脱落
var _preview_costly: bool = false
## 193 §4：手上拿着的那件（拖拽中从容器里拿走了）与它现在的朝向 —— 落点预览上照样画它的增益 / 受益 / 装载格
var _held: ItemDef = null
var _held_rot: int = 0

## 棋盘美术（2026-10-19 定稿）：外框美术里已经画好了浅灰内垫，格缝由这里按 `layout.json` 的 `cell_seams` 画（容器屏设）；空 = 照旧
var seams: Dictionary = {}:
	set(v):
		seams = v
		queue_redraw()
## 224（作者 15:19：所有棋盘都显示外框和格线）：没有外框图的棋盘自己画的底 —— 仓库是 [constant GROUND_WAREHOUSE]（棕底、浅格线在道具下面、外圈深色细边）；空 = 默认的深底格
var ground: Dictionary = {}:
	set(v):
		ground = v
		queue_redraw()

## 224：仓库的底（UI替换美术 `art/ui/result/out/layout.json` 的 boards.warehouse）
const GROUND_WAREHOUSE := {
	"ground": "#543c2a",
	"edge": {"color": "#2e2219", "width": 4.0, "radius": 6},
	"lines": [
		{"color": "#1a0e06", "alpha": 0.3, "width": 1.0, "offset": [1, 1]},
		{"color": "#f3e2c4", "alpha": 0.38, "width": 1.2, "offset": [0, 0]},
	],
	"trim": 2.0,
}

## 是否画邻接标记格。战利品、商店货架这类地方不参战，画了只是噪音。
@export var show_adjacency: bool = true
## 085：物品右上角的小记号（uid → 文字），比如配了对等着合成的「合」。持有方设，改了 queue_redraw
var badges: Dictionary = {}
## CHEST-01：每件多重（uid → 数），右上角一枚数字牌。秤盘箱那一屏给；空 = 不画
var weights: Dictionary = {}:
	set(v):
		if v != weights:
			weights = v
			queue_redraw()
## CHEST-01：这块棋盘上摆的是替身时，悬浮窗照哪一件写（`func(uid: int) -> ItemInstance`）、那一件在哪块棋盘上
var tip_item: Callable = Callable()
var tip_board: GridInventory = null
## STAGGER-01：调过第一次的那几件，下沿写它第几秒动（uid → 字）
## TECH-NEW-01【活结】：这一场先放地上的那件（没有 = −1）
var aside_uid := -1:
	set(v):
		if v != aside_uid:
			aside_uid = v
			queue_redraw()

var first_marks: Dictionary = {}:
	set(v):
		if v != first_marks:
			first_marks = v
			queue_redraw()
## 集市（作者 2026-12-05）：追踪的科技还缺的材料（道具 id → true），左上角画追踪标记
var tracked_ids: Dictionary = {}
## 281：先不画的物品（uid → true）—— 寂灭的黑洞动画自己画那件，演完再交回来。持有方设，改了 queue_redraw
var veiled: Dictionary = {}
## 264 §六：筛选（`func(item: ItemInstance) -> bool`）—— 给了就把不匹配的压灰（不挪位）；不给 = 都不压。持有方设，改了 queue_redraw
var dim_filter: Callable = Callable()
## 局内界面布局方案 §6：查看方式 —— 普通（[constant VIEW_NORMAL]）/ 联动（[constant VIEW_LINKS]：所有道具之间真正点亮了的增益 / 受益 / 装载格，
## 判据和平时停在一件上看的那套一样；没连上的压灰）/ 侵蚀（[constant VIEW_EROSION]：侵蚀了的写「侵蚀 n/满」，其余压灰；作者 11-30：原「风险」改名，不参战只在普通里压灰写字，
## 签只在本局有道具侵蚀时出现 [method ItemErosion.in_play]）。
## 只改画法，不动道具、不改规则。持有方设
const VIEW_NORMAL := &""
const VIEW_LINKS := &"links"
## GARDENER-03：手上那件试着放下去时用的编号；围住的道具描边的颜色
const HELD_UID := -3
const FENCED := Color("f0dca0")
const VIEW_EROSION := &"erosion"
var view_mode: StringName = VIEW_NORMAL:
	set(v):
		view_mode = v
		queue_redraw()
## 268：快速出售的勾选模式 —— 左键单击发 [signal item_picked]、不抓（不拖）、双击不发；勾了的（[member selected]，uid → true）左下角画金勾
var select_mode := false
## AREA-04：叠在另一块棋盘上面的那块 —— 只有压着东西的格子接鼠标，空格让给下面那块
var over_other := false
var _hover_cell := Vector2i(-1, -1)     # 274：鼠标停的格（出了棋盘 = -1）
const BAG_OUTLINE_WIDTH := 3.0
var selected: Dictionary = {}
const FILTERED_ART := Color(0.4, 0.4, 0.4, 0.55)
## §6 侵蚀：快毁了的那行字
const EROSION_COLOR := Color("e0574f")
const EROSION_PX := 15
const EROSION_PLATE := Color(0.08, 0.07, 0.06, 0.82)
const EROSION_PLATE_INK := Color("e8dcc4")
## 314：拿起一件时能和它合成的那几件（uid → true，拖拽层设）：身上画一枚小锤；[member fuse_hot] 那件（确认窗开着时被压的那件）画亮的
var fuse_marks: Dictionary = {}:
	set(v):
		fuse_marks = v
		queue_redraw()
## 大地之神【玉石俱焚】：这一场开打会被消耗的那件（-1 = 没有）：描红框、贴「消耗」牌
var doom_uid := -1:
	set(v):
		if doom_uid != v:
			doom_uid = v
			queue_redraw()
## CURSE-01：打完这一场饿匣子会吃的那件（-1 = 没有）
var meal_uid := -1:
	set(v):
		if meal_uid != v:
			meal_uid = v
			queue_redraw()
const DOOM_COLOR := Color("e0574f")
## MAP06-D 合抱老树：第一下会缠住的那把武器（-1 = 没有）：描绿框、贴「枝条」牌
var snare_uid := -1:
	set(v):
		if snare_uid != v:
			snare_uid = v
			queue_redraw()
## 牌上写什么：老树是「枝条」，下套子的是「套住」（HUNTER-03）
var snare_key := "snare.mark"
const SNARE_COLOR := Color("7fae4a")
## HOUR-BOSS-03：每件武器头两圈各出手几次，uid → [次数…]（[method MissingHour.preview]）；空 = 不写
var foe_counts: Dictionary = {}:
	set(v):
		if foe_counts != v:
			foe_counts = v
			queue_redraw()
## TERRAIN-01：这一场的地形（[TerrainMark]）；空 = 平地
var terrain: Dictionary = {}:
	set(v):
		if terrain != v:
			terrain = v
			queue_redraw()
## MAP07-D：对手会砸哪一列、淹哪几行（[FoeZone]，认敌人的那一手）；空 = 不画。[member foe_low] = 这块棋盘是船往哪边歪的样子
var foe_hits: Array[int] = []:     ## FOE-READ-01：对手头一下会碰到我的哪几件，描边挂图标
	set(v):
		if foe_hits != v:
			foe_hits = v
			queue_redraw()
var foe_hit_kind: StringName = &""
var foe_zone: StringName = &"":
	set(v):
		if foe_zone != v:
			foe_zone = v
			queue_redraw()
## MINE-BOSS-03：监工几秒一镐（定点），灯路上的秒数按它算
var foe_swing := 0:
	set(v):
		if foe_swing != v:
			foe_swing = v
			queue_redraw()
var foe_low := BoardSlide.FLAT:
	set(v):
		if foe_low != v:
			foe_low = v
			queue_redraw()
## 419（大地之神【天地】，作者 11-30：道具图上盖一层遮罩）：uid → 大地 / 穹顶 / 支柱；空 = 不画（没奉大地之神）
var earth_roles: Dictionary = {}:
	set(v):
		if earth_roles != v:
			earth_roles = v
			queue_redraw()
## 419：基石（uid → 悬浮窗里那行加成）；遮罩换砌石纹
var earth_stones: Dictionary = {}:
	set(v):
		if earth_stones != v:
			earth_stones = v
			queue_redraw()
## 报告 428 第 3 条（作者 12-03 选 A）：容器里已经亮出来、拾取后能和背包里某件合成的（uid → 悬浮窗那一行「拾取后可与 X 合成」）：
## 右上角一枚淡色小锤（容器屏设；首次合成教学照旧等真拾取了才说）
var pickup_fuse: Dictionary = {}:
	set(v):
		if pickup_fuse != v:
			pickup_fuse = v
			queue_redraw()
const PICKUP_FUSE_ALPHA := 0.55
const PICKUP_FUSE_SIDE := 0.36
var fuse_hot := -1:
	set(v):
		fuse_hot = v
		queue_redraw()
## 279 小锤徽（UI设计 A 铜徽）：图 bag/fuse_badge[_hover][_2x]。314 起当「能合」标记（作者 11-12 选 A：正中大徽）：边长 = 格宽 × 0.66（最小 32），静止；亮的放大 1.12
const FUSE_ART := "bag/fuse_badge"
const FUSE_SIDE := 0.66
const FUSE_MIN := 32.0
const FUSE_HOT_SCALE := 1.12
## GARDENER-04：停在菌灵悬浮窗里写着某一件的那一行时，把给它的那一件描一圈（uid；-1 = 不画）
const SPORE_HOT_COLOR := Color("f4d47c")
var spore_hot := -1:
	set(v):
		if spore_hot != v:
			spore_hot = v
			queue_redraw()


## 314：在 [param box]（那件的外框，本地像素）正中画一枚小锤
static func draw_fuse_mark(ci: CanvasItem, box: Rect2, cell: float, hot: bool) -> void:
	var side := maxf(FUSE_MIN, cell * FUSE_SIDE) * (FUSE_HOT_SCALE if hot else 1.0)
	var tex := UiTheme.art_cached(FUSE_ART + ("_hover" if hot else "") + ("_2x" if side > 48.0 else ""))
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(box.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)


## 作者 10-21：只有最后点中的那件画增益槽 / 受益槽 / 装载槽（不点就都不画）；所有棋盘共用这一件
static var focused: ItemInstance = null
## MAP07-A：这块画的是另一块棋盘的副本（滑过以后的摆法）—— 点中的那件按 uid 认
var mirrors_focus := false


## 点中一件（null = 都不点）：开着的棋盘都重画
static func set_focused(item: ItemInstance, tree: SceneTree) -> void:
	if focused == item:
		return
	focused = item
	if tree != null:
		tree.call_group(GROUP, "queue_redraw")


## 建一块 [param inv] 的视图：[param adjacency] = 画不画邻接标记格（战利品、商店货架这类地方不参战，默认不画）
static func make(inv: GridInventory, font: Font, adjacency: bool = false) -> InventoryView:
	var v := InventoryView.new()
	v.label_font = font
	v.inventory = inv
	v.show_adjacency = adjacency
	return v


var _bag_layer := preload("res://ui/inventory/bag_layer.gd").new()


func _init() -> void:
	add_to_group(GROUP)
	add_to_group(ItemFavorites.GROUP)     # 265：收藏一变就重画角标
	mouse_exited.connect(_on_mouse_exited)


func _on_mouse_exited() -> void:
	var had := hovered_bag_uid() != GridInventory.EMPTY_UID
	_hover_cell = Vector2i(-1, -1)
	if had:
		queue_redraw()


func container() -> ItemContainer:
	return inventory


func set_inventory(inv: GridInventory) -> void:
	if inventory == inv:
		return
	if inventory != null and inventory.changed.is_connected(_on_inventory_changed):
		inventory.changed.disconnect(_on_inventory_changed)
	inventory = inv
	selection = {}     # 402：换了一块（仓库翻页）= 选中作废
	if inventory != null:
		inventory.changed.connect(_on_inventory_changed)
		custom_minimum_size = Vector2(inventory.size) * cell_px
		size = custom_minimum_size
	queue_redraw()


## 110：容器变了就重画；格子长了（仓库扩建 `grow_rows`）视图跟着变高
func _on_inventory_changed() -> void:
	if not selection.is_empty():
		for uid in selection.keys():
			if not inventory.has_item(int(uid)):
				selection.erase(uid)     # 402：拿走了的不再算选中（整组放下时拖拽层再交回来）
	var want := Vector2(inventory.size) * cell_px
	if custom_minimum_size != want:
		custom_minimum_size = want
		size = want
	queue_redraw()


#region 占格（239）
## 239：拖拽中（拖拽层按组开关，没登记到拖拽层的棋盘也算）每件道具的占格逐格描出来
var footprints := false
## 299：平时铺稀有度淡底；集市货格（格子透明）关掉
var idle_tint := true


func set_footprints(on: bool) -> void:
	if footprints == on:
		return
	footprints = on
	queue_redraw()


## 239：占格逐格的小方框（向内缩 [constant FOOTPRINT_INSET]），棋盘与拖拽残影共用
static func footprint_cells(cells: Array[Vector2i], anchor: Vector2, px: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c in cells:
		out.append(Rect2(anchor + Vector2(c) * px + Vector2.ONE * FOOTPRINT_INSET, Vector2.ONE * (px - 2.0 * FOOTPRINT_INSET)))
	return out


## 239：包铺更淡的包灰（作者 10-27，原来只描灰框；内容物压在上面要看得见）
static func footprint_hollow(def: ItemDef) -> bool:
	return def != null and def.is_bag and not def.has_faith()


## 占格层的颜色：稀有度色，白档换成偏灰的白
static func footprint_color(def: ItemDef, rarity: int = -1) -> Color:
	var c := ItemPainter.rarity_color(def, rarity)
	return FOOTPRINT_WHITE if c == ItemPainter.RARITY_COLORS[0] else c


## 239：铺一件的占格 —— 每格铺满一层淡的稀有度色，不描框；[param hollow] 为真（包）铺更淡的包灰
static func draw_footprint(ci: CanvasItem, def: ItemDef, cells: Array[Vector2i], anchor: Vector2, px: float, hollow: bool, rarity: int = -1, fill: float = FOOTPRINT_FILL) -> void:
	var tone := Color(COLOR_BAG_EDGE, FOOTPRINT_BAG_FILL) if hollow else Color(footprint_color(def, rarity), fill)
	for r in footprint_cells(cells, anchor, px):
		ci.draw_rect(r, tone, true)


## 299：一件道具平时的淡底颜色；包不铺（透明）
static func idle_tone(def: ItemDef, rarity: int = -1) -> Color:
	if def == null or def.is_bag:
		return Color(0, 0, 0, 0)
	return Color(footprint_color(def, rarity), FOOTPRINT_IDLE_FILL)


## MAP06-E：点过【留着】的格子，扎一道红绳
var root_kept: Array[Vector2i] = []:
	set(v):
		root_kept = v
		queue_redraw()
const ROOT_TIE := Color("c8452f")
const ROOT_YOUNG := Color("9aa860")
const ROOT_OLD := Color("4b2f1c")
const ROOT_BED := Color(0.13, 0.1, 0.06, 0.42)


## MAP06-B：根须。一格里几根弯的，和旁边那格的根须连上；新的浅绿，老的深褐更粗
func _draw_roots() -> void:
	for c in inventory.root_cells():
		var old := inventory.root_age(c) >= root_old
		var col := ROOT_OLD if old else ROOT_YOUNG
		var w := cell_px * (0.11 if old else 0.075)
		var o := cell_origin_px(c)
		var mid := o + Vector2.ONE * cell_px * 0.5
		draw_rect(Rect2(o, Vector2.ONE * cell_px).grow(-1.0), ROOT_BED, true)
		var bend := 1.0 if (c.x + c.y) % 2 == 0 else -1.0
		for i in 4:
			var d: Vector2 = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][i]
			var joined := inventory.root_age(c + Vector2i(d)) >= 0
			_draw_root_arm(mid, d, cell_px * (0.5 if joined else 0.36), bend, col, w if joined else w * 0.7)
		for i in 4:
			var d := Vector2.RIGHT.rotated(PI * 0.25 + PI * 0.5 * i)
			_draw_root_arm(mid, d, cell_px * 0.42, -bend, col.darkened(0.12), w * 0.5)
		draw_circle(mid, w * 0.85, col)
		if root_kept.has(c):
			draw_arc(mid, cell_px * 0.17, 0.0, TAU, 20, ROOT_TIE, cell_px * 0.07, true)
			for k: float in [-1.0, 1.0]:
				draw_line(mid + Vector2(0, cell_px * 0.17), mid + Vector2(k * cell_px * 0.13, cell_px * 0.36), ROOT_TIE, cell_px * 0.06, true)
	for c in root_picked:
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if root_picked.has(c + d):
				continue
			var a := cell_origin_px(c) + Vector2(maxi(d.x, 0), maxi(d.y, 0)) * cell_px
			draw_line(a, a + Vector2(absi(d.y), absi(d.x)) * cell_px, COLOR_AWARD, 3.0)


func _draw_root_arm(from: Vector2, dir: Vector2, length: float, bend: float, col: Color, w: float) -> void:
	var side := dir.orthogonal() * bend * length * 0.22
	draw_polyline(PackedVector2Array([from, from + dir * length * 0.35 + side, from + dir * length * 0.7 - side * 0.5, from + dir * length]), col, w, true)


## 299：平时的淡底：每件道具（不含包）逐格铺 [constant FOOTPRINT_IDLE_FILL] 的稀有度色
func _draw_idle_tints() -> void:
	for inst in inventory.items():
		var item := inst as ItemInstance
		if inventory.acts_as_bag(item.def) or veiled.has(item.uid):
			continue
		var tone := idle_tone(item.def, item.rarity())
		if tone.a <= 0.0:
			continue
		for r in footprint_cells(item.cells(), cell_origin_px(item.origin), cell_px):
			draw_rect(r, tone, true)


## Bag stitching is independent of the board's own seams and drop highlights.
enum BagGrid { OFF, ALWAYS, DRAG }
var bag_grid: BagGrid = BagGrid.DRAG:
	set(value):
		bag_grid = value
		queue_redraw()


func _draw_bag_stitches() -> void:
	var scale_px := float(cell_px) / 60.0
	var weight := maxf(1.0, scale_px)
	var alpha := 0.21 if bag_grid == BagGrid.ALWAYS else 0.42
	var thread := Color(0.99, 0.88, 0.67, alpha)
	var recess := Color(0.12, 0.06, 0.035, alpha)
	for bag in inventory.bags():
		for offset in bag.cells():
			var cell: Vector2i = bag.origin + offset
			for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				if inventory.bag_at(cell + side) != bag.uid:
					continue
				var next := cell_origin_px(cell + side)
				var along := Vector2(side.y, side.x)
				var start := next + along * (4.0 * scale_px)
				var end := next + along * (cell_px - 4.0 * scale_px)
				var shift := Vector2(side) * weight * 0.5
				draw_dashed_line(start - shift, end - shift, recess, weight, 4.0 * scale_px)
				draw_dashed_line(start + shift, end + shift, thread, weight, 4.0 * scale_px)


func _draw_footprints() -> void:
	for bag in inventory.bags():
		var b := bag as ItemInstance
		draw_footprint(self, b.def, b.cells(), cell_origin_px(b.origin), cell_px, true)
	for inst in inventory.items():
		var item := inst as ItemInstance
		if inventory.acts_as_bag(item.def):
			continue
		draw_footprint(self, item.def, item.cells(), cell_origin_px(item.origin), cell_px, footprint_hollow(item.def), item.rarity(), RESIDENT_FILL)
#endregion


#region 框选（402）
## 402（作者 11-27）：按住左键从**空格**拖出一个框，框到的道具（压到一格就算）都选中；按在选中的一件上拖 = 整组一起走（[DragLayer]）。
## 登记到拖拽层才开（[method DragLayer.register_view] 打开，撤登记关上）—— 没人接的棋盘（战前的敌人棋盘、货架）不框
var box_select := false
## 选中的那几件（uid → true）。不是勾选模式的 [member selected]（那是快速出售的勾）
var selection: Dictionary = {}
## 框的起点（本控件内像素）；x < 0 = 没在框
var _box_from := Vector2(-1.0, -1.0)
var _box_to := Vector2.ZERO
## 拖出了 [constant BOX_START_PX] 才算框（否则就是点了一下空格：取消选中）
var _box_live := false
const BOX_START_PX := 6.0
const SELECTION_WIDTH := 3.0
const COLOR_SELECTION := Color("e8c46a")
const COLOR_BOX_FILL := Color(0.91, 0.77, 0.42, 0.12)
const COLOR_BOX_EDGE := Color(0.91, 0.77, 0.42, 0.85)


## 这件能不能被框进来：包不框（包带着内容物，走自己那套）、扎根 / 随身之物不框（本来就拿不起来 / 离不开棋盘）
static func box_selectable(inv: GridInventory, inst: ItemInstance) -> bool:
	if inv == null or inst == null or inst.def == null:
		return false
	return not inv.acts_as_bag(inst.def) and not inv.keeps(inst.uid)


## 像素框（本控件内，两角随意）压到的格子范围（夹在棋盘里）；压不到任何格 = 空
func box_cells(a: Vector2, b: Vector2) -> Rect2i:
	if inventory == null:
		return Rect2i()
	var lo := cell_at_local(Vector2(minf(a.x, b.x), minf(a.y, b.y)))
	var hi := cell_at_local(Vector2(maxf(a.x, b.x), maxf(a.y, b.y)))
	lo = Vector2i(maxi(lo.x, 0), maxi(lo.y, 0))
	hi = Vector2i(mini(hi.x, inventory.size.x - 1), mini(hi.y, inventory.size.y - 1))
	if hi.x < lo.x or hi.y < lo.y:
		return Rect2i()
	return Rect2i(lo, hi - lo + Vector2i.ONE)


## 框 [param a]–[param b] 框到的道具（任一格压进框里就算），按 uid 排好
func items_in_box(a: Vector2, b: Vector2) -> Array[int]:
	var out: Array[int] = []
	var r := box_cells(a, b)
	if r.size == Vector2i.ZERO:
		return out
	for raw in inventory.items():
		var inst := raw as ItemInstance
		if not box_selectable(inventory, inst):
			continue
		for c in inst.cells():
			if r.has_point(inst.origin + c):
				out.append(inst.uid)
				break
	out.sort()
	return out


## 框完：选中框到的那几件（替换原来的选中）。勾选模式（268 快速出售）下改成把没勾的都勾上
func select_box(a: Vector2, b: Vector2) -> void:
	var got := items_in_box(a, b)
	if select_mode:
		for uid in got:
			if not selected.has(uid):
				item_picked.emit(self, uid)
		return
	set_selection(got)


func clear_selection() -> void:
	if selection.is_empty():
		return
	selection = {}
	queue_redraw()


## 拖拽层整组放下后把选中交给这块棋盘（选中跟着道具走，可以接着再挪）
func set_selection(uids: Array) -> void:
	selection = {}
	for uid in uids:
		selection[int(uid)] = true
	queue_redraw()


## 还在这块棋盘上、还能框的选中件（按 uid 排好）
func selected_uids() -> Array[int]:
	var out: Array[int] = []
	if inventory == null:
		return out
	for uid in selection:
		if box_selectable(inventory, inventory.get_item(int(uid))):
			out.append(int(uid))
	out.sort()
	return out


## 按在 [param uid] 上要整组走的那几件：它是选中的、且选中的还有别的 = 整组；否则空（单件照旧）
func group_for(uid: int) -> Array[int]:
	var none: Array[int] = []
	if not selection.has(uid):
		return none
	var got := selected_uids()
	return got if got.size() >= 2 and got.has(uid) else none


## 402 第 80 条：按着框选键（默认 Shift）时，包的空处（没有道具、只有包）也能起框；平时那里是拿起整个包
func box_starts_at(c: Vector2i, held_key: bool) -> bool:
	if inventory == null or not held_key or not inventory.in_bounds(c):
		return false
	return inventory.cell_uid(c) == GridInventory.EMPTY_UID and inventory.bag_at(c) != GridInventory.EMPTY_UID


func is_boxing() -> bool:
	return _box_from.x >= 0.0 and _box_live


func box_press(p: Vector2) -> void:
	_box_from = p
	_box_to = p
	_box_live = false


func box_motion(p: Vector2) -> void:
	_box_to = p
	if not _box_live and _box_from.distance_to(p) >= BOX_START_PX:
		_box_live = true
	if _box_live:
		queue_redraw()


func box_release(p: Vector2) -> void:
	_box_to = p
	if _box_live:
		select_box(_box_from, _box_to)
	elif not select_mode:
		clear_selection()     # 点了一下空格 = 取消选中
	_box_from = Vector2(-1.0, -1.0)
	_box_live = false
	queue_redraw()


## 409 第 3 条：撤掉正在框的框 —— 原来的选中不变，之后左键松开也不算「点了空格」
func box_cancel() -> void:
	if _box_from.x < 0.0:
		return
	_box_from = Vector2(-1.0, -1.0)
	_box_live = false
	queue_redraw()


## 选中的那几件沿占格外缘描一圈金边；正在框时画框
func _draw_selection() -> void:
	for uid in selection:
		var inst := inventory.get_item(int(uid))
		if inst == null:
			continue
		var mine := {}
		for c in inst.cells():
			mine[inst.origin + c] = true
		for cell: Vector2i in mine:
			var o := cell_origin_px(cell)
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if mine.has(cell + d):
					continue
				var a := o + Vector2(maxi(d.x, 0), maxi(d.y, 0)) * cell_px
				var b := a + Vector2(absi(d.y), absi(d.x)) * cell_px
				draw_line(a, b, COLOR_SELECTION, SELECTION_WIDTH)
	if is_boxing():
		var r := Rect2(_box_from, Vector2.ZERO).expand(_box_to)
		draw_rect(r, COLOR_BOX_FILL, true)
		draw_rect(r, COLOR_BOX_EDGE, false, 2.0)
#endregion


#region 坐标换算
## 本控件内的像素坐标 → 格坐标。可能越界，调用方自行判断。
func cell_at_local(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / cell_px), floori(p.y / cell_px))


## 全局像素坐标 → 格坐标。按完整变换换算（棋盘在缩放的面板里也对，QA-Trial-Viewport P2）；不缩放时等于减去 global_position
func cell_at_global(p: Vector2) -> Vector2i:
	return cell_at_local(get_global_transform().affine_inverse() * p)


## 作者 10-26：一件占的格子的外框（本控件内像素）—— 悬浮窗贴着它摆；不在这块棋盘上 = 空
func item_rect(uid: int) -> Rect2:
	var inst: ItemInstance = inventory.get_item(uid) if inventory != null else null
	if inst == null:
		return Rect2()
	var cells := inst.cells()
	if cells.is_empty():
		return Rect2()
	var lo: Vector2i = cells[0]
	var hi: Vector2i = cells[0]
	for c in cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	return Rect2(cell_origin_px(inst.origin + lo), Vector2(hi - lo + Vector2i.ONE) * cell_px)     # cells() 是相对落点的


## 格坐标 → 本控件内的像素坐标（该格左上角）。
func cell_origin_px(c: Vector2i) -> Vector2:
	return Vector2(c) * cell_px
#endregion


#region 落点预览
## [param costly] 为真表示落点合法但有代价（会顶掉别人、会有内容物脱落），画成黄的。
## 被顶的那几件另由 [param victims] 描边；脱落的东西不在本容器里，由拖拽残影自己标。
func set_preview(
	cells: Array[Vector2i], origin: Vector2i, valid: bool,
	victims: Array[int] = [], costly: bool = false
) -> void:
	_preview_cells = cells
	_preview_origin = origin
	_preview_valid = valid
	_preview_victims = victims
	_preview_costly = costly or not victims.is_empty()
	_preview_on = true
	queue_redraw()


## 193 §4：落点预览带上手上这件（[DragLayer] 每次刷新预览时给）；null = 不画它的格位
func set_held(def: ItemDef, rot: int) -> void:
	_held = def
	_held_rot = rot
	queue_redraw()


const WEAPON_ONLY: Array[StringName] = [&"weapon"]


## 193 §4：一件道具在 [param rot] 朝向下的格位标记（相对它的锚点，和 [method ItemInstance.absolute_cells] 同一套旋转）：
## `[[格, 种类, 过滤, 全要过滤]]`，种类 grant / receive / load。拖拽层在棋盘外也按它画
static func marker_offsets(def: ItemDef, rot: int) -> Array:
	var out := []
	if def == null or def.shape == null:
		return out
	if FlaskToss.follows(def):     # FLASK-01：指着的那格
		for o in ItemSide.cells(def, rot):
			out.append([o, "receive", WEAPON_ONLY, [] as Array[StringName]])
	if def.adjacency == null:
		return out
	var p := def.adjacency
	if p.has_grant():
		for o in p.grant_cells:
			out.append([def.shape.transform_point(o, rot), "grant", p.grant_filter, p.grant_filter_all])
	if p.has_receive():
		for o in p.receive_cells:
			out.append([def.shape.transform_point(o, rot), "receive", p.receive_filter, [] as Array[StringName]])
	if p.has_load():
		for o in p.load_cells:
			out.append([def.shape.transform_point(o, rot), "load", p.load_tags(), [] as Array[StringName]])
	return out


## 193 §4：这一帧落点预览上会画的手上这件的格位 `[[格, 种类, 点亮]]` —— 点亮按现在棋盘上的邻居算，放手前就看得见谁会亮
func preview_markers() -> Array:
	var out := []
	if not _preview_on or _held == null or inventory == null or inventory.acts_as_bag(_held):
		return out
	for m in marker_offsets(_held, _held_rot):
		var cell: Vector2i = _preview_origin + (m[0] as Vector2i)
		if inventory.in_bounds(cell):
			out.append([cell, String(m[1]), _cell_lit(-1, cell, m[2], m[3])])
	for link: Array in bridge_marks(_held, _held_rot, _preview_origin):     # UNIQUE-01：放下去会因搭桥镜新连上的
		out.append([link[0], link[1], true])
	return out


## 157：现在画着的落点预览是不是能放（拖拽层按它切光标）
func preview_ok() -> bool:
	return _preview_on and _preview_valid


## 这件要不要画箭头（[ItemSide]）：军功牌只在用得上授勋位时画
func shows_side(def: ItemDef) -> bool:
	if def == null or def.id == MarcusAward.PHALERA:
		return def != null and award_on.is_valid() and bool(award_on.call())
	return ItemSide.base(def) != Vector2i.ZERO


## MARCUS-03：现在要描的授勋位；没接或不该画 = (-1, -1)
func award_cell() -> Vector2i:
	if not award_slot.is_valid() or inventory == null:
		return Vector2i(-1, -1)
	var c: Vector2i = award_slot.call()
	return c if inventory.in_bounds(c) else Vector2i(-1, -1)


func clear_preview() -> void:
	if not _preview_on:
		return
	_preview_on = false
	_preview_cells = []
	_preview_victims = []
	_preview_costly = false
	_held = null
	queue_redraw()
#endregion


## 274：按住 Ctrl（mac 上 Cmd）点包里的道具 = 点这个包。284 §3.5：键走动作 `whole_bag`
static func whole_bag_key() -> bool:
	return InputKeys.held(InputKeys.WHOLE_BAG)


## 这一格点下去点的是哪件：先普通物品，包的空白处才是包本身；[param whole_bag] = 按着 Ctrl，包里的格一律算包。
## 勾选模式不受 Ctrl 影响
func uid_at_cell(c: Vector2i, whole_bag := false) -> int:
	if inventory == null:
		return GridInventory.EMPTY_UID
	var bag := inventory.bag_at(c)
	if whole_bag and not select_mode and bag != GridInventory.EMPTY_UID:
		return bag
	var uid := inventory.cell_uid(c)
	return uid if uid > GridInventory.EMPTY_UID else bag     # 根须也不是道具：算它底下的包


## 满载时也可从道具所在格查看下方的包，Ctrl 仍只影响整包操作与描边。
func hovered_bag_uid() -> int:
	return inventory.bag_at(_hover_cell) if inventory != null else GridInventory.EMPTY_UID


## 274：鼠标停在哪个包上（按着 Ctrl 时描它的边）
func _hover_bag() -> int:
	if inventory == null or _hover_cell.x < 0 or select_mode or not whole_bag_key():
		return GridInventory.EMPTY_UID
	return hovered_bag_uid()


func _input(event: InputEvent) -> void:
	if _hover_cell.x < 0:
		return
	var k := event as InputEventKey
	if k != null and not k.echo and InputKeys.is_key_of(k, InputKeys.WHOLE_BAG):
		queue_redraw()


func _has_point(p: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(p) and (not over_other or uid_at_cell(cell_at_local(p)) != GridInventory.EMPTY_UID)


func _gui_input(event: InputEvent) -> void:
	if inventory == null:
		return
	if event is InputEventMouseMotion:
		if _box_from.x >= 0.0 and not ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT):
			box_cancel()     # 402 补：左键早松了、松开那一下没到这里（被别处吃掉）—— 框作废，不跟着鼠标走
		if _box_from.x >= 0.0:
			box_motion((event as InputEventMouseMotion).position)     # 402：框着
			accept_event()
		var hc := cell_at_local((event as InputEventMouseMotion).position)
		if hc != _hover_cell:
			var before := hovered_bag_uid()
			_hover_cell = hc
			if hovered_bag_uid() != before:
				queue_redraw()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if _box_from.x >= 0.0 and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			box_release(mb.position)     # 402：框完
			accept_event()
			return
		if _box_from.x >= 0.0 and mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			box_cancel()     # 409 第 3 条：框着时右键 = 撤掉这个框
			accept_event()
			return
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not mb.double_click and _bag_mark_at(mb.position) != GridInventory.EMPTY_UID:
			bag_mark_pressed.emit(self, _bag_mark_at(mb.position))
			accept_event()
			return
		if mb.pressed and mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			var c := cell_at_local(mb.position)
			if mb.button_index == MOUSE_BUTTON_LEFT and not root_pressed.get_connections().is_empty():
				var on_root := inventory.root_age(c) >= 0 and not InputKeys.held_with(mb, InputKeys.WHOLE_BAG)
				root_pressed.emit(c if on_root else Vector2i(-1, -1))
				if on_root:
					accept_event()
					return
			var uid := uid_at_cell(c, InputKeys.held_with(mb, InputKeys.WHOLE_BAG))
			if box_select and mb.button_index == MOUSE_BUTTON_LEFT and not mb.double_click and box_starts_at(c, InputKeys.held_with(mb, InputKeys.BOX_SELECT)):
				box_press(mb.position)     # 402 第 80 条：按住 Shift 从包的空处起拖也是框选
				accept_event()
				return
			if uid == GridInventory.EMPTY_UID and mb.button_index == MOUSE_BUTTON_LEFT:
				set_focused(null, get_tree() if is_inside_tree() else null)     # 点空处：槽位都收起
				if box_select and not mb.double_click:
					box_press(mb.position)     # 402：从空格起拖 = 框选（松手时没拖开 = 取消选中）
					accept_event()
			elif mb.button_index == MOUSE_BUTTON_LEFT and not select_mode and not selection.has(uid):
				clear_selection()     # 402：按在没选中的一件上 = 单件照旧，选中作废
			if uid != GridInventory.EMPTY_UID:
				# 099：右键按在一件上 = 这一屏自己决定做什么（棋盘：信物奉为主信仰）。
				# 拖拽中的右键是「取消」，那一下已经被 [DragLayer] 吃掉，走不到这里
				if mb.button_index == MOUSE_BUTTON_RIGHT:
					item_context.emit(self, uid)
				elif select_mode:
					if not mb.double_click:     # 双击的第二下不算（不然一勾一取消）
						item_picked.emit(self, uid)
				elif mb.double_click:
					item_double_clicked.emit(self, uid)     # 084：双击 = 快速置入，不再抓
				else:
					set_focused(inventory.get_item(uid), get_tree() if is_inside_tree() else null)
					grab_requested.emit(self, uid, mb.position)
				accept_event()


## 这件要不要画名字。[LootView] 覆盖：没亮的不画（087）
func _label_visible(_item: ItemInstance) -> bool:
	return true


func _draw() -> void:
	_previous_slots = _slots
	_slots = {}
	_marker_anchor = focused.origin if focused != null else Vector2i.ZERO
	_marker_def = focused.def if focused != null else null
	_marker_rot = focused.rotation if focused != null else 0
	_draw_inventory()
	for stale: SlotMarker in _previous_slots.values():
		stale.stop()
	_previous_slots.clear()


func _draw_inventory() -> void:
	_bag_layer.clear()
	if inventory == null:
		return
	var grid_px := Vector2(inventory.size) * cell_px

	# 224 补充三（作者 15:19）：格线常开（187 的设置删了）—— 有外框图的画格缝，有底样式的画底，否则深底格
	var framed := not seams.is_empty()
	var grounded := not framed and not ground.is_empty()
	if inventory.requires_bag:
		_bag_layer.lining(self, inventory, cell_px, float(seams.get("pad_margin", 0.0)))
	elif framed:
		_draw_seams(grid_px)     # 棋盘美术：内垫在外框图里，这里只画格缝
	elif grounded:
		_draw_ground(grid_px)
	else:
		draw_rect(Rect2(Vector2.ZERO, grid_px), COLOR_BG, true)
		_draw_grid(grid_px)

	var font := label_font if label_font != null else get_theme_default_font()

	# 包体：作为底层区域先画，物品压在上面。
	# 用统一的灰调而不是物品配色 —— 包是承载物，抢了内容物的视觉就本末倒置了
	for bag in inventory.bags():
		var b := bag as ItemInstance
		var bag_cells := b.cells()
		var bag_anchor := cell_origin_px(b.origin)
		if inventory.requires_bag and _bag_layer.bag(self, b, bag_anchor, cell_px):
			continue
		if ItemPainter.draw_art(self, b.def, b.rotation, bag_anchor, cell_px, Color.WHITE, Transform2D.IDENTITY, ItemPainter.variant_of(b)):
			continue     # 201：包有图就画图（包也是道具），内容物照样压在上面
		ItemPainter.draw_item(self, bag_cells, bag_anchor, cell_px, COLOR_BAG_FILL, COLOR_BAG_EDGE)
		ItemPainter.draw_label(
			self, bag_cells, bag_anchor, cell_px, Names.of(b.def), font, 11, Color("79839a")
		)

	OddBagMarks.under(self)     # BAG-PACK-04
	_draw_star_turns()     # 印在包面上，道具压在它上面
	_draw_roots()
	if not terrain.is_empty():
		TerrainMark.draw_floor(self, terrain)
	if bag_grid == BagGrid.ALWAYS or (bag_grid == BagGrid.DRAG and footprints):
		_draw_bag_stitches()
	if idle_tint:
		_draw_idle_tints()     # 299：平时每格垫一层稀有度底色，压在图下面；拿起时也留着，239 那层再叠在图上（作者 12-05 调亮后，拿起不能反而变淡）
	# 物品。休眠的信仰道具（8-4：不是激活的那个信仰）画灰、标「休眠」
	var active_faith := FaithState.board_tag(inventory) if show_adjacency else &""
	var linked: Dictionary = link_marks()["uids"] if view_mode == VIEW_LINKS else {}     # §6 联动：连上了的道具
	var order := inventory.items()
	var tops := order.filter(func(x: ItemInstance) -> bool: return x.state.has(BoardStack.KEY)) if inventory.shared_count() > 0 else []
	if not tops.is_empty():     # STACK-01：叠在上面的后画
		order = order.filter(func(x: ItemInstance) -> bool: return not tops.has(x)) + tops
	for inst in order:
		var item := inst as ItemInstance
		if inventory.acts_as_bag(item.def) or veiled.has(item.uid):
			continue
		if not tops.is_empty() and item == tops[0]:
			_draw_covered()
		var cells := item.cells()
		var anchor := cell_origin_px(item.origin)
		var dormant := show_adjacency and FaithState.is_inert(item.def, active_faith)     # 信仰重构 B：派生赐福版基础层还在，不压灰
		# 2026-10-22（作者）：标了「不参战」的也压灰、写小字 —— 不然看不出这一场为什么没算它
		var aside := item.uid == aside_uid
		var benched := item.is_benched() or aside
		dormant = dormant or Boots.idle(inventory, item)     # GLOVE-01：没穿上的靴子变淡
		var muted := dim_filter.is_valid() and not bool(dim_filter.call(item))
		if view_mode == VIEW_EROSION:
			muted = muted or erosion_note(item) == ""     # §6 侵蚀：没被侵蚀的压灰
		elif view_mode == VIEW_LINKS:
			muted = muted or not linked.has(item.uid)     # §6 联动：没连上的压灰
		var body := ItemPainter.body_color(item.def, item.rarity())
		var edge := ItemPainter.rarity_color(item.def, item.rarity()).lightened(0.2)
		var text_color := ItemPainter.label_color(item.def, item.rarity())
		if item.def.is_bag and not item.def.has_faith():
			# 自由容器里（战利品落成一堆东西、仓库）的包也是包：画成统一的包灰，不按稀有度上色（和棋盘上当底层的包一致）
			body = COLOR_BAG_FILL
			edge = COLOR_BAG_EDGE
			text_color = Color("79839a")
		if dormant or benched or muted:
			body = body.lerp(COLOR_BAG_FILL, 0.7)
			edge = edge.lerp(COLOR_BAG_EDGE, 0.7)
			text_color = COLOR_TEXT.darkened(0.35)
		# 201：有图就画图、不写名字（170：名字在悬浮窗）；休眠 / 不参战的压到 55 % 灰；不参战再写一行小字（作者 10-26：休眠只压灰，不写「休眠」）
		var tint := FILTERED_ART if muted else (DORMANT_ART if (dormant or benched) else Color.WHITE)
		var note := UiText.t("inv.staked") if item.is_staked() else ("" if FoldedGoods.held(item) else (UiText.t("knack.aside_note") if aside else status_note(dormant, benched)))
		var note_color := COLOR_TEXT
		if view_mode == VIEW_EROSION and erosion_note(item) != "":
			note = erosion_note(item)     # §6 侵蚀：最要紧的那条（快毁了的侵蚀红字）
			tint = Color.WHITE
			note_color = EROSION_COLOR if erosion_critical(item) else COLOR_TEXT
		var erosion_plate := aside or (view_mode == VIEW_EROSION and erosion_note(item) != "")     # 【活结】「放地上」也垫一块牌
		if GardenerSeeds.is_seed(item):     # GARDENER-02
			ItemPainter.draw_item(self, cells, anchor, cell_px, body, edge)
			ItemPainter.draw_seed(self, item, anchor, cell_px, tint)
		elif _draw_board_art(item, anchor, tint * ItemPainter.runs_tint(item)):
			if earth_stones.has(item.uid):
				ItemPainter.draw_role_mask(self, item.def, item.rotation, anchor, cell_px, EarthHeaven.STONE, tint, ItemPainter.variant_of(item))     # 419：基石
			elif earth_roles.has(item.uid):
				ItemPainter.draw_role_mask(self, item.def, item.rotation, anchor, cell_px, StringName(earth_roles[item.uid]), tint, ItemPainter.variant_of(item))     # 419
			if erosion_plate:
				_draw_erosion_plate(cells, anchor, note, note_color)
			elif note != "" and _label_visible(item):
				ItemPainter.draw_label(self, cells, anchor, cell_px, note, font, 13, note_color)
		else:
			ItemPainter.draw_item(self, cells, anchor, cell_px, body, edge)
			if _label_visible(item):
				ItemPainter.draw_label(
					self, cells, anchor, cell_px, Names.of_item(item) + ("
" + note if note != "" else ""), font, 13, text_color
				)
		var picked := select_mode and selected.has(item.uid)
		if not picked:     # 268：勾了的左下角让给金勾（美术设计 15:57：和耐久点同一角）
			ItemPainter.draw_charges(self, item, item.rotation, anchor, cell_px, tint)     # 208：耐久没满、又没这一档的图：左下角次数点
		ItemPainter.draw_lock(self, item, item.rotation, anchor, cell_px, tint)     # 230：玩家锁住的：左上角小锁
		if tracked_ids.has(item.def.id):
			ItemPainter.draw_tracked_badge(self, ItemPainter.tracked_rect(item.def, item.rotation, anchor, cell_px, item.is_locked_by_player()), tint)
		ItemPainter.draw_pin(self, item, item.rotation, anchor, cell_px, tint)     # 255：随身之物：右上角小钉
		ItemPainter.draw_favorite(self, item, item.rotation, anchor, cell_px, tint)     # 265：收藏：右上角星（有钉往左让）
		ItemPainter.draw_honor(self, item, item.rotation, anchor, cell_px, tint)     # 256：军功牌：右下角「军功 N」
		ItemPainter.draw_stack(self, item, item.rotation, anchor, cell_px, tint)     # 大地结晶：一摞几个
		ItemPainter.draw_quality(self, item, item.rotation, anchor, cell_px, tint)     # 279 补充二：品质：右下角小菱形
		if picked:
			ItemPainter.draw_check(self, item, item.rotation, anchor, cell_px)     # 268：勾了的
		if first_marks.has(item.uid) and not erosion_plate:
			_draw_erosion_plate(cells, anchor, String(first_marks[item.uid]), COLOR_TEXT)
		if weights.has(item.uid):
			ItemPainter.draw_weight(self, item, anchor, cell_px, int(weights[item.uid]), tint)
		if badges.has(item.uid):
			var badge := String(badges[item.uid])
			var box := item.def.shape.size_rotated(item.rotation)
			var at := anchor + Vector2(box.x * cell_px - 18.0, 4.0)
			draw_rect(Rect2(at, Vector2(16, 16)), UiPalette.GOOD, true)
			draw_string(font, at + Vector2(2.0, 13.0), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("101216"))
	# P06-2A：包（棋盘上当底层画的）的小记号压在内容物上面，同一个角、同一种画法
	for bag in inventory.bags():
		var b := bag as ItemInstance
		var note := String(badges.get(b.uid, ""))
		if note == "" and ItemTooltip.back_probe.is_valid() and HaulRelief.kind_of(b.def) == HaulRelief.RETURN and not inventory.contents_of(b.uid).is_empty():
			note = str(ItemTooltip.back_probe.call())     # BAG-EVEN-02：折返包还能免几步
		if note != "" and note != "0" and inventory.acts_as_bag(b.def):
			var box := b.def.shape.size_rotated(b.rotation)
			var at := cell_origin_px(b.origin) + Vector2(box.x * cell_px - 18.0, 4.0)
			draw_rect(Rect2(at, Vector2(16, 16)), UiPalette.GOOD, true)
			draw_string(font, at + Vector2(2.0, 13.0), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("101216"))

	if footprints:
		_draw_footprints()     # 239：拿起时逐格描占格，压在图上、在邻接标记与落点预览之下

	# 邻接标记：画在物品之上、落点预览之下。
	# 压在物品身上才看得出「这一格已经被谁占住了」—— 那正是标记点亮与否的判据。
	if show_adjacency and view_mode == VIEW_LINKS:
		_draw_marks(link_marks()["marks"])     # §6 联动：全棋盘点亮了的格位
	elif show_adjacency:
		_draw_adjacency()
	_draw_pack_marks()
	_draw_rack_turns()
	OddBagMarks.over(self)     # BAG-PACK-04
	if show_adjacency:
		CharmMarks.over(self)     # CHARM-01
		for raw in inventory.items():
			var pointer := raw as ItemInstance
			if shows_side(pointer.def):
				ItemPainter.draw_side(self, pointer.def, pointer.rotation, cell_origin_px(pointer.origin), cell_px)
	_draw_elements()
	_draw_star_line()
	_draw_star_hints()
	_draw_garden()
	_draw_fungus()
	_draw_spore_hot()
	_draw_ghosts()

	# 落点预览：整片染色。合法绿、会顶人黄、放不下红
	if _preview_on:
		var tint := COLOR_BAD
		if _preview_valid:
			tint = COLOR_DISPLACE if _preview_costly else Color(COLOR_OK, 0.10)
		for c in _preview_cells:
			var p := _preview_origin + c
			if p.x < 0 or p.y < 0 or p.x >= inventory.size.x or p.y >= inventory.size.y:
				continue
			draw_rect(Rect2(cell_origin_px(p), Vector2(cell_px, cell_px)), tint, true)

		if _preview_valid and not _preview_costly:
			_draw_drop_outline(_preview_origin, _preview_cells, Color("80efa0"))

		# 193 §4：手上这件的格位（含旋转），点亮照现在的邻居
		_marker_anchor = _preview_origin
		_marker_def = _held
		_marker_rot = _held_rot
		var held := {}
		for m in preview_markers():
			(held.get_or_add(m[0], []) as Array).append(m)
		for cell in held:
			var list: Array = held[cell]
			for i in list.size():
				_draw_marker(cell, String(list[i][1]), bool(list[i][2]), i, list.size())

		var award := award_cell()
		if award.x >= 0:
			draw_rect(Rect2(cell_origin_px(award) + Vector2(3, 3), Vector2(cell_px - 6, cell_px - 6)), COLOR_AWARD, false, 2.0)

		# 被顶的那几件描一圈，让人放手前就知道要付什么代价
		for uid in _preview_victims:
			var victim := inventory.get_item(uid)
			if victim == null:
				continue
			_draw_drop_outline(victim.origin, victim.cells(), COLOR_VICTIM)

	if not framed and not grounded:
		draw_rect(Rect2(Vector2.ZERO, grid_px), COLOR_BORDER, false, 2.0)
	_draw_fuse_marks()
	_draw_pickup_fuse()
	if not terrain.is_empty():
		TerrainMark.draw_edge(self, terrain)
	if not foe_counts.is_empty() and inventory != null:
		FoeZone.draw_counts(self, foe_counts)
	if foe_zone != &"" and inventory != null:
		FoeZone.draw_plan(self, foe_zone, foe_low)
	_draw_doom()
	_draw_bag_outline(_hover_bag())
	_draw_selection()     # 402
	_draw_bag_marks()


func _draw_board_art(item: ItemInstance, anchor: Vector2, tint: Color) -> bool:
	var variant := ItemPainter.variant_of(item)
	if inventory.requires_bag:
		var tex := ItemPainter.art_of(item.def, cell_px, variant)
		if tex != null:
			var offset := Vector2(0.01, 0.04) * cell_px
			draw_set_transform_matrix(ItemPainter.art_transform(item.def, item.rotation, anchor + offset, cell_px))
			draw_texture_rect(tex, ItemPainter.art_rect(item.def, cell_px), false, Color(0.06, 0.03, 0.01, 0.38 * tint.a))
			draw_set_transform_matrix(Transform2D.IDENTITY)
	return ItemPainter.draw_art(self, item.def, item.rotation, anchor, cell_px, tint, Transform2D.IDENTITY, variant)


## STACK-01：被压住的那几格压暗，看得出下面还有一件
func _draw_covered() -> void:
	for low in inventory.items():
		for c in inventory.shared_cells((low as ItemInstance).uid):
			draw_rect(Rect2(cell_origin_px(c), Vector2.ONE * cell_px), COLOR_COVERED, true)


## BAG-FIELD-01：现在有事可办的包（uid 数组；持有方给），右上角亮一枚铜记号，点它展开选择
var bag_marks: Callable = Callable()


func _bag_mark_uids() -> Array:
	return bag_marks.call() if bag_marks.is_valid() and inventory != null and not select_mode else []


## 记号的位置：压在包外框的右上角（没落在这只包上 = 空矩形）
func bag_mark_rect(uid: int) -> Rect2:
	var box := item_rect(uid)
	if box.size == Vector2.ZERO:
		return Rect2()
	var side := maxf(18.0, cell_px * 0.34)
	return Rect2(Vector2(box.end.x - side - 1.0, box.position.y + 1.0), Vector2.ONE * side)


func _bag_mark_at(p: Vector2) -> int:
	for uid in _bag_mark_uids():
		if bag_mark_rect(int(uid)).has_point(p):
			return int(uid)
	return GridInventory.EMPTY_UID


## STAR-TUNE-01：星轨盘上排读完，拐到正下方那一格的一小段弯线（五枚的线才用得到）
func _draw_star_turns() -> void:
	for raw in inventory.bags():
		var bag := raw as ItemInstance
		if not StarItems.reads(bag):
			continue
		var turn := StarGrid.turn_of(bag, StarItems.READERS[bag.def.id])
		if turn.is_empty():
			continue
		var half := Vector2.ONE * cell_px * 0.5
		var out := Vector2(turn[2])
		var a := cell_origin_px(turn[0]) + half + out * cell_px * 0.3
		var b := cell_origin_px(turn[1]) + half + out * cell_px * 0.3
		var points := PackedVector2Array()
		for i in 13:
			points.append(a.bezier_interpolate(a + out * cell_px * 0.22, b + out * cell_px * 0.22, b, i / 12.0))
		draw_polyline(points, Color("2a1a10"), cell_px * 0.09, true)
		draw_polyline(points, Color("e8c67a"), cell_px * 0.045, true)
		draw_circle(b, cell_px * 0.055, Color("e8c67a"), true, -1, true)


## STAR-READ-01：这一局的 [StarHint]（`func() -> StarHint`，[GameDirector] 接）
static var star_probe: Callable = Callable()
## 这块不是背包、但东西能拿进背包（打开的箱子、战利品）：补得上的那几件也标出来
var marks_stars := false
## 只能看不能摆的（战斗里的两块棋盘）不画
var hides_stars := false


static func star_hint() -> StarHint:
	return star_probe.call() as StarHint if star_probe.is_valid() else null


## 停在【星轨】页的一行上：那条线的几件描金边，别的压暗；差一枚的把空心星画在缺的那格。
## {uids, cell, letter}，后两样只有差一枚的才有；空 = 没停在哪行上
var star_line: Dictionary = {}:
	set(value):
		if star_line != value:
			star_line = value
			queue_redraw()


## 右栏翻到【星轨】页时给：`func(it: ItemInstance) -> String`，这件算哪种元素；空 = 不画（作者 12-25 选 B 左下角圆章）
var element_of: Callable = Callable():
	set(value):
		element_of = value
		queue_redraw()


## 元素圆章盖在每件最上一排、最左那格的左下角：星轨仪上排横着看就是次序
func _draw_elements() -> void:
	if not element_of.is_valid() or inventory == null:
		return
	var r := cell_px * 0.21
	for it: ItemInstance in inventory.items():
		var letter: String = element_of.call(it)
		if letter == "":
			continue
		var top := Vector2i.MAX
		for c in it.cells():
			if c.y < top.y or c.y == top.y and c.x < top.x:
				top = c
		var at := cell_origin_px(it.origin + top) + Vector2(r + 3.0, cell_px - r - 3.0)
		draw_circle(at, r + 2.5, Color("1d1712"), true, -1, true)
		draw_texture_rect(ItemTooltip.star_texture(letter), Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2.0), false)


func _draw_star_line() -> void:
	if star_line.is_empty() or inventory == null:
		return
	var uids: Array = star_line["uids"]
	for y in inventory.size.y:
		for x in inventory.size.x:
			var cell := Vector2i(x, y)
			if inventory.is_covered(cell) and not uids.has(inventory.cell_uid(cell)) and cell != star_line.get("cell", Vector2i(-1, -1)):
				draw_rect(Rect2(cell_origin_px(cell), Vector2.ONE * cell_px), Color(0, 0, 0, 0.5))
	for uid: int in uids:
		var it := inventory.get_item(uid)
		if it == null:
			continue
		for local in it.cells():
			var at := it.origin + local
			var from := cell_origin_px(at)
			for side: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
				if inventory.cell_uid(at + side) != uid:
					var mid := from + (Vector2.ONE + Vector2(side)) * cell_px * 0.5
					var along := Vector2(side.y, side.x).abs() * cell_px * 0.5
					draw_line(mid - along, mid + along, UiTheme.STONE_BRASS, 3.0)
	if star_line.has("cell"):
		ItemPainter.draw_star(self, cell_origin_px(star_line["cell"]) + Vector2.ONE * cell_px * 0.5, cell_px * 0.36, UiPalette.star_color(star_line["letter"]), false)


## 差一枚就成的那格画一颗空心的星，颜色是缺的元素；手里（点中）的这件补得上，那颗就亮起来。补得上的东西角上一颗小的实心星
func _draw_star_hints() -> void:
	var hint := star_hint()
	if hint == null or inventory == null or select_mode or hides_stars or hint.board() != inventory and not marks_stars:
		return
	if hint.board() == inventory:
		var hand := hint.fits(focused)     # 没有点中的 = 空
		var stars := hint.stars()
		for i in stars.size():
			var c := cell_origin_px(stars[i]["cell"]) + Vector2.ONE * cell_px * 0.5
			ItemPainter.draw_star(self, c, cell_px * (0.36 if hand.has(i) else 0.3), UiPalette.star_color(stars[i]["letter"]), hand.has(i))
	for raw in inventory.items():
		draw_star_mark(self, raw as ItemInstance, item_rect((raw as ItemInstance).uid), cell_px, element_of.is_valid())


## 补得上哪一颗，就在这件的左下角画那种颜色的小星；[param right] = 左下角有元素圆章，挪到右下角
static func draw_star_mark(ci: CanvasItem, it: ItemInstance, box: Rect2, cell: float, right: bool = false) -> void:
	var hint := star_hint()
	if hint == null or hint.fits(it).is_empty():
		return
	var r := maxf(7.0, cell * 0.15)
	var c := Vector2(box.end.x - r - 2.0 if right else box.position.x + r + 2.0, box.end.y - r - 2.0)
	ci.draw_circle(c, r, Color("1d1712", 0.85), true, -1, true)
	ItemPainter.draw_star(ci, c, r * 0.86, UiPalette.star_color(hint.stars()[hint.fits(it)[0]]["letter"]), true)


func _draw_bag_marks() -> void:
	for uid in _bag_mark_uids():
		var r := bag_mark_rect(int(uid))
		var c := r.get_center()
		var k := r.size.x * 0.5
		draw_circle(c, k, Color("503523"), true, -1, true)
		draw_circle(c, k * 0.86, Color("d9a441"), true, -1, true)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k * 0.55), c + Vector2(k * 0.4, 0), c + Vector2(0, k * 0.55), c + Vector2(-k * 0.4, 0)]), Color("503523"))


## 314：能合的那几件身上画小锤（勾选模式下不画）
func _draw_fuse_marks() -> void:
	if select_mode or inventory == null:
		return
	for uid in fuse_marks:
		var it := inventory.get_item(int(uid))
		if it != null:
			draw_fuse_mark(self, item_rect(it.uid), cell_px, int(uid) == fuse_hot)


## 报告 428 第 3 条：拾取后能合的那几件右上角一枚淡色小锤
func _draw_pickup_fuse() -> void:
	if select_mode or inventory == null or pickup_fuse.is_empty():
		return
	var tex := UiTheme.art_cached(FUSE_ART)
	if tex == null:
		return
	for uid in pickup_fuse:
		if inventory.get_item(int(uid)) == null or fuse_marks.has(uid):
			continue
		var box := item_rect(int(uid))
		var side := maxf(18.0, cell_px * PICKUP_FUSE_SIDE)
		draw_texture_rect(tex, Rect2(Vector2(box.end.x - side - 2.0, box.position.y + 2.0), Vector2.ONE * side), false, Color(1, 1, 1, PICKUP_FUSE_ALPHA))


## 玉石俱焚要消耗的那件：红框 + 右下角「消耗」；老树会缠的那把：绿框 + 「枝条」
func _draw_doom() -> void:
	_draw_fate(meal_uid, DOOM_COLOR, "curse.meal_mark")
	_draw_fate(doom_uid, DOOM_COLOR, "pre.jade_mark")
	_draw_fate(snare_uid, SNARE_COLOR, snare_key)
	for hit in foe_hits:
		if inventory != null and inventory.has_item(hit):
			var hit_box := item_rect(hit)
			draw_rect(hit_box.grow(-2.0), SNARE_COLOR, false, 3.0)
			FoeSignLayer.paint(self, Rect2(hit_box.position + Vector2(2, 2), Vector2.ONE * FoeSignLayer.PX), foe_hit_kind, 0)


func _draw_fate(uid: int, color: Color, key: String) -> void:
	var it := inventory.get_item(uid) if inventory != null and uid >= 0 else null
	if it == null:
		return
	var box := item_rect(it.uid)
	draw_rect(box.grow(-2.0), color, false, 3.0)
	ItemPainter.draw_badge(self, UiText.t(key), box)


## BAG-PACK-01：镜面背囊、裂隙双袋指定的格子各画一枚小菱形：空心 = 没连上，实心 = 现在算作相邻
func _draw_pack_marks() -> void:
	var r := maxf(4.0, cell_px * 0.11)
	for m in PackRules.marks(inventory):
		var c := cell_origin_px(m["cell"]) + Vector2(cell_px - r - 3.0, r + 3.0)
		var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		if m["on"]:
			draw_colored_polygon(pts, UiPalette.GOOD)
		pts.append(pts[0])
		draw_polyline(pts, UiPalette.GOOD if m["on"] else Color(1, 1, 1, 0.55), 1.5, true)


## 轮转架：每件武器最左最上那一格的左上角写它第几个出手
func _draw_rack_turns() -> void:
	var turns := PackRules.turns(inventory)
	var f := UiPalette.cjk_font()
	var px := clampi(roundi(cell_px * 0.3), 13, 22)
	for uid in turns:
		var c := cell_origin_px(RotaryRack.first_cell(inventory.get_item(uid))) + Vector2.ONE * px * 0.8
		draw_circle(c, px * 0.68, EROSION_PLATE)
		draw_arc(c, px * 0.68, 0.0, TAU, 24, UiPalette.GOOD, 1.5, true)
		var text := str(turns[uid])
		var wide := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(f, c + Vector2(-wide * 0.5, (f.get_ascent(px) - f.get_descent(px)) * 0.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, EROSION_PLATE_INK)


## GARDENER-03：手上这件要是能放，就按放下去之后的摆法算；没在拖就是现在的摆法
func garden_marks() -> Dictionary:
	if inventory == null or not inventory.garden.is_valid():
		return {}
	if not _preview_on or not _preview_valid or _held == null or _preview_costly or inventory.acts_as_bag(_held):
		return _garden_cells(inventory)
	var trial := inventory.layout_copy()
	var held := ItemInstance.new()
	held.uid = HELD_UID
	held.def = _held
	trial.place(held, _preview_origin, _held_rot)
	return _garden_cells(trial)


## `clusters` 每一丛占的格、`exempt` 每件不计负重的占的格
static func _garden_cells(board: GridInventory) -> Dictionary:
	var seen := board.garden_view()
	var out := {"clusters": [], "exempt": []}
	for cluster: Array in seen.get("clusters", []):
		var cells := {}
		for uid: int in cluster:
			for c in board.get_item(uid).cells():
				cells[board.get_item(uid).origin + c] = true
		(out["clusters"] as Array).append(cells)
	for uid: int in seen.get("exempt", {}):
		var cells := {}
		for c in board.get_item(uid).cells():
			cells[board.get_item(uid).origin + c] = true
		(out["exempt"] as Array).append(cells)
	return out


## 连根：一丛作物外沿描一圈绿线；篱笆：不计负重的那几件描虚线，角上画一个划掉的秤砣
func _draw_garden() -> void:
	var marks := garden_marks()
	for cells: Dictionary in marks.get("clusters", []):
		_draw_rim(cells, UiPalette.GOOD, 0.0)
	var icon := UiTheme.art_cached("tip/weight")
	for cells: Dictionary in marks.get("exempt", []):
		_draw_rim(cells, FENCED, cell_px * 0.16)
		var corner: Vector2i = cells.keys()[0]
		for c: Vector2i in cells:
			if c.y < corner.y or (c.y == corner.y and c.x < corner.x):
				corner = c
		var side := clampf(cell_px * 0.34, 12.0, 22.0)
		var box := Rect2(cell_origin_px(corner) + Vector2(3, 3), Vector2(side, side))
		if icon != null:
			draw_circle(box.get_center(), side * 0.62, Color(0, 0, 0, 0.6))
			draw_texture_rect(icon, box, false, FENCED)
		draw_line(box.position + Vector2(0, side), box.position + Vector2(side, 0), UiPalette.GOOD, 2.0, true)


## 沿 [param cells] 的外沿往里收一点描一圈；[param dash] > 0 画虚线
func _draw_rim(cells: Dictionary, color: Color, dash: float) -> void:
	for c: Vector2i in cells:
		var o := cell_origin_px(c)
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if cells.has(c + d):
				continue
			var shift := -Vector2(d) * 2.0
			var a := o + Vector2(maxi(d.x, 0), maxi(d.y, 0)) * cell_px + shift
			var b := a + Vector2(absi(d.y), absi(d.x)) * cell_px
			if dash > 0.0:
				draw_dashed_line(a, b, color, 2.0, dash)
			else:
				draw_line(a, b, color, 2.5)


## GARDENER-04：每只菌袋前面那一格会怎样（[method GardenerFungus.plans]；持有方给，空 = 不画）
var fungus_plans: Callable = Callable()


## 会长到的格画绿虚线；会被寄生的包整只描绿；长不出去的那条边描红
func _draw_fungus() -> void:
	if not fungus_plans.is_valid() or select_mode or inventory == null:
		return
	for p: Dictionary in fungus_plans.call():
		var cell: Vector2i = p["cell"]
		match p["kind"]:
			GardenerFungus.GROW:
				var box := Rect2(cell_origin_px(cell), Vector2.ONE * cell_px).grow(-3.0)
				draw_rect(box, Color(UiPalette.GOOD, 0.12), true)
				var at := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
				for i in 4:
					draw_dashed_line(at[i], at[(i + 1) % 4], UiPalette.GOOD, 2.0, 6.0)
			GardenerFungus.HOST:
				_draw_bag_ring(int(p["host"]), UiPalette.GOOD, 0.16)
			_:
				for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					if inventory.bag_at(cell + d) == int(p["uid"]):
						var a := cell_origin_px(cell) + Vector2(maxi(d.x, 0), maxi(d.y, 0)) * cell_px
						draw_line(a, a + Vector2(absi(d.y), absi(d.x)) * cell_px, Color(COLOR_BAD, 1.0), 4.0)


## GARDENER-04：给菌灵某种效果的那一件描一圈（[member spore_hot]）
func _draw_spore_hot() -> void:
	if select_mode or inventory == null or spore_hot < 0:
		return
	var it := inventory.get_item(spore_hot)
	if it == null:
		return
	var cells: Dictionary = {}
	for c in it.cells():
		cells[it.origin + c] = true
	_draw_rim(cells, SPORE_HOT_COLOR, 0.0)


#region BOOK-01 摆法册的影子
const LayoutBook := preload("res://core/meta/layout_book.gd")
const GHOST_ALPHA := 0.35
const GHOST_LIT := 0.6
## 正看着的那一页（行号同 [LayoutBook]）；空 = 没在看。已经摆对的那几行不画
var ghost_rows: Array = []
var _ghosts: Array[ItemInstance] = []
## 手里拿着的那种东西：它该去的地方亮起来
var ghost_held: StringName = &""


## 看 [param rows] 的影子，空 = 收起
func show_ghosts(rows: Array, db: ItemDatabase) -> void:
	ghost_rows = rows.filter(func(r: Dictionary) -> bool: return db.get_def(StringName(r["id"])) != null)
	_ghosts.assign(ghost_rows.map(func(r: Dictionary) -> ItemInstance: return LayoutBook.ghost(r, db)))
	queue_redraw()


## 拿起、放下时换亮的那几格
func follow_drag(drag: DragLayer) -> void:
	drag.drag_started.connect(func(_uid: int) -> void: _light_ghosts(drag.held_id()))
	drag.drag_finished.connect(func(_uid: int, _dropped: bool) -> void: _light_ghosts(&""))


func _light_ghosts(id: StringName) -> void:
	ghost_held = id
	queue_redraw()


func _draw_ghosts() -> void:
	if ghost_rows.is_empty() or inventory == null:
		return
	for i in LayoutBook.gaps(inventory, ghost_rows):
		var item := _ghosts[i]
		var lit := item.def.id == ghost_held
		var anchor := cell_origin_px(item.origin)
		for c in item.cells():
			var box := Rect2(cell_origin_px(item.origin + c), Vector2.ONE * cell_px).grow(-2.0)
			draw_rect(box, Color(UiPalette.GOOD if lit else UiPalette.FG, 0.3 if lit else 0.1), true)
			if lit:
				draw_rect(box, UiPalette.GOOD, false, 2.0)
		if not item.state.has(BagFold.KEY) and not ItemPainter.draw_art(self, item.def, item.rotation, anchor, cell_px, Color(1, 1, 1, GHOST_LIT if lit else GHOST_ALPHA)):
			draw_string(ThemeDB.fallback_font, anchor + Vector2(4, 16), Names.of(item.def), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UiPalette.FG, 0.7))
#endregion


## 只沿占格边界画线。每件被替换的道具单独计算，保留相邻道具之间的分界。
func _draw_drop_outline(origin: Vector2i, cells: Array[Vector2i], color: Color) -> void:
	var occupied := {}
	for c in cells:
		occupied[c] = true
	for c in occupied:
		var corner := cell_origin_px(origin + c)
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if occupied.has(c + d):
				continue
			var start := corner + Vector2(maxi(d.x, 0), maxi(d.y, 0)) * cell_px
			var along := Vector2(absi(d.y), absi(d.x))
			draw_line(start - along, start + along * (cell_px + 1.0), color, 2.0)


## 274：按着 Ctrl 停在包上 = 沿包的外缘描一圈（按包的品质色）
func _draw_bag_outline(bag: int) -> void:
	var item := inventory.get_item(bag) if bag != GridInventory.EMPTY_UID else null
	if item == null:
		return
	var col := ItemPainter.rarity_color(item.def, item.rarity()).lightened(0.2)
	_draw_bag_ring(bag, col)


## 沿一只包的外缘描一圈，[param wash] > 0 时格子上再铺一层淡色
func _draw_bag_ring(bag: int, col: Color, wash: float = 0.0) -> void:
	for y in inventory.size.y:
		for x in inventory.size.x:
			var c := Vector2i(x, y)
			if inventory.bag_at(c) != bag:
				continue
			var o := cell_origin_px(c)
			if wash > 0.0:
				draw_rect(Rect2(o, Vector2.ONE * cell_px), Color(col, wash), true)
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if inventory.bag_at(c + d) == bag:
					continue
				var a := o + Vector2(maxi(d.x, 0), maxi(d.y, 0)) * cell_px
				var b := a + Vector2(absi(d.y), absi(d.x)) * cell_px
				draw_line(a, b, col, BAG_OUTLINE_WIDTH)


## 棋盘美术：格缝 = 深线 + 右 / 下错开一点的亮线，两端各留一点；外圈不画（内垫的缝线框就是边）。
## 被挡住的、没被包盖住的格压一层暗，落点照样看得准
func _draw_seams(grid_px: Vector2) -> void:
	if seams.has("pad"):     # 作者 10-27：局内玩家棋盘统一战斗那块棕底 —— 浅框里也铺不透明的棕内垫（[method BoardFrame.brown_seams]）
		var pad := Color(String(seams["pad"]))
		if inventory.blocked_count() > 0:
			for y in inventory.size.y:
				for x in inventory.size.x:
					if not inventory.is_blocked(Vector2i(x, y)):
						draw_rect(Rect2(cell_origin_px(Vector2i(x, y)), Vector2(cell_px, cell_px)), pad, true)
		else:
			var box := StyleBoxFlat.new()
			box.bg_color = pad
			box.set_corner_radius_all(int(seams.get("pad_radius", 6)))
			draw_style_box(box, Rect2(Vector2.ZERO, grid_px).grow(float(seams.get("pad_margin", 0.0))))
	var empty_a := float(seams.get("empty_alpha", 0.16))     # 作者 10-31：集市透明格连空格的压暗也不要
	for y in inventory.size.y:
		for x in inventory.size.x:
			var c := Vector2i(x, y)
			if empty_a > 0.0 and not inventory.is_blocked(c) and not inventory.is_covered(c):     # 255：缺格透空（不压暗），框沿轮廓收边
				draw_rect(Rect2(cell_origin_px(c), Vector2(cell_px, cell_px)), Color(0, 0, 0, empty_a), true)
	# 铜面板三屏（boards_dark）：深色半透明内垫上的格缝带透明度、两端缩 trim
	var seam := Color(String(seams.get("seam", "#8e8b85")), float(seams.get("seam_alpha", 1.0)))
	var hi := Color(String(seams.get("hi", "#ebe9e4")), float(seams.get("hi_alpha", 1.0)))
	var seam_w := float(seams.get("seam_w", 1.6))
	var hi_w := float(seams.get("hi_w", 1.0))
	var off := float(seams.get("hi_offset", 1.4))
	var trim := float(seams.get("trim", 2.0))
	if inventory.blocked_count() > 0:
		_draw_seams_masked(seam, hi, seam_w, hi_w, off)     # 255：有缺格 —— 只画两边都是能用格的那几段缝
		return
	for x in range(1, inventory.size.x):
		var fx := x * cell_px
		draw_line(Vector2(fx, trim), Vector2(fx, grid_px.y - trim), seam, seam_w)
		draw_line(Vector2(fx + off, trim), Vector2(fx + off, grid_px.y - trim), hi, hi_w)
	for y in range(1, inventory.size.y):
		var fy := y * cell_px
		draw_line(Vector2(trim, fy), Vector2(grid_px.x - trim, fy), seam, seam_w)
		draw_line(Vector2(trim, fy + off), Vector2(grid_px.x - trim, fy + off), hi, hi_w)
	if bool(seams.get("edge", false)):     # 227：一块框里并排好几块（商店货架）—— 各自描一圈缝，分得清是哪一格
		draw_rect(Rect2(Vector2.ZERO, grid_px).grow(-seam_w * 0.5), seam, false, seam_w)


## 255：有缺格的棋盘逐格画缝：一条缝两边都不是缺格才画（缺格那边是框的轮廓）
func _draw_seams_masked(seam: Color, hi: Color, seam_w: float, hi_w: float, off: float) -> void:
	for y in inventory.size.y:
		for x in inventory.size.x:
			var c := Vector2i(x, y)
			if inventory.is_blocked(c):
				continue
			var p := cell_origin_px(c)
			if x > 0 and not inventory.is_blocked(c + Vector2i.LEFT):
				draw_line(p, p + Vector2(0, cell_px), seam, seam_w)
				draw_line(p + Vector2(off, 0), p + Vector2(off, cell_px), hi, hi_w)
			if y > 0 and not inventory.is_blocked(c + Vector2i.UP):
				draw_line(p, p + Vector2(cell_px, 0), seam, seam_w)
				draw_line(p + Vector2(0, off), p + Vector2(cell_px, off), hi, hi_w)


## 224：[member ground] 的底 —— 外圈深色细边（圆角，画在格子外面）、底色、几层内格线（两端各留 trim，线在道具下面）
func _draw_ground(grid_px: Vector2) -> void:
	var edge: Dictionary = ground.get("edge", {})
	var ew := float(edge.get("width", 0.0))
	if ew > 0.0:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(String(edge.get("color", "#2e2219")))
		box.set_corner_radius_all(int(edge.get("radius", 0)))
		box.draw(get_canvas_item(), Rect2(-Vector2(ew, ew), grid_px + Vector2(ew, ew) * 2.0))
	draw_rect(Rect2(Vector2.ZERO, grid_px), Color(String(ground.get("ground", "#543c2a"))), true)
	var trim := float(ground.get("trim", 0.0))
	for l in ground.get("lines", []):
		var col := Color(String(l.get("color", "#ffffff")), float(l.get("alpha", 1.0)))
		var w := float(l.get("width", 1.0))
		var off: Array = l.get("offset", [0, 0])
		var o := Vector2(float(off[0]), float(off[1]))
		for x in range(1, inventory.size.x):
			var fx := x * cell_px + o.x
			draw_line(Vector2(fx, trim), Vector2(fx, grid_px.y - trim), col, w)
		for y in range(1, inventory.size.y):
			var fy := y * cell_px + o.y
			draw_line(Vector2(trim, fy), Vector2(grid_px.x - trim, fy), col, w)


## 格底（棋盘模式下未被包覆盖的格子最暗，表示「还不能用」）与网格线
func _draw_grid(grid_px: Vector2) -> void:
	for y in inventory.size.y:
		for x in inventory.size.x:
			var c := Vector2i(x, y)
			var col := COLOR_CELL
			if inventory.is_blocked(c):
				col = COLOR_BLOCKED
			elif not inventory.is_covered(c):
				col = COLOR_UNUSABLE
			draw_rect(Rect2(cell_origin_px(c) + Vector2.ONE, Vector2(cell_px - 2, cell_px - 2)), col, true)
	var line := COLOR_GRID
	for x in inventory.size.x + 1:
		var fx := x * cell_px
		draw_line(Vector2(fx, 0), Vector2(fx, grid_px.y), line, 1.0)
	for y in inventory.size.y + 1:
		var fy := y * cell_px
		draw_line(Vector2(0, fy), Vector2(grid_px.x, fy), line, 1.0)


#region 邻接标记
## 170：格位画美术图标（增益 / 受益 / 装载三种，点亮 / 没点亮两态）。
## 这一层是玩家判断「摆位对不对」的唯一依据 —— 只画位置不画点亮状态，
## 等于让人对着说明书心算，而摆位正是这类游戏的全部乐趣所在。
func _draw_adjacency() -> void:
	var marks := {}     # 170：格 → [[种类, 点亮]]；同一格好几种时图标错开摆
	var loads := {}     # 171：晶石 uid → 拿到它的法杖（被别的法杖抢走的那把，装载格按空画）
	for inst in inventory.items():
		var item := inst as ItemInstance
		if focused == null or (item != focused and (not mirrors_focus or item.uid != focused.uid)) or item.def == null:
			continue
		_collect_overhead(marks, item)
		var profile := GrowthProfile.adjacency_of(item)     # 256：军功牌的增益圈跟着阶走
		if profile == null or inventory.acts_as_bag(item.def):
			continue
		if profile.has_grant():
			_collect_markers(marks, item, profile.grant_cells, profile.grant_filter, profile.grant_filter_all, "grant")
		if profile.has_receive():
			_collect_markers(marks, item, profile.receive_cells, profile.receive_filter, [] as Array[StringName], "receive")
		if profile.has_load():     # 171：法杖的装载格
			if loads.is_empty():
				loads = BattleCompiler.load_assignments(inventory)
				loads[-1] = -1     # 算过了（空表也只算一次）
			_collect_markers(marks, item, profile.load_cells, profile.load_tags(), [] as Array[StringName], "load", loads)
	if focused != null:
		for link: Array in bridge_marks():     # UNIQUE-01：选中搭桥镜看它搭起的全部；选中别的只看和它有关的
			if focused.def.id in [RuleBreakers.MIRROR, RuleBreakers.TWIN] or link[2] == focused.uid:
				_add_bridge_mark(marks, link[0], link[1])
	_draw_marks(marks)


## UNIQUE-01：搭桥镜新连上的 `[格, 种类, 标记归哪件]` —— 标记画在对方占的第一格上，和真站在标记格上是同一个图标
func bridge_marks(held: ItemDef = null, rot: int = 0, origin: Vector2i = Vector2i.ZERO) -> Array:
	var out := []
	for link: Array in RuleBreakers.bridge_links(inventory, held, rot, origin):
		var other := inventory.get_item(int(link[1])) if int(link[1]) != -1 else null
		var cell := (other.origin + other.cells()[0]) if other != null else (origin + held.cells_rotated(rot)[0])
		out.append([cell, String(link[2]), int(link[0])])
	return out


func _add_bridge_mark(marks: Dictionary, cell: Vector2i, kind: String) -> void:
	var row: Array = marks.get_or_add(cell, [])
	if not row.has([kind, true]):
		row.append([kind, true])


func _draw_marks(marks: Dictionary) -> void:
	for cell in marks:
		var list: Array = marks[cell]
		for i in list.size():
			var m: Array = list[i]
			_draw_marker(cell, String(m[0]), bool(m[1]), i, list.size())


## §6 联动：所有道具点亮了的格位 `{"marks": 格 → [[种类, true]], "uids": 连上了的 uid → true}`（给的一方和收的一方都算）。
## 和 [method _draw_adjacency] 同一套判据（[method _marker_lit]、法杖装载按 [method BattleCompiler.load_assignments]）；没点亮的不画
func link_marks() -> Dictionary:
	var marks := {}
	var uids := {}
	var loads := {}
	for inst in inventory.items():
		var item := inst as ItemInstance
		if item.def == null or inventory.acts_as_bag(item.def):
			continue
		var profile := GrowthProfile.adjacency_of(item)
		var all := {}
		_collect_overhead(all, item)
		if profile == null and all.is_empty():
			continue
		if profile == null:
			profile = AdjacencyProfile.new()
		if profile.has_grant():
			_collect_markers(all, item, profile.grant_cells, profile.grant_filter, profile.grant_filter_all, "grant")
		if profile.has_receive():
			_collect_markers(all, item, profile.receive_cells, profile.receive_filter, [] as Array[StringName], "receive")
		if profile.has_load():
			if loads.is_empty():
				loads = BattleCompiler.load_assignments(inventory)
				loads[-1] = -1
			_collect_markers(all, item, profile.load_cells, profile.load_tags(), [] as Array[StringName], "load", loads)
		for cell in all:
			for m in all[cell]:
				if not bool(m[1]):
					continue
				(marks.get_or_add(cell, []) as Array).append(m)
				uids[item.uid] = true
				uids[inventory.cell_uid(cell)] = true
	for link: Array in bridge_marks():     # UNIQUE-01
		_add_bridge_mark(marks, link[0], link[1])
		uids[int(link[2])] = true
		uids[inventory.cell_uid(link[0])] = true
	return {"marks": marks, "uids": uids}


## §6 侵蚀：压在道具图下沿正中的一块深色小牌（图上的细字看不清）
func _draw_erosion_plate(cells: Array[Vector2i], anchor: Vector2, text: String, color: Color) -> void:
	var mx := Vector2i.ZERO
	for c in cells:
		mx = Vector2i(maxi(mx.x, c.x), maxi(mx.y, c.y))
	var box := Vector2(mx.x + 1, mx.y + 1) * cell_px
	var f := UiPalette.cjk_font()
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, EROSION_PX).x
	var h := float(EROSION_PX) + 8.0
	var r := Rect2(anchor + Vector2((box.x - tw) * 0.5 - 6.0, box.y - h - 6.0), Vector2(tw + 12.0, h))
	draw_rect(r, EROSION_PLATE, true)
	var base := r.position.y + (h + f.get_ascent(EROSION_PX) - f.get_descent(EROSION_PX)) * 0.5
	draw_string(f, Vector2(r.position.x + 6.0, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, EROSION_PX, color if color != COLOR_TEXT else EROSION_PLATE_INK)


## §6 侵蚀：这一件写「侵蚀 n/满」；没被侵蚀空串
static func erosion_note(item: ItemInstance) -> String:
	if item == null:
		return ""
	var n := ItemErosion.count(item)
	return UiText.t("inv.erosion_count") % [n, ItemErosion.limit(item)] if n > 0 else ""


## §6 侵蚀：再侵蚀一次就永久损毁
static func erosion_critical(item: ItemInstance) -> bool:
	return item != null and ItemErosion.count(item) > 0 and ItemErosion.count(item) >= ItemErosion.limit(item) - 1


func _collect_markers(
	marks: Dictionary, item: ItemInstance, offsets: Array[Vector2i], filter: Array[StringName], filter_all: Array[StringName],
	kind: String, loads: Dictionary = {}
) -> void:
	var picky := kind == "grant" and BattleCompiler.picks_takers(item.def)     # GLOVE-01：站上了但没吃到的不亮
	var takers := BattleCompiler.takers_of(inventory, item) if picky else ([] as Array[int])
	for cell in item.absolute_cells(offsets):
		if not inventory.in_bounds(cell):
			continue
		if not marks.has(cell):
			marks[cell] = []
		var lit := _marker_lit(item, cell, filter, filter_all)
		if kind == "load":
			lit = lit and int(loads.get(inventory.cell_uid(cell), -2)) == item.uid
		if kind == "grant" and lit and not GrowthProfile.adjacency_of(item).grant_met(inventory, _grant_lit(item)):
			lit = false     # TRINKET-01：两头没凑成一对，两格都不亮
		if picky:
			lit = lit and takers.has(inventory.cell_uid(cell))
		marks[cell].append([kind, lit])


## FLASK-01：瓶罐指着的那格
func _collect_overhead(marks: Dictionary, item: ItemInstance) -> void:
	if not FlaskToss.follows(item.def):
		return
	for cell in ItemSide.of(item):
		if inventory.in_bounds(cell):
			(marks.get_or_add(cell, []) as Array).append(["receive", _marker_lit(item, cell, WEAPON_ONLY)])


func _grant_lit(item: ItemInstance) -> Array[int]:
	var p := GrowthProfile.adjacency_of(item)
	var none: Array[int] = []
	return none if p.grant_need == "" else BattleCompiler._lit_neighbors(inventory, item, p.grant_cells, p.grant_filter, p.grant_filter_all)


## 193 补充二（作者 2026-10-18 21:39 定 40）：格位图标的边长 —— 40，格子小了按格宽的 0.67 缩（格 60 时正好 40）
static func marker_side(cell: float) -> float:
	return minf(MARKER_SIDE, cell * 0.67)


const MARKER_SIDE := 40.0


const SlotMarker := preload("res://ui/inventory/slot_marker.gd")
var _slots := {}
var _previous_slots := {}
var _marker_anchor: Vector2i
var _marker_def: ItemDef
var _marker_rot: int


## 按相对格跟随道具，拖过格线或从点选转为拿起时保留同槽进度。
func _draw_marker(cell: Vector2i, kind: String, lit: bool, index: int, count: int) -> void:
	var key := [_marker_def, _marker_rot, cell - _marker_anchor, kind, index]
	var slot: SlotMarker = _previous_slots.get(key)
	if slot == null:
		slot = SlotMarker.new()
	else:
		_previous_slots.erase(key)
	_slots[key] = slot
	slot.update(self, lit)
	SlotMarker.paint(self, cell_origin_px(cell), cell_px, kind, slot.progress, index, count)


## 这一格是否被一个符合过滤条件的邻居占住。判据与 [Compiler] 的点亮规则一致：
## 得是别人、得是普通物品、标签得对得上。
func _marker_lit(item: ItemInstance, cell: Vector2i, filter: Array[StringName], filter_all: Array[StringName] = []) -> bool:
	return _cell_lit(item.uid, cell, filter, filter_all)


## 193：[method _marker_lit] 按 uid 的版本（手上那件不在棋盘上，传 -1）
func _cell_lit(self_uid: int, cell: Vector2i, filter: Array[StringName], filter_all: Array[StringName] = []) -> bool:
	var other := inventory.cell_uid(cell)
	if other == GridInventory.EMPTY_UID or other == self_uid:
		return false
	var other_inst := inventory.get_item(other)
	return other_inst != null and (AdjacencyProfile.accepts(filter, other_inst.def) or RuleBreakers.stands_in(inventory, other_inst, filter)) and AdjacencyProfile.accepts_all(filter_all, other_inst.def)
#endregion


## 道具上压的那行小字：不参战写「不参战」；作者 10-26：休眠的只压灰，不写字
static func status_note(_dormant: bool, benched: bool) -> String:
	return UiText.t("inv.benched") if benched else ""


## KEYS-01：没配按格走光标的棋盘，键盘、手柄走得到的 = 每一格
func key_spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if inventory != null:
		for y in inventory.size.y:
			for x in inventory.size.x:
				out.append(Rect2(cell_origin_px(Vector2i(x, y)), Vector2.ONE * cell_px))
	return out
