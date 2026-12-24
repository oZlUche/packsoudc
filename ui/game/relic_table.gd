## RELIC-01 旧物桌：左边四件旧物，中间一张 4×4 的桌子，右边是带回来还没放上去的碎块。
## 点一下拿起，再点一下放下；拿着时右键、滚轮、Q / E 转向；拿着点桌子外面 = 放回右边。拼好就不能再动，换成整件的样子和那段字
extends HBoxContainer

const CELL := 110.0
const TRAY := 0.62
const INK := Color("2e2219")

var flow: GameFlow = null
var relic: StringName = Relics.PLATE
var board: Table = null
var held := -1
var held_rot := 0
var _keys := {}
var _title: Label
var _note: VBoxContainer
var _tray: HFlowContainer


func setup(p_flow: GameFlow) -> void:
	flow = p_flow
	name = "RelicTable"
	UiTheme.spacing(self, 24)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var list := UiTheme.vbox(10)
	add_child(list)
	for id: StringName in Relics.ROWS:
		var b := UiTheme.make_stone_button("", open.bind(id), false, Vector2(300, 52), 18)
		b.toggle_mode = true
		b.name = String(id)
		list.add_child(b)
		_keys[id] = b
	board = Table.new()
	board.owner_ = self
	board.custom_minimum_size = Vector2.ONE * CELL * Relics.SIDE
	board.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var frame := BoardFrame.wrap(board, "plain", true)
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_child(frame)
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 34, 18, 34, 18)
	UiTheme.set_tone(paper, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(paper)
	var col := UiTheme.vbox(14)
	paper.add_child(col)
	_title = UiTheme.make_label("", 24, INK)
	_title.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	col.add_child(_title)
	_note = UiTheme.vbox(10)
	col.add_child(_note)
	_tray = UiTheme.hflow(18)
	_tray.name = "Tray"
	_tray.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_tray)
	for id: StringName in Relics.ROWS:     # 先翻开收着碎块、还没拼好的那件
		if Relics.count(flow.meta, id) > 0 and not Relics.has(flow.meta, id):
			relic = id
			break
	refresh()


func open(id: StringName) -> void:
	drop_back()
	relic = id
	refresh()


func refresh() -> void:
	if flow == null or board == null:
		return
	for id: StringName in _keys:
		(_keys[id] as Button).text = Relics.name_of(id) if Relics.has(flow.meta, id) else "%s %s" % [Relics.name_of(id), UiText.t("relic.count") % Relics.count(flow.meta, id)]
		(_keys[id] as Button).set_pressed_no_signal(id == relic)
	_title.text = Relics.name_of(relic)
	UiTheme.clear_children(_note)
	UiTheme.clear_children(_tray)
	if Relics.has(flow.meta, relic):
		_note.add_child(UiTheme.make_wrapped(UiText.t("relic.quote") % Relics.words_of(relic), 20, INK, 360.0))
		_note.add_child(UiTheme.make_wrapped(Relics.boon_of(relic), 18, INK, 360.0))
	else:
		var table := Relics.on_table(flow.meta, relic)
		for i in Relics.LETTERS.length():
			if Relics.have(flow.meta, relic, i) and not table.has(i) and i != held:
				_tray.add_child(_loose(i))
		if Relics.count(flow.meta, relic) == 0:
			_note.add_child(UiTheme.make_wrapped(UiText.t("relic.none"), 18, INK, 360.0))
	board.queue_redraw()


func _loose(i: int) -> Control:
	var t := TextureRect.new()
	t.name = "Shard_%d" % i
	t.texture = RelicArt.of(Relics.piece_id(relic, i))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = Vector2(Relics.shape_of(relic, i).size_rotated(0)) * CELL * TRAY
	t.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	t.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			take(i)
			t.accept_event())
	return t


#region 操作
## 拿起第 [param i] 块（在桌上的先从桌上拿）
func take(i: int) -> void:
	if Relics.has(flow.meta, relic) or not Relics.have(flow.meta, relic, i):
		return
	var on := Relics.on_table(flow.meta, relic)
	held_rot = int(on[i][2]) if on.has(i) else 0
	if on.has(i):
		flow.relic_lift(relic, i)
	held = i
	refresh()


