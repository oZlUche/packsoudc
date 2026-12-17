## P07-T16 the trial's map: L2-07's FULL sample drawn as [P07StarRerollMap] draws it, with the given route on top, the
## nodes this trial lets you change now, the changed ones, the pick, where you stand and the goal node. Drawn only.
class_name P07TrialStarMap
extends Control

const BASE := preload("res://ui/game/p07_star_reroll_map.gd")
const INK := BASE.INK
const GOLD := BASE.GOLD
const DIM := BASE.DIM
const CHANGED := BASE.CHANGED
const FILL := BASE.FILL
const HERE := BASE.HERE
const BACK := BASE.BACK
const GOAL := Color("a8d08d")
const RADIUS := BASE.RADIUS

var trial: P07TrialStar = null


func _init() -> void:
	custom_minimum_size = Vector2(560, BASE.ORIGIN.y + 3.0 * BASE.STEP.y + RADIUS + 22.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_trial(t: P07TrialStar) -> void:
	trial = t
	var rows := 0.0
	if t != null:
		for id in t.practice.graph().node_ids():
			rows = maxf(rows, float(t.practice.graph().get_node(id).layout.get("row", 0)))
	custom_minimum_size.y = BASE.ORIGIN.y + rows * BASE.STEP.y + RADIUS + 22.0
	queue_redraw()


func _on_route(a: int, b: int) -> bool:
	var r := trial.route()
	for k in r.size() - 1:
		if (int(r[k]) == a and int(r[k + 1]) == b) or (int(r[k]) == b and int(r[k + 1]) == a):
			return true
	return false


func _draw() -> void:
	if trial == null:
		return
	var g := trial.practice.graph()
	var font := UiPalette.cjk_font()
	for e in g.edges:
		var a := BASE.at(g.get_node(e.from_id))
		var b := BASE.at(g.get_node(e.to_id))
		var dir := (b - a).normalized()
		var from := a + dir * RADIUS
		var to := b - dir * RADIUS
		var road := _on_route(e.from_id, e.to_id)
		draw_line(from, to, GOLD if road else DIM, 4.0 if road else 2.0)
		if e.directed:
			var tip := from + dir * 13.0 if dir.y < -0.3 else to
			var side := Vector2(-dir.y, dir.x) * 5.0
			draw_colored_polygon(PackedVector2Array([tip, tip - dir * 10.0 + side, tip - dir * 10.0 - side]), INK)
	var goal_node := P07TrialStar.GOAL_NODE if trial.goal() else -1
	for id in g.node_ids():
		var n := g.get_node(id)
		var c := BASE.at(n)
		var ok := trial.shown().has(id) and trial.why_of(id) == ""
		var ring := GOLD if ok else DIM
		if P07StarReroll.changed_at(trial.practice.record, id):
			ring = CHANGED
		draw_circle(c, RADIUS, HERE if id == trial.here() else FILL)
		draw_arc(c, RADIUS, 0.0, TAU, 32, ring, 3.0 if ok or id == trial.draft else 1.5)
		if id == trial.draft:
			draw_arc(c, RADIUS + 4.0, 0.0, TAU, 32, INK, 2.0)
		if id == goal_node:
			draw_arc(c, RADIUS + 7.0, 0.0, TAU, 40, GOAL, 2.0)
		var num := str(id)
		var nw := font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, c + Vector2(-nw * 0.5, 5), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
		var t := NodeEvents.effective_type(n)
		var label := NodeText.label_of(t) if t != &"random" else "?"
		var lw := minf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, BASE.STEP.x + 8.0)
		var lx := clampf(c.x - lw * 0.5, 3.0, maxf(3.0, size.x - lw - 3.0))
		draw_rect(Rect2(Vector2(lx - 3.0, c.y + RADIUS + 2.0), Vector2(lw + 6.0, 16.0)), BACK)
		draw_string(font, Vector2(lx, c.y + RADIUS + 14.0), label, HORIZONTAL_ALIGNMENT_LEFT, lw + 1.0, 12, INK if ok else DIM)
