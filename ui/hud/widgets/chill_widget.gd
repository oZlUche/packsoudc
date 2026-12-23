## MAP05-B：寒意 —— 一片雪花 + 几级。只在有寒意规则的章节显示；点它打开火堆
extends HudWidget

const FLAKE := 28.0
const COLOR := Color("2f86b8")     # 状态【寒冷】的冰蓝压深一档，浅石栏上看得清

var _flake: Control


func _init() -> void:
	super()
	_flake = Control.new()
	_flake.custom_minimum_size = Vector2.ONE * FLAKE
	_flake.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flake.draw.connect(_draw_flake)
	_flake.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_prepend_icon(_flake)


func title() -> String:
	return "寒意"


func watch() -> Array[Signal]:
	var chill := ChillModule.of(run)
	return [chill.chilled] as Array[Signal] if chill != null else [] as Array[Signal]


func text_of() -> String:
	var chill := ChillModule.of(run)
	return str(chill.level) if chill != null else ""


## 悬浮窗：几级、再走几步升级、开战带几层、怎么取暖
func tip_text() -> String:
	var chill := ChillModule.of(run)
	if chill == null:
		return ""
	var left := chill.rule.steps_per_level - chill.steps
	var out: Array[String] = [UiText.t("hud.chill_tip") % [chill.level, chill.rule.max_level]]
	if chill.level < chill.rule.max_level:
		out.append(UiText.tn("hud.chill_next", left) % left)
	else:
		out.append(UiText.t("hud.chill_next_max") % [left, chill.rule.vitality_cost])
	if chill.opening_stacks() > 0:
		out.append(UiText.t("hud.chill_battle") % chill.opening_stacks())
	out.append(UiText.t("hud.chill_open"))
	return "\n".join(out)


## 雪花：六根枝，每根两个小叉
func _draw_flake() -> void:
	var c := Vector2.ONE * FLAKE * 0.5
	for i in 6:
		var dir := Vector2.UP.rotated(TAU * i / 6.0)
		_flake.draw_line(c, c + dir * FLAKE * 0.46, COLOR, 2.5, true)
		for side in [-1.0, 1.0]:
			var from := c + dir * FLAKE * 0.28
			_flake.draw_line(from, from + dir.rotated(side * PI / 4.0) * FLAKE * 0.16, COLOR, 2.0, true)


func _idle_mouse_filter() -> Control.MouseFilter:
	return Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if editing:
		super(event)
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and screen != null and screen.has_method("open_fire"):
		screen.call("open_fire")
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
