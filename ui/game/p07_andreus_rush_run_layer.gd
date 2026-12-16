## P07-L1-08：地图上的暗记层（[P07AndreusRushRun]）。盖在 [MapView] 上、不接鼠标，跟着地图的平移缩放重画：
## 每一记从留记的那个点朝战斗点画一支短箭头（方向），战斗点下方一张纸签写「+记多削 · 共削」。没拿暗记 / 改信暂停时什么也不画
class_name P07AndreusRushRunLayer
extends Control

const ARROW := Color("7a2e1c")
const ARROW_W := 3.0
## 箭头从这条路的几成处画到几成处（靠近战斗点那一头）
const FROM_T := 0.35
const TO_T := 0.78
const HEAD := 9.0
const TAG_GAP := 30.0

var flow: GameFlow = null
var view: MapView = null
## 这一帧画了什么（测试看）：[{at, from, text}]
var drawn: Array[Dictionary] = []


func _init(p_flow: GameFlow, p_view: MapView) -> void:
	flow = p_flow
	view = p_view
	name = "AndreusMarks"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if view != null:
		view.draw.connect(queue_redraw)


## 一个点的纸签字
static func badge(row: Dictionary) -> String:
	return P07AndreusRushRun.tx("badge") % [int(row["extra"]), int(row["pct"])]


func rows() -> Array[Dictionary]:
	return P07AndreusRushRun.view(flow.run) if flow != null and flow.run != null else [] as Array[Dictionary]


func _draw() -> void:
	drawn.clear()
	if view == null or flow == null or flow.run == null:
		return
	var list := rows()
	if list.is_empty():
		return
	var pos := view.positions()
	var font := UiPalette.cjk_font()
	var sb := UiTheme.art_box(UiTheme.ART_MAP_TAG)
	var k := clampf(view.zoom, 0.6, 1.6)
	for row in list:
		var at := int(row["at"])
		if not pos.has(at):
			continue
		var b := view.to_screen(pos[at])
		for f in row["from"]:
			if not pos.has(int(f)):
				continue
			var a := view.to_screen(pos[int(f)])
			var s := a.lerp(b, FROM_T)
			var e := a.lerp(b, TO_T)
			draw_line(s, e, ARROW, ARROW_W * k, true)
			var dir := (e - s).normalized()
			var side := Vector2(-dir.y, dir.x)
			draw_colored_polygon(PackedVector2Array([e + dir * HEAD * k, e - dir * HEAD * 0.4 * k + side * HEAD * 0.7 * k,
				e - dir * HEAD * 0.4 * k - side * HEAD * 0.7 * k]), ARROW)
		var text := badge(row)
		drawn.append({"at": at, "from": (row["from"] as Array).duplicate(), "text": text})
		if font == null:
			continue
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, MapView.TAG_FONT).x
		var c := b + Vector2(0.0, -(MapView.NODE_RADIUS + TAG_GAP) * k)
		var box := Rect2(c - Vector2(tw * 0.5 + 8.0, MapView.TAG_H * 0.5), Vector2(tw + 16.0, MapView.TAG_H))
		if sb != null:
			draw_style_box(sb, box)
		draw_string(font, Vector2(box.position.x + 8.0, box.position.y + MapView.TAG_H * 0.5 + MapView.TAG_FONT * 0.36), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, MapView.TAG_FONT, ARROW)
