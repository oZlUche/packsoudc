## LOSS-01 看看这一场：左边自己的背包，右边对手的棋盘，三样东西一次看一样，画在格子上；底下一条时间线，拖到哪一秒两张图就停在哪一秒。
## 只说发生了什么，数从 [FightRecap] 来。缺棋盘的那一边不画，缺数的那一样不摆
class_name FightRecapSheet
extends ColorRect

signal closed()

const WarehousePanelScript := preload("res://ui/game/warehouse_panel.gd")
const BOARD_BOX := Vector2(600, 390)
const CELL_MAX := 76.0
const ROWS := 4
const ROW_H := 30.0
const OFF_ALPHA := 0.55

var recap: FightRecap = null
var view := FightRecap.POWER
## 停在哪一刻（定点秒）
var at := 0
var tabs: Dictionary = {}
var curves: RecapCurves = null
## 两边画在棋盘上的记号；没有棋盘的是 null
var marks: Array[RecapMarks] = [null, null]
## 两边棋盘下面那几行：不在哪一格上的（反应、效果）
var strips: Array[LedgerRows] = [null, null]
var _halves: Array[Control] = [null, null]
var _names: Array = ["", ""]
var _item_names: Array = [{}, {}]


## [param doc] = 回放簿的一份（[method RunReplays.read]），[param result] 是它的那场
static func open(host: Control, doc: Dictionary, result: BattleResult, names: Array, items: ItemDatabase) -> FightRecapSheet:
	var s := FightRecapSheet.new()
	s.recap = FightRecap.of(result)
	s._names = names
	s.at = s.recap.duration
	s.name = "FightRecapSheet"
	s.color = NoticeModal.SHADE
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	s.z_index = 30
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in 2:
		s._item_names[side] = names_in(doc, side)
	host.add_child(s)
	s._build(doc, items)
	return s


## 回放里存的那一边的道具名字：uid → 名字
static func names_in(doc: Dictionary, side: int) -> Dictionary:
	var table: Variant = doc.get("item_names")
	return table[side] if table is Array and side < (table as Array).size() and table[side] is Dictionary else {}


func _build(doc: Dictionary, items: ItemDatabase) -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var frame := OverlayFrame.new(18)
	frame.set_title(UiText.t("recap.title"))
	frame.add_slot(KeyWalk.aside(UiTheme.make_stone_button(UiText.t("meta.close"), close)))
	center.add_child(frame)
	var col := UiTheme.vbox(12)
	frame.content.add_child(col)
	var top := UiTheme.hbox(10)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(top)
	var row := UiTheme.hbox(24)
	col.add_child(row)
	var boards: Variant = doc.get("boards")
	for side in 2:
		var raw: Variant = boards[side] if boards is Array and side < (boards as Array).size() else null
		row.add_child(_half(side, GridInventory.from_dict(raw, items) if raw is Dictionary and not (raw as Dictionary).is_empty() else null))
	for id in FightRecap.VIEWS:
		if not recap.has(id) or (id == FightRecap.WAIT and marks[0] == null):
			continue
		var b := UiTheme.make_stone_button(UiText.t("recap." + id), show_view.bind(id), false, Vector2(170, 44), 18)
		b.name = "Recap_" + String(id)
		b.toggle_mode = true
		tabs[id] = b
		top.add_child(b)
	curves = RecapCurves.new()
	curves.recap = recap
	curves.moved.connect(show_at)
	col.add_child(curves)
	show_view(tabs.keys()[0] if not tabs.is_empty() else FightRecap.POWER)
	ModalFocus.open(self)


func _half(side: int, board: GridInventory) -> Control:
	var col := UiTheme.vbox(8)
	_halves[side] = col
	var head := UiTheme.hbox(8)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(head)
	var dot := ColorRect.new()
	dot.color = RecapCurves.INK[side]
	dot.custom_minimum_size = Vector2(14, 14)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(dot)
	head.add_child(UiTheme.make_label(String(_names[side]), 18, LedgerRows.INK_LABEL))
	var spot := CenterContainer.new()
	spot.custom_minimum_size = BOARD_BOX
	col.add_child(spot)
	if board != null:
		var bag := InventoryView.make(board, UiPalette.cjk_font())
		var fit := (BOARD_BOX - Vector2.ONE * 40.0) / Vector2(board.size)
		bag.cell_px = minf(CELL_MAX, floorf(minf(fit.x, fit.y)))
		var frame: PanelContainer = WarehousePanelScript.framed(bag, "RecapFrame%d" % side)
		BoardFrame.mark(bag, frame)
		spot.add_child(frame)
		marks[side] = RecapMarks.new()
		marks[side].view = bag
		bag.add_child(marks[side])
	strips[side] = LedgerRows.new()
	strips[side].row_height = ROW_H
	strips[side].custom_minimum_size = Vector2(BOARD_BOX.x, ROW_H * ROWS)
	col.add_child(strips[side])
	return col


