## 布局策略：把一张 [MapGraph] 摆到屏幕上（架构文档 5.9）。
##
## 数据层只记「谁和谁相连」与次序，**不记坐标**；点画在哪儿是这里的事。
## 每种地图形态一个子类，按 `graph.layout_kind` 取 —— 和生成器注册表同一个套路。
##
## 同心环这一族（随机生成的、手绘的）共用一个角度求解器（[RingAngleSolver]）：
## 子类只负责把自己的 ring/order 或 row/col 翻成「层 + 圈上的位置」，角度由求解器给。
@abstract
class_name MapLayout
extends RefCounted

## layout_kind → 脚本路径。加一种形态就加一行
const LAYOUTS := {
	&"ring": "res://ui/map/ring_map_layout.gd",
	&"grid_script": "res://ui/map/grid_map_layout.gd",
	&"hourglass": "res://ui/map/lattice_map_layout.gd",
	&"tower": "res://ui/map/lattice_map_layout.gd",
	&"ford": "res://ui/map/lattice_map_layout.gd",
	&"glade": "res://ui/map/glade_map_layout.gd",
	&"deck": "res://ui/map/deck_map_layout.gd",
	&"line": "res://ui/map/line_map_layout.gd",
}


## 这张图该用哪个布局。没登记的形态返回 null。
static func for_graph(graph: MapGraph) -> MapLayout:
	if graph == null or not LAYOUTS.has(graph.layout_kind):
		return null
	PerfMark.begin()
	var script := load(LAYOUTS[graph.layout_kind]) as GDScript
	PerfMark.end(PerfMark.LOAD)
	return script.new() as MapLayout if script != null else null


## 画布多大：布局按自己的固定间距算出来，**不随视口缩放** ——
## 图大了画布就大，看不全靠拖动与缩放（[MapView]），不靠把环挤到一起。
## 默认给一个方形，形态自己覆盖。
func canvas_size(_graph: MapGraph) -> Vector2:
	return Vector2(800, 800)


## 每个节点画在哪：id → Vector2（[param rect] 之内；rect 就是画布）。
@abstract func positions(graph: MapGraph, rect: Rect2) -> Dictionary


## 求解时的告警（画得出来但作者该知道的事）。没有求解器的形态返回空。
func warnings(_graph: MapGraph) -> Array[String]:
	return [] as Array[String]


## 还能加点的空位。编辑器用：每项 `{pos, layout, tier, erosion_band}` ——
## 点在这个位置上新建时该带的布局载荷与档位。形态不支持加点就返回空。
func free_slots(_graph: MapGraph, _rect: Rect2) -> Array[Dictionary]:
	return [] as Array[Dictionary]


## 离空位多近算点中它（画布像素）。棋盘形态整格都算，见 [LineMapLayout]
func slot_reach() -> float:
	return 10.0


## 按 [param place]（一份布局载荷）该有的 `{tier, erosion_band}`；挪点时，值还是原来那格默认的才跟着换。
## 返回空 = 这种形态的档位只由位置定，挪了一律换成新位置的
func default_ranks(_place: Dictionary) -> Dictionary:
	return {}


## 手动连一条边时它该是什么 kind。形态不区分就返回空。
func edge_kind(_graph: MapGraph, _a: int, _b: int) -> StringName:
	return &""


## 作者 12-05：开局预览的框跟着这张图的路线框架走 —— 方框架（格阵、以后新加的形态默认）化开一块圆角矩形 &"rect"，
## 同心环这一族化开圆 &"ring"（[RingLayoutBase] 覆盖）
func preview_shape() -> StringName:
	return &"rect"


## 213：每个点在第几层（入局转场从出生那层起一层层长出来）：id → int。没有层的形态返回空（不长，一步画全）
func level_of(_graph: MapGraph) -> Dictionary:
	return {}


## 213：最远一层的层号（同心环 = 环数；格阵 = 行数 − 1）；没有层 0
func layer_count(graph: MapGraph) -> int:
	var top := 0
	for lv in level_of(graph).values():
		top = maxi(top, int(lv))
	return top


## 画一条边。默认直线；同心环的切向边画弧 —— 画直线会把同心环的视觉语言破坏掉，
## 玩家看到的就是一张普通的网。[param rect] 是画布（点的坐标就是按它算的），画弧要拿它当圆心。
## 传送点不到这里：[MapView] 画边之前先判，统一走 [method draw_portal]，布局不必记得
func draw_edge(
	canvas: CanvasItem, _graph: MapGraph, _edge: MapEdge, a: Vector2, b: Vector2,
	color: Color, width: float, _rect: Rect2 = Rect2()
) -> void:
	canvas.draw_line(a, b, color, width, true)


## 184：一条边画出来走的那串点（画布坐标，从 [param a] 到 [param b]）—— 可走的墨路沿着它画，和底下那条边重合。默认是直线
func edge_points(_graph: MapGraph, _edge: MapEdge, a: Vector2, b: Vector2, _rect: Rect2 = Rect2()) -> PackedVector2Array:
	return PackedVector2Array([a, b])


## 单向路的箭头：画在离终点一个节点半径的地方，从 [param a] 指向 [param b]
## [param k] = 放大几倍
static func draw_arrow(canvas: CanvasItem, a: Vector2, b: Vector2, color: Color, k: float = 1.0) -> void:
	var dir := (b - a).normalized()
	var tip := b - dir * 18.0
	var left := tip - (dir * 10.0 - dir.orthogonal() * 6.0) * k
	var right := tip - (dir * 10.0 + dir.orthogonal() * 6.0) * k
	canvas.draw_colored_polygon(PackedVector2Array([tip, left, right]), color)


## 传送点（8-1）：虚线、紫色，两端各一个小圈 —— 和普通的路一眼能分开
static func draw_portal(canvas: CanvasItem, a: Vector2, b: Vector2, width: float) -> void:
	var color := Color(0.70, 0.55, 1.0, 0.85)
	canvas.draw_dashed_line(a, b, color, maxf(width, 2.0), 10.0, true)
	canvas.draw_arc(a, 18.0, 0.0, TAU, 24, color, 1.5, true)
	canvas.draw_arc(b, 18.0, 0.0, TAU, 24, color, 1.5, true)


## MAP06-A：地上的标注（空地的圆斑和偏向小牌）—— 有没有底图都画，在危险区域和路底下。一般没有
func draw_ground(_canvas: CanvasItem, _graph: MapGraph, _rect: Rect2) -> void:
	pass


## 画在节点与边底下的衬底（环形图的那几圈同心圆）。
func draw_backdrop(_canvas: CanvasItem, _graph: MapGraph, _rect: Rect2) -> void:
	pass
