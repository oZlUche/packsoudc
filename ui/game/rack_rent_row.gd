## RACK-01：开局第二页经尺键旁边的「租背架」—— 三种形状各一颗键，按下 = 摆上棋盘试，再按一次 = 不租了。
## 钱到出发那一刻才收（[RackRental]）；这里只画和转发，换哪一只由 [signal picked] 的听者做
class_name RackRentRow
extends HBoxContainer

signal picked(id: StringName)

const CELL := 9.0
const PAD := 10.0
const FILL := Color("c49a5a")
const EDGE := Color("3a2612")

var keys: Dictionary = {}     # 背架 id → 键


func setup(items: ItemDatabase) -> RackRentRow:
	name = "RackRent"
	add_theme_constant_override("separation", 8)
	add_child(UiTheme.make_label(UiText.t("rent.title"), 16, UiPalette.FG))
	var fee := CoinLabel.make(RackRental.FEE, 16, UiPalette.FG)
	fee.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(fee)
	for id in RackRental.RACKS:
		var def := items.get_def(id)
		if def != null:
			add_child(_option(def))
	return self


## 键面只画形状，名字在悬浮提示里
func _option(def: ItemDef) -> Button:
	var key := StoneChip.make("", func(): picked.emit(def.id))
	key.name = "Rent_%s" % def.id
	key.tooltip_text = Names.of(def)
	key.custom_minimum_size = Vector2(def.shape.size_rotated(0).x * CELL + PAD * 2.0, CELL * 3.0 + PAD)
	var icon := Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.draw.connect(_draw_shape.bind(icon, def))
	key.add_child(icon)
	keys[def.id] = key
	return key


func _draw_shape(icon: Control, def: ItemDef) -> void:
	var cells := def.shape.cells_rotated(0)
	var far := Vector2i.ZERO
	for c in cells:
		far = far.max(c + Vector2i.ONE)
	var from := ((icon.size - Vector2(far) * CELL) * 0.5).floor()
	for c in cells:
		var r := Rect2(from + Vector2(c) * CELL, Vector2(CELL, CELL))
		icon.draw_rect(r, EDGE)
		icon.draw_rect(r.grow(-1.0), FILL)


## 现在租着哪一只（空 = 没租）
func show_choice(id: StringName) -> void:
	for k in keys:
		(keys[k] as Button).set_pressed_no_signal(k == id)