## 换着看哪一样
func show_view(id: StringName) -> void:
	view = id
	for key in tabs:
		(tabs[key] as Button).set_pressed_no_signal(key == id)
	var side := 1 if id == FightRecap.HURT else 0
	for i in 2:
		_halves[i].modulate.a = 1.0 if i == side else OFF_ALPHA
	show_at(at)


## 停到第 [param time]（定点秒）
func show_at(time: int) -> void:
	at = clampi(time, 0, recap.duration)
	curves.at = at
	for side in 2:
		if marks[side] != null:
			marks[side].set_marks(marks_of(side))
		_fill_strip(side)


## 这一样在 [param side] 那张图上画什么：uid → {bar 0～1, text, veil 颜色, ring 描一圈}
func marks_of(side: int) -> Dictionary:
	var out := {}
	if view == FightRecap.WAIT and side == 0:
		var waits := recap.waited(at)
		for uid in waits:
			var part := float(waits[uid]) / float(maxi(1, at))
			out[uid] = {"veil": Color(RecapMarks.RED, lerpf(0.2, 0.75, clampf(part, 0.0, 1.0))), "text": UiText.t("recap.seconds") % StatMath.to_float(int(waits[uid]))}
		return out
	if view != (FightRecap.HURT if side == 1 else FightRecap.POWER):
		return out
	var meter := recap.meter(side, at)
	for row in meter.rows(DamageMeter.ITEM):
		var amount := int(row["amount"])
		out[int(row["key"])] = {"bar": meter.percent(amount) / 100.0, "text": _share(meter, amount) if side == 0 else str(StatMath.to_int(amount))}
	if side == 0:
		for item in marks[0].view.inventory.items():
			if item.def.has_tag(&"weapon") and not recap.fired(item.uid, at) and not out.has(item.uid):
				out[item.uid] = {"veil": RecapMarks.GREY}
	else:
		var top := recap.heaviest(at)
		if not top.is_empty() and out.has(int(top[1])):
			out[int(top[1])]["ring"] = true
	return out


func _share(meter: DamageMeter, amount: int) -> String:
	return "%d%%" % roundi(meter.percent(amount))


## 对手那边头一行是最重的一下（棋盘上描着圈的那件）。其余是不在哪一格上的；没有棋盘的那一边连道具也写在这里。多的并成最后一行
func strip_rows(side: int) -> Array[Array]:
	var out: Array[Array] = []
	if view != (FightRecap.HURT if side == 1 else FightRecap.POWER):
		return out
	var meter := recap.meter(side, at)
	var top := recap.heaviest(at) if side == 1 else []
	if not top.is_empty():
		out.append([UiText.t("recap.heaviest") % StatMath.to_float(int(top[0])), str(StatMath.to_int(int(top[2])))])
	var room := ROWS - out.size()
	var all: Array[Array] = []
	for kind in DamageMeter.KINDS:
		for row in meter.rows(kind):
			var on_board: bool = kind == DamageMeter.ITEM and marks[side] != null and marks[side].view.inventory.has_item(int(row["key"]))
			if not on_board:
				all.append([DamageMeter.label(kind, row["key"], _item_names[side], recap.result.buffs), int(row["amount"])])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	if all.size() > room:
		var rest := 0
		for row in all.slice(room - 1):
			rest += int(row[1])
		all = all.slice(0, room - 1)
		all.append([UiText.t("recap.rest"), rest])
	for row in all:
		out.append([row[0], _share(meter, row[1]) if side == 0 else str(StatMath.to_int(row[1]))])
	return out


func _fill_strip(side: int) -> void:
	strips[side].clear()
	for row in strip_rows(side):
		strips[side].add_row(row[0], row[1])


func close() -> void:
	if is_queued_for_deletion():
		return
	ModalFocus.close(self)
	queue_free()
	closed.emit()


func escape() -> bool:
	close()
	return true
