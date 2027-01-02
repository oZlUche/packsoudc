## 左下双列石板图例，只列本图可见类型。悬停联动地图，点击卷收，教程可以临时展开。
extends HudWidget

const ICON := 28.0
## SMALL-READ-01：字号（按设置放大）；一列最高这么高，再多就两列，还放不下只留图标
const FONT_SIZE := UiTheme.HUD_LEGEND_SIZE
const COLUMN_H := 440.0
const ICON_COLUMNS := 4
const ROW_GAP := 4.0
const TEXT_GAP := 8.0
const COLUMN_GAP := 18.0
const MARBLE := preload("res://assets/ui/pantheon/facade_marble.png")
const STAMP := preload("res://ui/map/atlas_stamp.gd")
const SLATE_PAD := 14.0
const MIN_WIDTH := 158.0
## 卷起 / 放下的时长
const SCROLL_SEC := 0.2

static var _dark_theme: Theme = null

var _rows: HBoxContainer
## 这会儿的每一行（分列以前的顺序）
var _list: Array[Control] = []
## 挂杆下的「图例」
var _title: Label
## 卷起来的那一截：裁掉露在高度外的行
var _clip: Control
var _scroll_tw: Tween = null
## §4.3：名字和产物段展开着没有
var _expanded: bool = false
## §4.3：临时展开（教程用；不写进设置）
var _forced: bool = false


func _init() -> void:
	super()
	theme = _legend_theme()     # 深底（tone dark）：不挂墨色字，自己的底和白字
	set_meta(&"tone", UiTheme.TONE_DARK)     # 169：里面的字按深底取版（HudWidget 默认挂的是凹槽的浅）
	_text.visible = false
	var body := UiTheme.vbox(int(ROW_GAP))
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	_title = Label.new()
	_title.name = "Title"
	_title.theme_type_variation = UiTheme.LABEL_HUD_LEGEND_TITLE
	_title.text = UiText.t("hud.legend")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_title)
	_clip = Control.new()
	_clip.name = "Scroll"
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_clip)
	_rows = UiTheme.hbox(int(COLUMN_GAP))
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_rows)


func title() -> String:
	return "图例"


func _idle_mouse_filter() -> Control.MouseFilter:
	return Control.MOUSE_FILTER_STOP     # 点旗卷起 / 放下


func _ready() -> void:
	mouse_filter = _idle_mouse_filter()
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func setup(p_run: RunState, p_screen: Control) -> void:
	var f = p_screen.get("flow") if p_screen != null else null
	_expanded = f != null and f.settings != null and bool(f.settings.legend_open)
	super(p_run, p_screen)


## §4.3：现在名字露着没有（收起时只有图标）
func expanded() -> bool:
	return _expanded or _forced


## §4.3：点一下切换并记进设置
func toggle_expanded() -> void:
	_expanded = not _expanded
	var f = screen.get("flow") if screen != null else null
	if f != null and f.settings != null:
		f.settings.legend_open = _expanded
		f.save_settings()
	_apply_expanded(true)


## §4.3：教程临时展开（[param on] 假 = 回到玩家自己选的样子）
func set_expanded(on: bool) -> void:
	_forced = on
	_apply_expanded()


func _apply_expanded(animate: bool = false) -> void:
	if _rows == null:
		return
	var open := expanded()
	queue_redraw()
	if not open:
		_focus(&"")
	var full := _rows.get_combined_minimum_size()
	_rows.size = full
	custom_minimum_size.x = MIN_WIDTH
	tooltip_text = "" if open else text_of()     # 卷起时停上去照样读得到图上有哪些
	if _scroll_tw != null:
		_scroll_tw.kill()
		_scroll_tw = null
	var to := full.y if open else 0.0
	if animate and _motion() and is_inside_tree():
		_scroll_tw = create_tween()
		_scroll_tw.tween_method(_set_open_h.bind(full.x), _clip.custom_minimum_size.y, to, SCROLL_SEC).set_trans(Tween.TRANS_SINE)
	else:
		_set_open_h(to, full.x)


## 露出来的行有多高（0 = 卷起）
func _set_open_h(h: float, w: float) -> void:
	_clip.custom_minimum_size = Vector2(w, h)     # 卷起也留着宽，挂杆不缩
	reset_size()


## 卷着没有（测试看；动画走完才算）
func rolled_up() -> bool:
	return _clip != null and _clip.custom_minimum_size.y < 0.5


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if not editing and mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		toggle_expanded()
		accept_event()
		return
	super(event)


## 两列放不下时只留图标
func _lay_out() -> void:
	var cols := 2
	if _column_h(ceili(_list.size() / 2.0)) > COLUMN_H:
		cols = ICON_COLUMNS
		for row in _list:
			var name_ := row.get_child(-1) as Label
			if row.get_child_count() > 1:
				name_.visible = false
				row.mouse_filter = Control.MOUSE_FILTER_PASS
				row.tooltip_text = name_.text if row.tooltip_text == "" else name_.text + "\n" + row.tooltip_text
	var each := ceili(_list.size() / float(cols))
	for c in cols:
		var col := UiTheme.vbox(int(ROW_GAP))
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rows.add_child(col)
		for row in _list.slice(c * each, (c + 1) * each):
			col.add_child(row)


