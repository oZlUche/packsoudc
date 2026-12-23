## P07-L2-07 the star-change practice's sample map: nodes on their grid, roads (one-way roads with a head), where you
## stand, the nodes you may change now, the changed ones, the picked target and the markers of 04P2. Drawn only.
class_name P07StarRerollMap
extends Control

const STEP := Vector2(98, 64)
const ORIGIN := Vector2(34, 26)
const RADIUS := 15.0
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("8a7e6a")
const CHANGED := Color("8fc7c0")
const FILL := Color("2b2722")
const HERE := Color("5a4a2e")
## Behind a type name, so a road under it does not cut the word
const BACK := Color(0.13, 0.12, 0.1, 0.9)

var practice: P07StarRerollPractice = null
var target := -1
var far := false


func _init() -> void:
	custom_minimum_size = Vector2(572, ORIGIN.y + 3.0 * STEP.y + RADIUS + 22.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_practice(p: P07StarRerollPractice, picked: int, use_far: bool) -> void:
	practice = p
	target = picked
	far = use_far
	var rows := 0.0
	if p != null:
		for id in p.graph().node_ids():
			rows = maxf(rows, float(p.graph().get_node(id).layout.get("row", 0)))
	custom_minimum_size.y = ORIGIN.y + rows * STEP.y + RADIUS + 22.0     # as tall as this map's rows and their names
	queue_redraw()


static func at(node: MapNode) -> Vector2:
	return ORIGIN + Vector2(float(node.layout.get("col", 0)) * STEP.x, float(node.layout.get("row", 0)) * STEP.y)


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
		draw_line(from, to, DIM, 2.0)
		if e.directed:     # the head clear of the names under the nodes: a road going up shows it near its start
			var tip := from + dir * 13.0 if dir.y < -0.3 else to
			var side := Vector2(-dir.y, dir.x) * 5.0
			draw_colored_polygon(PackedVector2Array([tip, tip - dir * 10.0 + side, tip - dir * 10.0 - side]), INK)
	var why := {}
	for row in practice.rows(far):
		why[int(row["id"])] = String(row["why"])
	var off := practice.skill_why() != P07StarReroll.W_OK     # no use left, or a result waits: no gold ring
	var marked := {}
	for m in practice.markers():
		marked[int(m["target"])] = true
	for id in g.node_ids():
		var n := g.get_node(id)
		var c := at(n)
		var ok := not off and String(why.get(id, "x")) == ""
		var ring := GOLD if ok else DIM
		if P07StarReroll.changed_at(practice.record, id):
			ring = CHANGED
		draw_circle(c, RADIUS, HERE if id == practice.here() else FILL)
		draw_arc(c, RADIUS, 0.0, TAU, 32, ring, 3.0 if ok or id == target else 1.5)
		if id == target:
			draw_arc(c, RADIUS + 4.0, 0.0, TAU, 32, INK, 2.0)
		if marked.has(id):
			var d := c + Vector2(RADIUS, -RADIUS)
			draw_colored_polygon(PackedVector2Array([d + Vector2(0, -5), d + Vector2(5, 0), d + Vector2(0, 5), d + Vector2(-5, 0)]), GOLD)
		var num := str(id)
		var nw := font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, c + Vector2(-nw * 0.5, 5), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
		var label := NodeText.label_of(NodeEvents.effective_type(n)) if NodeEvents.effective_type(n) != &"random" else "?"
		var lw := minf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, STEP.x + 8.0)
		var lx := clampf(c.x - lw * 0.5, 3.0, maxf(3.0, size.x - lw - 3.0))     # a long name at either edge stays on the map
		draw_rect(Rect2(Vector2(lx - 3.0, c.y + RADIUS + 2.0), Vector2(lw + 6.0, 16.0)), BACK)
		draw_string(font, Vector2(lx, c.y + RADIUS + 14.0), label, HORIZONTAL_ALIGNMENT_LEFT, lw + 1.0, 12, INK if ok else DIM)
