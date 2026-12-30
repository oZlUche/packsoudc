## RELIC-01 旧物桌：左边四件旧物，中间一张 4×4 的桌子，右边是带回来还没放上去的碎块。
## 手法照背包：按住拖着放，或者点一下拿起、再点一下放下；滚轮、Q / E 转向，右键、Esc 放回原处，双击放到第一个放得下的地方或者收回右边。
## 拿着放在桌子外面 = 放回右边。拼好就不能再动，换成整件的样子和那段字
extends HBoxContainer

const CELL := 110.0
const TRAY := 0.62
const INK := Color("2e2219")

var flow: GameFlow = null
var relic: StringName = Relics.PLATE
var board: Table = null
var held := -1
var held_rot := 0
## 拿起来以前在桌上哪儿（[x, y, 转几次]；从右边拿的是空的）
var _home := []
## 按下去的地方：拖开了松手就放下
var _press := Vector2.INF
## 手停在桌上哪儿（桌子里的像素）；没在用键盘、手柄 = INF，照鼠标
var _pointed := Vector2.INF
var _undos := {}
var _undo_key: Button = null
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
	_undo_key = UiTheme.make_stone_button(UiText.t("board.undo"), back, false, Vector2(300, 52), 18)
	_undo_key.name = "Undo"
	list.add_child(_undo_key)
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
	var near: Array[BoardCursor] = []
	var hand := Hand.new(self)
	BoardCursor.on(board, hand, near)
	BoardCursor.on(_tray, BoardHand.RowHand.new(_shards, func(i: int, twice: bool) -> void: _take_shard(i, twice), hand), near)
	for id: StringName in Relics.ROWS:     # 先翻开收着碎块、还没拼好的那件
		if Relics.count(flow.meta, id) > 0 and not Relics.has(flow.meta, id):
			relic = id
			break
	refresh()


func open(id: StringName) -> void:
	put_home()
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
	_history().note()
	_undo_key.disabled = _history().steps() == 0
	_undo_key.visible = not Relics.has(flow.meta, relic)
	board.queue_redraw()


## 每件旧物各记各的步数
func _history() -> BoardUndo:
	if not _undos.has(relic):
		var id := relic
		_undos[relic] = BoardUndo.new(func() -> Dictionary:
			var rows := {}
			var on := Relics.on_table(flow.meta, id)
			if held >= 0 and relic == id and not _home.is_empty():
				on[held] = _home     # 拿在手上的还算在原处
			for i in Relics.LETTERS.length():
				if Relics.have(flow.meta, id, i):
					rows[i] = on.get(i, [])
			return {"rows": rows}, func(to: Dictionary) -> bool:
			var table := {}
			for i: int in to["rows"]:
				if not to["rows"][i].is_empty():
					table[i] = to["rows"][i]
			return flow.relic_lay(id, table))
	return _undos[relic]


func back() -> void:
	if held >= 0:
		put_home()
		return
	_history().undo()
	refresh()


func _shards() -> Array:
	return _tray.get_children()


func _take_shard(i: int, twice: bool) -> void:
	var piece := int(String(_shards()[i].name).trim_prefix("Shard_"))
	if twice:
		quick(piece)
	else:
		take(piece)
		if held >= 0:
			_pointed = Vector2.ONE * CELL * 0.5
			(board.get_node("Cursor") as BoardCursor).enter()


func _loose(i: int) -> Control:
	var t := TextureRect.new()
	t.name = "Shard_%d" % i
	t.texture = RelicArt.of(Relics.piece_id(relic, i))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.custom_minimum_size = Vector2(Relics.shape_of(relic, i).size_rotated(0)) * CELL * TRAY
	t.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	t.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if e.double_click:
				quick(i)
			else:
				take(i, e.global_position)
			t.accept_event())
	t.mouse_entered.connect(func() -> void: _tip(i, t.get_global_rect()))
	t.mouse_exited.connect(_untip)
	return t


