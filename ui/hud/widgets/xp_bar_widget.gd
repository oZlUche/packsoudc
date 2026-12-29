## 琥珀经验槽贴着石面下沿。控件、绘制和悬浮区域同高，日晷底座盖在槽上。
extends HudWidget

const HEIGHT := 8.0
const AMBER := Color("db912b")
## 待选时发亮的周期（秒）
const PULSE := 2.4

var _t := 0.0


func _init() -> void:
	super()
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_text.visible = false
	custom_minimum_size = Vector2(0, HEIGHT)


func title() -> String:
	return "经验值"


func _module() -> LevelModule:
	return LevelModule.of(run) if run != null else null


func watch() -> Array[Signal]:
	var lv := _module()
	return ([lv.level_changed] if lv != null else []) as Array[Signal]


## 不写字；返回非空只为让这件显示（没有局内成长模块时藏起来）
func text_of() -> String:
	return " " if _module() != null else ""


func fill() -> float:
	var lv := _module()
	if lv == null:
		return 0.0
	var p := lv.progress()
	return 1.0 if p.y <= 0 else clampf(float(p.x) / float(p.y), 0.0, 1.0)


func set_tier(t: Tier) -> void:
	super(t)
	custom_minimum_size.y = HEIGHT


func refresh() -> void:
	super()
	var lv := _module()
	set_process(lv != null and lv.pending() > 0)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## 现在发亮几成（0..1；不欠选牌 0）
func glow() -> float:
	var lv := _module()
	if lv == null or lv.pending() <= 0:
		return 0.0
	return 0.5 + 0.5 * sin(_t * TAU / PULSE)


func _draw() -> void:
	var width := size.x * fill()
	draw_rect(Rect2(0, 0, size.x, HEIGHT), Color("523821"))
	draw_rect(Rect2(0, 2, size.x, 4), Color("735237"))
	if width > 0.0:
		var light := glow()
		draw_rect(Rect2(0, 1, width, 6), AMBER.lightened(0.24 * light))
		draw_rect(Rect2(0, 2, width, 1), Color("ffe8a0"))
		draw_rect(Rect2(0, 6, width, 1), Color("a45a1c"))
		var tip := minf(2.0, width)
		draw_rect(Rect2(width - tip, 1, tip, 5), Color("ffedb4"))
	draw_rect(Rect2(0, HEIGHT - 1, size.x, 1), Color("b19465"))
	super()


func _idle_mouse_filter() -> Control.MouseFilter:
	return Control.MOUSE_FILTER_STOP


func _ready() -> void:
	mouse_filter = _idle_mouse_filter()
	mouse_entered.connect(func():
		var tip: HoverTip = screen.get("_tip") if screen != null else null
		var lw: Node = host.widgets.get(&"level", null) if host != null else null
		if tip != null and lw != null and not editing:
			tip.show_text(lw.call("tip_text"), get_global_mouse_position() + Vector2(0, 14)))
	mouse_exited.connect(func():
		var tip: HoverTip = screen.get("_tip") if screen != null else null
		if tip != null:
			tip.release())
