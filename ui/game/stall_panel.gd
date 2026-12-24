## STALL-01：后勤「小摊」页（规则在 [MetaState.FrontStall]）。上面一张 5×4 的桌子，右边仓库的东西拖进来、双击进来；
## 下面写着下一趟来的三位、照现在的摆法各买什么，再下面是上一趟卖掉的
extends ScrollContainer

signal changed()
signal said(text: String, warn: bool)

const CELL := 64.0
const WIDE := 400.0
const PANTRY_CELL := 38.0
const ART := Vector2(44, 44)
const SHAKE := Vector2(44, 36)
const TALK := 15
const AgainCard := preload("res://ui/widgets/again_card.gd")

var flow: GameFlow = null
var drag: DragLayer = null
var view: InventoryView = null
## 食堂开了，食材都在食堂那边：桌子下面把食材仓库也露出来
var pantry: InventoryView = null
## AGAIN-01【照上回】和缺着的浅影
var again: AgainCard = null
var _ghosts: GhostCells = null
var _body: VBoxContainer
var _board: VBoxContainer
var _notes: VBoxContainer
var _pantry_box: VBoxContainer
var _dirty := false
## 正拖着的那件能不能摆（拖一次只问一回）
var _asked := ItemInstance.NONE
var _why := ""


func setup(p_flow: GameFlow, p_drag: DragLayer, font: Font) -> void:
	flow = p_flow
	drag = p_drag
	name = "StallPanel"
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	flow.meta.stall.ensure(flow.meta)
	var pad := UiTheme.margins(MarginContainer.new(), 12, 12, 12, 12)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(pad)
	_body = UiTheme.vbox(12)
	_body.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pad.add_child(_body)
	_board = UiTheme.vbox(0)
	_body.add_child(_board)
	again = AgainCard.new()
	again.setup(flow, SameAgain.STALL)
	again.acted.connect(refresh)
	_body.add_child(again)
	_notes = UiTheme.vbox(12)
	_body.add_child(_notes)
	_pantry_box = UiTheme.vbox(8)
	_pantry_box.name = "Pantry"
	_body.add_child(_pantry_box)
	view = InventoryView.make(grid(), font)
	view.name = "Table"
	view.cell_px = CELL
	view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	view.item_double_clicked.connect(func(_v: ContainerView, uid: int) -> void: take_back(uid))
	_board.add_child(view)
	BoardFrame.wrap(view)     # 所有棋盘都画外框和格线
	_ghosts = GhostCells.over(view)
	grid().changed.connect(_on_changed)
	if drag != null:
		drag.register_view(view)
		KeyWalk.home(view, 1)
		var prev := drag.drop_filter
		drag.drop_filter = func(inst: ItemInstance, target: ItemContainer) -> bool:
			if target == grid():
				return drag.source() == grid() or _ask(inst) == ""
			if drag.source() == grid():
				return target == flow.meta.warehouse or (target == _store() and target.accepts(inst.def))     # 桌上的只收回仓库
			return not prev.is_valid() or bool(prev.call(inst, target))
		drag.drag_finished.connect(_on_drag_finished)
	resync()


## 打开这一页：食材仓库会随科技变大，重接一次
func resync() -> void:
	if drag != null and drag.is_dragging():
		return
	if pantry != null and drag != null:
		drag.unregister_view(pantry)
	pantry = null
	UiTheme.clear_children(_pantry_box)
	if _store() != null:
		_pantry_box.add_child(StoneKit.tag(UiText.t("canteen.store")))
		pantry = InventoryView.make(_store(), view.label_font)
		pantry.name = "Store"
		pantry.cell_px = PANTRY_CELL
		pantry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pantry.item_double_clicked.connect(func(_v: ContainerView, uid: int) -> void: put(uid, _store()))
		_pantry_box.add_child(pantry)
		BoardFrame.wrap(pantry)
		if drag != null:
			drag.register_view(pantry)
	refresh()
	if drag != null and is_visible_in_tree():
		FirstMetNote.offer(drag.get_parent(), flow, [[CodexMet.STALL, FirstMetNote.rect_of.bind(_notes)]])     # HINT-01


func _store() -> GridInventory:
	return flow.meta.canteen.store if flow.meta.canteen_open() else null


func grid() -> GridInventory:
	return flow.meta.stall.grid


func _ask(inst: ItemInstance) -> String:
	if inst.uid != _asked:
		_asked = inst.uid
		_why = MetaState.FrontStall.why_not(flow.meta, inst)
	return _why


func _on_changed() -> void:
	_dirty = true
	if drag == null or not drag.is_dragging():
		_save()


