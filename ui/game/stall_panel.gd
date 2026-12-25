## STALL-01：后勤「小摊」页（规则在 [MetaState.FrontStall]）。上面一张 5×4 的桌子，右边仓库的东西拖进来、双击进来；
## 下面一种东西一行，减价加价，写着这个价一趟卖出的机会；再下面是上一趟卖掉的
extends ScrollContainer

signal changed()
signal said(text: String, warn: bool)

const CELL := 64.0
const WIDE := 400.0
const PANTRY_CELL := 38.0
const ART := Vector2(44, 44)
const KEY := Vector2(36, 36)
const TALK := 15
const Stall := preload("res://core/meta/front_stall.gd")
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
		_why = Stall.why_not(flow.meta, inst)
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
	var why := Stall.why_not(flow.meta, inst)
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


#region 定价
func refresh() -> void:
	if flow == null or flow.meta == null:
		return
	var stall := flow.meta.stall
	again.refresh()
	_ghosts.show_cells(stall.gaps_of(AgainDesk.cells(flow, SameAgain.STALL)) if again.armed else [], flow.items)
	UiTheme.clear_children(_notes)
	var col := _slab("Prices", "stall.prices")
	var kinds := _kinds()
	if kinds.is_empty():
		col.add_child(UiTheme.make_wrapped(UiText.t("stall.empty"), TALK, StoneKit.DIM, WIDE))
	for key: Array in kinds:
		col.add_child(_price_row(kinds[key]))
	if not stall.last.is_empty():
		var sold := _slab("Last", "stall.last")
		for row: Dictionary in stall.last:
			sold.add_child(StoneKit.row(Names.of(flow.items.get_def(StringName(String(row["id"])))), UiText.t("stall.pay") % int(row["pay"]), StoneKit.GOLD, 17))


func _slab(node_name: String, head: String) -> VBoxContainer:
	var slab := StoneKit.slate(14)
	slab.name = node_name
	_notes.add_child(slab)
	var col := UiTheme.vbox(8)
	slab.add_child(col)
	col.add_child(StoneKit.head(UiText.t(head)))
	return col


## 桌上的东西，同一种、价钱一样、能不能卖也一样的并成一行：{[id, 最低, 最高, 标价, 为什么卖不掉]: [几件]}
func _kinds() -> Dictionary:
	var out := {}
	var ratio := flow.sell_ratio()
	for inst: ItemInstance in grid().items():
		var key := [inst.def.id, Stall.base_of(inst, ratio), Stall.most_of(inst, ratio), flow.meta.stall.ask_of(inst, ratio), Stall.why_held(flow.meta, inst)]
		(out.get_or_add(key, []) as Array).append(inst)
	return out


func _price_row(insts: Array) -> Control:
	var first: ItemInstance = insts[0]
	var ratio := flow.sell_ratio()
	var line := UiTheme.hbox(8)
	line.name = "Price_%s_%d" % [first.def.id, first.uid]
	line.add_child(_art(first.def))
	var words := UiTheme.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(words)
	words.add_child(UiTheme.make_wrapped(Names.of(first.def) if insts.size() == 1 else "%s ×%d" % [Names.of(first.def), insts.size()], 17, StoneKit.TEXT, 120.0))
	var held := Stall.why_held(flow.meta, first)
	if held != "":
		words.add_child(UiTheme.make_wrapped(UiText.t("stall.why_" + held), TALK, StoneKit.DIM, 120.0))
		return line
	var low := Stall.base_of(first, ratio)
	var top := Stall.most_of(first, ratio)
	var span := UiTheme.make_label(UiText.t("stall.range") % [low, top], TALK, StoneKit.DIM)
	if Stall.forged(first):
		span.tooltip_text = UiText.t("stall.forged") % roundi((Stall.FORGED_MOST - 1.0) * 100.0)
		span.mouse_filter = Control.MOUSE_FILTER_STOP
	words.add_child(span)
	var step := Stall.step_of(first, ratio)
	var less := UiTheme.make_stone_button("−", func() -> void: pass, false, KEY, 20)
	less.name = "Less"
	var coin := CoinLabel.make(0, 18, StoneKit.GOLD)
	coin.name = "Ask"
	var slot := CenterContainer.new()     # 数字长短不一，加减两颗键照样对齐
	slot.custom_minimum_size.x = 76.0
	slot.add_child(coin)
	var more := UiTheme.make_stone_button("+", func() -> void: pass, false, KEY, 20)
	more.name = "More"
	var odds := UiTheme.make_label("", 18, StoneKit.TEXT)
	odds.name = "Odds"
	odds.custom_minimum_size.x = 46.0
	odds.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	odds.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	odds.tooltip_text = UiText.t("stall.chance_tip")
	odds.mouse_filter = Control.MOUSE_FILTER_STOP
	for c: Control in [less, slot, more, odds]:
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(c)
	var sync := func() -> void:
		var ask := flow.meta.stall.ask_of(first, ratio)
		coin.amount = ask
		odds.text = UiText.t("stall.chance") % roundi(Stall.chance(first, ask, ratio) * 100.0)
		less.disabled = ask <= low
		more.disabled = ask >= top
	less.pressed.connect(func() -> void:
		reprice(insts, -step)
		sync.call())
	more.pressed.connect(func() -> void:
		reprice(insts, step)
		sync.call())
	sync.call()
	return line


## 这几件一起加减 [param by]，当场存；存不上退回原价
func reprice(insts: Array, by: int) -> void:
	var stall := flow.meta.stall
	var ratio := flow.sell_ratio()
	var was := [stall.asks.duplicate(), stall.habit.duplicate()]
	var to := stall.ask_of(insts[0], ratio) + by
	for inst: ItemInstance in insts:
		stall.set_ask(inst, to, ratio)
	if not flow.save_meta():
		stall.asks = was[0]
		stall.habit = was[1]
		said.emit(UiText.t("brew.why_save"), true)


func _art(def: ItemDef) -> Control:
	var tex := ItemPainter.art_of(def, ART.x) if def != null else null
	var pic := UiTheme.picture(tex, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	pic.custom_minimum_size = ART
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return pic
#endregion
