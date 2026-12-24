## MAP06-A 林中空地（缠根林海）的布局：入口那块在最左，首领那块在最右，两边的路一上一下弯过去；块里的点绕成一小圈。
## 每块空地底下一团圆斑，按偏向上色，上沿挂一枚小牌（图标加名字）—— 还没走进小路就看得见那边是什么地方
class_name GladeMapLayout
extends LatticeMapLayout

## 圆斑比一小圈的半径（[constant GladeSpots.POINT_RADIUS]）大多少
const BLOB_PAD := 50.0
const EDGE_PAD := 70.0
const TINTS := {"": Color("8d8778"), "hunt": Color("a8553f"), "herb": Color("5f8f56"), "camp": Color("b08d3c")}
const ICONS := {"hunt": "tags/beast_part", "herb": "tags/herb", "camp": "tags/supply"}
const PLATE := Color(0.10, 0.09, 0.08, 0.86)
const PLATE_TEXT := Color("efe6cf")
const PLATE_H := 28.0
const FONT_PX := 16


static func glades_of(graph: MapGraph) -> Array:
	return graph.layout_meta.get("glades", [])


static func _blob_radius(glade: Dictionary) -> float:
	return GladeSpots.radius_of(glade) + BLOB_PAD


func canvas_size(graph: MapGraph) -> Vector2:
	var most := 0.0
	for g: Dictionary in glades_of(graph):
		most = maxf(most, _blob_radius(g))
	return (GladeSpots.axes(graph) + Vector2.ONE * (most + EDGE_PAD)) * 2.0


## 第 [param r] 块空地的中心
func center_of(graph: MapGraph, rect: Rect2, r: int) -> Vector2:
	return rect.get_center() + GladeSpots.center_of(graph, r)


## 圆斑：[{center, radius, bias}]（局内衬底和开局预览同一份）
func blobs(graph: MapGraph, rect: Rect2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var glades := glades_of(graph)
	for r in glades.size():
		out.append({"center": center_of(graph, rect, r), "radius": _blob_radius(glades[r]), "bias": String(glades[r]["bias"])})
	return out


func positions(graph: MapGraph, rect: Rect2) -> Dictionary:
	var out := GladeSpots.positions(graph)
	for id: int in out:
		out[id] += rect.get_center()
	return out


## 空地里不留空位：编辑器不往上加点
func free_slots(_graph: MapGraph, _rect: Rect2) -> Array[Dictionary]:
	return [] as Array[Dictionary]


## 格阵的横线和格点这里没有
func draw_backdrop(_canvas: CanvasItem, _graph: MapGraph, _rect: Rect2) -> void:
	pass


func draw_ground(canvas: CanvasItem, graph: MapGraph, rect: Rect2) -> void:
	for b in blobs(graph, rect):
		draw_blob(canvas, b["center"], b["radius"], b["bias"], 1.0)


## 一团圆斑和上沿的小牌；[param k] = 画多大（开局预览缩小了画）
static func draw_blob(canvas: CanvasItem, at: Vector2, radius: float, bias: String, k: float) -> void:
	var tint: Color = TINTS.get(bias, TINTS[""])
	canvas.draw_circle(at, radius, Color(tint, 0.10))
	canvas.draw_circle(at, radius * 0.86, Color(tint, 0.12))
	canvas.draw_arc(at, radius, 0.0, TAU, 64, Color(tint, 0.55), maxf(1.0, 2.0 * k), true)
	if bias == "":
		return
	var px := maxi(13, roundi(FONT_PX * k))
	var h := maxf(22.0, PLATE_H * k)
	var name_ := UiText.t("map.glade_" + bias)
	var font := UiPalette.cjk_font()
	var icon := UiTheme.art_cached(String(ICONS.get(bias, "")))
	var icon_w := h if icon != null else 6.0
	var w := font.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + icon_w + 10.0
	var plate := Rect2(at + Vector2(-w * 0.5, -radius - h * 0.5), Vector2(w, h))
	canvas.draw_rect(plate, PLATE)
	canvas.draw_rect(plate, tint, false, 1.5)
	if icon != null:
		canvas.draw_texture_rect(icon, Rect2(plate.position + Vector2(3, 3), Vector2(h - 6.0, h - 6.0)), false)
	canvas.draw_string(font, plate.position + Vector2(icon_w + 2.0, (h + font.get_ascent(px) - font.get_descent(px)) * 0.5), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, px, PLATE_TEXT)
