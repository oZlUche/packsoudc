## P07-L1-17 A2：偷中之后选拿哪一件（战前屏上的一块石板）。候选一件一格：物品图、名字、占几格；按下就拿走这一件
## （[signal taken]，战前屏交给 [method GameFlow.steal_pick]：放进战利品收进背包，收完回到同一个敌人的战前屏）。
## 没有眼力时只有一件；眼力（L1-18）给两件，没选的那件留在敌人身上。窗不能关：偷中了就得先拿
class_name P07TheftSettlementPick
extends VBoxContainer

signal taken(key: String)

const TILE := Vector2(150, 150)
const ART := 72.0

var run: RunState = null
var offer: Array = []
var _sent := false


func _init(p_run: RunState, p_offer: Array) -> void:
	run = p_run
	offer = p_offer.duplicate()
	name = "TheftPick"
	alignment = BoxContainer.ALIGNMENT_CENTER
	var row := UiTheme.hbox(16)
	row.name = "TheftOffer"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	for k in offer:
		row.add_child(_tile(String(k)))


func _tile(key: String) -> Button:
	var e := P07TheftSettlement.offer_entry(run, key)
	var def := run.items.get_def(StringName(String(e.get("id", "")))) if run != null and run.items != null else null
	var btn := UiTheme.flat_key("", UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK, TILE, 15)
	btn.name = "Take_" + key.get_slice("#", 1)
	btn.set_meta(&"key", key)
	btn.tooltip_text = P07TheftSettlement.tx("take")
	btn.pressed.connect(func(): take(key))
	var col := UiTheme.vbox(4)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(col)
	if def != null:
		var art := TextureRect.new()
		art.name = "Art"
		art.texture = ItemPainter.art_of(def)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2.ONE * ART
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(art)
		var nm := UiTheme.make_label(Names.of(def), 15, UiTheme.INK)
		nm.name = "Name"
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(nm)
	var cells := UiTheme.make_label(P07TheftSettlement.tx("cells") % int(e.get("cells", 1)), 12, UiTheme.INK_SOFT)
	cells.name = "Cells"
	cells.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(cells)
	return btn


## 拿 [param key]（一次：第二下不发）。没拿成（写档失败，流程已放回原样）就还能再选
func take(key: String) -> void:
	if _sent or not key in offer:
		return
	_sent = true
	taken.emit(key)
	if run != null and P07TheftSettlement.tidying(run) == "":
		_sent = false
		_say_save_failed()


## 和战前屏动作区同一句、同一种便条
func _say_save_failed() -> void:
	if has_node(^"SaveNoteBox"):
		return
	var box := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_SUMMARY_NOTE, 12, 18, 12, 8)
	UiTheme.apply_tone(box, UiTheme.PANEL_SUMMARY_NOTE)
	box.name = "SaveNoteBox"
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(UiTheme.make_label(P07AndreusTen.tx(P07AndreusTen.X_SAVE), 13, UiTheme.INK_WARN))
	add_child(box)


func tiles() -> Array[Button]:
	var out: Array[Button] = []
	for c in find_children("Take_*", "Button", true, false):
		out.append(c as Button)
	return out
