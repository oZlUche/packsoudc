## MARK-01：图上有自己的记号时才出现的一小条 —— 换下一面旗的样子、把画的路擦掉
class_name PenBar
extends PanelContainer

signal picked(kind: int)
signal wiped

var _flags: Array[Button] = []
var _wipe: Button


func _init() -> void:
	name = "PenBar"
	UiTheme.panel(self, 8)
	var row := UiTheme.hbox(6)
	add_child(row)
	for i in MapPen.KINDS:
		var b := UiTheme.make_stone_button("", func() -> void: picked.emit(i), false, Vector2(46, 46))
		b.name = "Flag_%d" % i
		b.toggle_mode = true
		b.draw.connect(func() -> void: PenMarks.flag(b, b.size * Vector2(0.34, 0.82), i, b.size.y * 0.64))
		row.add_child(b)
		_flags.append(b)
	_wipe = UiTheme.make_stone_button(UiText.t("pen.wipe"), func() -> void: wiped.emit(), false, Vector2(0, 46), 17)
	_wipe.name = "Wipe"
	row.add_child(_wipe)


func show_pen(pen: MapPen) -> void:
	visible = not pen.is_empty()
	for i in _flags.size():
		_flags[i].set_pressed_no_signal(i == pen.kind)
	_wipe.visible = pen.steps() > 0
	reset_size()
