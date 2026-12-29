## 382 A（作者定）：顶端栏日晷右边的等级格 —— 月桂枝环抱等级数；欠着选牌时右上角挂红点写张数（超过 9 写「9+」），点它打开选牌。
## 停上去开悬浮窗：这一级的经验值与怎么涨。经验值本身画在栏下沿的透明条上（[code]xp_bar_widget.gd[/code]）
extends HudWidget

const LAUREL := preload("res://assets/ui/hud/topbar2/level_laurel.svg")
const LEAF_WIDTH := 20
const DOT := 18.0
const DOT_RED := Color("a33021")


func _init() -> void:
	super()
	var row := UiTheme.hbox(1)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	remove_child(_text)
	add_child(row)
	for right in [false, true]:
		var branch := TextureRect.new()
		branch.texture = LAUREL
		branch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		branch.custom_minimum_size = Vector2(LEAF_WIDTH, LEAF_WIDTH * 2)
		branch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		branch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		branch.flip_h = right
		row.add_child(branch)
		if not right:
			row.add_child(_text)
			_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## 数字两侧的月桂自成一组，直接刻在石壁上。
func wants_plate() -> bool:
	return false


func title() -> String:
	return "等级"


func _module() -> LevelModule:
	return LevelModule.of(run) if run != null else null


func watch() -> Array[Signal]:
	var lv := _module()
	return ([lv.level_changed] if lv != null else []) as Array[Signal]


func text_of() -> String:
	var lv := _module()
	return str(lv.level()) if lv != null else ""


## 欠着几次选牌（红点上写的数）
func pending() -> int:
	var lv := _module()
	return lv.pending() if lv != null else 0


## 红点上的字：超过 9 写「9+」
static func dot_text(n: int) -> String:
	return "9+" if n > 9 else str(n)


## 这一级灌了几成（满级 = 满）
func fill() -> float:
	var lv := _module()
	if lv == null:
		return 0.0
	var p := lv.progress()
	return 1.0 if p.y <= 0 else clampf(float(p.x) / float(p.y), 0.0, 1.0)


## 悬浮窗：第一行「Lv.N　经验值 a / b」（满级写满级），下面是怎么涨
func tip_text() -> String:
	var lv := _module()
	if lv == null:
		return ""
	var p := lv.progress()
	var head := UiText.t("hud.level") % lv.level() + UiText.t("tip.gap") + (UiText.t("hud.level_max") if p.y <= 0 else UiText.t("hud.level_xp") % [p.x, p.y])
	if lv.pending() > 0:
		head += UiText.t("tip.gap") + UiText.t("hud.level_pending") % lv.pending()
	return head + "\n" + UiText.t("hud.level_tip")


func refresh() -> void:
	super()
	queue_redraw()


func _seal_center() -> Vector2:
	if in_bar:
		return Vector2(size.x + 10, maxf(10.0, size.y * 0.5 - 13.0))
	return Vector2(size.x - DOT * 0.35, DOT * 0.35)


## 封蜡移到桂叶外侧，点它和点等级数一样打开选牌。
func _has_point(point: Vector2) -> bool:
	if Rect2(Vector2.ZERO, size).has_point(point):
		return true
	return in_bar and not editing and point.distance_to(_seal_center()) <= DOT * 0.5 + 1.0 and pending() > 0


func _draw() -> void:
	super()
	var n := pending()
	if n <= 0 or editing:
		return
	var center := _seal_center()
	var radius := DOT * 0.5
	draw_circle(center + Vector2.DOWN, radius + 1.5, Color("61271a"), true, -1, true)
	draw_circle(center, radius + 1.0, Color("e6bc73"), true, -1, true)
	draw_circle(center, radius, DOT_RED, true, -1, true)
	draw_arc(center, radius - 1.0, PI, TAU, 24, Color("e06942"), 1.2, true)
	var f := UiPalette.cjk_font_bold()
	var s := dot_text(n)
	var px := 12 if s.length() == 1 else 10
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(f, center + Vector2(-w * 0.5, px * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)


func _idle_mouse_filter() -> Control.MouseFilter:
	return Control.MOUSE_FILTER_STOP


## 点一下：欠着选牌就打开选牌（摆读数时归基类拖）
func _gui_input(event: InputEvent) -> void:
	if editing:
		super(event)
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and screen != null and screen.has_method("show_level_pick"):
		screen.call("show_level_pick")
		accept_event()


func _ready() -> void:
	mouse_filter = _idle_mouse_filter()
	mouse_entered.connect(func():
		var tip: HoverTip = screen.get("_tip") if screen != null else null
		if tip != null and run != null and not editing:
			tip.show_text(tip_text(), global_position + Vector2(0, size.y)))
	mouse_exited.connect(func():
		var tip: HoverTip = screen.get("_tip") if screen != null else null
		if tip != null:
			tip.release())
