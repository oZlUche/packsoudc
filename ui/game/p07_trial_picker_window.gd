## P07-T06 "what do you want to try?": a small picker that lists short goals and their known conditions, and opens a
## free trial only when the player asks for it ("try it"). Selecting a row only unfolds its explanation; nothing is
## solved, scored, rewarded or recorded here. Back (or Esc) in the trial comes back to this picker on the same row and
## scroll; the trial's own title-bar close ends the whole group (the picker does not come back, see acceptance.md#pair-entry).
##
## The caller hands in entries by stable id (see [method set_entries]):
##     {id = "earth.share_guard", title = "...", terms = ["...", ...], about = "...",
##      available = func() -> bool,                                   # asked when listing and again on "try it"
##      open = func(host: Node, back: Callable, close_all: Callable) -> Window}   # null = could not open
## [code]back[/code] is called by the trial when it goes back (Back / Esc), [code]close_all[/code] when its own close
## ends the whole group. Each opening gets its own pair of callbacks: a late call from an older trial does nothing.
## Only entries that can open right now are listed: no placeholders, ratios or unlock notes. A repeated id is listed
## once (the first one). The real entries live in [P07TrialPickerEntries]; test entries stay in the tests.
class_name P07TrialPickerWindow
extends Window

const DESIGN := Vector2i(720, 640)
const INK := Color("f6e8cd")
const NOTE := Color("f2c46d")
## Inner margin of the stone panel (narrow rooms keep the same margin)
const PAD := 22

const TEXT := {
	"title": {"zh": "想试什么？（免费试摆）", "en": "What do you want to try? (free trials)"},
	"head": {"zh": "想试什么？", "en": "What do you want to try?"},
	"lead": {"zh": "选一行看说明，点「去试试」才打开。全部免费、没有奖励，随时可以返回。",
		"en": "Pick a row to read about it; \"Try it\" opens it. All free, no rewards, back at any time."},
	"known": {"zh": "已知条件", "en": "What you know"},
	"go": {"zh": "去试试", "en": "Try it"},
	"back": {"zh": "返回", "en": "Back"},
	"empty": {"zh": "现在没有能打开的试摆。", "en": "Nothing can be opened right now."},
	"gone": {"zh": "「%s」现在打不开了。", "en": "\"%s\" cannot be opened right now."},
	"moved": {"zh": "「%s」现在打不开了，已停在相邻的一项。", "en": "\"%s\" cannot be opened right now; moved to the next one."},
	"failed": {"zh": "没能打开「%s」。选单还在，可以换一项或返回。", "en": "Could not open \"%s\". The list is still here: pick another or go back."},
}

## Why the picker went: back = Back / Esc / its own close, all = a trial's own close ended the whole group
const END_BACK := "back"
const END_ALL := "all"

## Entries in the caller's order, one per id
var entries: Array[Dictionary] = []
## Ids handed in more than once or without title / open (kept out of the list)
var dropped: Array[String] = []
## Ids on show right now, in order
var listed: Array[String] = []
## The row unfolded ("" = none)
var selected := ""
## The trial on show (null = none)
var child: Window = null
## Called once when the picker goes, with END_BACK or END_ALL
var on_end := Callable()
## Rows by id: the row key, its unfolded part and the "try it" key
var row_keys: Dictionary = {}
var row_more: Dictionary = {}
var go_keys: Dictionary = {}
var back_key: Button = null
var note: Label = null
var scroll: ScrollContainer = null
var _list: VBoxContainer = null
var _empty: Label = null
var _host: Node = null
var _focus_before: Control = null
var _token := 0
var _closing := false
var _scroll_at := -1
var _reveal := ""
## frames left to keep the revealed row in view (the unfolded part is laid out a frame later)
var _reveal_frames := 0
var _focus_row := ""
var _max := Vector2.ZERO
var _stone: PanelContainer = null


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## Open on [param host] with [param list] (see the top of this file). [param room] caps the picker's size (e.g. a
## narrow page); zero = the host's own room. Returns the picker even when nothing is listed (it says so, Back stays).
static func open(host: Node, list: Array, room := Vector2.ZERO) -> P07TrialPickerWindow:
	if host == null or not host.is_inside_tree():
		return null
	var w := P07TrialPickerWindow.new()
	w._host = host
	w._max = room
	w._focus_before = host.get_viewport().gui_get_focus_owner()
	w.set_entries(list)
	host.add_child(w)
	w.start()
	return w


## One entry per id, first one wins; an entry without id, title or open is left out
func set_entries(list: Array) -> void:
	entries.clear()
	dropped.clear()
	var seen := {}
	for raw in list:
		var e: Dictionary = raw if raw is Dictionary else {}
		var id := String(e.get("id", ""))
		var ok := id != "" and String(e.get("title", "")) != "" and e.get("open", null) is Callable
		if not ok or seen.has(id):
			dropped.append(id)
			continue
		seen[id] = true
		entries.append(e)


