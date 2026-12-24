## AREA-02 帮人搬家：叠在地图上的一层。左边屋里的地面，右边板车，中间是纸条；走的时候换成结账页。
## 规则都在 [MovingModule]，这里只画和转交
class_name MovingScreen
extends GameScreen

const NOTE_W := 250.0
const DONE := Color("2f6b2a")
const TEXT_W := 640.0
## 结账页的纸条放宽，一条一行，整页矮下来不顶到日晷
const TALLY_NOTE_W := 380.0

var _mod: MovingModule = null
var _floor_view: InventoryView = null
var _cart_view: InventoryView = null
var _note_rows: Dictionary = {}
var _load: Label = null
var _keys: Container = null
var _page: Container = null


func open(_payload: Dictionary) -> void:
	_mod = MovingModule.of(flow.run)
	_page = _centered_panel(Vector2.ZERO, 20)
	_frame_title(UiText.t("moving.title"))
	if _mod.tally:
		_build_tally()
	else:
		_build_load()


#region 装车
func _build_load() -> void:
	var row := _hbox(24)
	_page.add_child(row)
	if _mod.ground() != null:
		_floor_view = _board(row, "moving.room", _mod.ground(), "Room")
	_build_note(row)
	_cart_view = _board(row, "moving.cart", _mod.cart, "Cart")
	KeyWalk.home(_cart_view, 1)
	_drag = DragLayer.new()
	_drag.label_font = font
	_drag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_drag)
	_tip = HoverTip.new()
	add_child(_tip)
	for view: InventoryView in [_floor_view, _cart_view]:
		if view == null:
			continue
		_drag.register_view(view)
		_tip.watch(view)
		if _floor_view != null:
			_tip_double(view, "moving.to_cart" if view == _floor_view else "moving.to_room")
			view.item_double_clicked.connect(func(v: ContainerView, uid: int) -> void: swap((v as InventoryView).inventory, uid))
	_mod.cart.changed.connect(_refresh)
	_drag.drag_finished.connect(func(_uid: int, _dropped: bool) -> void: _heard())
	_on_cart = _mod.cart.item_count()
	_board_hands([_floor_view, _cart_view], func() -> Array: return [[_mod.cart] if _mod.ground() == null else [_mod.ground(), _mod.cart]], _keys, 0)
	hands.undone.connect(_heard)
	_refresh()


func _board(row: Container, title: String, inv: GridInventory, node_name: String) -> InventoryView:
	var col := _vbox(8)
	row.add_child(col)
	col.add_child(_label(UiText.t(title), 16, UiPalette.FG))
	var v := InventoryView.make(inv, font)
	v.name = node_name
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(v)
	BoardFrame.wrap(v)
	return v


func _build_note(row: Container) -> void:
	var col := _vbox(14)
	col.custom_minimum_size.x = NOTE_W
	row.add_child(col)
	var slip := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 16, 12, 16, 12) as PanelContainer
	slip.name = "Note"
	col.add_child(slip)
	slip.add_child(_note_lines())
	_load = _wrapped("", 14, UiPalette.FG, NOTE_W)
	_load.name = "Load"
	col.add_child(_load)
	_keys = _vbox(8)
	col.add_child(_keys)
	var go := ScrollKey.primary(UiText.t("moving.depart" if _mod.at_door() else "moving.back"), depart if _mod.at_door() else leave)
	go.name = "Go"
	if _mod.at_door():
		var back := ScrollKey.make(UiText.t("moving.back"), leave)
		back.name = "Back"
		back.tooltip_text = UiText.t("moving.back_tip")
		_keys.add_child(back)
	else:
		go.tooltip_text = UiText.t("moving.back_tip")
	_keys.add_child(go)


## 纸条上的几条；停上去看怎么算做到
func _note_lines(width: float = NOTE_W - 32.0) -> Container:
	var lines := _vbox(8)
	for id in _mod.notes:
		var l := _wrapped("", 16, UiTheme.INK, width)
		l.name = "Line_" + id
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.tooltip_text = HouseNotes.how(id)
		lines.add_child(l)
		_note_rows[id] = l
	return lines


func _paint_note() -> void:
	var done := _mod.done_notes()
	for id: String in _note_rows:
		var l := _note_rows[id] as Label
		l.text = ("✓ " if done.has(id) else "· ") + HouseNotes.text(id)
		UiTheme.fixed_color(l, DONE if done.has(id) else UiTheme.INK)


func _refresh() -> void:
	_paint_note()
	if _load != null:
		_load.visible = not _mod.loaded_enough()
		_load.text = UiText.t("moving.load") % [_mod.load_cells(), _mod.rule.load_min]


