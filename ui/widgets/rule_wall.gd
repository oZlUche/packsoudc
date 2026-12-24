## RULE-RUN-01：陈列室墙上的规矩。五条各一列，守到底一趟划一道，停上去写谁、哪张图、走了几步；
## 每个角色都划过，那一列的字变金色
class_name RuleWall
extends HBoxContainer

const COL_W := 76.0
const MARKS_H := 150.0
const INK := Color("2e2219")
const GOLD := Color("9a6a12")
const SCRATCH := Color("5b4632")


## [param tip_of] = `func(一行) -> String`；[param full] = `func(规矩) -> bool`
func show_marks(marks: Dictionary, tip_of: Callable, full: Callable) -> void:
	UiTheme.clear_children(self)
	add_theme_constant_override("separation", 5)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for rule in BoardVow.ALL:
		var col := UiTheme.vbox(6)
		col.name = String(rule)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(col)
		var done := bool(full.call(rule))
		var head := UiTheme.make_label(BoardVow.name_of(rule), 15, GOLD if done else INK)
		head.name = "Head"
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		head.custom_minimum_size = Vector2(COL_W, 52)
		head.tooltip_text = BoardVow.text_of(rule)
		head.mouse_filter = Control.MOUSE_FILTER_PASS
		col.add_child(head)
		var cut := Scratches.new()
		cut.name = "Marks"
		cut.rows = marks.get(String(rule), [])
		cut.tip_of = tip_of
		cut.color = GOLD if done else SCRATCH
		cut.custom_minimum_size = Vector2(COL_W, MARKS_H)
		col.add_child(cut)


## 一列划痕：五道一组，第五道横穿前四道
class Scratches:
	extends Control

	const GROUP := 5
	const STEP := 9.0
	const LEN := 22.0
	const GROUP_W := 36.0
	const ROW_H := 28.0
	const PER_LINE := 2

	var rows: Array = []
	var tip_of: Callable = Callable()
	var color := Color.BLACK


	## 画得下的那些：多了只画最近的几组
	func shown() -> Array:
		var most := GROUP * PER_LINE * int(size.y / ROW_H) if size.y > 0.0 else rows.size()
		return rows.slice(maxi(0, rows.size() - most))


	func _group_at(i: int) -> Vector2:
		var g := int(i / float(GROUP))
		return Vector2((size.x - PER_LINE * GROUP_W) * 0.5 + (g % PER_LINE) * GROUP_W, 3.0 + floorf(g / float(PER_LINE)) * ROW_H)


	## 第 i 道的两端。歪一点，像手划的
	func ends(i: int) -> Array[Vector2]:
		var at := _group_at(i)
		var k := i % GROUP
		var skew := float((i * 37) % 5) - 2.0
		if k == GROUP - 1:
			return [at + Vector2(-2.0, LEN * 0.75 + skew), at + Vector2(STEP * 3.0 + 3.0, LEN * 0.25 - skew)]
		return [at + Vector2(k * STEP + skew * 0.5, 0.0), at + Vector2(k * STEP - skew * 0.5, LEN + skew * 0.5)]


	func _draw() -> void:
		for i in shown().size():
			var e := ends(i)
			draw_line(e[0], e[1], color, 2.5, true)


	func _get_tooltip(at: Vector2) -> String:
		var list := shown()
		var best := ""
		var near := 7.0
		for i in list.size():
			var e := ends(i)
			var d := Geometry2D.get_closest_point_to_segment(at, e[0], e[1]).distance_to(at)
			if d < near:
				near = d
				best = String(tip_of.call(list[i]))
		return best
