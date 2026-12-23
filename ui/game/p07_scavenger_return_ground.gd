## P07-L2-08 the ground where you stand, as a strip: each item a small box at its spot (the middle part of the ground,
## [constant SPAN]), framed by quality, with the number the keys and the trace give it. What just landed falls in from above, one
## after another [constant P07ScavengerReturn.LAND_GAP] s apart; with reduced motion it is simply there. Drawn only.
class_name P07ScavengerReturnGround
extends Control

const R := preload("res://core/run/faith/p07_scavenger_return.gd")
## The part of the ground across (normalised x) the strip shows; spots outside it sit at its edge
const SPAN := Vector2(0.3, 0.7)
const BOX := Vector2(34, 26)
const FALL := 0.22
const DROP := 30.0
const INK := Color("f6e8cd")
const DIM := Color("8a7e6a")
const GREEN := Color("8fcf7a")
const FLOOR := Color(0.13, 0.12, 0.1, 0.9)

var practice: P07ScavengerReturnPractice = null
## uid → {delay, fall} of what just landed here (empty = nothing falls)
var plan: Dictionary = {}
var _t := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(560, 78)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Show the ground under [param p]; [param landed] = the batch rows that just landed ([{uid, delay, fall}])
func show_ground(p: P07ScavengerReturnPractice, landed: Array) -> void:
	practice = p
	plan.clear()
	for row in landed:
		plan[int(row["uid"])] = {"delay": float(row["delay"]), "fall": bool(row["fall"])}
	_t = 0.0
	set_process(not plan.is_empty())
	queue_redraw()


## Everything at rest (no fall left)
func settle() -> void:
	_t = 99.0
	set_process(false)
	queue_redraw()


func is_settled() -> bool:
	for u in plan:
		var row: Dictionary = plan[u]
		if bool(row["fall"]) and _t < float(row["delay"]) + FALL:
			return false
	return true


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if is_settled():
		set_process(false)


## Where [param uid]'s box sits now (its top-left), and whether it is shown yet
func box_at(uid: int, spot: Vector2) -> Array:
	var x := clampf((spot.x - SPAN.x) / (SPAN.y - SPAN.x), 0.0, 1.0)
	var pos := Vector2(4.0 + x * (size.x - BOX.x - 8.0), size.y * 0.5 - BOX.y * 0.5)
	if not plan.has(uid) or not bool(plan[uid]["fall"]):
		return [pos, true]
	var t := _t - float(plan[uid]["delay"])
	if t < 0.0:
		return [pos, false]
	return [pos - Vector2(0, DROP * maxf(0.0, 1.0 - t / FALL)), true]


func _draw() -> void:
	draw_rect(Rect2(Vector2(0, size.y * 0.5 + BOX.y * 0.5 + 2.0), Vector2(size.x, 3.0)), DIM)
	if practice == null:
		return
	var g := practice.ground_of(practice.here())
	var font := UiPalette.cjk_font()
	for inst in g.items():
		var u := (inst as ItemInstance).uid
		var b := box_at(u, g.spot_of(u))
		if not bool(b[1]):
			continue
		var r := Rect2(b[0], BOX)
		draw_rect(r, FLOOR)
		draw_rect(r, GREEN if (inst as ItemInstance).def.rarity == 1 else INK, false, 2.0)
		var num := str(u - P07ScavengerReturnPractice.UID_BASE + 1)
		var nw := font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(font, r.position + Vector2((BOX.x - nw) * 0.5, BOX.y * 0.5 + 5.0), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK)
