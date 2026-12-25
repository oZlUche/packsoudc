## 355：这一局吃的那一锅还剩几点饱腹（灰灯食堂，[MealModule]）。没吃饭不显示；饿了写「已饿」（加成失效）。
## 一只碗 + 还剩几点；饿了换成空碗
extends HudWidget

const BOWL := 36.0
const FULL_ART := "res://assets/ui/hud/topbar2/meal.png"
const EMPTY_ART := "res://assets/ui/hud/topbar2/meal_empty.png"

var bowl: HudIcon


func _init() -> void:
	super()
	bowl = HudIcon.make(BOWL)
	_prepend_icon(bowl)


func title() -> String:
	return "饱腹"


func watch() -> Array[Signal]:
	var mod := MealModule.of(run)
	return [mod.satiety_changed] as Array[Signal] if mod != null else [] as Array[Signal]


func text_of() -> String:
	var mod := MealModule.of(run)
	return "%d" % mod.satiety if mod != null and mod.has_meal() else ""


func _paint() -> void:
	var mod := MealModule.of(run) if run != null else null
	if mod == null or not mod.has_meal():
		return
	bowl.texture = HudIcon.load_art(FULL_ART if mod.is_fed() else EMPTY_ART)
	tooltip_text = UiText.t("hud.meal") % mod.satiety if mod.is_fed() else UiText.t("hud.meal_hungry")


func _idle_mouse_filter() -> Control.MouseFilter:
	return Control.MOUSE_FILTER_STOP