#region 操作
## 拿起第 [param i] 块（在桌上的先从桌上拿）
func take(i: int, press: Vector2 = Vector2.INF) -> void:
	if Relics.has(flow.meta, relic) or not Relics.have(flow.meta, relic, i):
		return
	var on := Relics.on_table(flow.meta, relic)
	if held >= 0:
		put_home()
		on = Relics.on_table(flow.meta, relic)
	held_rot = int(on[i][2]) if on.has(i) else 0
	_home = (on[i] as Array).duplicate() if on.has(i) else []
	_press = press
	_untip()
	held = i
	if on.has(i):
		flow.relic_lift(relic, i)
	refresh()


func turn(step: int) -> void:
	if held >= 0:
		held_rot = posmod(held_rot + step, 4)
		board.queue_redraw()


## 把拿着的放到 [param at]（左上角）；放不下就还拿着
func lay(at: Vector2i) -> bool:
	if held < 0 or not flow.relic_put(relic, held, at, held_rot):
		return false
	_let_go()
	return true


func _let_go() -> void:
	held = -1
	_home = []
	_pointed = Vector2.INF
	refresh()


## 放回右边
func drop_back() -> void:
	if held >= 0:
		_let_go()


## 右键、Esc：放回拿起来以前的地方
func put_home() -> void:
	if held >= 0 and not _home.is_empty():
		flow.relic_put(relic, held, Vector2i(int(_home[0]), int(_home[1])), int(_home[2]))
	drop_back()


## 双击：桌上的收回右边，右边的放到第一个放得下的地方（先不转）
func quick(i: int) -> void:
	put_home()
	if Relics.has(flow.meta, relic) or not Relics.have(flow.meta, relic, i):
		return
	if flow.relic_lift(relic, i):
		refresh()
		return
	for rot in 4:
		for y in Relics.SIDE:
			for x in Relics.SIDE:
				if flow.relic_put(relic, i, Vector2i(x, y), rot):
					refresh()
					return


func _tip(i: int, at: Rect2) -> void:
	var tip := HoverTip.host_for(self) if held < 0 else null
	if tip != null:
		tip.show_kind(flow.items.get_def(Relics.piece_id(relic, i)), at.end, at, true)


func _untip() -> void:
	var tip := HoverTip.host_for(self)
	if tip != null:
		tip.hide_tip()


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
		if event.relative != Vector2.ZERO:
			_pointed = Vector2.INF
		board.queue_redraw()
	elif event is InputEventKey and event.pressed and not event.echo:
		if InputKeys.is_key_of(event, InputKeys.ROTATE_CW):
			turn(1)
		elif InputKeys.is_key_of(event, InputKeys.ROTATE_CCW):
			turn(-1)
		elif event.keycode == KEY_ESCAPE:
			put_home()
		else:
			return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if _press.is_finite() and _press.distance_to(event.global_position) > 6.0:     # 按住拖着来的
			_drop_at(event.global_position)
			get_viewport().set_input_as_handled()
		_press = Vector2.INF
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_RIGHT: put_home()
			MOUSE_BUTTON_WHEEL_DOWN: turn(-1)
			MOUSE_BUTTON_WHEEL_UP: turn(1)
			MOUSE_BUTTON_LEFT:
				if event.double_click:
					quick(held)
				elif not _press.is_finite():
					_drop_at(event.global_position)
		get_viewport().set_input_as_handled()


## 在这里放下；拖过来放不下的回原处，点着放的还拿在手上
func _drop_at(at: Vector2) -> void:
	if not board.get_global_rect().has_point(at):
		drop_back()
	elif not lay(board.target()) and _press.is_finite():
		put_home()