## 这么多行叠起来多高
func _column_h(count: int) -> float:
	var line := maxf(ICON, get_theme_default_font().get_height(UiTheme.sz(FONT_SIZE)))
	return count * (line + ROW_GAP)


## 产物段只写倍率到这么高的标签
const PRODUCE_SHOWN := 1.5


## 图上有的类型（按表的顺序；材料节点紧跟在「搜索」后面）
func types() -> Array[StringName]:
	var out: Array[StringName] = []
	if run == null or run.map == null:
		return out
	var have := {}
	for id_ in run.map.node_ids():
		var n := run.map.get_node(id_)
		if Weather.hidden(run, id_):     # SMALL-READ-01：现在看不清的不列；起雾时地图上画的是问号，夜里只有一个点
			if not Night.dark(run):
				have[&"random"] = true
			continue
		have[MapNodeStyle.key_of(n)] = true     # 揭开了的随机点按揭开的算；267：材料节点按种类
	for t in MapNodeStyle.STYLES:
		if have.has(t) and MapNodeStyle.NAMES.has(t):
			out.append(t)
		if t == &"search":
			for k in MapNodeStyle.KINDS:
				if have.has(k):
					out.append(k)
	return out


## 267 B：产物段 —— 由外到内，每种不同的产物表一行「外：草木、兽材」（倍率 ≥ 1.5 的标签，按倍率从高到低）；图上没有产物表是空
func produce_lines() -> Array[String]:
	var out: Array[String] = []
	if run == null or run.map == null:
		return out
	var by_ring := {}
	for id_ in run.map.node_ids():
		var n := run.map.get_node(id_)
		var r := int(n.layout.get("ring", 0))
		if not n.produce.is_empty() and not by_ring.has(r):
			by_ring[r] = n.produce
	var rings: Array = by_ring.keys()
	rings.sort()
	rings.reverse()
	var tables: Array = []
	for r in rings:
		var names := produce_names(by_ring[r])
		if not names.is_empty() and (tables.is_empty() or tables[-1] != names):
			tables.append(names)
	var where: Array = ["outer", "middle", "inner"] if tables.size() == 3 else (["outer", "inner"] if tables.size() == 2 else [""])
	for i in tables.size():
		var names: Array[String] = tables[i]
		var text_ := UiText.t("hud.buff_sep").join(names)
		var key: String = where[i] if i < where.size() else ""
		out.append(UiText.t("hud.produce_line") % [UiText.t("hud.produce_ring." + key), text_] if key != "" else text_)
	return out


## 一张产物表里值得说的标签名（倍率 ≥ [constant PRODUCE_SHOWN]，高的在前）
static func produce_names(table: Dictionary) -> Array[String]:
	var tags: Array = []
	for t in table:
		if float(table[t]) >= PRODUCE_SHOWN:
			tags.append(String(t))
	tags.sort_custom(func(a, b): return float(table[a]) > float(table[b]) or (float(table[a]) == float(table[b]) and a < b))
	var out: Array[String] = []
	for t in tags:
		out.append(TagRegistry.name_of(StringName(t)))
	return out


func text_of() -> String:
	var names: Array[String] = []
	for t in types():
		names.append(_short_name(t))
	return UiText.t("hud.buff_sep").join(names)


func refresh() -> void:
	super()
	if _rows == null:
		return
	_focus(&"")
	UiTheme.clear_children(_rows)
	_list.clear()
	if run == null:
		return
	if run.map != null:
		_add_row(&"", UiText.t("hud.you"), UiTheme.ART_LEGEND_PAWN)
	var kinds := types()
	var produce := produce_lines()
	var source: StringName = &"search_resource" if kinds.has(&"search_resource") else &"search"
	for t in kinds:
		_add_row(t, _short_name(t), UiTheme.ART_LEGEND_FLAG if t == &"spawn" else "")
		if t == source and not produce.is_empty():     # SMALL-READ-01：哪一环多产什么，停在这一行上看
			_list[-1].mouse_filter = Control.MOUSE_FILTER_PASS
			_list[-1].tooltip_text = UiText.t("hud.produce") + "\n" + "\n".join(produce)
	if run.weather != &"":     # WEATHER-01：这一趟的天候，停上去看一好一坏
		_add_row(&"", Weather.title(run.weather), "")
		var row := _list[-1]
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.tooltip_text = Weather.tip(run.weather)
		(row.get_child(0) as _Mark).weather = run.weather
	var look := MendedPlaces.look(run)
	if not look.is_empty():     # TRACE-01：这张图修好的那处，停上去看它带来什么
		_add_row(&"", UiText.t("mend." + String(look["key"])), "")
		var row := _list[-1]
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.tooltip_text = UiText.t("mend.%s_tip" % look["key"])
		(row.get_child(0) as _Mark).mended = String(look["key"])
	if Night.dark(run):     # NIGHT-01
		_add_row(&"", UiText.t("night.title"), "", false)
		var row := _list[-1]
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.tooltip_text = Night.tip()
	_lay_out()
	_apply_expanded()


