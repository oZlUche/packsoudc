## 月桂环抱等级数。悬停查看待选数，点击打开选牌。
## 停上去开悬浮窗：这一级的经验值与怎么涨。经验值本身画在栏下沿的透明条上（[code]xp_bar_widget.gd[/code]）
extends HudWidget

const LAUREL := preload("res://assets/ui/hud/topbar2/level_laurel.svg")
const LEAF_WIDTH := 20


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
	return TextTemplate.roman_letters(lv.level()) if lv != null else ""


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
	var head := UiText.t("hud.level") % text_of() + UiText.t("tip.gap") + (UiText.t("hud.level_max") if p.y <= 0 else UiText.t("hud.level_xp") % [p.x, p.y])
	if lv.pending() > 0:
		head += UiText.t("tip.gap") + UiText.t("hud.level_pending") % lv.pending()
	return head + "\n" + UiText.t("hud.level_tip")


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
