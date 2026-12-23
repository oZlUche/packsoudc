## MAP06-A 林中空地（缠根林海）的布局：入口那块在最左，首领那块在最右，两边的路一上一下弯过去；块里的点绕成一小圈。
## 每块空地底下一团圆斑，按偏向上色，上沿挂一枚小牌（图标加名字）—— 还没走进小路就看得见那边是什么地方
class_name GladeMapLayout
extends LatticeMapLayout

## 一小圈的半径（按点数）；圆斑比它大一圈
const POINT_RADIUS := {3: 74.0, 4: 90.0, 5: 106.0}
const BLOB_PAD := 50.0
const EDGE_PAD := 70.0
## 椭圆的两个半轴（按空地数）
const AXES := {4: Vector2(350, 270), 5: Vector2(420, 330), 7: Vector2(580, 440)}
const TINTS := {"": Color("8d8778"), "hunt": Color("a8553f"), "herb": Color("5f8f56"), "camp": Color("b08d3c")}
const ICONS := {"hunt": "tags/beast_part", "herb": "tags/herb", "camp": "tags/supply"}
const PLATE := Color(0.10, 0.09, 0.08, 0.86)
const PLATE_TEXT := Color("efe6cf")
const PLATE_H := 28.0
const FONT_PX := 16
## 块里那一小圈试转几个角度，挑小路最短的
const TURNS := 24


static func glades_of(graph: MapGraph) -> Array:
	return graph.layout_meta.get("glades", [])


static func _axes(graph: MapGraph) -> Vector2:
	var n := glades_of(graph).size()
	return AXES.get(n, Vector2(90.0, 68.0) * float(n)) as Vector2


static func _blob_radius(glade: Dictionary) -> float:
	return float(POINT_RADIUS.get(int(glade.get("points", 5)), 106.0)) + BLOB_PAD


func canvas_size(graph: MapGraph) -> Vector2:
	var most := 0.0
	for g: Dictionary in glades_of(graph):
		most = maxf(most, _blob_radius(g))
	return (_axes(graph) + Vector2.ONE * (most + EDGE_PAD)) * 2.0


## 第 [param r] 块空地的中心
func center_of(graph: MapGraph, rect: Rect2, r: int) -> Vector2:
	var glades := glades_of(graph)
	var g: Dictionary = glades[r]
	var axes := _axes(graph)
	var angle := PI if r == 0 else 0.0
	if int(g["arm"]) >= 0:
		var t := PI * float(int(g["step"]) + 1) / float(int(g["of"]) + 1)     # 从左到右走了多少
		angle = PI + t if int(g["arm"]) == 0 else PI - t
	return rect.get_center() + Vector2(cos(angle) * axes.x, sin(angle) * axes.y)


## 圆斑：[{center, radius, bias}]（局内衬底和开局预览同一份）
func blobs(graph: MapGraph, rect: Rect2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var glades := glades_of(graph)
	for r in glades.size():
		out.append({"center": center_of(graph, rect, r), "radius": _blob_radius(glades[r]), "bias": String(glades[r]["bias"])})
	return out


func positions(graph: MapGraph, rect: Rect2) -> Dictionary:
	var out := {}
	var glades := glades_of(graph)
	var ring := GladeMapGenerator.ring_of(glades)
	for i in ring.size():
		var r := ring[i]
		var at := center_of(graph, rect, r)
		var k := int(glades[r]["points"])
		var next := center_of(graph, rect, ring[(i + 1) % ring.size()])
		var prev := center_of(graph, rect, ring[i - 1])
		var radius := float(POINT_RADIUS.get(k, 106.0))
		var best := INF
		var pick := [0.0, 1.0]
		for turn in TURNS:     # 两个小路口（0 号和对面那个）尽量朝着各自要去的空地
			for flip: float in [1.0, -1.0]:
				var spin := TAU * float(turn) / float(TURNS)
				@warning_ignore("integer_division")
				var away := _spot(at, radius, spin, flip, 0, k).distance_to(next) + _spot(at, radius, spin, flip, k / 2, k).distance_to(prev)
				if away < best - 0.01:
					best = away
					pick = [spin, flip]
		for id in graph.node_ids():
			var lay := graph.get_node(id).layout
			if int(lay.get("row", -1)) == r:
				out[id] = _spot(at, radius, pick[0], pick[1], int(lay.get("slot", 0)), k)
	return out


static func _spot(at: Vector2, radius: float, spin: float, flip: float, slot: int, k: int) -> Vector2:
	return at + Vector2.from_angle(spin + flip * TAU * float(slot) / float(k)) * radius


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