## 267：[param with_mark] 假 = 没有图标的一行字（产物段）
func _add_row(type: StringName, p_text: String, art_name: String, with_mark: bool = true) -> void:
	var row := UiTheme.hbox(int(TEXT_GAP))
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var key := &"me" if art_name == UiTheme.ART_LEGEND_PAWN else type
	if key != &"":
		row.mouse_entered.connect(_focus.bind(key))
		row.mouse_exited.connect(_focus.bind(&""))
	if with_mark:
		var mark := _Mark.new()
		mark.type = type
		mark.art_name = art_name
		row.add_child(mark)
	var name_ := Label.new()
	name_.theme_type_variation = UiTheme.LABEL_HUD_LEGEND
	name_.text = p_text
	name_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name_)
	_list.append(row)


## 一行的名字（测试看）
func row_names() -> Array[String]:
	var out: Array[String] = []
	for row in _list:
		out.append((row.get_child(row.get_child_count() - 1) as Label).text)
	return out


## 深底亮字，只给图例
static func _legend_theme() -> Theme:
	if _dark_theme != null:
		return _dark_theme
	var t := Theme.new()
	t.set_type_variation(UiTheme.PANEL_HUD, "PanelContainer")
	t.set_stylebox("panel", UiTheme.PANEL_HUD, pennant_box())
	t.set_type_variation(UiTheme.LABEL_HUD, "Label")
	t.set_color("font_color", UiTheme.LABEL_HUD, Color("f6e5c7"))
	t.set_color("font_color", "Label", Color("f6e5c7"))
	t.set_type_variation(UiTheme.LABEL_HUD_LEGEND_TITLE, "Label")
	t.set_color("font_color", UiTheme.LABEL_HUD_LEGEND_TITLE, Color("422d21"))     # 抬头压在浅色铭条上
	# 提示框还是浅羊皮纸底：TooltipLabel 往上找会先碰到这里的白字 Label，得单独钉回墨色（测试 v7.14：卷起悬停白字看不清）
	t.set_type_variation("TooltipLabel", "Label")
	t.set_color("font_color", "TooltipLabel", UiTheme.INK)
	_dark_theme = t
	return t


func _short_name(key: StringName) -> String:
	var label := MapNodeStyle.name_of(key)
	return "资源" if label == "资源点" else label


func _focus(key: StringName) -> void:
	if is_instance_valid(screen) and screen.has_method("map_view"):
		var view := screen.call("map_view") as MapView
		if is_instance_valid(view):
			view.set(&"legend_key", key)


static func pennant_box() -> StyleBox:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("342923")
	box.set_content_margin_all(SLATE_PAD)
	box.content_margin_top = 7
	box.shadow_size = 5
	return box


func _draw() -> void:
	var ink := Color("493227")
	var gold := Color("d7ac74")
	var h := _title.size.y + 8.0
	draw_texture_rect(MARBLE, Rect2(3, 3, size.x - 6, h), false, Color("f6deb9"))
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, ink, false, 3)
	draw_rect(box.grow(-3), gold, false, 2)
	draw_rect(box.grow(-6), gold, false, 1)
	draw_line(Vector2(6, h + 3), Vector2(size.x - 6, h + 3), gold)
	var center := Vector2(size.x - 24, h * 0.5 + 3)
	var dy := 4.0 if expanded() else -4.0
	draw_polyline(PackedVector2Array([center + Vector2(-7,-dy), center + Vector2(0,dy), center + Vector2(7,-dy)]), ink, 3, true)
	for x in [6, size.x - 6]:
		for y in [6, size.y - 6]:
			draw_circle(Vector2(x,y), 6, ink)
			draw_circle(Vector2(x,y), 4, gold)
			draw_circle(Vector2(x-1,y-1), 1.5, Color("fff3cf"))
	super()


## 一枚图标：图（按类型色着色）或者圆里一个字
class _Mark:
	extends Control
	var type: StringName = &""
	## 184：整张小图（棋子、小旗），不按类型色着色
	var art_name: String = ""
	var weather: StringName = &""
	var mended := ""     # TRACE-01

	func _init() -> void:
		custom_minimum_size = Vector2(ICON, ICON)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if mended != "":
			MendMark.draw_kind(self, mended, Rect2(Vector2.ZERO, size), Color.WHITE)
			return
		if weather != &"":
			WeatherMark.draw_kind(self, weather, Rect2(Vector2.ZERO, size), Color.WHITE)
			return
		if art_name != "":
			var pic := UiTheme.art_cached(art_name)
			if pic != null:
				draw_texture_rect(pic, Rect2(Vector2.ZERO, size), false)
			return
		STAMP.draw(self, size * 0.5, type, 12.0, 0.0, false, false, false)
