## 出征三步的导航（草图 preparation.html 顶上那一排）：每步一颗木键，写第几步、做什么，右头写这一步现在选了什么。
## 去过的步能直接点回去，没去过的压灰；正在看的按下。只管画和报，换页由出征页做（[signal asked]）
class_name StepBar
extends HBoxContainer

signal asked(step: int)

const HEIGHT := 60.0
const NOTE_SIZE := 16
const PAD := 20.0
## 左边的名字和右头那句之间至少隔多少；右头那句最小缩到几号
const GAP := 10.0
const NOTE_FLOOR := 10

var keys: Array[Button] = []
var notes: Array[Label] = []


func setup(titles: Array[String]) -> StepBar:
	name = "StepBar"
	UiTheme.spacing(self, 12)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in titles.size():
		var key := UiTheme.make_home_button("%d　%s" % [i + 1, titles[i]], func(): _press(i), false, Vector2(0, HEIGHT))
		key.name = "Step%d" % (i + 1)
		key.theme_type_variation = UiTheme.BUTTON_SETUP_CHAR
		key.toggle_mode = true
		key.alignment = HORIZONTAL_ALIGNMENT_LEFT
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(key)
		keys.append(key)
		var note := UiTheme.make_label("", NOTE_SIZE)
		note.name = "Note"
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key.add_child(note)
		note.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		note.offset_right = -PAD
		notes.append(note)
		key.resized.connect(_fit_note.bind(i))
	return self


## 右头那句让开左边的名字：一行放不下就折行，再放不下才缩字
func _fit_note(i: int) -> void:
	var key := keys[i]
	var note := notes[i]
	var left := key.get_theme_stylebox("normal").get_margin(SIDE_LEFT) \
			+ key.get_theme_font("font").get_string_size(key.text, HORIZONTAL_ALIGNMENT_LEFT, -1, key.get_theme_font_size("font_size")).x + GAP
	note.offset_left = left
	var room := key.size.x - left - PAD
	TextFit.shrink_words(note, room, UiTheme.sz(NOTE_SIZE), NOTE_FLOOR)
	var px := note.get_theme_font_size("font_size")
	while px > NOTE_FLOOR and note.get_theme_font("font").get_multiline_string_size(note.text, HORIZONTAL_ALIGNMENT_RIGHT, room, px).y > HEIGHT - GAP:
		px -= 1
	TextFit.set_size(note, px)


## 按下的那颗自己弹回原样：换没换页由出征页说了算（[method show_step]）
func _press(i: int) -> void:
	keys[i].set_pressed_no_signal(not keys[i].button_pressed)
	asked.emit(i)


## [param reached] = 去到过的最后一步；[param texts] = 每步右头那句（没去过的不写）
func show_step(at: int, reached: int, texts: Array[String]) -> void:
	for i in keys.size():
		keys[i].set_pressed_no_signal(i == at)
		keys[i].disabled = i > reached
		notes[i].text = texts[i] if i <= reached else ""
		_fit_note(i)
		UiTheme.fixed_color(notes[i], UiPalette.FG if i == at else UiTheme.INK)
