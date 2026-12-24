## USE-01：悬浮窗最底下「哪里用得到」—— 平时一行小图标，哪里用得到亮哪个；营地里固定住窗以后展开成一列，
## 一条一个成品图、差几份，点一条跳到那一页那一项。一处都用不到整块不显示
class_name UseRows
extends VBoxContainer

const ICON := 22.0
const ROW_ICON := 18.0
const PICTURE := 28.0
const FONT := 14
const INK := Color("d8d2c8")
const READY := Color("9fd08a")
const TRACKED := Color("f0c96a")
const HOVER := Color(1, 1, 1, 0.09)

## 去哪里查：func() -> ItemUses（[GameDirector] 给；没给 = 不显示）
static var source := Callable()
## 点了一条去哪：func(kind, id)（营地那一屏开着才有；没有 = 只有图标行，不展开）
static var follow := Callable()

var def: ItemDef = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## 换一种道具：只画图标行
func show_for(p_def: ItemDef) -> void:
	def = p_def
	UiTheme.clear_children(self)
	var book := _book()
	var kinds: Array[StringName] = []
	if book != null and def != null:
		kinds = book.kinds_of(def)
	visible = not kinds.is_empty()
	if not visible:
		return
	var line := UiTheme.hbox(8)
	line.name = "Icons"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for kind in kinds:
		var g := CampGlyph.alone(String(kind), HoverTip.scaled(ICON), INK)
		g.name = String(kind)
		line.add_child(g)
	add_child(line)


## 展开成一列（窗固定住时）；不在营地就还是那一行图标
func expand() -> void:
	if not visible or not follow.is_valid() or get_node_or_null("Icons") == null:
		return
	var got := _book().rows_of(def)
	UiTheme.clear_children(self)
	for row: Dictionary in got["rows"]:
		add_child(_row(row))
	var tail: Array[String] = []
	if int(got["rest"]) > 0:
		tail.append(UiText.t("uses.rest") % int(got["rest"]))
	if bool(got["more"]):
		tail.append(UiText.t("uses.more"))
	if not tail.is_empty():
		var l := UiTheme.make_label(UiText.t("tip.list_sep").join(tail), FONT, INK)
		l.name = "Tail"
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)


## 现在亮着哪几个图标（展开以后是空的）
func icons() -> Array[StringName]:
	var out: Array[StringName] = []
	var line := get_node_or_null("Icons")
	for g in line.get_children() if line != null else [] as Array[Node]:
		out.append(StringName(String(g.name)))
	return out


static func _book() -> ItemUses:
	return source.call() as ItemUses if source.is_valid() else null


func _row(row: Dictionary) -> Control:
	var line := UiTheme.hbox(8)
	line.name = "Use_%s_%s" % [row["kind"], row["id"]]
	line.mouse_filter = Control.MOUSE_FILTER_STOP
	line.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	line.custom_minimum_size.y = HoverTip.scaled(PICTURE)
	line.add_child(CampGlyph.alone(String(row["kind"]), HoverTip.scaled(ROW_ICON), TRACKED if row["tracked"] else INK))
	if row["out"] != null:
		var pic := UiTheme.picture(ItemPainter.art_of(row["out"]), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.custom_minimum_size = Vector2.ONE * HoverTip.scaled(PICTURE)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(pic)
	var title := UiTheme.make_label(String(row["name"]) if row["name"] != "" else UiText.t("uses.any_" + String(row["kind"])), FONT, UiPalette.TIP_COLORS["tip_fg"])
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(title)
	var word := word_of(row)
	if word != "":
		var short := int(row["short"]) > 0 or int(row["funds"]) > 0
		var state := UiTheme.make_label(word, FONT, INK if short else READY)
		state.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(state)
	var hot := [false]
	line.draw.connect(func() -> void:
		if hot[0]:
			line.draw_rect(Rect2(Vector2.ZERO, line.size), HOVER))
	for pair in [[line.mouse_entered, true], [line.mouse_exited, false]]:
		(pair[0] as Signal).connect(func() -> void:
			hot[0] = pair[1]
			line.queue_redraw())
	line.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			line.accept_event()
			go(row["kind"], row["id"]))
	return line


## 一条右边写什么：差几份；料齐了差钱写差多少；都齐了写「料齐了」。下锅、入桶这样不指着哪一项的不写
static func word_of(row: Dictionary) -> String:
	if row["kind"] == ItemUses.ALCHEMY:
		return UiText.t("uses.dust") % int(row["gain"])
	if row["kind"] == ItemUses.CARGO or row["id"] == &"":
		return ""
	if int(row["short"]) > 0:
		return UiText.t("uses.short") % int(row["short"])
	if int(row["funds"]) > 0:
		return UiText.t("uses.funds") % int(row["funds"])
	return UiText.t("uses.ready")


func go(kind: StringName, id: StringName) -> void:
	var to := follow
	var up: Node = self
	while up != null and not up is HoverTip:
		up = up.get_parent()
	if up != null:
		(up as HoverTip).hide_tip()
	if to.is_valid():
		to.call(kind, id)
