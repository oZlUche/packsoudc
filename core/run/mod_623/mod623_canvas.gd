## MOD-623：独立画布。铺底色、画路与点（只为看位置），再用真实绘制入口（注入的绘制脚本的 draw_shape）画区块，最后画逐点提示圈。
## 普通点画灰点，被误染的普通点外面再加一圈细黑线，好在图上一眼找到（只标出来看，不是做法的一部分）。
class_name Mod623Canvas
extends Control

const NODE_COL := [Color(0.55, 0.55, 0.55), Color(0.85, 0.55, 0.15), Color(0.80, 0.18, 0.12)]

var zs = null
var graph: MapGraph = null
var screen: Dictionary = {}
var built: Dictionary = {}
var marked: Array = []
var node_r := 21.0
var bg := Color.BLACK
var light := false


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), bg)
	if zs == null or graph == null:
		return
	var line := Color(0.35, 0.3, 0.25, 0.8) if light else Color(0.75, 0.72, 0.65, 0.6)
	for e in graph.edges:
		if screen.has(e.from_id) and screen.has(e.to_id):
			draw_line(screen[e.from_id], screen[e.to_id], line, 2.0, true)
	for s in built.get("shapes", []):
		zs.draw_shape(self, s, light)
	var k: Dictionary = zs.get_script_constant_map()
	for h in built.get("hints", []):
		var col: Color = k["EDGE_HIGH"] if int(h["level"]) >= 2 else k["EDGE_MID"]
		if not light:
			col = col.lightened(float(k["DARK_EDGE_LIFT"]))
		zs.dashed_loop(self, h["ring"], col, float(k["EDGE_WIDTH"]), 5.0, 4.0)
	for id in screen:
		var lv := clampi(graph.get_node(id).danger, 0, 2)
		draw_circle(screen[id], node_r * 0.55, NODE_COL[lv])
		draw_arc(screen[id], node_r, 0.0, TAU, 32, Color(line, 0.5), 1.0, true)
	var ink := Color(0.05, 0.05, 0.05) if light else Color(0.95, 0.95, 0.95)
	for id in marked:
		draw_arc(screen[id], node_r + 3.0, 0.0, TAU, 32, ink, 1.5, true)
