## LOSS-01：盖在一张棋盘上的记号 —— 每件底边一条（长短 = 占多少）、一个数、整件盖一层色、最重的那件描一圈
class_name RecapMarks
extends Control

const RED := Color("c22a1c")
const GREY := Color(0.32, 0.32, 0.32, 0.72)
const TRACK := Color(0.0, 0.0, 0.0, 0.6)
const FILL := Color("ffc928")
const INK := Color("fbf2de")
const LINE := Color("2a1a10")
const BAR_H := 7.0
const FONT_SIZE := 17

var view: InventoryView = null
var marks: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func set_marks(p_marks: Dictionary) -> void:
	marks = p_marks
	queue_redraw()


func _draw() -> void:
	var font := UiPalette.cjk_font_bold()
	var px := UiTheme.sz(FONT_SIZE)
	var words: Array[Array] = []
	var wide := view.inventory.size.x * view.cell_px
	for uid: int in marks:
		var item := view.inventory.get_item(uid)
		if item == null:
			continue
		var m: Dictionary = marks[uid]
		var box := view.item_rect(uid)
		if m.has("veil"):
			for c in item.cells():
				draw_rect(Rect2(view.cell_origin_px(item.origin + c), Vector2.ONE * view.cell_px), m["veil"])
		if m.has("bar"):
			var track := Rect2(box.position.x + 4.0, box.end.y - BAR_H - 4.0, box.size.x - 8.0, BAR_H)
			draw_rect(track.grow(1.0), TRACK)
			draw_rect(Rect2(track.position, Vector2(track.size.x * clampf(m["bar"], 0.0, 1.0), BAR_H)), FILL)
		if m.has("ring"):
			draw_rect(box.grow(-2.0), RED, false, 4.0)
		if m.has("text"):
			words.append([m["text"], Vector2(box.get_center().x, box.end.y - BAR_H - 8.0 - px * 0.4)])
	for w in words:     # 字最后画，免得被旁边那件的色盖住
		var sz := font.get_string_size(w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		var spot: Vector2 = w[1]
		spot = Vector2(clampf(spot.x - sz.x * 0.5, 2.0, maxf(2.0, wide - sz.x - 2.0)), spot.y + px * 0.35).round()
		draw_string_outline(font, spot, w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, LINE)
		draw_string(font, spot, w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px, INK)