## 键盘、手柄：和鼠标同一段拿起、放下
class Hand extends BoardHand:
	var t

	func _init(p_table) -> void:
		t = p_table

	func size() -> Vector2i:
		return Vector2i.ZERO if Relics.has(t.flow.meta, t.relic) else Vector2i.ONE * Relics.SIDE

	func rect(c: Vector2i) -> Rect2:
		return Rect2(Vector2(c) * CELL, Vector2.ONE * CELL)

	func holding() -> bool:
		return t.held >= 0

	func pick(c: Vector2i) -> void:
		var i: int = t.piece_at(c)
		if i >= 0:
			var on := Relics.on_table(t.flow.meta, t.relic)
			t.take(i)
			_grab = c - Vector2i(int(on[i][0]), int(on[i][1]))
			hover(c)

	## 走到的那一格 = 整块的左上角加上抓着的那一格
	var _grab := Vector2i.ZERO

	func hover(c: Vector2i) -> void:
		var box: Vector2i = Relics.shape_of(t.relic, t.held).size_rotated(t.held_rot)
		if t._home.is_empty():
			_grab = Vector2i.ZERO
		_grab = _grab.clamp(Vector2i.ZERO, box - Vector2i.ONE)
		t._pointed = (Vector2(c - _grab) + Vector2(box) * 0.5) * CELL
		t.board.queue_redraw()

	func put(c: Vector2i) -> void:
		hover(c)
		t.lay(t.board.target())

	func quick(c: Vector2i) -> void:
		var i: int = t.piece_at(c)
		if i >= 0:
			t.quick(i)

	func turn(step: int) -> void:
		t.turn(step)

	func cancel() -> void:
		t.put_home()

	func undo() -> void:
		t.back()

	func tip(c: Vector2i) -> void:
		var i: int = t.piece_at(c)
		if i < 0:
			t._untip()
		else:
			t._tip(i, Rect2(t.board.get_global_transform() * rect(c).position, rect(c).size))

	func untip() -> void:
		t._untip()
#endregion


## 桌面：格线、放好的碎块、手里那块的落点
class Table extends Control:
	var owner_ = null

	func _init() -> void:
		name = "Table"
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		mouse_exited.connect(func() -> void:
			_tipped = -1
			owner_._untip())

	func _gui_input(event: InputEvent) -> void:
		var i: int = owner_.piece_at(Vector2i((event.position / CELL).floor())) if owner_.held < 0 and event is InputEventMouse else -1
		if event is InputEventMouseMotion and i != _tipped:
			_tipped = i
			if i < 0:
				owner_._untip()
			else:
				owner_._tip(i, Rect2(event.global_position, Vector2.ONE))
		if owner_.held < 0 and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if i >= 0 and event.double_click:
				owner_.quick(i)
			elif i >= 0:
				owner_.take(i, event.global_position)
			accept_event()

	var _tipped := -1

	func hand_at() -> Vector2:
		return owner_._pointed if owner_._pointed.is_finite() else get_local_mouse_position()

	## 手里那块（中间对着鼠标）会落在哪一格
	func target() -> Vector2i:
		var box := Vector2(Relics.shape_of(owner_.relic, owner_.held).size_rotated(owner_.held_rot))
		return Vector2i((hand_at() / CELL - box * 0.5).round())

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
			var ok := Relics.fits(meta, relic, owner_.held, at, owner_.held_rot)
			for c: Vector2i in Relics.laid(relic, owner_.held, at, owner_.held_rot):
				if Rect2i(0, 0, Relics.SIDE, Relics.SIDE).has_point(c):
					draw_rect(Rect2(Vector2(c) * CELL, Vector2.ONE * CELL), Color(0.45, 0.85, 0.45, 0.35) if ok else Color(0.9, 0.3, 0.25, 0.4))
			var box := Vector2(Relics.shape_of(relic, owner_.held).size_rotated(owner_.held_rot))
			_piece(owner_.held, hand_at() - box * CELL * 0.5, owner_.held_rot, Color(1, 1, 1, 0.85))

	func _piece(i: int, at: Vector2, rot: int, tint: Color) -> void:
		var box := Vector2(Relics.shape_of(owner_.relic, i).size_rotated(0))
		var off: Vector2 = [Vector2.ZERO, Vector2(box.y, 0.0), box, Vector2(0.0, box.x)][rot]
		draw_set_transform_matrix(Transform2D(rot * PI * 0.5, at + off * CELL))
		draw_texture_rect(RelicArt.of(Relics.piece_id(owner_.relic, i)), Rect2(Vector2.ZERO, box * CELL), false, tint)
		draw_set_transform_matrix(Transform2D.IDENTITY)