func turn(step: int) -> void:
	if held >= 0:
		held_rot = posmod(held_rot + step, 4)
		board.queue_redraw()


## 把拿着的放到 [param at]（左上角）；放不下就还拿着
func lay(at: Vector2i) -> bool:
	if held < 0 or not flow.relic_put(relic, held, at, held_rot):
		return false
	held = -1
	refresh()
	return true


func drop_back() -> void:
	if held >= 0:
		held = -1
		refresh()


func piece_at(cell: Vector2i) -> int:
	var on := Relics.on_table(flow.meta, relic)
	for i: int in on:
		if Relics.laid(relic, i, Vector2i(int(on[i][0]), int(on[i][1])), int(on[i][2])).has(cell):
			return i
	return -1


func _input(event: InputEvent) -> void:
	if held < 0 or not is_visible_in_tree():
		return
	if event is InputEventMouseMotion:
		board.queue_redraw()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_Q, KEY_E]:
		turn(-1 if event.keycode == KEY_Q else 1)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_DOWN: turn(1)
			MOUSE_BUTTON_WHEEL_UP: turn(-1)
			MOUSE_BUTTON_LEFT:
				if board.get_global_rect().has_point(event.global_position):
					lay(board.target())
				else:
					drop_back()
		get_viewport().set_input_as_handled()
#endregion


## 桌面：格线、放好的碎块、手里那块的落点
class Table extends Control:
	var owner_ = null

	func _init() -> void:
		name = "Table"
		mouse_default_cursor_shape = CURSOR_POINTING_HAND

	func _gui_input(event: InputEvent) -> void:
		if owner_.held < 0 and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var i: int = owner_.piece_at(Vector2i((event.position / CELL).floor()))
			if i >= 0:
				owner_.take(i)
			accept_event()

	## 手里那块（中间对着鼠标）会落在哪一格
	func target() -> Vector2i:
		var box := Vector2(Relics.shape_of(owner_.relic, owner_.held).size_rotated(owner_.held_rot))
		return Vector2i((get_local_mouse_position() / CELL - box * 0.5).round())

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.25))
		var meta: MetaState = owner_.flow.meta
		var relic: StringName = owner_.relic
		if Relics.has(meta, relic):
			draw_texture_rect(RelicArt.whole(relic), Rect2(Vector2.ZERO, Vector2.ONE * CELL * Relics.SIDE), false)
			return
		for k in Relics.SIDE + 1:
			draw_line(Vector2(k * CELL, 0), Vector2(k * CELL, CELL * Relics.SIDE), Color(0.18, 0.13, 0.1, 0.45), 1.5)
			draw_line(Vector2(0, k * CELL), Vector2(CELL * Relics.SIDE, k * CELL), Color(0.18, 0.13, 0.1, 0.45), 1.5)
		var on := Relics.on_table(meta, relic)
		for i: int in on:
			_piece(i, Vector2(int(on[i][0]), int(on[i][1])) * CELL, int(on[i][2]), Color.WHITE)
		if owner_.held >= 0:
			var at := target()
			if Relics.fits(meta, relic, owner_.held, at, owner_.held_rot):
				for c: Vector2i in Relics.laid(relic, owner_.held, at, owner_.held_rot):
					draw_rect(Rect2(Vector2(c) * CELL, Vector2.ONE * CELL), Color(0.45, 0.85, 0.45, 0.35))
			var box := Vector2(Relics.shape_of(relic, owner_.held).size_rotated(owner_.held_rot))
			_piece(owner_.held, get_local_mouse_position() - box * CELL * 0.5, owner_.held_rot, Color(1, 1, 1, 0.85))

	func _piece(i: int, at: Vector2, rot: int, tint: Color) -> void:
		var box := Vector2(Relics.shape_of(owner_.relic, i).size_rotated(0))
		var off: Vector2 = [Vector2.ZERO, Vector2(box.y, 0.0), box, Vector2(0.0, box.x)][rot]
		draw_set_transform_matrix(Transform2D(rot * PI * 0.5, at + off * CELL))
		draw_texture_rect(RelicArt.of(Relics.piece_id(owner_.relic, i)), Rect2(Vector2.ZERO, box * CELL), false, tint)
		draw_set_transform_matrix(Transform2D.IDENTITY)
