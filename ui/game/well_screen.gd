## AREA-03 一口旧井：叠在地图上的一层。左边脚下这一层的东西，中间布袋，右边吊桶；钟走完换成挑几格，上去以后换成「获得」。
## 规则都在 [WellModule]，这里只画和转交
class_name WellScreen
extends GameScreen

const TEXT_W := 640.0
const GOT_SIZE := Vector2i(12, 3)

var _mod: WellModule = null
var _ground_view: InventoryView = null
var _sack_view: InventoryView = null
var _pail_view: InventoryView = null
var _page: Container = null
var _keep_line: Label = null
var _ring: BaseButton = null
var _all: BaseButton = null


func open(_payload: Dictionary) -> void:
	_mod = WellModule.of(flow.run)
	_page = _centered_panel(Vector2.ZERO, 20)
	_frame_title(UiText.t("well.title") if _mod.depth() == 0 or _mod.stage == WellModule.Stage.DONE else UiText.t("well.level") % _mod.depth())
	match _mod.stage:
		WellModule.Stage.DOWN:
			_build_down()
		WellModule.Stage.KEEP:
			_build_keep()
		WellModule.Stage.DONE:
			_build_got()


#region 井下
func _build_down() -> void:
	var col := _vbox(16)
	_page.add_child(col)
	if _mod.depth() == _mod.bottom():
		_line(col, "Bottom", UiText.t("well.bottom"))
	var row := _boards(col)
	if _mod.depth() > 0:
		_ground_view = _board(row, UiText.t("well.ground"), _mod.ground, "Ground")
		row.move_child(row.get_child(-1), 0)
	_drag = DragLayer.new()
	_drag.label_font = font
	_drag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_drag)
	_tip = HoverTip.new()
	add_child(_tip)
	for view: InventoryView in [_ground_view, _sack_view, _pail_view]:
		if view == null:
			continue
		_drag.register_view(view)
		_tip.watch(view)
		_tip_double(view, "well.to_sack" if view != _sack_view else "well.to_ground")
		view.item_double_clicked.connect(func(v: ContainerView, uid: int) -> void: swap((v as InventoryView).inventory, uid))
	_mod.pail.changed.connect(_refresh)
	_mod.ground.changed.connect(_refresh)
	_board_hands([_ground_view, _sack_view, _pail_view], _boxes, _build_keys(col), 0)
	_refresh()


## 能互相搬的几块；放桶下去、上去以后换一页，前面的就退不回去了
func _boxes() -> Array:
	var out: Array[ItemContainer] = [_mod.sack]
	if _mod.depth() > 0:
		out.append(_mod.ground)
	if _mod.pail_here():
		out.append(_mod.pail)
	return [out]


func _build_keys(col: Container) -> Container:
	_line(col, "Clock", UiText.t("well.clock") % CountdownModule.of(flow.run).left())
	var keys := _hbox(16)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	var last := "\n" + UiText.t("well.last_tip") % _mod.rule.keep_cells if CountdownModule.of(flow.run).left() <= 1 else ""
	if _mod.depth() > 0:
		_all = _key(keys, "TakeAll", "loot.take_all", take_all, UiText.t("well.take_all_tip"))
		KeyWalk.home(_all, 3)     # 往下走剩的就没了：先停在拿东西上，拿空了才轮到往下
		_key(keys, "Up", "well.up", up, UiText.t("well.up_tip"))
		_ring = _key(keys, "Ring", UiText.t("well.ring") % _mod.rings_left(), ring, UiText.t("well.ring_tip") % [_mod.rule.ring_time, _mod.rings_left()])
		_key(keys, "Wait", "well.wait", wait, UiText.t("well.wait_tip") + last)
	if _mod.next_id() >= 0:
		var down_key := ScrollKey.primary(UiText.t("well.down"), down)
		down_key.name = "Down"
		down_key.tooltip_text = UiText.t("well.down_tip") + last
		keys.add_child(down_key)
	return keys


func _key(row: Container, node_name: String, text: String, act: Callable, tip: String) -> BaseButton:
	var b := ScrollKey.make(UiText.t(text) if UiText.TEXT.has(text) else text, act)
	b.name = node_name
	b.tooltip_text = tip
	row.add_child(b)
	return b


func _refresh() -> void:
	if _ring != null:
		_ring.disabled = not _mod.can_ring()
	if _all != null:
		_all.disabled = _mod.ground.item_count() == 0


## 布袋和吊桶。桶在上面的时候写还要几点钟
func _boards(col: Container) -> Container:
	var row := _hbox(28)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	_sack_view = _board(row, UiText.t("well.sack"), _mod.sack, "Sack")
	var wet := WetCells.new()
	wet.view = _sack_view
	wet.cells = _mod.wet()
	_sack_view.add_child(wet)
	if _mod.pail_here():
		_pail_view = _board(row, UiText.t("well.pail"), _mod.pail, "Pail")
	else:
		var away := _wrapped(UiText.t("well.pail_away") % _mod.pail_wait(), 16, UiPalette.FG, 150.0)
		away.name = "PailAway"
		away.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(away)
	return row


