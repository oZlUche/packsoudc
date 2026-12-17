## P07-L2-20 Marcus's phalera swap preview (practice window): pick a sample route and walk it, or choose a cell of the
## board with the mouse or the keyboard (arrow keys between cells, accept to try) and read the phalera where it is
## against the phalera tried there, in two columns, with what each weapon gains, keeps or loses and why. Free keys:
## preview one win (battle, elite, core: the next fight only), practice points, undo, reset, close and reopen.
## Left: the routes and the keys for this step (the route's next step first and always pressable, even when it is
## there to show a refusal; the other keys are greyed when they would change nothing, with the reason below them).
## Right: points, stage and free bag cells; the board (M where the phalera is, m where it is tried, + a cell of the
## trial circle, - a cell only of the current circle; green new, teal kept, red lost, grey in the circle but no gain);
## the two columns; the changes and reasons; Drill apart from the circle; the history.
## Keys: [Start over], [Back]; the pad's back (ui_cancel) closes the window and gives focus back to what had it.
## Nothing is saved outside the window. Opened by tools/p07/p07_marcus_honor_preview.gd and tests.
class_name P07MarcusHonorPreviewWindow
extends Window

const PR := preload("res://core/run/faith/p07_marcus_honor_preview_practice.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 540, 586)
const REPORT_RECT := Rect2(586, 60, 572, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const CELL := 34
const HIST_MAX := 8
const COL_GAP := 12
## Room kept beside the widest key (the scroll bar)
const KEY_SPARE := 16.0
const ROLE_TINT := {"pin": Color("b08a2e"), "trial": Color("e8c66a"), "gained": Color("3f8a4a"), "kept": Color("3f7f86"),
	"lost": Color("9a4a3a"), "skipped": Color("5b5752"), "item": Color("4a4a55"), "bag": Color("5a4a3a"),
	"board": Color(0, 0, 0, 0.18), "missing": Color(0, 0, 0, 0.5)}

const TEXT := {
	"title": {"zh": "马库斯军功牌 · 换个位置看看（演练）", "en": "Marcus's Phalera · try another spot (practice)"},
	"badge": {"zh": "仅演练，不影响正式存档 · 棋盘是样例，不记军功、不挪真牌", "en": "Practice only · a sample board; no Honor is spent or given"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"g_route": {"zh": "样例路线", "en": "Sample routes"},
	"g_step": {"zh": "这一步", "en": "This step"},
	"g_now": {"zh": "现在", "en": "Now"},
	"g_change": {"zh": "变化与原因", "en": "What changes and why"},
	"g_last": {"zh": "上一步", "en": "Last step"},
	"g_hist": {"zh": "操作历史", "en": "History"},
	"pick": {"zh": "点棋盘上的格子试摆，或用方向键选格、确认键试摆", "en": "Click a cell to try it, or use the arrow keys and accept"},
	"legend": {"zh": "M 现在的位置 · m 试摆位置 · + 试摆圈内 · - 只在当前圈内 · 绿 新增 · 青 保留 · 红 失去 · 灰 在圈里不受益",
		"en": "M now · m trial · + trial circle · - current circle only · green new · teal kept · red lost · grey no gain"},
}

var practice: P07MarcusHonorPreviewPractice = null
var route_keys: Dictionary = {}
var act_keys: Dictionary = {}
var cell_keys: Dictionary = {}
var restart_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var grid: GridContainer = null
var cols: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _follow := 0
var _reveal_at: Control = null
var _return_to: Control = null


static func tx(key: String) -> String:
	var row: Dictionary = TEXT.get(key, {})
	return String(row.get(UiText.lang, row.get("zh", key)))


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


static func open(host: Node, route_id: String = "") -> P07MarcusHonorPreviewWindow:
	if host == null:
		return null
	var w := P07MarcusHonorPreviewWindow.new()
	var vp := host.get_viewport()
	w._return_to = vp.gui_get_focus_owner() if vp != null else null
	host.add_child(w)
	w.start(route_id)
	return w


func start(route_id: String = "") -> void:
	title = tx("title")
	transient = true
	exclusive = true
	unresizable = true
	content_scale_size = DESIGN
	content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var stone := PanelContainer.new()
	UiTheme.stone(stone, UiTheme.ART_STONE_SLATE, 0)
	add_child(stone)
	stone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := Control.new()
	stone.add_child(bg)
	_badge = Label.new()
	_badge.position = Vector2(26, 12)
	_badge.size = Vector2(1128, 36)
	_badge.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.label(_badge, 18, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Report", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	restart_key = UiTheme.make_stone_button(tx("k_restart"), restart)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [restart_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	practice = PR.open(route_id if route_id != "" else PR.ROUTE_ORDER[0])
	_refresh()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	bg.add_child(sc)
	var box := UiTheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	return box


#region actions
func restart() -> void:
	if _closed:
		return
	practice.reset(practice.route)
	_refresh()


func pick_route(id: String) -> void:
	practice.reset(id)
	_refresh()


func act(id: String) -> Dictionary:
	var r := practice.do(id)
	_refresh()
	return r


## A cell of the board pressed (mouse or accept on the focused cell)
func try_cell(c: Vector2i) -> Dictionary:
	return act("try:%d,%d" % [c.x, c.y])


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close_window()
		set_input_as_handled()


func close_window() -> void:
	if _closed:
		return
	_closed = true
	if on_close.is_valid():
		on_close.call()
	hide()
	if _return_to != null and is_instance_valid(_return_to) and _return_to.is_inside_tree() \
			and _return_to.focus_mode != Control.FOCUS_NONE:
		_return_to.grab_focus()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region texts
func hist_lines() -> Array[String]:
	var res: Array[String] = []
	var all: Array = practice.history
	var from := maxi(0, all.size() - HIST_MAX)
	var l := lang()
	for i in range(from, all.size()):
		var h := all[i] as Dictionary
		var line := String(h["names"][l])
		if not bool(h["ok"]):
			line += " → " + PR.why_text(String(h["why"]), l)
		res.append("%d. %s" % [i + 1, line])
	return res


func list_text() -> String:
	return _text_of(_list)


func report_text() -> String:
	return _text_of(_right)


static func _text_of(box: Node) -> String:
	var res: Array = []
	if box == null:
		return ""
	for nd in box.find_children("*", "", true, false):
		if nd is Label:
			res.append((nd as Label).text)
		elif nd is Button and not nd.has_meta("cell"):
			res.append((nd as Button).text)
	return "\n".join(res)
#endregion


#region drawing
func _line_in(box: Node, line: String, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size.x = 1.0
	UiTheme.label(label, px, ink)
	label.text = line
	box.add_child(label)
	return label


func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _flow(box: Node, nm: String) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = nm
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(flow)
	return flow


func _key(flow: HFlowContainer, label: String, cb: Callable, disabled: bool = false, primary: bool = false) -> Button:
	var b := UiTheme.make_stone_button(label, cb, primary)
	b.disabled = disabled
	b.focus_mode = Control.FOCUS_ALL
	flow.add_child(b)
	return b


## The keys shown now, by group letter and key (the board cells are "c" + "x,y")
func keys() -> Dictionary:
	var res := {}
	for pair in [["r", route_keys], ["a", act_keys], ["c", cell_keys]]:
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b):
				var name_of: String = ("%d,%d" % [k.x, k.y]) if k is Vector2i else str(k)
				res[String(pair[0]) + name_of] = b
	return res


func _refresh_list() -> void:
	_clear(_list)
	route_keys.clear()
	act_keys.clear()
	_reveal_at = null
	var l := lang()
	_line_in(_list, tx("g_route"), 17, GOLD)
	var f := _flow(_list, "Routes")
	for id in PR.ROUTE_ORDER:
		var b := _key(f, PR.tx(id, l), pick_route.bind(id))
		b.toggle_mode = true
		b.set_pressed_no_signal(id == practice.route)
		route_keys[id] = b
	_line_in(_list, tx("g_step"), 17, GOLD)
	_line_in(_list, practice.status_line(l), 14, INK)
	var g := _flow(_list, "Step")
	var rows := practice.buttons(l)
	var nid := practice.next_id()
	for row in rows:
		var r := row as Dictionary
		var is_next := String(r["id"]) == nid
		var b := _key(g, String(r["label"]), act.bind(String(r["id"])), not is_next and String(r["why"]) != "", is_next)
		if is_next and b.get_combined_minimum_size().x > LIST_RECT.size.x - KEY_SPARE:
			b.theme_type_variation = UiTheme.BUTTON_STONE
		act_keys[String(r["id"])] = b
	for row in rows:
		var r := row as Dictionary
		if String(r["why"]) != "" and String(r["id"]) != nid:
			var fmt := "%s：%s" if l == "zh" else "%s: %s"
			_line_in(_list, fmt % [String(r["label"]), PR.why_text(String(r["why"]), l)], 13, DIM)
	_reveal_at = g


func _board(box: Node) -> GridContainer:
	cell_keys.clear()
	var marks := practice.cells()
	var dims := practice.board().size
	var gc := GridContainer.new()
	gc.name = "Board"
	gc.columns = dims.x
	for y in dims.y:
		for x in dims.x:
			var c := Vector2i(x, y)
			var m: Dictionary = marks[c]
			var role := String(m["role"])
			var cell := ColorRect.new()
			cell.custom_minimum_size = Vector2(CELL, CELL)
			cell.color = ROLE_TINT.get(role, ROLE_TINT["board"])
			if bool(m["trial"]) and role in ["bag", "board"]:
				cell.color = (cell.color as Color).lightened(0.25)
			var key := Button.new()
			key.flat = true
			key.focus_mode = Control.FOCUS_ALL
			key.set_meta("cell", c)
			key.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			key.text = _mark(m)
			key.pressed.connect(try_cell.bind(c))
			cell.add_child(key)
			gc.add_child(cell)
			cell_keys[c] = key
	for c in cell_keys:
		var k := cell_keys[c] as Button
		for pair in [[SIDE_LEFT, Vector2i(-1, 0)], [SIDE_RIGHT, Vector2i(1, 0)], [SIDE_TOP, Vector2i(0, -1)], [SIDE_BOTTOM, Vector2i(0, 1)]]:
			var n: Vector2i = c + (pair[1] as Vector2i)
			k.set_focus_neighbor(pair[0], k.get_path_to(cell_keys[n]) if cell_keys.has(n) else k.get_path_to(k))
	box.add_child(gc)
	return gc


static func _mark(m: Dictionary) -> String:
	var role := String(m["role"])
	if role == "pin":
		return "M"
	if role == "trial":
		return "m"
	if role in ["bag", "board"]:
		if bool(m["trial"]):
			return "+"
		if bool(m["now"]):
			return "-"
		return ""
	if role == "missing":
		return "#"
	return String(m["ch"])


func _refresh_right() -> void:
	_clear(_right)
	grid = null
	cols = null
	var l := lang()
	var r := practice.compare_now(l)
	_line_in(_right, tx("g_now"), 17, GOLD)
	_line_in(_right, practice.head_line(l), 15, INK)
	_line_in(_right, practice.sample_line(l), 13, DIM)
	var no := practice.refused_line(l)
	if no != "":
		_line_in(_right, no, 14, GOLD)
	_line_in(_right, tx("pick"), 13, DIM)
	grid = _board(_right)
	_line_in(_right, tx("legend"), 12, DIM)
	cols = UiTheme.hbox(COL_GAP)
	cols.name = "Columns"
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(cols)
	for pair in [["col_now", r["before"]], ["col_trial", r["after"]]]:
		var box := UiTheme.vbox(4)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.custom_minimum_size.x = 1.0
		cols.add_child(box)
		_line_in(box, PR.tx(String(pair[0]), l), 15, GOLD)
		for line in practice.column(pair[1], l):
			_line_in(box, String(line), 13, INK)
	_line_in(_right, tx("g_change"), 17, GOLD)
	for line in practice.change_lines(l):
		_line_in(_right, String(line), 13, INK)
	var after := practice.last_lines(l)
	if not after.is_empty():
		_line_in(_right, tx("g_last"), 17, GOLD)
		for line in after:
			_line_in(_right, String(line), 13, INK)
	var hist := hist_lines()
	if not hist.is_empty():
		_line_in(_right, tx("g_hist"), 17, GOLD)
		for line in hist:
			_line_in(_right, line, 13, DIM)


func _refresh() -> void:
	if _closed or _list == null:
		return
	var now := keys()
	var focused := ""
	for k in now:
		var b := now[k] as Control
		if is_instance_valid(b) and b.has_focus():
			focused = k
	_refresh_list()
	_refresh_right()
	now = keys()
	if focused != "" and is_inside_tree():
		if now.has(focused) and not (now[focused] as Button).disabled:
			(now[focused] as Control).grab_focus()
		elif not act_keys.is_empty():
			for k in act_keys:
				if not (act_keys[k] as Button).disabled:
					(act_keys[k] as Control).grab_focus()
					break
	_follow = 6
	set_process(true)


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	var sc := _list.get_parent() as ScrollContainer
	if _reveal_at != null and is_instance_valid(_reveal_at):
		sc.ensure_control_visible(_reveal_at)
	sc.scroll_horizontal = 0
#endregion
