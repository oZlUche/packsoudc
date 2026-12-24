## SCAV-MAKE-01【拼装】的台面：左边选蓝图，中间三个位置和背包里能投的料，右边是做出来的样子。休息点营地、地图共用。
## 不在休息点（或有信仰）时照样能摆着看，只是按不下【拼装】。规则都在 `scavenger_make.gd`，这里只画、只转交 [method GameFlow.assemble]
class_name AssembleBox
extends VBoxContainer

signal closed()

const Make := preload("res://core/run/scavenger_make.gd")
const Blue := preload("res://core/run/scavenger_blue.gd")
const LEFT := 150.0
const MIDDLE := 380.0
const RIGHT := 380.0
const SLOT := Vector2(118, 104)
const TILE := Vector2(68, 68)
const STOCK_H := 230.0

var _flow: GameFlow = null
var _blue := Makeshift.BLADE
## 三个位置各放了哪一件的编号；0 = 空
var _picks: Array[int] = [0, 0, 0]
## 下一件放哪个位置
var _at := 0
var _note := ""
var _busy := false


func _init(flow: GameFlow) -> void:
	_flow = flow
	UiTheme.spacing(self, 10)


func _ready() -> void:
	_fill()


#region 操作
func choose(blue: String) -> void:
	_blue = blue
	_note = ""
	_fill()


## 把 [param uid] 这一件放进第 [param slot] 个位置（不给 = 当前空着的那个）；它原来在别的位置就挪过来，两个换位
func put(uid: int, slot: int = -1) -> void:
	var to := slot if slot >= 0 else _at
	var from := _picks.find(uid)
	if from >= 0:
		_picks[from] = _picks[to]
	_picks[to] = uid
	_next()


func take_out(slot: int) -> void:
	_picks[slot] = 0
	_at = slot
	_note = ""
	_fill()


func clear() -> void:
	_picks = [0, 0, 0]
	_at = 0
	_note = ""
	_fill()


func picks() -> Array[int]:
	return _picks


func _next() -> void:
	_note = ""
	var free := _picks.find(0)
	_at = free if free >= 0 else _at
	_fill()


func assemble() -> String:
	if _busy:
		return Make.tx("x_changed")
	_busy = true
	var got: Dictionary = _flow.assemble(_slots(), _blue)
	_busy = false
	if got["why"] == "":
		_picks = [0, 0, 0]
		_at = 0
		_note = Make.tx("done") % Names.of_item(got["item"])
	else:
		_note = Make.tx(got["why"])
	_fill()
	return String(got["why"])
#endregion


## 三个位置现在的行（[method Blue.units] 的新行）；东西不在了的位置清空
func _slots() -> Array:
	var rows := {}
	for row in Blue.units(_flow.run):
		rows[int(row["uid"])] = row
	var out: Array = []
	for i in 3:
		if not rows.has(_picks[i]):
			_picks[i] = 0
		out.append(rows.get(_picks[i], {}))
	return out


func _fill() -> void:
	UiTheme.clear_children(self)
	var run := _flow.run
	var slots := _slots()
	var why := Make.why_not(run)
	if why != "":
		_line(self, Make.tx(why), UiPalette.HP, LEFT + MIDDLE + RIGHT)
	var rest := Make.rest_note(run)
	if rest != "":
		_line(self, rest, UiPalette.HP if why == "" else UiPalette.DIM, LEFT + MIDDLE + RIGHT)
	var row := UiTheme.hbox(16)
	add_child(row)
	row.add_child(_blues())
	row.add_child(_bench(slots))
	var data: Dictionary = Make.preview(run, slots, _blue)
	row.add_child(_result(slots, data))
	if _note != "":
		_line(self, _note, UiPalette.FG, LEFT + MIDDLE + RIGHT)
	var keys := UiTheme.hbox(10)
	add_child(keys)
	var go := UiTheme.make_button(Make.tx("make"), assemble, UiPalette.Tier.PRIMARY, 16)
	go.name = "Make"
	go.disabled = why != "" or data.is_empty()
	keys.add_child(go)
	var out := UiTheme.make_button(Make.tx("clear"), clear, UiPalette.Tier.MINOR, 14)
	out.disabled = _picks == ([0, 0, 0] as Array[int])
	keys.add_child(out)
	var no := UiTheme.make_button(Make.tx("close"), func() -> void: closed.emit(), UiPalette.Tier.MINOR, 14)
	no.name = "Cancel"
	keys.add_child(no)


