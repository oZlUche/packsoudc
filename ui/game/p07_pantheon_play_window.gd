class_name P07PantheonPlayWindow
extends Window
## P07-L1-06 万神院「免费演练」目录窗：每个身份一行（名字、标签、一句玩法、【演练】），底下【返回】。
## 点【演练】：目录先让开（隐藏），在万神院页上开该身份自己的演练窗；演练窗关掉后目录回来，
## 焦点回到刚才那一行的【演练】、滚动回到原位。目录关掉调 [member on_close]（万神院把焦点还给入口键）。
## 只读：不写账号、偏好或任何存档（[P07PantheonPlay]）。

const DESIGN := Vector2i(900, 720)
const GOLD := UiTheme.STONE_GOLD
const TAG_INK := Color("e8dcc0")

var flow: GameFlow = null
var on_close := Callable()
## 正开着的演练窗（没开 = null）和它属于哪一行
var practice: Window = null
var practice_id: StringName = &""
var back_key: Button = null
var _list: VBoxContainer = null
var _scroll: ScrollContainer = null
var _keys := {}
var _keep_scroll := 0
var _closed := false


static func tx(key: String) -> String:
	return P07PantheonPlay.tx(key)


## 在 [param host]（万神院页）上开目录。候选开关关着 / 没有能演练的身份 = null
static func open(host: Node, p_flow: GameFlow) -> P07PantheonPlayWindow:
	if host == null or not P07PantheonPlay.open(p_flow):
		return null
	var w := P07PantheonPlayWindow.new()
	w.flow = p_flow
	host.add_child(w)
	w.start()
	return w


func start() -> void:
	name = "PantheonPlay"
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
	var pad := UiTheme.margins(MarginContainer.new(), 28, 18, 28, 18)
	stone.add_child(pad)
	var col := UiTheme.vbox(12)
	pad.add_child(col)
	var note := UiTheme.fixed_color(UiTheme.make_label(tx("note"), 18, TAG_INK), TAG_INK)
	note.name = "Note"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(note)
	_scroll = ScrollContainer.new()
	_scroll.name = "Rows"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_scroll)
	_list = UiTheme.vbox(10)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	for r in _source():
		_list.add_child(_row(r))
	var foot := UiTheme.hbox(10)
	foot.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(foot)
	back_key = UiTheme.make_stone_button(tx("back"), close_window, false, Vector2(160, 52), 20)
	back_key.name = "Back"
	foot.add_child(back_key)
	close_requested.connect(close_window)
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))
	var first := try_key(StringName(String(_keys.keys()[0]))) if not _keys.is_empty() else back_key
	_focus_later.call_deferred(first)


## 目录的行（P07-L1-13 分组目录在这五项之后再加几项）
func _source() -> Array[Dictionary]:
	return P07PantheonPlay.rows(flow)


## 开窗后的第一下焦点：那时那一格可能已经拿掉了（P07-L1-13 分组目录会拿掉失效的行），不在树里就不抢
func _focus_later(key: Control) -> void:
	if is_instance_valid(key) and key.is_inside_tree() and key.is_visible_in_tree():
		key.grab_focus()


func _row(r: Dictionary) -> Control:
	var id := StringName(String(r["id"]))
	var p := PanelContainer.new()
	p.name = "Row_" + String(id)
	UiTheme.stone(p, UiTheme.ART_STONE_SLATE)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pad := UiTheme.margins(MarginContainer.new(), 20, 6, 20, 6)
	p.add_child(pad)
	var line := UiTheme.hbox(16)
	pad.add_child(line)
	var text := UiTheme.vbox(4)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)
	var head := UiTheme.hflow(12)
	text.add_child(head)
	var nm := UiTheme.fixed_color(UiTheme.make_label(String(r["name"]), 22, GOLD), GOLD)
	nm.name = "Name"
	head.add_child(nm)
	for t in r["tags"]:
		var tag := UiTheme.fixed_color(UiTheme.make_label("·" + tx("t_" + String(t)), 18, TAG_INK), TAG_INK)
		tag.name = "Tag_" + String(t)
		head.add_child(tag)
	var lead := UiTheme.fixed_color(UiTheme.make_label(String(r["line"]), 18, TAG_INK), TAG_INK)
	lead.name = "Line"
	lead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(lead)
	var key := UiTheme.make_stone_button(tx("try"), open_practice.bind(id), true, Vector2(150, 52), 20)
	key.name = "Try"
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(key)
	_keys[id] = key
	return p


## 目录里列的身份（按顺序）
func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in _keys:
		out.append(StringName(String(k)))
	return out


func row(id: StringName) -> Control:
	return _list.get_node_or_null("Row_" + String(id)) as Control if _list != null else null


func try_key(id: StringName) -> Button:
	return _keys.get(id, null) as Button


func scroll() -> ScrollContainer:
	return _scroll


## 开 [param id] 的演练：目录让开，演练窗挂在万神院页上；关掉回来。返回那扇窗（开不了 = null）
func open_practice(id: StringName) -> Window:
	if _closed or practice != null or not _keys.has(id):
		return null
	var host := get_parent()
	_keep_scroll = _scroll.scroll_vertical
	exclusive = false     # 一次只有一扇独占窗：目录先让出独占、藏起来，演练窗再开
	hide()
	var w := _open_window(host, id)
	if w == null:
		_reveal()
		return null
	practice = w
	practice_id = id
	w.tree_exiting.connect(_back, CONNECT_ONE_SHOT)
	return w


## [param id] 那一项的演练窗（挂在 [param host] 上）；P07-L1-13 分组目录给它加的项另开
func _open_window(host: Node, id: StringName) -> Window:
	match id:
		P07PantheonPlay.EARTH:
			return EarthTrialWindow.open(host, flow.items)
		P07PantheonPlay.HUNT:
			return P07HuntSplitWindow.open(host)
		P07PantheonPlay.SUN:
			return P07SunCarryWindow.open(host)
		P07PantheonPlay.FAITHLESS:
			return P07FaithlessChoiceWindow.open(host, P07PantheonPlay.faithless_sample(flow))
		P07PantheonPlay.OPENER:
			return P07AndreusOpenerWindow.open(host, P07PantheonPlay.OPENER_AT)
	return null


## 演练窗关掉了：目录回来，焦点回到那一行的【演练】，滚动回原位
func _back() -> void:
	var id := practice_id
	practice = null
	practice_id = &""
	if _closed or not is_inside_tree():
		return
	_reveal()
	var key := try_key(id)
	if key != null:
		key.grab_focus()


func _reveal() -> void:
	show()
	exclusive = true
	_scroll.scroll_vertical = _keep_scroll


## 【返回】/ 关窗 / Esc：开着的演练窗一起关
func close_window() -> void:
	if _closed:
		return
	_closed = true
	if practice != null and is_instance_valid(practice):
		var w := practice
		practice = null
		if w.has_method("close_window"):
			w.call("close_window")
		elif w.has_method("_close"):
			w.call("_close")
	if on_close.is_valid():
		on_close.call()
	hide()
	queue_free()
