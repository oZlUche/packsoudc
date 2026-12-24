## RETURN-01【收拾】那张单子：带回来的东西一类一行，每行挑一样做法；要留的单独一行，写明为什么留。
## 点【照这样收拾】一次做完，换成一张小结，上面有【全部退回】。规则在 [HomeTidy]，动手走 [method GameFlow.tidy_home]
extends VBoxContainer

## 收拾完了 / 退回了：棋盘、仓库重画
signal changed()

const INK := Color("3a2a1c")
const DIM_INK := Color("5f4a35")
const SHORT_INK := Color("b0261c")
const WIDTH := 1100.0
const ICON := 40.0
## 一行最多画几件，多的写 +n
const ICONS := 7
const WAY_SIZE := Vector2(104, 46)

var flow: GameFlow = null
## 每一摞现在选的做法（类 → 做法）
var ways: Dictionary = {}
var _body: VBoxContainer = null
var _worths: Dictionary = {}
var _note: Label = null


func setup(p_flow: GameFlow) -> void:
	flow = p_flow
	name = "HomeTidySheet"
	custom_minimum_size.x = WIDTH
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 60, 26, 60, 28)
	UiTheme.set_tone(paper, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	add_child(paper)
	_body = UiTheme.vbox(14)
	paper.add_child(_body)
	if flow.home_done.is_empty():
		show_list()
	else:
		show_done()


func show_list() -> void:
	UiTheme.clear_children(_body)
	_worths.clear()
	ways.clear()
	var sorted := HomeTidy.piles(flow.meta, flow.tech_defs)
	var open := flow.home_open()
	if not (sorted["keep"] as Array).is_empty():
		_body.add_child(_keep_row(sorted["keep"]))
	for kind: StringName in sorted["piles"]:
		var pile: Array = sorted["piles"][kind]
		ways[kind] = HomeTidy.way_of(flow.meta, kind, pile, open)
		_body.add_child(_pile_row(kind, pile, HomeTidy.ways_for(kind, pile, open)))
	_note = _text("", 17, SHORT_INK)
	_note.name = "HomeNote"
	_note.visible = false
	_body.add_child(_note)
	_body.add_child(_key("home.go", go, "HomeGo"))


func _keep_row(keep: Array) -> Control:
	var row := _row("home.keep", keep.map(func(r: Dictionary) -> ItemInstance: return r["inst"]))
	row.name = "Keep"
	var why: Array[String] = []
	for key: String in ["locked", "favorite", "needed", "legendary", "first"]:
		var n := keep.filter(func(r: Dictionary) -> bool: return r["why"] == key).size()
		if n > 0:
			why.append("%s ×%d" % [UiText.t("home.why_" + key), n])
	var said := UiTheme.make_wrapped(UiText.t("home.way_store") + "\n" + "　".join(why), 16, DIM_INK, 470)
	said.name = "Why"
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(said)
	return row


func _pile_row(kind: StringName, pile: Array, can: Array[StringName]) -> Control:
	var row := _row("home.kind_" + String(kind), pile)
	row.name = "Pile_" + String(kind)
	var group := ButtonGroup.new()
	var keys := UiTheme.hbox(6)
	keys.custom_minimum_size.x = WAY_SIZE.x * 3.0 + 12.0
	row.add_child(keys)
	for way in can:
		var b := UiTheme.make_stone_button(UiText.t("home.way_" + String(way)), choose.bind(kind, way), false, WAY_SIZE, 18)
		b.name = "Way_" + String(way)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = ways[kind] == way
		keys.add_child(b)
	var worth := UiTheme.hbox(6)
	worth.custom_minimum_size.x = 150
	worth.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(worth)
	_worths[kind] = {"box": worth, "pile": pile}
	_show_worth(kind)
	return row


## 一行的前半：类名、件数、画几件
func _row(key: String, pile: Array) -> HBoxContainer:
	var row := UiTheme.hbox(12)
	var head := _text("%s ×%d" % [UiText.t(key), pile.size()], 20, INK)
	head.custom_minimum_size.x = 150
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(head)
	var strip := UiTheme.hbox(4)
	strip.custom_minimum_size = Vector2((ICON + 4.0) * (ICONS + 1), ICON)
	row.add_child(strip)
	for i in mini(pile.size(), ICONS):
		var it: ItemInstance = pile[i]
		var pic := TextureRect.new()
		pic.texture = ItemPainter.art_of(it.def, ICON, ItemPainter.variant_of(it))
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(ICON, ICON)
		pic.tooltip_text = Names.of_item(it)
		strip.add_child(pic)
	if pile.size() > ICONS:
		var more := _text("+%d" % (pile.size() - ICONS), 17, DIM_INK)
		more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		strip.add_child(more)
	return row


func choose(kind: StringName, way: StringName) -> void:
	ways[kind] = way
	_note.visible = false
	_show_worth(kind)


## 选了卖 / 炼：这一摞一共得多少
func _show_worth(kind: StringName) -> void:
	var box: HBoxContainer = _worths[kind]["box"]
	UiTheme.clear_children(box)
	var got := HomeTidy.worth(flow.meta, _worths[kind]["pile"], ways[kind], flow.sell_ratio(), flow.items)
	if ways[kind] == HomeTidy.SELL:
		_add_coin(box, int(got["funds"]))
	elif ways[kind] == HomeTidy.DUST:
		_add_dust(box, int(got["dust"]))


func _add_coin(box: Control, n: int) -> void:
	var c := CoinLabel.new()
	c.font_size = 20
	c.amount = n
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(c)


func _add_dust(box: Control, n: int) -> void:
	box.add_child(preload("res://ui/game/alchemy_panel.gd").dust_icon(24.0))
	box.add_child(_text(str(n), 20, INK))


func go() -> void:
	var got := flow.tidy_home(ways)
	if not bool(got["ok"]):
		_note.text = UiText.t("home.short") % int(got["short"])
		_note.visible = true
		return
	show_done()
	changed.emit()


## 做完了：各几件、得了多少，和【全部退回】
func show_done() -> void:
	UiTheme.clear_children(_body)
	var got := flow.home_done
	for row: Array in [["stored", ""], ["fed", ""], ["sold", "funds"], ["dusted", "dust"]]:
		if int(got[row[0]]) <= 0:
			continue
		var line := UiTheme.hbox(14)
		line.name = "Done_" + String(row[0])
		var said := _text(UiText.t("home.done_" + String(row[0])) % int(got[row[0]]), 21, INK)
		said.custom_minimum_size.x = 260
		line.add_child(said)
		if row[1] == "funds":
			_add_coin(line, int(got["funds"]))
		elif row[1] == "dust":
			_add_dust(line, int(got["dust"]))
		_body.add_child(line)
	var back := _key("home.undo", undo, "HomeUndo")
	back.disabled = not flow.can_undo_home()
	back.tooltip_text = UiText.t("home.undo_off") if back.disabled else ""
	_body.add_child(back)


func undo() -> void:
	if flow.undo_home():
		show_list()
		changed.emit()


func _key(key: String, handler: Callable, id: String) -> Button:
	var b := UiTheme.make_stone_button(UiText.t(key), handler, true, Vector2(260, 56), 22)
	b.name = id
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return b


func _text(text: String, px: int, color: Color) -> Label:
	return UiTheme.make_label(text, px, color)
