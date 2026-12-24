## BREW-01：食堂页里的酿桶（[BrewBarrel]）。左边 3×3 的桶，食材从食材仓库拖进来，主仓库里的木料、草药、冰冷的材料列在桶下面点【放进】；
## 右边「酿过的」：酿出来过的照样摆，没酿过的只有半句提示
extends VBoxContainer

## 桶里拖动过了，等食堂页存盘
signal moved()
## 做完一步（已经存过盘）
signal acted()

const CELL := 64.0
const COL_W := 330.0
const BOOK_W := 400.0
const SHELF_H := 230.0
const KEY := Vector2(150, 46)
const SMALL := Vector2(84, 34)

var flow: GameFlow = null
var drag: DragLayer = null
var font: Font = null
var view: InventoryView = null
## 正在做一步：中途的盘面变动不存盘
var busy := false
var early: NoticeModal = null
var _grid: GridInventory = null
var _board: VBoxContainer = null
var _state: Label = null
var _said: Label = null
var _go: Button = null
var _shelf: VBoxContainer = null
var _shelf_scroll: ScrollContainer = null
var _book: VBoxContainer = null
## AGAIN-01
const AgainCard := preload("res://ui/widgets/again_card.gd")
var again: AgainCard = null
var _ghosts: Control = null
var _undo: Button = null
var _grids: Callable
var hands: BoardHands = null


func setup(p_flow: GameFlow, p_drag: DragLayer, p_font: Font) -> void:
	flow = p_flow
	drag = p_drag
	font = p_font
	name = "BrewPanel"
	var row := UiTheme.hbox(24)
	add_child(row)
	var left := UiTheme.vbox(10)
	left.custom_minimum_size.x = COL_W
	row.add_child(left)
	_board = UiTheme.vbox(8)
	left.add_child(_board)
	_state = UiTheme.make_label("", 17, StoneKit.TEXT)
	_state.name = "State"
	_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var card := StoneKit.slate(16)
	left.add_child(card)
	var col := UiTheme.vbox(8)
	card.add_child(col)
	col.add_child(_state)
	_go = UiTheme.make_stone_button("", _press, true, KEY, 18)
	_go.name = "Go"
	_go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var keys := UiTheme.hbox(10)
	col.add_child(keys)
	keys.add_child(_go)
	_undo = UiTheme.make_stone_button(UiText.t("board.undo"), func() -> void: hands.back(), false, Vector2(100, 46), 16)
	keys.add_child(_undo)
	_said = UiTheme.make_label("", 16, StoneKit.BRASS)
	_said.name = "Said"
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_said)
	var stock := StoneKit.slate(16)
	stock.name = "Shelf"
	left.add_child(stock)
	var scol := UiTheme.vbox(8)
	stock.add_child(scol)
	scol.add_child(StoneKit.head(UiText.t("brew.shelf")))
	_shelf_scroll = UiTheme.vscroll()
	scol.add_child(_shelf_scroll)
	_shelf = UiTheme.vbox(6)
	_shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shelf_scroll.add_child(_shelf)
	var right := UiTheme.vbox(18)
	row.add_child(right)
	again = AgainCard.new()
	again.setup(flow, SameAgain.BREW)
	again.acted.connect(func() -> void:
		busy = false
		refresh.call_deferred()
		acted.emit())
	right.add_child(again)
	var book := StoneKit.slate(20)
	book.name = "Book"
	book.custom_minimum_size.x = BOOK_W
	book.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right.add_child(book)
	var bcol := UiTheme.vbox(10)
	book.add_child(bcol)
	bcol.add_child(StoneKit.head(UiText.t("brew.book")))
	_book = UiTheme.vbox(8)
	bcol.add_child(_book)
	refresh()


func refresh() -> void:
	var b := flow.meta.canteen.barrel
	if b.grid != _grid:
		_rebuild(b.grid)
	_fill()


## 双击：从桶里拿回食材仓库。封上了拿不出来
func take_out(uid: int) -> void:
	if not flow.meta.canteen.barrel.is_sealed():
		act(&"take", uid)


## 双击食材仓库里的一件：开着酿桶就放进第一个放得下的地方
func put_in(uid: int) -> void:
	var c := flow.meta.canteen
	var inst := c.store.get_item(uid)
	if is_visible_in_tree() and inst != null and not c.barrel.is_sealed() and not InventoryService.transfer_auto(c.store, uid, c.barrel.grid):
		_said.text = UiText.t("brew.why_room")


## 食堂页的视图都造好以后叫：配上光标和【撤回】。[param grids] = `func() -> Array` 当下的几块视图
func set_hands(grids: Callable) -> void:
	_grids = grids
	if drag == null:
		return
	if hands == null:
		hands = BoardHands.on(self, drag, grids.call(), _rooms)
		hands.bind_key(_undo)
	else:
		hands.rewire(grids.call())
	_fill()


## 桶、食材仓库、锅、主仓库之间能互相搬；封上以后桶不算在内
func _rooms() -> Array:
	var c := flow.meta.canteen
	var out: Array = [c.store] + ([] if c.eaten else [c.pot])
	if not c.barrel.is_sealed():
		out.append(c.barrel.grid)
	return [out + flow.meta.warehouse.pages]


