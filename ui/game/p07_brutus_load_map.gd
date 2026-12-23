## P07-L2-10 the load practice's sample map: nodes on their grid, roads (a long road shows its base time 2, the portal
## is dashed), where you stand (filled), the neighbours a move can reach now (gold ring; dim when the bill refuses it),
## the normal nodes a light walk counted this chapter (a gold dot), the start, the shop and the exit (squares) and the
## goods left on a node's ground (a diamond with the count). Drawn only.
class_name P07BrutusLoadMap
extends Control

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const STEP := Vector2(108, 74)
const ORIGIN := Vector2(36, 30)
const RADIUS := 15.0
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("8a7e6a")
const ROUTE := Color("8fc7c0")
const FILL := Color("2b2722")
const HERE := Color("5a4a2e")
const BACK := Color(0.13, 0.12, 0.1, 0.9)

var practice: P07BrutusLoadPractice = null


func _init() -> void:
	custom_minimum_size = Vector2(500, ORIGIN.y + 2.0 * STEP.y + RADIUS + 24.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_practice(p: P07BrutusLoadPractice) -> void:
	practice = p
	queue_redraw()


static func at(node: MapNode) -> Vector2:
	return ORIGIN + Vector2(float(node.layout.get("col", 0)) * STEP.x, float(node.layout.get("row", 0)) * STEP.y)


## The node ids a 03P2 light walk counted this chapter
static func counted_now(p: P07BrutusLoadPractice) -> Array[int]:
	var out: Array[int] = []
	for k in p.p2()["counted"]:
		var parts := String(k).split(":")
		if parts.size() == 2 and int(parts[0]) == p.chapter():
			out.append(int(parts[1]))
	return out


func _draw() -> void:
	if practice == null:
		return
	var g := practice.graph()
	var font := UiPalette.cjk_font()
	for e in g.edges:
		var a := at(g.get_node(e.from_id))
		var b := at(g.get_node(e.to_id))
		var dir := (b - a).normalized()
		var from := a + dir * RADIUS
		var to := b - dir * RADIUS
		if e.is_portal():
			draw_dashed_line(from, to, ROUTE, 2.0, 6.0)
		else:
			draw_line(from, to, DIM, 2.0)
		if e.action_cost > 1:
			var mid := (a + b) * 0.5
			var tag := str(e.action_cost)
			var tw := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_rect(Rect2(mid - Vector2(tw * 0.5 + 4.0, 9.0), Vector2(tw + 8.0, 17.0)), BACK)
			draw_string(font, mid + Vector2(-tw * 0.5, 5.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
	var counted := counted_now(practice)
	for id in g.node_ids():
		var n := g.get_node(id)
		var c := at(n)
		var b := practice.look(id) if id != practice.here() else {}
		var near := not b.is_empty() and String(b["why"]) != P07BrutusLoadPractice.X_NO_ROAD
		var open := near and String(b["why"]) == R.W_OK
		var ring := GOLD if open else DIM
		var square := practice.origin_of(id) != "pool"
		var box := Rect2(c - Vector2(RADIUS, RADIUS), Vector2(RADIUS, RADIUS) * 2.0)
		if square:
			draw_rect(box, HERE if id == practice.here() else FILL)
			draw_rect(box, ring if near else DIM, false, 3.0 if open else 1.5)
		else:
			draw_circle(c, RADIUS, HERE if id == practice.here() else FILL)
			draw_arc(c, RADIUS, 0.0, TAU, 32, ring if near else DIM, 3.0 if open else 1.5)
		if counted.has(id):
			draw_circle(c + Vector2(-RADIUS, -RADIUS), 5.0, GOLD)
		var num := str(id)
		var nw := font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, c + Vector2(-nw * 0.5, 5), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
		var on := practice.ground_of(id).size()
		if on > 0:
			var d := c + Vector2(RADIUS + 3.0, -RADIUS)
			draw_colored_polygon(PackedVector2Array([d + Vector2(0, -6), d + Vector2(6, 0), d + Vector2(0, 6), d + Vector2(-6, 0)]), GOLD)
			draw_string(font, d + Vector2(8, 5), str(on), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD)
		var label := NodeText.label_of(n.type)
		var lw := minf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, STEP.x - 6.0)
		var lx := clampf(c.x - lw * 0.5, 3.0, maxf(3.0, size.x - lw - 3.0))
		draw_rect(Rect2(Vector2(lx - 3.0, c.y + RADIUS + 2.0), Vector2(lw + 6.0, 16.0)), BACK)
		draw_string(font, Vector2(lx, c.y + RADIUS + 14.0), label, HORIZONTAL_ALIGNMENT_LEFT, lw + 1.0, 12, INK if near or id == practice.here() else DIM)
