## 集市固定摊「按数量买」（作者 2026-12-05）：右键 / 双击一件货弹出的小窗 —— 压暗底下、石板框、标题是货名；
## 左边那件货，右边两道上限（仓库还放得下几件、金币够买几件，卡住的那道加粗）、数量条（石刻拖条 + 减 / 加 + 输入框 + 1 / 最多），
## 底下【买下】（币座键，写总价）和【取消】。Esc = 取消，回车 = 买下。
## 加在 [param anchor] 往上最近的 [GameScreen] 上（同 [NoticeModal]）；买不买由持有方的 [member on_buy]（`func(n: int)`）做
class_name QtyBuyModal
extends ColorRect

const SHADE := Color(0.04, 0.05, 0.07, 0.6)
const SIDE_W := 340.0
const PIC_CELL := 56.0
const FIELD_W := 72.0
const CHIP_W := 64.0

var frame: OverlayFrame = null
var slider: StoneSlider = null
var field: StoneField = null
var buy_key: Button = null
var cancel_key: Button = null
var room_line: RichTextLabel = null
var afford_line: RichTextLabel = null
## 一件多少钱、最多买几件、现在几件
var price := 0
var most := 1
var qty := 1
var on_buy: Callable = Callable()


## [param limits] 是 [method Market.qty_limits] 的结果；最多买不到一件时不开（返回 null）
static func open(anchor: Control, def: ItemDef, p_price: int, limits: Dictionary, font: Font, p_on_buy: Callable) -> QtyBuyModal:
	var most_ := int(limits.get("most", 0))
	if def == null or most_ <= 0:
		return null
	var host := anchor
	var up: Node = anchor
	while up != null:
		if up is GameScreen:
			host = up as Control
			break
		if up is Control:
			host = up as Control
		up = up.get_parent()
	var m := QtyBuyModal.new()
	m.price = p_price
	m.most = most_
	m.on_buy = p_on_buy
	m._build(def, limits, font)
	host.add_child(m)
	ModalFocus.open(m)
	m._focus_buy.call_deferred()     # 排在 ModalFocus 停第一颗之后
	return m


## 一开就能回车买下。当帧就关掉的不管
func _focus_buy() -> void:
	if is_inside_tree():
		buy_key.grab_focus()


