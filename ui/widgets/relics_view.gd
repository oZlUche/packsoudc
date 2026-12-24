## RELIC-01：图鉴「旧物」—— 四件各一行，四块里带回来的画出来，差的画个空框、写在哪张图（图没开也照写）；拼好的画整件和那段字
extends ScrollContainer

const PIC := 84.0
const FONT := 19

var _flow: GameFlow = null
var _list: VBoxContainer = null


func setup(flow: GameFlow) -> void:
	_flow = flow
	name = "RelicsView"
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = 300
	_list = UiTheme.vbox(18)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_list)
	refresh()


func refresh() -> void:
	UiTheme.clear_children(_list)
	for relic: StringName in Relics.ROWS:
		var head := UiTheme.label(Label.new(), FONT + 2)
		head.text = Relics.name_of(relic)
		_list.add_child(head)
		if Relics.has(_flow.meta, relic):
			var row := UiTheme.hbox(16)
			row.add_child(_pic(RelicArt.whole(relic), Vector2.ONE * PIC))
			var col := UiTheme.vbox(6)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_child(_text(UiText.t("relic.quote") % Relics.words_of(relic)))
			col.add_child(_text(Relics.boon_of(relic)))
			row.add_child(col)
			_list.add_child(row)
			continue
		var slots := UiTheme.hbox(20)
		for i in Relics.LETTERS.length():
			slots.add_child(slot(relic, i))
		_list.add_child(slots)


func slot(relic: StringName, i: int) -> Control:
	var col := UiTheme.vbox(6)
	col.name = "%s" % Relics.piece_id(relic, i)
	col.custom_minimum_size.x = PIC * 2.0
	var got := Relics.have(_flow.meta, relic, i)
	var box := Relics.shape_of(relic, i).size_rotated(0)
	var frame := CenterContainer.new()
	frame.custom_minimum_size = Vector2(PIC, PIC)
	col.add_child(frame)
	var size_px := Vector2(box) * PIC / 4.0
	if got:
		frame.add_child(_pic(RelicArt.of(Relics.piece_id(relic, i)), size_px))
	else:
		frame.add_child(Gap.new(Relics.shape_of(relic, i), PIC / 4.0))
		var ch := _flow.chapter_of(Relics.map_of(relic, i))
		var where := UiTheme.label(Label.new(), FONT - 2)
		where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		where.text = UiText.t("relic.where") % Names.of(ch) if ch != null else ""
		col.add_child(where)
	return col


static func _pic(tex: Texture2D, px: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = px
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t


static func _text(s: String) -> Label:
	var l := UiTheme.label(Label.new(), FONT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = s
	return l


## 还没带回来的那块：只画轮廓
class Gap extends Control:
	var shape: ItemShape
	var cell: float

	func _init(p_shape: ItemShape, p_cell: float) -> void:
		shape = p_shape
		cell = p_cell
		custom_minimum_size = Vector2(shape.size_rotated(0)) * cell

	func _draw() -> void:
		for c in shape.cells_rotated(0):
			var r := Rect2(Vector2(c) * cell, Vector2.ONE * cell)
			draw_rect(r, Color(0, 0, 0, 0.25))
			for d in 4:
				if not shape.cells_rotated(0).has(c + Relics.DIRS[d]):
					var a: Vector2 = [r.position, r.position + Vector2(cell, 0), r.end, r.position + Vector2(0, cell)][d]
					var b: Vector2 = [r.position + Vector2(cell, 0), r.end, r.position + Vector2(0, cell), r.position][d]
					draw_line(a, b, Color(0.85, 0.75, 0.5, 0.8), 1.5)
