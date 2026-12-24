## P07-L1-22 A2 · 战前页的「前 4 秒」：收着只有一行（敌方首动），按开关展开四行（敌方首动、我方首动、首次缺耐、首次掉血）和省略项。
## 打开这一页时的摆法是参照：之后整理（已落定的摆法，拖着没放不算）回到同一个敌人就从同一个开战时刻重算，每行标出比参照提前、
## 延后和原因。参照只活在这一页：取消整理（东西弹回原处）结果不变；换敌、打完、离页再进都是新的一页、新的参照。
## 只读：展开、收起、Esc 收起都不碰战术、支付、存档或随机流；Esc 收起后焦点回到开关。展开的四行浮在开关上方，不挤页面；
## 窄屏、大字时四行在一个可滚动的格子里。
class_name P07FourSecondPanel
extends PanelContainer

const F := preload("res://core/run/p07/p07_four_second.gd")

## 展开后四行那一格的高（不随字号放大：大字时滚动）
const ROWS_H := 132
const ROW_W := 520.0
const FIRST_PX := 34.0

var run: RunState = null
var node: MapNode = null
## 参照（打开这一页时）与当前
var ref: Dictionary = {}
var now: Dictionary = {}
var diff: Dictionary = {}
var expanded: bool = false
## 重算了几次（测试：展开、收起不重算）
var computed: int = 0

var _drag: DragLayer = null
var _key: String = ""
var _dirty: bool = false
var _toggle: Button = null
var _summary: Label = null
## SMALL-READ-01：先出手的那件画出来，旁边只写几秒；整句在悬浮说明里
var _first: TextureRect = null
var _said := ""
## 对手棋盘上的哪一件：`func(uid: int) -> ItemInstance`（战前屏接）
var foe_item := Callable():
	set(value):
		foe_item = value
		_render()
## 只留开关（见 [method make_compact]）
var compact := false
var _scroll: ScrollContainer = null
## 展开的四行浮在开关这一行上方（不挤战前页的排版：展开、收起时页面其余部分一格不动）。挂在本页最外层的控件上、排最后
## （画在页面最上面）；这一块离树时一起释放
var _pop: PanelContainer = null
var _rows: VBoxContainer = null


## 这一页给不给（[method P07FourSecond.shown]）。[param drag] = 我方棋盘的拖拽层（拖着时不读半截的摆法）
static func for_page(p_run: RunState, p_node: MapNode, drag: DragLayer = null) -> P07FourSecondPanel:
	if not F.shown(p_run, p_node):
		return null
	return P07FourSecondPanel.new(p_run, p_node, drag)


func _init(p_run: RunState, p_node: MapNode, drag: DragLayer = null) -> void:
	run = p_run
	node = p_node
	_drag = drag
	name = "FourSecond"
	theme_type_variation = UiTheme.PANEL_HUD_WELL
	UiTheme.apply_tone(self, UiTheme.PANEL_HUD_WELL)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var box := UiTheme.vbox(2)
	add_child(box)
	var head := UiTheme.hbox(10)
	box.add_child(head)
	_toggle = UiTheme.make_button("", toggle, UiPalette.Tier.MINOR, 12)
	_toggle.name = "FourToggle"
	_toggle.focus_mode = Control.FOCUS_ALL
	_toggle.gui_input.connect(_key_in)
	head.add_child(_toggle)
	_first = TextureRect.new()
	_first.name = "FourFirst"
	_first.custom_minimum_size = Vector2(FIRST_PX, FIRST_PX)
	_first.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_first.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_first.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_first.mouse_filter = Control.MOUSE_FILTER_PASS
	head.add_child(_first)
	_summary = UiTheme.make_label("", 20, UiTheme.INK)
	_summary.mouse_filter = Control.MOUSE_FILTER_PASS
	_summary.name = "FourSummary"
	_summary.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_summary)
	_pop = PanelContainer.new()
	_pop.name = "FourRows"
	_pop.theme_type_variation = UiTheme.PANEL_HUD_WELL
	UiTheme.apply_tone(_pop, UiTheme.PANEL_HUD_WELL)
	_pop.visible = false
	_pop.mouse_filter = Control.MOUSE_FILTER_STOP
	_scroll = ScrollContainer.new()
	_scroll.name = "FourScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(ROW_W, ROWS_H)
	_scroll.focus_mode = Control.FOCUS_ALL
	_scroll.gui_input.connect(_key_in)
	_pop.add_child(_scroll)
	resized.connect(_place_pop)
	_rows = UiTheme.vbox(2)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows)
	ref = F.of_run(run, node)
	now = ref
	computed = 1
	_key = foe_key()
	run.board.changed.connect(_on_board)
	if _drag != null:
		_drag.drag_finished.connect(func(_uid: int, _dropped: bool) -> void: _on_board())
	_render()