func _build(def: ItemDef, limits: Dictionary, font: Font) -> void:
	name = "QtyBuyModal"
	color = SHADE
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 20
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	frame = OverlayFrame.new(16)
	frame.set_title(Names.of(def))
	center.add_child(frame)
	var col := UiTheme.vbox(16)
	frame.content.add_child(col)
	var top := UiTheme.hbox(20)
	col.add_child(top)
	var grid := GridInventory.new(def.shape.size_rotated(0) if def.shape != null else Vector2i.ONE, 0, false)
	grid.place(ItemInstance.create(def, 0), Vector2i.ZERO, 0)
	var pic := InventoryView.make(grid, font)
	pic.idle_tint = false
	pic.cell_px = PIC_CELL if def.tags.has(&"weapon") else InventoryView.CELL
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	BoardFrame.mark(pic, frame, {"seam_alpha": 0.0, "hi_alpha": 0.0, "empty_alpha": 0.0})     # 同集市货格：透明
	top.add_child(pic)
	var note := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 14, 10, 14, 10)     # 两道上限写在一张纸签上（226：字不裸摆）
	UiTheme.set_tone(note, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(note)
	var side := UiTheme.vbox(8)
	side.custom_minimum_size.x = SIDE_W
	note.add_child(side)
	if limits.has("capacity"):
		side.add_child(UiTheme.rich_block(SIDE_W, 16, limits["capacity"]))
	var room := int(limits.get("room", 0))
	var afford := int(limits.get("afford", 0))
	var room_binds := room >= 0 and (afford < 0 or room <= afford)
	room_line = UiTheme.rich_block(SIDE_W, 16, _bold(UiText.t("market.qty_room") % room if room >= 0 else UiText.t("market.qty_room_free"), room_binds))
	side.add_child(room_line)
	var coin := UiTheme.tip_icon("coin", "", UiTheme.sz(16))
	afford_line = UiTheme.rich_block(SIDE_W, 16, _bold((UiText.t("market.qty_afford") % afford if afford >= 0 else UiText.t("market.qty_afford_free")).replace(SaveReport.COIN, coin), not room_binds))
	side.add_child(afford_line)
	var slide_row := UiTheme.hbox(6)
	col.add_child(slide_row)
	slide_row.add_child(_chip("−", func() -> void: set_qty(qty - 1), 40.0))
	slider = StoneSlider.new()
	slider.name = "QtySlider"
	slider.min_value = 1
	slider.max_value = maxi(1, most)
	slider.value = 1
	slider.enabled = most > 1
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size.x = 260.0
	slider.value_changed.connect(func(v: float) -> void:
		field.release_focus()     # 拖条自己不拿焦点；输入框拿着焦点时不改字
		set_qty(roundi(v)))
	slide_row.add_child(slider)
	slide_row.add_child(_chip("+", func() -> void: set_qty(qty + 1), 40.0))
	field = StoneField.new("", false)
	field.name = "QtyField"
	field.custom_minimum_size.x = FIELD_W
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.max_length = 4
	field.text_changed.connect(_on_typed)
	field.text_submitted.connect(func(_t: String) -> void: field.release_focus())
	field.focus_exited.connect(func() -> void: set_qty(qty))
	slide_row.add_child(field)
	var chips := UiTheme.hbox(8)
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(chips)
	chips.add_child(_chip("1", func() -> void: set_qty(1), CHIP_W))
	chips.add_child(_chip(UiText.t("market.qty_max"), func() -> void: set_qty(most), CHIP_W))
	var keys := UiTheme.hbox(24)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	buy_key = ScrollKey.make(UiText.t("act.buy_coin"), confirm, true, price)
	keys.add_child(buy_key)
	cancel_key = ScrollKey.make(UiText.t("market.qty_cancel"), close)
	keys.add_child(cancel_key)
	set_qty(1)


static func _bold(text: String, on: bool) -> String:
	return "[b]%s[/b]" % text if on else text


## 平的小石签（不按下去）：减 / 加 / 1 / 一半 / 最多
func _chip(text: String, handler: Callable, w: float) -> Button:
	var b := StoneChip.make(text, handler)
	b.toggle_mode = false
	b.custom_minimum_size.x = w
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## 数量夹在 1 … 最多，读数、拖条、总价跟着变
func set_qty(n: int) -> void:
	qty = clampi(n, 1, maxi(1, most))
	if slider != null and roundi(slider.value) != qty:
		slider.set_value_no_signal(qty)
		slider.queue_redraw()
	if field != null and not field.has_focus():
		field.text = str(qty)
	if buy_key is ScrollKey:
		(buy_key as ScrollKey).price = price * qty


## 打字：只留数字，超过上限收到上限
func _on_typed(t: String) -> void:
	var digits := ""
	for ch in t:
		if ch >= "0" and ch <= "9":
			digits += ch
	if digits == "":
		return
	var n := clampi(int(digits), 1, most)
	set_qty(n)
	if str(n) != t:
		field.text = str(n)
		field.caret_column = field.text.length()


## 【买下】：先关窗再买
func confirm() -> void:
	var n := qty
	close()
	if on_buy.is_valid():
		on_buy.call(n)


func close() -> void:
	if is_queued_for_deletion():
		return
	ModalFocus.close(self)
	if get_parent() != null:
		get_parent().remove_child(self)
	queue_free()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()     # 先标再关：关了就不在树里，这一下会接着退出集市
		close()
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		if not ModalFocus.on_key(self):     # 停在哪颗键上就归哪颗键
			confirm()
