## 今天的路那一页结算旁边的一排小图标，点一颗做一件事。图标是墨线画的（[SettleMark]），停上去写名字
class_name SettleRow
extends HFlowContainer

const KEY := 44.0


func _init() -> void:
	name = "Side"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## 加一颗，点了做 [param act]
func add_act(id: StringName, tip: String, act: Callable) -> Button:
	var b := UiTheme.make_stone_button("", act, false, Vector2.ONE * KEY)
	b.name = "Key_" + String(id)
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_ALL
	var mark := SettleMark.new()
	mark.id = id
	b.add_child(mark)
	mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(b)
	return b


class SettleMark extends Control:
	const DARK := Color("2e2219")
	const W := 2.4
	var id: StringName = &""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## 画在 24 × 24 的格子里，再放大到键心
	func _draw() -> void:
		var k := minf(size.x, size.y) * 0.6 / 24.0
		draw_set_transform(size * 0.5 - Vector2.ONE * 12.0 * k, 0.0, Vector2.ONE * k)
		match id:
			&"loss":     # 断剑
				_line([4, 20, 13, 11, 11, 8, 14, 7])
				_line([5, 14, 10, 19])
				_line([16, 9, 21, 3])
			&"copy":     # 两张纸
				draw_rect(Rect2(3, 7, 12, 14), DARK, false, W)
				_line([8, 4, 8, 3, 21, 3, 21, 17, 18, 17])

	func _line(xy: Array) -> void:
		var pts := PackedVector2Array()
		for i in range(0, xy.size(), 2):
			pts.append(Vector2(xy[i], xy[i + 1]))
		draw_polyline(pts, DARK, W, true)
