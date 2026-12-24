## JOINT-02：出征页「阵营专精」那条的第二页 —— 联合服务。「不选」一行，开了的各一颗，写着是哪两方；
## 下面一段写指着的（没指着就是选中的）那种现在这一档能做什么：开满八种时一页放得下。
## 只管画和报：能不能选、为什么，由出征页给（[signal picked]，空 = 不选）
class_name JointPicker
extends VBoxContainer

signal picked(service: StringName)

const COLUMNS := 4
const CARD_W := 270.0
## 说明那一段留两行的高，指来指去不跳
const DETAIL_H := 56.0

var _detail: Label = null
## 没指着哪一颗时写的
var _rest := ""


## [param graph] = 这张图的预览（没有 = null）；[param why_of] = `func(服务) -> String`：现在不能选的原因
func show_choice(book: CommissionBook, service: StringName, graph: MapGraph, why_of: Callable) -> void:
	UiTheme.clear_children(self)
	add_theme_constant_override("separation", 14)
	var none := _key(UiText.t("joint.none"), service == &"", &"")
	none.name = "Joint_none"
	none.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(none)
	var cards := GridContainer.new()
	cards.columns = COLUMNS
	cards.add_theme_constant_override("h_separation", 16)
	cards.add_theme_constant_override("v_separation", 14)
	add_child(cards)
	_rest = ""
	for s in JointServices.open(book):
		if JointServices.hidden(s, graph):
			continue
		var why := String(why_of.call(s))
		var text := JointServices.text_of(s, JointServices.tier(book, s))
		var col := UiTheme.vbox(6)
		col.name = "Joint_%s" % s
		col.custom_minimum_size.x = CARD_W
		var key := _key(JointServices.name_of(s), service == s, s)
		key.name = "Key"
		key.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		key.disabled = why != "" and service != s
		col.add_child(key)
		col.add_child(_line(JointServices.pair_text(s), UiTheme.INK_SOFT_DEFAULT, 14, CARD_W))
		if why != "":
			col.add_child(_line(why, UiTheme.INK_WARN_DEFAULT, 15, CARD_W))
		cards.add_child(col)
		if service == s:
			_rest = text
		key.mouse_entered.connect(_tell.bind(text))
		key.mouse_exited.connect(_tell.bind(""))
	_detail = _line(_rest, UiTheme.INK_DEFAULT, 16, CARD_W * COLUMNS)
	_detail.name = "Detail"
	_detail.custom_minimum_size.y = DETAIL_H
	add_child(_detail)


## 空 = 写回选中的那种
func _tell(text: String) -> void:
	if is_instance_valid(_detail):
		_detail.text = text if text != "" else _rest


func _key(text: String, on: bool, service: StringName) -> Button:
	var b := UiTheme.make_home_button(text, func(): picked.emit(service), on, Vector2(0, 40), 18)
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	return b


func _line(text: String, color: Color, size_: int, width: float) -> Label:
	var l := UiTheme.make_label(text, size_, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width - 4.0
	return l