func _on_drag_finished(_uid: int, _dropped: bool) -> void:
	_asked = ItemInstance.NONE
	_save()


func _save() -> void:
	if not _dirty:
		return
	_dirty = not flow.save_meta()
	refresh()
	changed.emit()


## 双击仓库里的一件：摆到第一个空处
func put(uid: int, from: ItemContainer = flow.meta.warehouse) -> bool:
	var inst := from.get_item(uid)
	if inst == null:
		return false
	var why := MetaState.FrontStall.why_not(flow.meta, inst)
	if why == "" and not InventoryService.transfer_auto(from, uid, grid()):
		why = "full"
	if why != "":
		said.emit(UiText.t("stall.why_" + why), true)
	return why == ""


func take_back(uid: int) -> bool:
	var inst := grid().get_item(uid)
	if inst == null:
		return false
	if _store() != null and _store().accepts(inst.def) and InventoryService.transfer_auto(grid(), uid, _store()):
		return true
	if InventoryService.transfer_auto(grid(), uid, flow.meta.warehouse):
		return true
	said.emit(UiText.t("market.full"), true)
	return false


#region 客人
func refresh() -> void:
	if flow == null or flow.meta == null:
		return
	var stall := flow.meta.stall
	again.refresh()
	_ghosts.show_cells(stall.gaps_of(AgainDesk.cells(flow, SameAgain.STALL)) if again.armed else [], flow.items)
	UiTheme.clear_children(_notes)
	if stall.grid.items().any(func(i: ItemInstance) -> bool: return stall.fresh.has(i.uid)):
		var l := UiTheme.make_wrapped(UiText.t("stall.fresh"), TALK, StoneKit.DIM, WIDE)
		l.name = "Fresh"
		_notes.add_child(l)
	_group("Next", "stall.next", stall.visits(flow.meta, flow.sell_ratio()).map(func(v: Dictionary) -> Array:
		return [v["who"], (v["items"] as Array).map(func(i: ItemInstance) -> ItemDef: return i.def), v["pay"]]), true)
	if not stall.last.is_empty():
		_group("Last", "stall.last", stall.last.map(func(v: Dictionary) -> Array:
			return [v["who"], (v["got"] as Array).map(func(id: String) -> ItemDef: return flow.items.get_def(StringName(id))), v["pay"]]), false)


## 一块石板，一位一行：[param rows] = [[谁, [买的], 出多少]…]
func _group(node_name: String, head: String, rows: Array, wants: bool) -> void:
	var slab := StoneKit.slate(14)
	slab.name = node_name
	_notes.add_child(slab)
	var col := UiTheme.vbox(8)
	slab.add_child(col)
	col.add_child(StoneKit.head(UiText.t(head)))
	for row: Array in rows:
		var line := UiTheme.hbox(10)
		line.name = String(row[0])
		col.add_child(line)
		var words := UiTheme.vbox(0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(words)
		words.add_child(UiTheme.make_label(UiText.t("stall.who_" + row[0]), 19, StoneKit.TEXT))
		if wants:
			words.add_child(UiTheme.make_wrapped(UiText.t("stall.want_" + row[0]), TALK, StoneKit.DIM, 210.0))
		if (row[1] as Array).is_empty():
			line.add_child(_shake())
			continue
		for def: ItemDef in row[1]:
			line.add_child(_art(def))
		var price := UiTheme.make_label(UiText.t("stall.pay") % int(row[2]), 18, StoneKit.GOLD)
		price.name = "Pay"
		price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(price)


func _art(def: ItemDef) -> Control:
	var tex := ItemPainter.art_of(def, ART.x) if def != null else null
	if tex == null:
		var l := UiTheme.make_label(Names.of(def) if def != null else "?", TALK, StoneKit.TEXT)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return l
	var pic := UiTheme.picture(tex, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	pic.custom_minimum_size = ART
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.tooltip_text = Names.of(def)
	return pic


## 没有合心意的：摇头（占位图形）
func _shake() -> Control:
	var c := Control.new()
	c.name = "Shake"
	c.custom_minimum_size = SHAKE
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.tooltip_text = UiText.t("stall.none")
	c.draw.connect(func() -> void:
		var mid := c.size / 2.0
		c.draw_circle(mid, 9.0, StoneKit.DIM, false, 2.0, true)
		for side: float in [-1.0, 1.0]:
			var a := 0.0 if side > 0.0 else PI
			c.draw_arc(mid, 15.0, a - 0.6, a + 0.6, 10, StoneKit.DIM, 2.0, true)
			c.draw_arc(mid, 19.0, a - 0.35, a + 0.35, 8, StoneKit.DIM, 2.0, true))
	return c
#endregion