var _on_cart := 0


## 车上少了一件 = 放回屋里了；头一回屋主叹口气
func _heard() -> void:
	var now := _mod.cart.item_count()
	if now < _on_cart and _mod.sigh():
		say(UiText.t("moving.sigh"))
	_on_cart = now
#endregion


#region 结账
func _build_tally() -> void:
	var col := _vbox(16)
	_page.add_child(col)
	var slip := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 20, 12, 20, 12) as PanelContainer
	slip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slip.add_child(_note_lines(TALLY_NOTE_W))
	col.add_child(slip)
	_paint_note()
	if not _mod.loaded_enough():
		_line(col, "Light", UiText.t("moving.light") % _mod.rule.load_min)
	if _mod.row_coins() > 0:
		var coins := LedgerRows.new()
		coins.name = "Coins"
		coins.add_row(UiText.t("moving.coins") % _mod.full_rows(), "+%d%s" % [_mod.row_coins(), LedgerRows.COIN])
		coins.custom_minimum_size.x = NOTE_W
		coins.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(coins)
	if _mod.picks_left() > 0:
		_line(col, "Ask", UiText.t("moving.pick") % [_mod.picked + 1, _mod.picks()])
		var ids := _mod.offer(_mod.picked).map(func(d: ItemDef) -> StringName: return d.id)
		var row := StillLoftBox.drawer_row(flow.run, ids, "", true, func(_act: StringName, i: int) -> void: pick(i))
		col.add_child(row)
		_drawer_tips(row, ids)
	elif not _mod.gifted:
		_line(col, "Ask", UiText.t("moving.gift"))
		_build_gifts(col)
	else:
		_line(col, "Last", _mod.last_line())
		var go := ScrollKey.primary(UiText.t("moving.go"), flow.moving_go)
		go.name = "Home"
		go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(go)


## 同样的材料只留换得最多的那一件
func gifts() -> Array[String]:
	var best := {}
	for key in _mod.left_behind():
		var give := HouseThings.gift(key)
		if not best.has(give["id"]) or int(HouseThings.gift(best[give["id"]])["count"]) < int(give["count"]):
			best[give["id"]] = key
	var out: Array[String] = []
	out.assign(best.values())
	return out


func _build_gifts(col: Container) -> void:
	for key in gifts():
		var give := HouseThings.gift(key)
		var text := UiText.t("moving.gift_row") % [Names.of(HouseThings.def(key)), Names.of(flow.items.get_def(give["id"])), give["count"]]
		var b := ScrollKey.make(text, take_gift.bind(key))
		b.name = "Gift_" + key
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(b)
	var none := ScrollKey.make(UiText.t("moving.gift_none"), take_gift.bind(""))
	none.name = "GiftNone"
	none.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(none)


func _line(col: Container, node_name: String, text: String) -> void:
	var l := _wrapped(text, 16, UiPalette.FG, TEXT_W)
	l.name = node_name
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)


func _next() -> void:
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()
	_note_rows.clear()
	_build_tally()


## 挑到手的先记着，都挑完了一次弹「获得」（AREA-EVEN-01：不用每件都确认一遍）
var _got: Array[ItemInstance] = []


func _show_got(items: Array[ItemInstance]) -> void:
	_got.append_array(items)
	if _got.is_empty() or not _mod.settled():
		_next()
		return
	var page: Array[Control] = [null]
	page[0] = _gift_page(_got, func() -> void:
		page[0].queue_free()
		_got.clear()
		_next())
#endregion


#region 公开动作
## 一件在屋里和车上之间换边
func swap(from: GridInventory, uid: int) -> bool:
	var to := _mod.cart if from == _mod.ground() else _mod.ground()
	var inst := from.get_item(uid)
	if inst == null or to == null:
		return false
	if InventoryService.transfer_auto(from, uid, to):
		_heard()
		return true
	say(UiText.t("moving.no_room") % Names.of_item(inst))
	return false


func pick(i: int) -> bool:
	var got := flow.moving_pick(i)
	if got == null:
		return false
	_show_got([got] as Array[ItemInstance])
	return true


func take_gift(key: String) -> void:
	_show_got(flow.moving_gift(key))


func leave() -> bool:
	if _drag != null and _drag.is_dragging():
		_drag.cancel()
	return flow.moving_close()


func depart() -> bool:
	if _drag != null and _drag.is_dragging():
		_drag.cancel()
	return flow.moving_depart()


func escape() -> bool:
	return leave() if not _mod.tally else false
#endregion
