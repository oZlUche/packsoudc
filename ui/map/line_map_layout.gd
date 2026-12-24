## 一条线的布局（083 序章）：节点按 `layout.col` 从左到右排成一横行，没有 col 的按 id 顺序排。
## 084：也认 `layout.row`（默认 0）—— 岔路画成上下几行，同一列的点上下错开；行居中对齐。
## 只管画在哪，不管形态的规矩 —— 教程图就是一条路带几个岔，同心环的角度求解在这里没有意义。
##
## 476：地图制作器把它当一块棋盘用 —— `layout_meta.board = [列, 行]` 时画框与格线，空格都能放点。
## 棋盘大小只在编辑时有，存盘前由 [method MapPreset.without_board] 去掉，游戏里画布照旧贴着节点。
class_name LineMapLayout
extends MapLayout

const STEP := 195.0
const ROW_STEP := 170.0
const MARGIN := 115.0
const HEIGHT := 470.0


func canvas_size(graph: MapGraph) -> Vector2:
	if graph == null:
		return Vector2(MARGIN * 2.0, HEIGHT)
	var g := _grid_of(graph)
	var rows := int(g["max_row"]) + 1
	return Vector2(MARGIN * 2.0 + STEP * float(int(g["max_col"])), maxf(HEIGHT, ROW_STEP * float(rows) + MARGIN * 2.0))


func positions(graph: MapGraph, rect: Rect2) -> Dictionary:
	var out := {}
	if graph == null:
		return out
	var g := _grid_of(graph)
	var cols: Dictionary = g["cols"]
	var rows: Dictionary = g["rows"]
	var mid := float(int(g["max_row"])) / 2.0
	var y0 := rect.position.y + rect.size.y / 2.0
	for id in graph.node_ids():
		out[id] = Vector2(rect.position.x + MARGIN + STEP * float(cols[id]), y0 + ROW_STEP * (float(rows[id]) - mid))
	return out


## 每个点在第几列 / 第几行（没写 col 的接着上一个排，没写 row 的在第 0 行），以及最大的列号 / 行号：
## `{cols: {id: col}, rows: {id: row}, max_col, max_row}`
func _grid_of(graph: MapGraph) -> Dictionary:
	var cols := {}
	var rows := {}
	var next := 0
	var max_col := 0
	var max_row := 0
	for id in graph.node_ids():
		var lay := graph.get_node(id).layout
		var col := int(lay.get("col", next))
		next = col + 1
		cols[id] = col
		rows[id] = int(lay.get("row", 0))
		max_col = maxi(max_col, col)
		max_row = maxi(max_row, int(rows[id]))
	var board := board_of(graph)
	return {"cols": cols, "rows": rows, "max_col": maxi(max_col, board.x - 1), "max_row": maxi(max_row, board.y - 1)}


## 制作器的棋盘有几列几行；不在编辑（没写）是零
static func board_of(graph: MapGraph) -> Vector2i:
	var raw: Array = graph.layout_meta.get("board", [])
	return Vector2i(int(raw[0]), int(raw[1])) if raw.size() == 2 else Vector2i.ZERO


## 画布上第 [param col] 列第 [param row] 行那一格
func cell_rect(graph: MapGraph, rect: Rect2, col: int, row: int) -> Rect2:
	var mid := float(int(_grid_of(graph)["max_row"])) / 2.0
	var at := Vector2(rect.position.x + MARGIN + STEP * float(col), rect.position.y + rect.size.y / 2.0 + ROW_STEP * (float(row) - mid))
	return Rect2(at - Vector2(STEP, ROW_STEP) / 2.0, Vector2(STEP, ROW_STEP))


## 棋盘上空着的格子。档位与侵蚀默认都按列：越往右越深、越晚被侵蚀
func free_slots(graph: MapGraph, rect: Rect2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var board := board_of(graph)
	if board == Vector2i.ZERO:
		return out
	var g := _grid_of(graph)
	var taken := {}
	for id in graph.node_ids():
		taken[Vector2i(int(g["cols"][id]), int(g["rows"][id]))] = true
	for row in board.y:
		for col in board.x:
			if taken.has(Vector2i(col, row)):
				continue
			var place := {"col": col, "row": row}
			out.append({"pos": cell_rect(graph, rect, col, row).get_center(), "layout": place}.merged(default_ranks(place)))
	return out


func slot_reach() -> float:
	return ROW_STEP * 0.45


func default_ranks(place: Dictionary) -> Dictionary:
	var col := int(place.get("col", 0))
	return {"tier": col, "erosion_band": col}


func draw_edge(
	canvas: CanvasItem, _graph: MapGraph, edge: MapEdge, a: Vector2, b: Vector2,
	color: Color, width: float, _rect: Rect2 = Rect2()
) -> void:
	canvas.draw_line(a, b, color, width, true)
	if edge.directed:
		draw_arrow(canvas, a, a.lerp(b, 0.62), color, 2.4)     # 画在路中间：节点是屏幕定长的，缩小时会盖住靠近终点的箭头


## 棋盘：外框加格线
func draw_backdrop(canvas: CanvasItem, graph: MapGraph, rect: Rect2) -> void:
	var board := board_of(graph)
	if board == Vector2i.ZERO:
		return
	var area := cell_rect(graph, rect, 0, 0).merge(cell_rect(graph, rect, board.x - 1, board.y - 1))
	# 线宽 -1 = 缩到多小都是一像素，不会缩没
	for col in range(1, board.x):
		var x := area.position.x + STEP * float(col)
		canvas.draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), UiPalette.LINE.lightened(0.12))
	for row in range(1, board.y):
		var y := area.position.y + ROW_STEP * float(row)
		canvas.draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), UiPalette.LINE.lightened(0.12))
	canvas.draw_rect(area, UiPalette.LINE.lightened(0.5), false)