func _blues() -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = LEFT
	UiTheme.spacing(col, 6)
	for blue in Make.blueprints(_flow.run):
		var b := UiTheme.make_button(Makeshift.blue_name(blue), choose.bind(blue), UiPalette.Tier.SECONDARY if blue == _blue else UiPalette.Tier.MINOR, 14)
		b.name = "Blue_%s" % String(Makeshift.BASE[blue])
		col.add_child(b)
	return col


func _bench(slots: Array) -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = MIDDLE
	UiTheme.spacing(col, 10)
	var top := UiTheme.hbox(10)
	col.add_child(top)
	for i in 3:
		var cell := Cell.new()
		cell.name = "Slot%d" % i
		cell.box = self
		cell.slot = i
		cell.caption = Makeshift.slot_name(_blue, i)
		cell.custom_minimum_size = SLOT
		cell.lit = i == _at
		if not (slots[i] as Dictionary).is_empty():
			cell.inst = slots[i]["owner"]
			cell.uid = _picks[i]
		cell.tooltip_text = _tip_of(cell.inst.def, i) if cell.inst != null else cell.caption
		top.add_child(cell)
	var flow := UiTheme.hflow(8)
	flow.name = "Stock"
	flow.custom_minimum_size.x = MIDDLE - 16.0
	for owner_uid: int in _stock():
		var free: Array = _stock()[owner_uid]
		var tile := Cell.new()
		tile.name = "Tile%d" % owner_uid
		tile.box = self
		tile.inst = _flow.run.board.get_item(owner_uid)
		tile.uid = int(free.back()) if not free.is_empty() else 0     # 从一摞的末尾拿
		tile.count = free.size()
		tile.custom_minimum_size = TILE
		tile.tooltip_text = _tip_of(tile.inst.def, _at)
		flow.add_child(tile)
	if flow.get_child_count() == 0:
		flow.add_child(UiTheme.make_wrapped(Make.tx("no_parts"), 14, UiPalette.DIM, MIDDLE - 16.0))
	var scroll := UiTheme.vscroll()
	scroll.custom_minimum_size = Vector2(MIDDLE, STOCK_H)
	scroll.add_child(flow)
	col.add_child(scroll)
	return col


## 能投的每一摞 → 还没被放上去的那几件
func _stock() -> Dictionary:
	var out := {}
	for row in Blue.units(_flow.run):
		var free: Array = out.get_or_add((row["owner"] as ItemInstance).uid, [])
		if not _picks.has(int(row["uid"])):
			free.append(int(row["uid"]))
	return out


## 名字，加上放在第 [param slot] 个位置有什么动作（没有动作就只有名字，数看右边）
func _tip_of(def: ItemDef, slot: int) -> String:
	var act := Makeshift.act_text(_blue, slot, Makeshift.act_of(def, _blue, slot))
	return Names.of(def) + ("\n%s · %s" % [Makeshift.slot_name(_blue, slot), act] if act != "" else "")