func _rebuild(g: GridInventory) -> void:
	if view != null and drag != null:
		drag.unregister_view(view)
	UiTheme.clear_children(_board)
	_grid = g
	_board.add_child(StoneKit.tag(UiText.t("brew.title")))
	view = InventoryView.make(g, font)
	view.name = "BarrelView"
	view.cell_px = CELL
	view.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_board.add_child(view)
	BoardFrame.wrap(view, "", true)
	_ghosts = GhostCells.over(view)
	view.item_double_clicked.connect(func(_v: ContainerView, uid: int) -> void: take_out(uid))
	view.actions_for = func(uid: int) -> Array: return [] if flow.meta.canteen.barrel.is_sealed() else [ItemActions.make(&"quick", UiText.t("act.take_back"), take_out.bind(uid))]
	if hands != null:
		hands.rewire(_grids.call())
	g.changed.connect(func():
		if not busy:
			_fill()
			moved.emit())


func _fill() -> void:
	var b := flow.meta.canteen.barrel
	if drag != null:
		if b.is_sealed():
			drag.unregister_view(view)     # 封上了：拿不出、放不进
		else:
			drag.register_view(view)
	_fill_state(b)
	_fill_shelf(b)
	_fill_book(b)
	again.refresh()
	_ghosts.show_cells(b.gaps_of(AgainDesk.cells(flow, SameAgain.BREW)) if again.armed and not b.is_sealed() else [], flow.items)


func _fill_state(b: BrewBarrel) -> void:
	if not b.is_sealed():
		_state.text = UiText.t("brew.filled") % [BrewBarrel.filled(b.grid), BrewBarrel.MIN_CELLS]
		_go.text = UiText.t("brew.seal")
		_go.disabled = b.why_not_seal() != ""
		return
	var n := b.waited(flow.meta)
	var need := b.turns()
	var when := UiText.t("brew.wait") % (need - n)
	if n >= need * 2:
		when = UiText.t("brew.aged")
	elif n >= need:
		when = UiText.t("brew.ready") % (need * 2 - n)
	_state.text = "%s\n%s" % [UiText.t("brew.what") % kind_name(b.kind()) if b.brewed(b.kind()) else UiText.t("brew.unknown"), when]
	_go.text = UiText.t("brew.open") if n >= need else UiText.t("brew.open_early")
	_go.disabled = false


func kind_name(k: StringName) -> String:
	return UiText.t("brew.old_barrel") if k == BrewBarrel.AGED else Names.of(flow.items.get_def(k))


func _fill_shelf(b: BrewBarrel) -> void:
	UiTheme.clear_children(_shelf)
	var by := {}     # 道具 id → 有哪几件
	for it in BrewBarrel.shelf(flow.meta):
		by.get_or_add(it.def.id, []).append(it)
	for id: StringName in by:
		var row := UiTheme.hbox(8)
		row.name = String(id)
		_shelf.add_child(row)
		var text := StoneKit.row(Names.of(flow.items.get_def(id)), "×%d" % by[id].size(), StoneKit.DIM, 17)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var uid: int = by[id][0].uid
		var put := UiTheme.make_stone_button(UiText.t("brew.put"), func(): act(&"put", uid), false, SMALL, 15)
		put.name = "Put"
		put.disabled = b.is_sealed() or not b.grid.can_admit(flow.items.get_def(id))
		row.add_child(put)
	if by.is_empty():
		_shelf.add_child(UiTheme.make_label(UiText.t("brew.shelf_none"), 15, StoneKit.DIM))
	_shelf_scroll.custom_minimum_size.y = minf(_shelf.get_minimum_size().y, SHELF_H)


func _fill_book(b: BrewBarrel) -> void:
	UiTheme.clear_children(_book)
	for k: StringName in BrewBarrel.KINDS + [BrewBarrel.AGED]:
		if not b.brewed(k):
			_book.add_child(UiTheme.make_label("“%s”" % UiText.t("brew.hint_%s" % k), 16, StoneKit.DIM))
			continue
		var row := UiTheme.hbox(8)
		row.name = String(k)
		_book.add_child(row)
		var text := StoneKit.row(kind_name(k), UiText.t("brew.turns") % BrewBarrel.TURNS[k] if BrewBarrel.TURNS.has(k) else "", StoneKit.DIM, 18)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		if k == BrewBarrel.AGED:
			continue
		var miss := int(b.supply(flow.meta, k)["miss"])
		var lay := UiTheme.make_stone_button(UiText.t("brew.miss") % miss if miss > 0 else UiText.t("brew.relay"), func(): act(&"relay", k), false, SMALL, 15)
		lay.name = "Relay"
		lay.disabled = b.is_sealed() or miss > 0
		row.add_child(lay)


func _press() -> void:
	var b := flow.meta.canteen.barrel
	if not b.is_sealed():
		act(&"seal")
	elif b.waited(flow.meta) >= b.turns():
		act(&"open")
	else:
		early = NoticeModal.open(self, UiText.t("brew.early_title"), UiText.t("brew.early_body") % Names.of(flow.items.get_def(BrewBarrel.EARLY)),
			[[UiText.t("brew.open"), func(): act(&"open"), false], [UiText.t("brew.keep"), Callable(), true]])


## 做一步；没成写原因，开出来写得了什么
func act(what: StringName, arg: Variant = null) -> String:
	busy = true
	var out := flow.brew(what, arg)
	busy = false
	var got: Dictionary = out["got"]
	_said.text = UiText.t("brew.why_%s" % out["why"]) if out["why"] != "" \
		else UiText.t("brew.got") % [Names.of(flow.items.get_def(got["id"])), got["count"]] if not got.is_empty() else ""
	refresh.call_deferred()     # 正在处理按下的那颗键，下一帧再拆
	acted.emit()
	return out["why"]
