## P07-L2-09 the formation practice's board: Marcus's 8 x 6 grid with the phalera (gold), the weapons and shields as
## they lie (each item one colour, its number in its first cell), the four cells touching the phalera ringed and the
## picked items marked. Drawn only.
class_name P07MarcusFormationBoard
extends Control

const CELL := 40.0
const ORIGIN := Vector2(4, 4)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("6e6556")
const GRID := Color(0.96, 0.91, 0.8, 0.18)
const WEAPON := Color("a3563f")
const SHIELD := Color("4f7391")
const OTHER := Color("6d6a5f")
const NEXT := Color("e8c66a")

## {board, keys {key: uid}, phalera}
var built: Dictionary = {}
## Item numbers shown: {uid: n}
var numbers: Dictionary = {}
## Picked uids (a small mark in the corner)
var picked: Array = []


func _init() -> void:
	custom_minimum_size = ORIGIN * 2.0 + Vector2(8, 6) * CELL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_board(b: Dictionary, nums: Dictionary, marks: Array) -> void:
	built = b
	numbers = nums
	picked = marks
	var g := b.get("board", null) as GridInventory
	if g != null:
		custom_minimum_size = ORIGIN * 2.0 + Vector2(g.size) * CELL
	queue_redraw()


func _rect(c: Vector2i) -> Rect2:
	return Rect2(ORIGIN + Vector2(c) * CELL, Vector2(CELL, CELL))


func _draw() -> void:
	var g := built.get("board", null) as GridInventory
	if g == null:
		return
	var font := UiPalette.cjk_font()
	for y in g.size.y:
		for x in g.size.x:
			draw_rect(_rect(Vector2i(x, y)).grow(-1.0), Color(0.1, 0.09, 0.08, 0.55))
	var ph := P07MarcusFormation.phalera_of(g)
	for raw in g.items():
		var inst := raw as ItemInstance
		if inst == null or inst.def == null:
			continue
		var fill := OTHER
		if inst == ph:
			fill = GOLD
		elif P07MarcusFormation.is_weapon(inst.def):
			fill = WEAPON
		elif P07MarcusFormation.is_shield(inst.def):
			fill = SHIELD
		var first := Vector2i(99, 99)
		for c in inst.cells():
			var at := inst.origin + c
			draw_rect(_rect(at).grow(-3.0), fill)
			if at.y < first.y or (at.y == first.y and at.x < first.x):
				first = at
		if numbers.has(inst.uid):
			var label := str(numbers[inst.uid])
			draw_string(font, _rect(first).position + Vector2(8, 26), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)
		if picked.has(inst.uid):
			var r := _rect(first)
			draw_colored_polygon(PackedVector2Array([r.position + Vector2(r.size.x - 4, 4), r.position + Vector2(r.size.x - 4, 16),
				r.position + Vector2(r.size.x - 16, 4)]), INK)
	if ph != null:
		for d in P07MarcusFormation.DIRS:
			var c: Vector2i = ph.origin + (P07MarcusFormation.OFFSET[d] as Vector2i)
			if g.in_bounds(c):
				draw_rect(_rect(c).grow(-1.0), NEXT, false, 2.0)
	for y in g.size.y + 1:
		draw_line(ORIGIN + Vector2(0, y * CELL), ORIGIN + Vector2(g.size.x * CELL, y * CELL), GRID, 1.0)
	for x in g.size.x + 1:
		draw_line(ORIGIN + Vector2(x * CELL, 0), ORIGIN + Vector2(x * CELL, g.size.y * CELL), GRID, 1.0)
