## SHOP-KIND-01 怪店的柜面（规则在 [OddShop]），摆在商人棋盘上面：
## 一板一板的 = 三块板，每块下面一把写着价钱的键；猜价的 = 四件货，每件一张脸、一格报价、一把键；论斤的 = 一张纸条写着怎么算、还收多重
extends VBoxContainer

const CELL := 48.0
const GOODS_BOX := 104.0
const STEP := 5
## 按住 − / +：等这么久开始连着加，之后每隔这么久一下（SPOT-EVEN-01：一件上百的货，一下一下点要二十来下）
const HOLD_WAIT := 0.35
const HOLD_EVERY := 0.05

var screen = null
var session: ShopSession = null
var _keys: Array[Button] = []
var _bids: Array[LineEdit] = []
var _cells: Array[Control] = []
var _slip: Label = null
var _hold: Timer = null
var _held := []     # 正按着的 [第几件, 加多少]
var _ran := false     # 这一按已经连着加过，松手那一下不再算


func setup(p_screen, p_session: ShopSession, frame: String) -> void:
	screen = p_screen
	session = p_session
	name = "OddCounter"
	UiTheme.spacing(self, 10)
	_hold = Timer.new()
	_hold.timeout.connect(_on_hold)
	add_child(_hold)
	var row := UiTheme.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in session.offers.size():
		var cell := UiTheme.vbox(6)
		row.add_child(cell)
		_cells.append(cell)
		if session.odd == OddShop.SLAB:
			_add_slab(cell, i, frame)
		else:
			_add_guess(cell, i)
	if session.offers.is_empty():
		var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 12, 6, 12, 6) as PanelContainer
		paper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_slip = UiTheme.label(Label.new(), 15, UiPalette.FG)
		paper.add_child(_slip)
		add_child(paper)
	else:
		add_child(row)
	refresh()


func _view_of(board: GridInventory, px: float) -> InventoryView:
	var v := InventoryView.make(board, screen.font)
	v.cell_px = px
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	screen._tip.watch(v)
	return v


func _add_slab(cell: Control, i: int, frame: String) -> void:
	var v := _view_of(session.offers[i]["board"], CELL)
	v.name = "Slab%d" % i
	cell.add_child(v)
	BoardFrame.wrap(v, frame)
	var key := ScrollKey.make("", buy.bind(i), true, int(session.offers[i]["price"]))
	key.name = "SlabKey%d" % i
	key.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cell.add_child(key)
	_keys.append(key)


func _add_guess(cell: Control, i: int) -> void:
	var face := Face.new()
	face.mood = int(session.offers[i]["face"])
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cell.add_child(face)
	var box := CenterContainer.new()
	box.custom_minimum_size = Vector2(GOODS_BOX, GOODS_BOX)
	cell.add_child(box)
	var board: GridInventory = session.offers[i]["board"]
	var v := _view_of(board, minf(CELL, floorf(GOODS_BOX / maxi(board.size.x, board.size.y))))
	v.name = "Goods%d" % i
	box.add_child(v)
	var row := UiTheme.hbox(2)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.add_child(row)
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 4, 0, 4, 0) as PanelContainer
	var edit := LineEdit.new()
	edit.name = "Bid%d" % i
	edit.placeholder_text = "0"
	edit.max_length = 4
	edit.flat = true
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.custom_minimum_size.x = 44
	UiTheme.on_paper(edit, 16)
	edit.text_submitted.connect(func(_text: String) -> void: bid(i))
	paper.add_child(edit)
	for step: int in [-STEP, STEP]:
		var b := Button.new()
		b.text = "−" if step < 0 else "+"
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.x = 24
		UiTheme.on_paper(b, 20)
		b.button_down.connect(hold.bind(i, step))
		b.button_up.connect(_hold.stop)
		b.pressed.connect(func() -> void:
			if not _ran:
				nudge(i, step))
		row.add_child(b)
	row.add_child(paper)
	row.move_child(paper, 1)
	_bids.append(edit)
	var key := ScrollKey.short(UiText.t("oddshop.bid"), bid.bind(i))
	key.name = "BidKey%d" % i
	key.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cell.add_child(key)
	_keys.append(key)


## 买下第 [param i] 块板。返回原因，空串 = 买了
func buy(i: int) -> String:
	var why := OddShop.buy_slab(session, i)
	if why != "":
		screen.say(why)
	else:
		screen.flow.save()
	return why


## 按格子里填的数给第 [param i] 件报价
func bid(i: int) -> bool:
	var got := OddShop.bid(session, i, int(_bids[i].text))
	if String(got["why"]) != "":
		screen.say(got["why"])
		return false
	if not got["sold"]:
		screen.say(UiText.t("oddshop.taken_back"))
	screen.flow.save()     # 报过就算数
	return got["sold"]


func bid_box(i: int) -> LineEdit:
	return _bids[i]


## 旁边的 − 和 +
func nudge(i: int, step: int) -> void:
	if _bids[i].editable:
		_bids[i].text = str(clampi(int(_bids[i].text) + step, 0, 9999))


## 按住了
func hold(i: int, step: int) -> void:
	_held = [i, step]
	_ran = false
	_hold.start(HOLD_WAIT)


func _on_hold() -> void:
	_ran = true
	nudge(_held[0], _held[1])
	_hold.start(HOLD_EVERY)


func refresh() -> void:
	if not session.active:
		return
	for i in session.offers.size():
		var gone := bool(session.offers[i]["gone"])
		_cells[i].modulate.a = 0.35 if gone else 1.0
		var why := "" if gone else (OddShop.slab_why(session, i) if session.odd == OddShop.SLAB else "")
		_keys[i].disabled = gone or why != ""
		_keys[i].tooltip_text = why
		if not _bids.is_empty():
			_bids[i].editable = not gone
	if _slip != null:
		_slip.text = UiText.t("oddshop.weigh_slip") % [OddShop.WEIGH_PRICE, OddShop.WEIGH_PAYS, maxi(0, OddShop.WEIGH_LIMIT - session.weighed)]


## 他看着这件货的脸：眉毛和嘴。越板着脸，底价越高
class Face extends Control:
	var mood := 0

	func _init() -> void:
		custom_minimum_size = Vector2(44, 44)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var ink := Color("2a1d0c")
		draw_circle(c, 20.0, Color("d9b48a"))
		draw_arc(c, 20.0, 0.0, TAU, 32, ink, 2.0, true)
		var tilt: float = [-3.0, -1.0, 1.0, 4.0][mood]     # 眉心往下压多少
		var curl: float = [7.0, 3.5, 0.0, -5.0][mood]     # 嘴角翘多少
		for side: float in [-1.0, 1.0]:
			draw_circle(c + Vector2(7.0 * side, -2.0), 2.2, ink)
			draw_line(c + Vector2(11.0 * side, -9.0 - tilt * 0.5), c + Vector2(3.5 * side, -9.0 + tilt * 0.5), ink, 2.0, true)
		var mouth := PackedVector2Array()
		for k in 9:
			var x := lerpf(-1.0, 1.0, k / 8.0)
			mouth.append(c + Vector2(x * 8.0, 9.0 + curl * (0.5 - x * x)))
		draw_polyline(mouth, ink, 2.0, true)
