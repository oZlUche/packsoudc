## MAP07-A 甲板图（搁浅船骸）的布局：最上面那层画在最上面，一层一条横的甲板线；每层不管几个点都铺满整条船宽
class_name DeckMapLayout
extends LatticeMapLayout

const WIDTH := 820.0
const DECK_STEP := 170.0
## 甲板线画在点下面多少、两头伸出去多少
const PLANK_DROP := 34.0
const OVERHANG := 58.0
const PLANK := Color("6b4a2e")


func canvas_size(graph: MapGraph) -> Vector2:
	return Vector2(WIDTH, float(rows_of(graph) - 1) * DECK_STEP) + Vector2.ONE * MARGIN * 2.0


func cell_pos(graph: MapGraph, rect: Rect2, row: int, col: int) -> Vector2:
	var points: Array = graph.layout_meta.get("points", [])
	var k := int(points[row]) if row >= 0 and row < points.size() else 2
	return rect.position + Vector2(MARGIN + WIDTH * float(col) / float(maxi(1, k - 1)), MARGIN + float(row) * DECK_STEP)


## 甲板上不留空位：编辑器不往上加点
func free_slots(_graph: MapGraph, _rect: Rect2) -> Array[Dictionary]:
	return [] as Array[Dictionary]


## 每层甲板线的两端（局内衬底和开局预览同一份）
func planks(graph: MapGraph, rect: Rect2) -> Array:
	var out: Array = []
	for r in rows_of(graph):
		var a := cell_pos(graph, rect, r, 0) + Vector2(-OVERHANG, PLANK_DROP)
		out.append([a, a + Vector2(WIDTH + OVERHANG * 2.0, 0)])
	return out


func draw_backdrop(_canvas: CanvasItem, _graph: MapGraph, _rect: Rect2) -> void:
	pass


func draw_ground(canvas: CanvasItem, graph: MapGraph, rect: Rect2) -> void:
	for p: Array in planks(graph, rect):
		draw_plank(canvas, p[0], p[1], 1.0)


## 一条甲板线；[param k] = 画多大（开局预览缩小了画）
static func draw_plank(canvas: CanvasItem, a: Vector2, b: Vector2, k: float) -> void:
	canvas.draw_line(a, b, Color(PLANK, 0.75), maxf(2.0, 5.0 * k), true)
	canvas.draw_line(a + Vector2(0, 7) * k, b + Vector2(0, 7) * k, Color(PLANK, 0.35), maxf(1.0, 2.0 * k), true)
