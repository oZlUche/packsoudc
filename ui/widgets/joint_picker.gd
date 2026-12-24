## JOINT-02：出征页「阵营专精」那条的第二页 —— 联合服务。「不选」一行，开了的各一张，写着是哪两方、现在这一档能做什么。
## 只管画和报：能不能选、为什么，由出征页给（[signal picked]，空 = 不选）
class_name JointPicker
extends VBoxContainer

signal picked(service: StringName)

const CARD_W := 370.0
## 卡片最高占这么多，再多就在里面滚（往下是【继续】）
const MAX_H := 340.0


## [param graph] = 这张图的预览（没有 = null）；[param why_of] = `func(服务) -> String`：现在不能选的原因
func show_choice(book: CommissionBook, service: StringName, graph: MapGraph, why_of: Callable, ctx: Dictionary = {}) -> void:
	UiTheme.clear_children(self)
	add_theme_constant_override("separation", 14)
	var none := _key(UiText.t("joint.none"), service == &"", &"")
	none.name = "Joint_none"
	none.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(none)
	var cards := GridContainer.new()
	cards.columns = 3
	cards.add_theme_constant_override("h_separation", 20)
	cards.add_theme_constant_override("v_separation", 14)
	var scroll := ScrollContainer.new()
	scroll.name = "JointScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var fit := func() -> void: scroll.custom_minimum_size.y = minf(cards.get_combined_minimum_size().y, MAX_H)
	cards.minimum_size_changed.connect(fit)
	scroll.add_child(cards)
	add_child(scroll)
	for s in JointServices.open(book):
		if JointServices.hidden(s, graph, ctx):
			continue
		var why := String(why_of.call(s))
		var col := UiTheme.vbox(6)
		col.name = "Joint_%s" % s
		col.custom_minimum_size.x = CARD_W
		var key := _key(JointServices.name_of(s), service == s, s)
		key.name = "Key"
		key.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		key.disabled = why != "" and service != s
		col.add_child(key)
		col.add_child(_line(JointServices.pair_text(s), UiTheme.INK_SOFT_DEFAULT, 14))
		col.add_child(_line(JointServices.text_of(s, JointServices.tier(book, s)), UiTheme.INK_DEFAULT, 15))
		if why != "":
			col.add_child(_line(why, UiTheme.INK_WARN_DEFAULT, 15))
		cards.add_child(col)
	fit.call()


func _key(text: String, on: bool, service: StringName) -> Button:
	var b := UiTheme.make_home_button(text, func(): picked.emit(service), on, Vector2(0, 40), 18)
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	return b


func _line(text: String, color: Color, size_: int) -> Label:
	var l := UiTheme.make_label(text, size_, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = CARD_W - 4.0
	return l
