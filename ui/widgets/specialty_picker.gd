## FACTION-01：出征页「阵营专精」那条展开的内容 —— 「不带」自己一行，声望够试用的各方一张。点一下就选上，回来随时换。
## 只管画和报：能不能选、为什么，由出征页给（[signal picked]，空 id = 不带）
class_name SpecialtyPicker
extends VBoxContainer

signal picked(faction: StringName, pick: StringName)

const CARD_W := 330.0
const TEXT_W := 326.0
## 要挑的超过这么多就折行
const ROW := 3


## [param why_of] = `func(faction, pick) -> String`：现在不能选的原因，空 = 能选；[param picks_of] = `func(faction) -> [要挑的那几样]`（空 = 问专精自己）
func show_choice(book: CommissionBook, faction: StringName, pick: StringName, why_of: Callable, hidden_of: Callable = Callable(), picks_of: Callable = Callable()) -> void:
	UiTheme.clear_children(self)
	add_theme_constant_override("separation", 14)
	var none := _key(UiText.t("spec.none"), faction == &"", func(): picked.emit(&"", &""))
	none.name = "Spec_none"
	none.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(none)
	var cards := HFlowContainer.new()
	cards.add_theme_constant_override("h_separation", 12)
	cards.add_theme_constant_override("v_separation", 16)
	add_child(cards)
	for f in Specialties.factions():
		var st := Specialties.status(book, f)
		if st != Specialties.LOCKED and not (hidden_of.is_valid() and bool(hidden_of.call(f.id))):     # FACTION-02：这张图用不着的不列
			cards.add_child(_card(f, st, faction == f.id, pick, why_of, picks_of))


func _card(f: FactionDef, st: StringName, on: bool, pick: StringName, why_of: Callable, picks_of: Callable) -> Control:
	var col := UiTheme.vbox(6)
	col.name = "Spec_%s" % f.id
	col.custom_minimum_size.x = CARD_W
	var eff := Specialties.effect_of(f.id)
	var used := st == Specialties.USED
	var picks: Array[StringName] = picks_of.call(f.id) if picks_of.is_valid() else eff.picks()
	var no_pick := ""
	if picks.is_empty():
		no_pick = String(why_of.call(f.id, &"")) if eff.asks_pick() else ""
		var key := _key(Specialties.name_of(f), on, func(): picked.emit(f.id, &""))
		key.name = "Key"
		_gate(key, used, String(why_of.call(f.id, &"")), on)
		col.add_child(key)
	else:
		col.add_child(UiTheme.make_label(Specialties.name_of(f), 20, UiTheme.INK_DEFAULT))
		var row: Container = UiTheme.hbox(6)
		if picks.size() > ROW:
			row = HFlowContainer.new()
		for p in picks:
			var key := _key(eff.pick_label(p), on and pick == p, func(): picked.emit(f.id, p))
			key.name = "Key_%s" % p
			_gate(key, used, String(why_of.call(f.id, p)), on and pick == p)
			row.add_child(key)
		col.add_child(row)
	col.add_child(UiTheme.make_label(Names.of(f), 14, UiTheme.INK_SOFT_DEFAULT))
	col.add_child(_line(Specialties.text_of(f), UiTheme.INK_DEFAULT))
	if no_pick != "":
		col.add_child(_line(no_pick, UiTheme.INK_WARN_DEFAULT))     # GUILD-01：这张图没有能挑的，原因直接写出来
	if st == Specialties.TRIAL:
		col.add_child(_line(UiText.t("spec.trial"), UiTheme.INK_WARN_DEFAULT))
	elif used:
		col.add_child(_line(UiText.t("spec.used") % Specialties.rep(f), UiTheme.INK_WARN_DEFAULT))
	return col


## 选着的照样能点（点了还是它）；别的做不成就灰着、悬停写原因
func _gate(key: Button, used: bool, why: String, on: bool) -> void:
	key.disabled = used or (why != "" and not on)
	key.tooltip_text = why


func _key(text: String, on: bool, handler: Callable) -> Button:
	var b := UiTheme.make_home_button(text, handler, on, Vector2(0, 40), 18)
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	return b


func _line(text: String, color: Color) -> Label:
	var l := UiTheme.make_label(text, 15, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = TEXT_W
	return l
