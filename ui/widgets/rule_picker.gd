## RULE-RUN-01：出征页「立个规矩」那条里的内容。「不选」一颗、五条各一颗，下面写清做不到什么。
## 只管画和报（[signal picked]，空 = 不立）：都能选，选中的那条现在这样带守不了就写原因，出发那一刻才拦（背包在下一页收）
class_name RulePicker
extends VBoxContainer

signal picked(rule: StringName)

const COLUMNS := 3
const CARD_W := 366.0


## [param why_of] = `func(规矩) -> String`：现在这样带守不了的原因
func show_choice(rule: StringName, why_of: Callable) -> void:
	UiTheme.clear_children(self)
	add_theme_constant_override("separation", 12)
	var cards := UiTheme.grid(COLUMNS, 14)
	cards.add_theme_constant_override("h_separation", 18)
	add_child(cards)
	for r: StringName in [&""] + BoardVow.ALL:
		var why := String(why_of.call(r)) if r != &"" else ""
		var col := UiTheme.vbox(6)
		col.name = "Rule_none" if r == &"" else String(r)
		col.custom_minimum_size.x = CARD_W
		var key := UiTheme.make_home_button(UiText.t("rule.none") if r == &"" else BoardVow.name_of(r), func(): picked.emit(r), rule == r, Vector2(0, 40), 18)
		key.name = "Key"
		key.toggle_mode = true
		key.set_pressed_no_signal(rule == r)
		key.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(key)
		if r != &"":
			col.add_child(_line(BoardVow.text_of(r), UiTheme.INK_SOFT_DEFAULT))
			if why != "" and rule == r:
				col.add_child(_line(why, UiTheme.INK_WARN_DEFAULT))
		cards.add_child(col)


static func _line(text: String, color: Color) -> Label:
	var l := UiTheme.make_label(text, 15, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = CARD_W - 4.0
	return l