func _board(row: Container, title: String, inv: GridInventory, node_name: String) -> InventoryView:
	var col := _vbox(8)
	row.add_child(col)
	var name_l := _label(title, 16, UiPalette.FG)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_l)
	var v := InventoryView.make(inv, font)
	v.name = node_name
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(v)
	BoardFrame.wrap(v)
	return v


## 湿了的格子：蒙一层水色，压着的东西照样看得见
class WetCells extends Control:
	var view: InventoryView = null
	var cells: Array[Vector2i] = []

	func _ready() -> void:
		name = "Wet"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var px := view.cell_px
		for c in cells:
			var at := view.cell_origin_px(c)
			draw_rect(Rect2(at + Vector2.ONE, Vector2(px - 2, px - 2)), Color(0.16, 0.42, 0.62, 0.45))
			for i in 2:     # 两道水纹
				var y := at.y + px * (0.4 + 0.25 * i)
				draw_polyline(PackedVector2Array([Vector2(at.x + px * 0.2, y), Vector2(at.x + px * 0.4, y - px * 0.07), Vector2(at.x + px * 0.6, y), Vector2(at.x + px * 0.8, y - px * 0.07)]),
					Color(0.8, 0.93, 1.0, 0.75), 2.0, true)
#endregion


#region 钟走完了
func _build_keep() -> void:
	var col := _vbox(16)
	_page.add_child(col)
	_keep_line = _line(col, "Keep", "")
	_boards(col)
	for view: InventoryView in [_sack_view, _pail_view]:
		if view != null:
			view.select_mode = true
			view.item_picked.connect(func(_v: InventoryView, uid: int) -> void: pick(uid))
	var go := ScrollKey.primary(UiText.t("well.keep_go"), confirm)
	KeyWalk.risky(go)
	go.name = "Hold"
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(go)
	_paint_keep()


func _paint_keep() -> void:
	_keep_line.text = UiText.t("well.keep") % _mod.keep_left()
	var on := {}
	for i in _mod.kept:
		on[_mod.loose()[i].uid] = true
	for view: InventoryView in [_sack_view, _pail_view]:
		if view != null:
			view.selected = on
			view.queue_redraw()
#endregion


#region 到了井口
func _build_got() -> void:
	var col := _vbox(16)
	_page.add_child(col)
	if not _mod.sent.is_empty():
		_board(col, UiText.t("well.got"), got_board(), "Got")
		_tip = HoverTip.new()
		add_child(_tip)
		_tip.watch(col.find_child("Got", true, false) as InventoryView)
	_line(col, "Last", UiText.t("well.last"))
	var go := ScrollKey.primary(UiText.t("well.go"), home)
	go.name = "Home"
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(go)


## 带上来的都摆开看一眼（只读；真的那几件已经落在脚下）
func got_board() -> GridInventory:
	var rows := GOT_SIZE.y
	while true:
		var board := GridInventory.new(Vector2i(GOT_SIZE.x, rows), 0, false)
		var all := range(_mod.sent.size()).all(func(i: int) -> bool:
			return board.try_add(ItemInstance.create_preview(flow.run.items.get_def(_mod.sent[i]), 0, i + 1), true))
		if all or rows > 12:
			return board
		rows += 1
	return null
#endregion


func _line(col: Container, node_name: String, text: String) -> Label:
	var l := _wrapped(text, 16, UiPalette.FG, TEXT_W)
	l.name = node_name
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	return l


#region 公开动作
## 布袋里的放下，别处的装进布袋
func swap(from: GridInventory, uid: int) -> bool:
	var to := _mod.sack if from != _mod.sack else _mod.ground
	var inst := from.get_item(uid)
	if inst == null or (from == _mod.sack and _ground_view == null):
		return false
	if InventoryService.transfer_auto(from, uid, to):
		return true
	say(UiText.t("well.no_room") % Names.of_item(inst))
	return false


## 这一层的一次拿完（AREA-EVEN-01）；一件都塞不下就说一声
func take_all() -> bool:
	if _mod.ground.item_count() == 0:
		return false
	if _mod.take_all() == 0:
		say(UiText.t("well.no_room") % Names.of_item(_mod.ground.items()[0]))
		return false
	if _mod.ground.item_count() == 0:
		KeyWalk.turn_to(find_child("Down", true, false) as Control)
	return true


func pick(uid: int) -> bool:
	var all := _mod.loose()
	for i in all.size():
		if all[i].uid == uid and _mod.toggle(i):
			_paint_keep()
			return true
	return false


func _drop_drag() -> void:
	if _drag != null and _drag.is_dragging():
		_drag.cancel()


func down() -> bool:
	_drop_drag()
	return flow.well_down()


func wait() -> bool:
	_drop_drag()
	return flow.well_wait()


func ring() -> bool:
	_drop_drag()
	return flow.well_ring()


func up() -> bool:
	_drop_drag()
	return flow.well_up()


func confirm() -> bool:
	return flow.well_confirm()


func home() -> bool:
	return flow.well_go()


func leave() -> bool:
	_drop_drag()
	return flow.well_close()


func escape() -> bool:
	return leave() if _mod.stage == WellModule.Stage.DOWN else false
#endregion
