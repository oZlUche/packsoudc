## 调几件：− [数] +。能直接打字、点进去后滚滚轮；打一个数当场就发，删空了等打完。
## 数由持有方定（多了截住），定完叫 [method show_count] 写回来；正打着的字不去动它
class_name CountStepper
extends HBoxContainer

## 想要 [param n] 件
signal wanted(n: int)

const STEP := Vector2(40, 40)
const BOX := Vector2(64, 40)

var minus: Button = null
var plus: Button = null
var count: LineEdit = null
var value := 0


func _init() -> void:
	add_theme_constant_override("separation", 4)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	minus = _step("−", -1)
	count = LineEdit.new()
	count.name = "Count"
	count.alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.max_length = 4
	count.custom_minimum_size = BOX
	count.text_changed.connect(func(text: String):
		if text.is_valid_int():
			wanted.emit(maxi(0, text.to_int())))
	count.focus_exited.connect(func(): count.text = str(value))
	count.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and count.has_focus() and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			wanted.emit(maxi(0, value + (1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1)))
			count.accept_event())
	add_child(count)
	plus = _step("+", 1)


func _step(text: String, by: int) -> Button:
	var b := UiTheme.make_stone_button(text, func(): wanted.emit(maxi(0, value + by)), false, STEP, 20)
	add_child(b)
	return b


## [param more]：还能不能再加
func show_count(n: int, more: bool) -> void:
	value = n
	minus.disabled = n <= 0
	plus.disabled = not more
	if count.has_focus() and (count.text == "" or count.text.to_int() == n):
		return
	count.text = str(n)
	count.caret_column = count.text.length()