func start() -> void:
	title = tx("title")
	transient = true
	exclusive = true
	unresizable = true
	wrap_controls = false
	var at := _rect()
	size = at.size     # sized before the rows are built, so wrapped text measures at its real width
	position = at.position
	var stone := PanelContainer.new()
	UiTheme.stone(stone, UiTheme.ART_STONE_SLATE, PAD)
	add_child(stone)
	stone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stone = stone
	var col := UiTheme.vbox(10)
	col.name = "Column"
	stone.add_child(col)
	var head := Label.new()
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(head, 22, INK)
	head.text = tx("head")
	col.add_child(head)
	var lead := Label.new()
	lead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(lead, 16, UiPalette.DIM)
	lead.text = tx("lead")
	col.add_child(lead)
	note = Label.new()
	note.name = "Note"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(note, 16, NOTE)
	note.visible = false
	col.add_child(note)
	scroll = ScrollContainer.new()
	scroll.name = "Rows"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_list = UiTheme.vbox(8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_empty = Label.new()
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(_empty, 17, INK)
	_empty.text = tx("empty")
	_empty.visible = false
	col.add_child(_empty)
	var keys := UiTheme.hbox(12)
	keys.name = "Keys"
	col.add_child(keys)
	back_key = UiTheme.make_stone_button(tx("back"), close_back)
	keys.add_child(back_key)
	close_requested.connect(close_back)
	window_input.connect(_handle)
	refresh()
	popup(at)
	size = at.size     # popup() alone can leave an embedded window at its old size (seen headless)
	position = at.position
	_focus_first()


## Where the picker shows: inside the host's room (a Control host's own rect, else the visible screen)
func _rect() -> Rect2i:
	var area := _host.get_viewport().get_visible_rect()
	if _host is Control and (_host as Control).is_visible_in_tree() and (_host as Control).size.x > 0.0:
		area = (_host as Control).get_global_rect()
	var room := area.size * 0.94
	if _max.x > 0.0:
		room.x = minf(room.x, _max.x)
	if _max.y > 0.0:
		room.y = minf(room.y, _max.y)
	var box := Vector2(minf(DESIGN.x, room.x), minf(DESIGN.y, room.y))
	return Rect2i(Vector2i(area.position + (area.size - box) * 0.5), Vector2i(box))


## Can [param e] open right now (asked again on "try it")
static func can_open(e: Dictionary) -> bool:
	var check: Variant = e.get("available", null)
	return e.get("open", null) is Callable and (check == null or (check is Callable and bool((check as Callable).call())))


func entry(id: String) -> Dictionary:
	for e in entries:
		if String(e["id"]) == id:
			return e
	return {}


## The next listed row after [param id] in the caller's order, else the one before ("" = none left)
func _next_to(id: String) -> String:
	var at := -1
	for i in entries.size():
		if String(entries[i]["id"]) == id:
			at = i
	if at < 0:
		return listed[0] if not listed.is_empty() else ""
	for i in range(at + 1, entries.size()):
		if listed.has(String(entries[i]["id"])):
			return String(entries[i]["id"])
	for i in range(at - 1, -1, -1):
		if listed.has(String(entries[i]["id"])):
			return String(entries[i]["id"])
	return ""


## Asks every entry again; rebuilds the rows only when the list changed (so the scroll stays where it was).
## A selected row that cannot open any more moves to the one next to it; returns the id it left ("" = stayed)
func refresh() -> String:
	var now: Array[String] = []
	for e in entries:
		if can_open(e):
			now.append(String(e["id"]))
	var left := ""
	var changed := now != listed
	listed = now
	if selected != "" and not listed.has(selected):
		left = selected
		selected = _next_to(selected)
	if changed:
		_rebuild()
	_dress()
	return left


func _rebuild() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	row_keys.clear()
	row_more.clear()
	go_keys.clear()
	for id in listed:
		var e := entry(id)
		var box := UiTheme.vbox(6)
		box.name = "Row_" + id.validate_node_name()
		_list.add_child(box)
		var key := UiTheme.make_stone_button(String(e["title"]), pick.bind(id))
		key.toggle_mode = true
		key.alignment = HORIZONTAL_ALIGNMENT_LEFT
		key.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(key)
		row_keys[id] = key
		var more := UiTheme.vbox(6)
		more.name = "More"
		var indent := HBoxContainer.new()
		indent.name = "Indent"
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(14, 0)
		indent.add_child(gap)
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		indent.add_child(more)
		box.add_child(indent)
		row_more[id] = more
		var terms: Array = e.get("terms", [])
		if not terms.is_empty():
			more.add_child(_text(tx("known"), 16, UiPalette.DIM))
			for term in terms:
				more.add_child(_text("· " + String(term), 16, INK))
		var about := String(e.get("about", ""))
		if about != "":
			more.add_child(_text(about, 16, INK))
		var go := UiTheme.make_stone_button(tx("go"), go_to.bind(id), true)
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		more.add_child(go)
		go_keys[id] = go


func _text(text: String, px: int, color: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.label(l, px, color)
	l.text = text
	return l


func _dress() -> void:
	for id in listed:
		var on := id == selected
		(row_keys[id] as Button).set_pressed_no_signal(on)
		(row_more[id] as Control).visible = on
		((row_more[id] as Control).get_parent() as Control).visible = on
	_empty.visible = listed.is_empty()
	scroll.visible = not listed.is_empty()


func _say(text: String) -> void:
	note.text = text
	note.visible = text != ""


## Select [param id]: only unfolds its explanation (a second press keeps it open); never opens the trial
func pick(id: String) -> void:
	if _closing or child != null or not listed.has(id):
		return
	selected = id
	_say("")
	_dress()
	_reveal = id
	_reveal_frames = 3


## "Try it" on [param id]: asks availability again, then opens one trial (a repeat while one is on show returns it).
## Null when it cannot open: the picker stays, says so, and Back still works
func go_to(id: String) -> Window:
	if child != null and is_instance_valid(child) and not child.is_queued_for_deletion():
		return child
	if _closing or not visible or not listed.has(id):
		return null
	var e := entry(id)
	var goal_name := String(e.get("title", id))
	selected = id
	if not can_open(e):
		var left := refresh()
		_say(tx("moved" if left != "" and selected != "" else "gone") % goal_name)
		_focus_row = selected
		_reveal = selected
		_reveal_frames = 3
		return null
	_scroll_at = scroll.scroll_vertical
	_token += 1
	var token := _token
	exclusive = false     # one modal window at a time: the picker steps aside while the trial shows
	hide()
	var w: Variant = (e["open"] as Callable).call(_host, _came_back.bind(token), _close_all.bind(token))
	if not (w is Window) or not is_instance_valid(w):
		_token += 1     # anything that opening left behind cannot call back any more
		_show_again()
		_say(tx("failed") % goal_name)
		_focus_row = id
		return null
	child = w
	child.grab_focus()
	return child


## The trial went back (Back / Esc): the picker shows again on the same row and scroll
func _came_back(token: int) -> void:
	if token != _token or _closing or is_queued_for_deletion():
		return
	if child != null and is_instance_valid(child):
		child.exclusive = false     # it is still on show at this point: hand the modal slot back first
	child = null
	_token += 1
	_show_again()
	var left := refresh()
	_say(tx("moved") % String(entry(left).get("title", left)) if left != "" and selected != "" else (tx("gone") % String(entry(left).get("title", left)) if left != "" else ""))
	_focus_row = selected
	if left != "":
		_reveal = selected
		_reveal_frames = 3
	elif _scroll_at >= 0:
		scroll.scroll_vertical = _scroll_at


## The trial's own close ended the whole group: the picker goes too and does not come back
func _close_all(token: int) -> void:
	if token != _token or _closing:
		return
	child = null
	_finish(END_ALL)


func _show_again() -> void:
	show()
	exclusive = true
	grab_focus()


## Back, Esc or the picker's own close: a trial on show goes with it
func close_back() -> void:
	_finish(END_BACK)


func _finish(how: String) -> void:
	if _closing:
		return
	_closing = true
	_token += 1
	if child != null and is_instance_valid(child):
		var c := child
		child = null
		if "on_close_all" in c:
			c.set("on_close_all", Callable())
		if c.has_method("_close"):
			c.call("_close")
		else:
			c.queue_free()
	hide()
	queue_free()
	if _focus_before != null and is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus()
	if on_end.is_valid():
		var then := on_end
		on_end = Callable()
		then.call(how)


func _handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_back()
		set_input_as_handled()


func _focus_first() -> void:
	var key: Button = row_keys.get(selected if selected != "" else (listed[0] if not listed.is_empty() else ""), null)
	(key if key != null else back_key).grab_focus()


## The panel keeps the window's size (wrapped text measured early can leave it taller, seen headless)
func fit() -> void:
	if _stone.size != Vector2(size):
		_stone.size = Vector2(size)


## Applies a pending scroll and focus once the rows are laid out (each frame; tests call it after laying out)
func settle() -> void:
	fit()
	if _focus_row != "" or (listed.is_empty() and child == null and not back_key.has_focus() and note.visible):
		var key: Button = go_keys.get(_focus_row, null)
		(key if key != null and key.is_visible_in_tree() else back_key).grab_focus()
		_focus_row = ""
	if _reveal != "":
		var row: Control = row_keys.get(_reveal, null)
		if row != null and scroll.is_ancestor_of(row):
			_show_row(row.get_parent() as Control)
		_reveal_frames -= 1
		if _reveal_frames <= 0:
			_reveal = ""


## Scrolls so the whole row (with its unfolded part) shows; a row taller than the view starts at the top
func _show_row(box: Control) -> void:
	var top := int(box.position.y)
	var bottom := int(box.position.y + box.size.y)
	var view := int(scroll.size.y)
	var at := scroll.scroll_vertical
	if bottom - top > view or top < at:
		at = top
	elif bottom > at + view:
		at = bottom - view
	scroll.scroll_vertical = at


func _process(_delta: float) -> void:
	if visible:
		settle()


## What is on show, for tools and tests
func snapshot() -> Dictionary:
	return {"listed": listed.duplicate(), "selected": selected, "child": child != null, "note": note.text if note.visible else "",
		"scroll": scroll.scroll_vertical, "visible": visible, "dropped": dropped.duplicate()}