func _result(slots: Array, data: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.name = "Result"
	col.custom_minimum_size.x = RIGHT
	UiTheme.spacing(col, 8)
	var run := _flow.run
	var base := run.items.get_def(Makeshift.BASE[_blue])
	if data.is_empty():
		var missing: Array[String] = []
		for i in 3:
			if (slots[i] as Dictionary).is_empty():
				missing.append(Makeshift.slot_name(_blue, i))
		_line(col, Names.of(base), UiPalette.FG, RIGHT)
		_line(col, Make.tx("x_slots") % [missing.size(), "、".join(missing) if UiText.lang == "zh" else ", ".join(missing)] if not missing.is_empty() else Make.tx("x_changed"), UiPalette.DIM, RIGHT)
	else:
		var def := Makeshift.build(base, data)
		var art := Cell.new()
		art.inst = ItemInstance.create_preview(def, 0, 1)
		art.custom_minimum_size = SLOT
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(art)
		var wh := def.shape.size_rotated(0)
		_line(col, Names.of(def) + "　" + Make.tx("result") % [wh.x, wh.y, def.weight], UiPalette.FG, RIGHT)
		for i in 3:
			_line(col, "%s：%s" % [Makeshift.slot_name(_blue, i), Makeshift.gives(data, i)] if UiText.lang == "zh" else "%s: %s" % [Makeshift.slot_name(_blue, i), Makeshift.gives(data, i)], UiPalette.FG, RIGHT)
		var plate := Make.armor_points(run, data)
		if plate > 0:
			_line(col, Make.tx("armor_now") % plate, UiPalette.DIM, RIGHT)
	var vs := Make.compare(run, _blue)
	if vs != "":
		_line(col, vs, UiPalette.DIM, RIGHT)
	return col


func _line(to: Node, text: String, color: Color, width: float) -> void:
	to.add_child(UiTheme.make_wrapped(text, 14, color, width))


## 一格：三个位置、料、成品图都用它。点料 = 放进当前位置，点位置 = 拿出来；也能拖着放、拖着换位
class Cell extends Control:
	var box: AssembleBox = null
	var inst: ItemInstance = null
	var uid := 0
	var slot := -1
	var count := 0
	var caption := ""
	var lit := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func press() -> void:
		if box == null:
			return
		if slot >= 0:
			box.take_out(slot)
		elif uid > 0:
			box.put(uid)

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed and Rect2(Vector2.ZERO, size).has_point(click.position):
			accept_event()
			press.call_deferred()

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if uid <= 0 or box == null:
			return null
		var ghost := Cell.new()
		ghost.inst = inst
		ghost.custom_minimum_size = TILE
		set_drag_preview(ghost)
		return {"assemble": uid}

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return slot >= 0 and data is Dictionary and (data as Dictionary).has("assemble")

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		box.put.call_deferred(int(data["assemble"]), slot)

	func _draw() -> void:
		var full := Rect2(Vector2.ZERO, size)
		draw_rect(full, Color(0.12, 0.12, 0.14, 0.85))
		draw_rect(full.grow(-1), UiPalette.FG if lit else ItemPainter.rarity_color(inst.def) if inst != null else UiPalette.DIM, false, 2.0)
		var font := get_theme_default_font()
		var room := full.grow(-8)
		if caption != "":
			draw_string(font, Vector2(6, size.y - 8), caption, HORIZONTAL_ALIGNMENT_LEFT, size.x - 12, 14, UiPalette.FG)
			room.size.y -= 20
		if inst == null:
			return
		var fade := Color(1, 1, 1, 0.35) if slot < 0 and count == 0 and box != null else Color.WHITE
		var tex := ItemPainter.art_of(inst.def)
		var wh := Vector2(inst.def.shape.size_rotated(0))
		var cell := minf(room.size.x / wh.x, room.size.y / wh.y)
		var rect := Rect2(room.get_center() - wh * cell * 0.5, wh * cell)
		if tex != null:
			draw_texture_rect(tex, rect, false, fade)
		else:
			for c in inst.def.cells_rotated(0):
				draw_rect(Rect2(rect.position + Vector2(c) * cell, Vector2(cell, cell)).grow(-1), ItemPainter.body_color(inst.def) * fade)
			if slot < 0 and box != null:
				draw_multiline_string(font, Vector2(4, 24), Names.of(inst.def), HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 12, 3, UiPalette.FG)
		if count > 1:
			draw_string(font, Vector2(4, size.y - 6), "×%d" % count, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 8, 14, UiPalette.FG)
