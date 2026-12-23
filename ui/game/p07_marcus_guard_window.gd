## P07-L2-19 Marcus' Guard (practice window): pick a sample route and walk it, or press the free keys on the equipment
## copy: move a spare shield in, take one out, mark one as failed or working again, give the same gear to another
## character, add or remove an independent source or a deduced aegis, move the phalera away or back, change between
## the lent bags and the constructed scattered board, cancel back to the start, close and reopen.
## Left: the routes and the keys for this step (the route's next step first and always pressable, even when it is
## there to show a refusal; the other keys are greyed when they would be refused, with the reason below them).
## Right: who carries the gear and which rule applies, the board copy (the main shield, the other shields, failed
## ones, the phalera), the block and where it comes from, the guard sum, what the last step changed, the history.
## Keys: [Start over], [Back]; every key takes keyboard focus; the pad's back (ui_cancel) closes the window. Nothing is
## saved outside the window. Opened by tools/p07/p07_marcus_guard.gd and tests.
class_name P07MarcusGuardWindow
extends Window

const PR := preload("res://core/run/faith/p07_marcus_guard_practice.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 540, 586)
const REPORT_RECT := Rect2(586, 60, 572, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const CELL := 26
const HIST_MAX := 8
## Room kept beside the widest key (the scroll bar)
const KEY_SPARE := 16.0
const TINT := {"a": Color("7a5a3a"), "b": Color("4f6a5a"), "c": Color("5a5f7a"), "d": Color("6a4f6a"),
	"M": Color("b08a2e"), ".": Color(0, 0, 0, 0.18), "#": Color(0, 0, 0, 0.5)}
const ROLE_TINT := {"main": Color("c9973a"), "second": Color("3f7f86"), "failed": Color("5b5752")}

const TEXT := {
	"title": {"zh": "马库斯协防 · 加一面盾值不值（演练）", "en": "Marcus' Guard · is one more shield worth it (practice)"},
	"badge": {"zh": "仅演练，不影响正式存档 · 装备是副本，失效与庇护是推演", "en": "Practice only · the gear is a copy; failing and Aegis are deduced"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"g_route": {"zh": "样例路线", "en": "Sample routes"},
	"g_step": {"zh": "这一步", "en": "This step"},
	"g_now": {"zh": "现在", "en": "Now"},
	"g_last": {"zh": "上一步", "en": "Last step"},
	"g_hist": {"zh": "操作历史", "en": "History"},
	"legend": {"zh": "金：主盾 · 青：副盾 · 灰：失效 · M：军功牌 · 小写字母：空的包格", "en": "Gold: main · teal: other shields · grey: failed · M: Phalera · small letter: free bag cell"},
}

var practice: P07MarcusGuardPractice = null
var route_keys: Dictionary = {}
var act_keys: Dictionary = {}
var restart_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var grid: GridContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _follow := 0
var _reveal_at: Control = null


static func tx(key: String) -> String:
	var row: Dictionary = TEXT.get(key, {})
	return String(row.get(UiText.lang, row.get("zh", key)))


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


static func open(host: Node, route_id: String = "") -> P07MarcusGuardWindow:
	if host == null:
		return null
	var w := P07MarcusGuardWindow.new()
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
		if bool(h["ok"]):
			line += " → %s" % P07MarcusGuard.shown(int(h["after"]["guard"]["win"]))
		else:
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
		elif nd is Button:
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


## The keys shown now, by group letter and key
func keys() -> Dictionary:
	var res := {}
	for pair in [["r", route_keys], ["a", act_keys]]:
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b):
				res[String(pair[0]) + str(k)] = b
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
			b.theme_type_variation = UiTheme.BUTTON_STONE     # a long label in the large size: the plain key fits the column
		act_keys[String(r["id"])] = b
	for row in rows:
		var r := row as Dictionary
		if String(r["why"]) != "" and String(r["id"]) != nid:
			var fmt := "%s：%s" if l == "zh" else "%s: %s"
			_line_in(_list, fmt % [String(r["label"]), PR.why_text(String(r["why"]), l)], 13, DIM)
	_reveal_at = g


func _board(box: Node, rows: Array, roles: Dictionary) -> GridContainer:
	var gc := GridContainer.new()
	gc.name = "Board"
	gc.columns = String(rows[0]).length() if not rows.is_empty() else 1
	for row in rows:
		var text_row := String(row)
		for i in text_row.length():
			var ch := text_row[i]
			var cell := ColorRect.new()
			cell.custom_minimum_size = Vector2(CELL, CELL)
			if roles.has(ch) and ROLE_TINT.has(String(roles[ch])):
				cell.color = ROLE_TINT[String(roles[ch])]
			else:
				cell.color = TINT.get(ch, TINT["."])
			if ch >= "a" and ch <= "d":
				cell.color = (cell.color as Color).darkened(0.35)
			var mark := Label.new()
			mark.text = ch if ch != "." and not (ch >= "a" and ch <= "d") else ""
			mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			UiTheme.label(mark, 13, INK)
			cell.add_child(mark)
			gc.add_child(cell)
	box.add_child(gc)
	return gc


func _refresh_right() -> void:
	_clear(_right)
	grid = null
	var l := lang()
	var now := practice.lines(l)
	_line_in(_right, tx("g_now"), 17, GOLD)
	_line_in(_right, String(now[0]), 15, INK)
	_line_in(_right, String(now[1]), 13, DIM)
	grid = _board(_right, practice.board_rows(), practice.roles())
	_line_in(_right, tx("legend"), 12, DIM)
	for i in range(2, now.size()):
		_line_in(_right, String(now[i]), 14 if i == 2 else 13, GOLD if i == 2 else INK)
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
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0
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