## 页面拆掉时浮层跟着走（宿主可能正在成批释放子节点：只排队释放，不当场摘）
func _exit_tree() -> void:
	if _pop != null and is_instance_valid(_pop) and _pop.get_parent() != null:
		_pop.visible = false
		_pop.queue_free()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _pop != null and is_instance_valid(_pop) and _pop.get_parent() == null:
		_pop.free()     # 没展开过（没挂上去）：自己释放


## 这一页自己的根（游戏根控件下面那一层：战前叠层带着自己的绘制层级，挂在它里面才画在页面之上）
func _host() -> Control:
	var at: Node = self
	while at.get_parent() is Control and at.get_parent().get_parent() is Control:
		at = at.get_parent()
	return at as Control


## 第一次展开时挂上去（玩家按下时页面早已建好，不会撞上「父节点正忙」）
func _host_pop() -> void:
	if not is_inside_tree() or _pop.get_parent() != null:
		return
	_host().add_child(_pop)


## 这一场的对手（换了就换参照）
func foe_key() -> String:
	if node == null:
		return ""
	return "%d:%s:%d" % [node.id, String(node.content.get("enemy", "")), int(node.content.get("strength", 0))]


#region 开关
func toggle() -> void:
	set_expanded(not expanded)


func set_expanded(on: bool) -> void:
	expanded = on
	_render()


func _key_in(e: InputEvent) -> void:
	if expanded and e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		set_expanded(false)
		_toggle.grab_focus()
#endregion


#region 重算
func _on_board() -> void:
	if _dirty:
		return
	_dirty = true
	refresh.call_deferred()


## 读已落定的摆法重算（拖着的时候不算，放下再算）。换了对手 = 新参照
func refresh() -> void:
	_dirty = false
	if run == null:
		return
	if _drag != null and _drag.is_dragging():
		return
	now = F.of_run(run, node)
	computed += 1
	var k := foe_key()
	if k != _key:
		_key = k
		ref = now
	diff = F.compare(ref, now)
	_render()
#endregion


#region 显示
func _render() -> void:
	_toggle.text = "%s %s" % [F.tx("head"), "▼" if expanded else "▶"]
	var rows: Dictionary = now.get("rows", {})
	_said = lines()[0] if rows.has(F.FOE_FIRST) else F.tx(F.U_NO_FOE)
	var first: Dictionary = rows.get(F.FOE_FIRST, {})
	var it: ItemInstance = foe_item.call(int(first.get("uid", 0))) if foe_item.is_valid() and String(first.get("state", "")) == F.SEEN else null
	_first.texture = ItemPainter.art_of(it.def) if it != null else null
	_first.visible = _first.texture != null and not compact
	_summary.text = F.tx("at") % F.secs(int(first["t"])) if _first.texture != null else _said
	_first.tooltip_text = _said
	_summary.tooltip_text = _said
	_pop.visible = expanded
	if expanded:
		_host_pop()
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	if not expanded:
		return
	var texts := lines()
	for i in texts.size():
		var last := i == texts.size() - 1
		var lab := UiTheme.make_wrapped(texts[i], 13 if last else 14, UiTheme.INK_SOFT if last else UiTheme.INK, ROW_W - 16.0)
		if last:
			lab.name = "Omit"
		elif i < F.ROWS.size():
			lab.name = "Row_%s" % F.ROWS[i]
		else:
			lab.name = "Over"
		_rows.add_child(lab)
	_place_pop.call_deferred()


## 只留开关、不写那句摘要，四行往下展开（对手棋盘高、挪到名牌旁边时用）
func make_compact() -> void:
	compact = true
	_first.visible = false
	_summary.visible = false
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


## 浮层贴在开关这一行的正上方，左边对齐、至少和这一行一样宽；只留开关的贴在正下方、右边对齐
func _place_pop() -> void:
	if _pop == null or not _pop.visible or not is_inside_tree():
		return
	if _pop.get_parent() == null:
		return
	_pop.custom_minimum_size.x = size.x
	_pop.reset_size()
	if compact:
		_pop.global_position = global_position + Vector2(size.x - _pop.size.x, size.y + 4.0)
		return
	_pop.global_position = global_position - Vector2(0.0, _pop.size.y + 4.0)


## 展开后的每一行（四行 + 可能的「已分胜负」+ 省略项）；和参照不同的行后面括上变化
func lines() -> Array[String]:
	var out := F.lines(now)
	if not bool(now.get("known", false)):
		return out
	for i in F.ROWS.size():
		var d: Dictionary = diff.get(F.ROWS[i], {})
		var mv := F.move_text(d)
		if mv != "":
			out[i] = F.tx("paren") % [out[i], mv]
	return out


func summary() -> String:
	return _said


func toggle_button() -> Button:
	return _toggle


func scroll() -> ScrollContainer:
	return _scroll


func rows_box() -> PanelContainer:
	return _pop
#endregion
