## MAP07-A：船身 —— 现在歪哪边、再过几点就换、后面两次什么样。只在有船身规则的章节显示
extends HudWidget

const SIDE := 32.0
const NEXT_SIDE := 20.0

var _now: HullIcon
var _next: Array[HullIcon] = []


func _init() -> void:
	super()
	_now = HullIcon.make(SIDE)
	_prepend_icon(_now)
	for i in 2:
		var icon := HullIcon.make(NEXT_SIDE)
		icon.modulate.a = 0.62 if i == 0 else 0.42
		_next.append(icon)
		_text.get_parent().add_child(icon)


func title() -> String:
	return "船身"


func watch() -> Array[Signal]:
	return [run.travel.moved, run.stepped] as Array[Signal] if HullModule.of(run) != null else [] as Array[Signal]


func text_of() -> String:
	var hull := HullModule.of(run)
	if hull == null:
		return ""
	_now.low = hull.low()
	var then := hull.coming(_next.size())
	for i in _next.size():
		_next[i].low = then[i]
	return str(hull.left())


func tip_text() -> String:
	var hull := HullModule.of(run)
	if hull == null:
		return ""
	var then := hull.coming(2)
	return "\n".join([UiText.t("hull.now") % [HullModule.name_of(hull.low()), hull.left(), HullModule.name_of(then[0])],
		UiText.t("hull.then") % HullModule.name_of(then[1]),
		UiText.t("hull.rules") % [hull.rule.climb_cost, hull.rule.search_shift, hull.rule.search_shift, hull.rule.slide_limit],
		UiText.t("hull.ladder")] as Array[String])


func _idle_mouse_filter() -> Control.MouseFilter:
	return Control.MOUSE_FILTER_STOP


func _ready() -> void:
	mouse_filter = _idle_mouse_filter()
	mouse_entered.connect(func() -> void:
		var tip: HoverTip = screen.get("_tip") if screen != null else null
		if tip != null and run != null and not editing:
			tip.show_text(tip_text(), global_position + Vector2(0, size.y)))
	mouse_exited.connect(func() -> void:
		var tip: HoverTip = screen.get("_tip") if screen != null else null
		if tip != null:
			tip.release())
