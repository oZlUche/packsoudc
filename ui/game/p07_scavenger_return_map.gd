## P07-L2-08 the scavenger practice's sample map: nodes on their grid, roads, where
## you stand, the nodes a walk back would look over now (gold ring), the ones looked over this chapter (found: filled
## gold dot, nothing: small dim dot), special nodes (square), the portal (dashed), the place marks where something
## lies on the ground (a diamond with the count) and the walk still ahead (a light line). Drawn only.
class_name P07ScavengerReturnMap
extends Control

const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const STEP := Vector2(110, 70)
const ORIGIN := Vector2(40, 28)
const RADIUS := 15.0
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("8a7e6a")
const ROUTE := Color("8fc7c0")
const FILL := Color("2b2722")
const HERE := Color("5a4a2e")
## Behind a type name, so a road under it does not cut the word
const BACK := Color(0.13, 0.12, 0.1, 0.9)

var practice: P07ScavengerReturnPractice = null


func _init() -> void:
	custom_minimum_size = Vector2(572, ORIGIN.y + 2.0 * STEP.y + RADIUS + 22.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_practice(p: P07ScavengerReturnPractice) -> void:
	practice = p
	var rows := 0.0
	if p != null:
		for id in p.graph().node_ids():
			rows = maxf(rows, float(p.graph().get_node(id).layout.get("row", 0)))
	custom_minimum_size.y = ORIGIN.y + rows * STEP.y + RADIUS + 22.0
	queue_redraw()


static func at(node: MapNode) -> Vector2:
	return ORIGIN + Vector2(float(node.layout.get("col", 0)) * STEP.x, float(node.layout.get("row", 0)) * STEP.y)


## Would a walking step into [param id] now be looked over ("" = yes)
static func judge_now(p: P07ScavengerReturnPractice, id: int) -> String:
	return R.judge_why(p.origin_of(id), true, p.travel().arrivals.has(id), not p.judged_of(id).is_empty(), p.hits(),
		id == P07ScavengerReturnMaps.start_id())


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
		if e.is_portal():     # a portal: dashed, stepping through it is not a walk
			draw_dashed_line(from, to, ROUTE, 2.0, 6.0)
		else:
			draw_line(from, to, DIM, 2.0)
		if e.directed:
			var side := Vector2(-dir.y, dir.x) * 5.0
			draw_colored_polygon(PackedVector2Array([to, to - dir * 10.0 + side, to - dir * 10.0 - side]), INK)
	var route: Array = practice.record["walk"]["route"]
	var last := at(g.get_node(practice.here()))
	for id in route:
		var nxt := at(g.get_node(int(id)))
		draw_line(last, nxt, ROUTE, 4.0)
		last = nxt
	var marks: Array = practice.record["marks"]
	for id in g.node_ids():
		var n := g.get_node(id)
		var c := at(n)
		var why := judge_now(practice, id)
		var ring := GOLD if why == R.J_OK else DIM
		var special := practice.origin_of(id) != "pool"
		if special:
			draw_rect(Rect2(c - Vector2(RADIUS, RADIUS), Vector2(RADIUS, RADIUS) * 2.0), HERE if id == practice.here() else FILL)
			draw_rect(Rect2(c - Vector2(RADIUS, RADIUS), Vector2(RADIUS, RADIUS) * 2.0), DIM, false, 1.5)
		else:
			draw_circle(c, RADIUS, HERE if id == practice.here() else FILL)
			draw_arc(c, RADIUS, 0.0, TAU, 32, ring, 3.0 if why == R.J_OK else 1.5)
		var res := String(practice.judged_of(id).get("result", ""))
		if practice.travel().is_holding() and id == int((practice.travel().held["intent"] as MoveIntent).to_id):
			res = ""     # a forced encounter first: what was found here is not shown yet
		var dot := c + Vector2(-RADIUS, -RADIUS)
		if res == "hit":
			draw_circle(dot, 5.0, GOLD)
		elif res != "":
			draw_circle(dot, 3.0, DIM)
		var num := str(id)
		var nw := font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, c + Vector2(-nw * 0.5, 5), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
		var on := practice.ground_of(id).item_count() if practice.grounds.has(id) else 0
		if marks.has(id) or on > 0:
			var d := c + Vector2(RADIUS + 2.0, -RADIUS)
			draw_colored_polygon(PackedVector2Array([d + Vector2(0, -6), d + Vector2(6, 0), d + Vector2(0, 6), d + Vector2(-6, 0)]), GOLD)
			if on > 0:
				draw_string(font, d + Vector2(8, 5), str(on), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD)
		var label := NodeText.label_of(n.type)
		var lw := minf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, STEP.x + 8.0)
		var lx := clampf(c.x - lw * 0.5, 3.0, maxf(3.0, size.x - lw - 3.0))
		draw_rect(Rect2(Vector2(lx - 3.0, c.y + RADIUS + 2.0), Vector2(lw + 6.0, 16.0)), BACK)
		draw_string(font, Vector2(lx, c.y + RADIUS + 14.0), label, HORIZONTAL_ALIGNMENT_LEFT, lw + 1.0, 12, INK if why == R.J_OK else DIM)
