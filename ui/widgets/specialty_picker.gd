## FACTION-01、FACTION-HIRE：出征页「阵营专精」那条展开的内容 —— 「不带」占第一格，声望够试用的各方一张，最底下写雇了几项、一共多少钱。
## 点一下雇，雇着的再点一下退。只管画和报：能不能雇、为什么，由出征页给（[signal picked]，空 id = 全退）
class_name SpecialtyPicker
extends VBoxContainer

signal picked(faction: StringName, pick: StringName)
## 【沿用上次】
signal again()

## 再宽，展开时就把上面的横条顶出屏（右下角还要让开两颗键）
const WIDTH := 1000.0
const GAP := 24
const KEY_H := 44.0
## 一行排得下时「不带」那颗收窄，宽度让给说明
const NONE_W := 150.0
## 「不带」加几方一行排得下时，说明各写在自己那张里
const COLUMNS := 4
## 多了就只摆名字，一行五格；说明写在底下那一段，指着谁写谁，没指着写选中的
const COLUMNS_MANY := 5
## 底下那一段留两行的高，指来指去不跳
const DETAIL_H := 56.0
const BILL_H := 36.0

var _card_w := 0.0
var _detail: Label = null
var _rest := ""


## [param hired] = 雇着的几项 [{"faction", "pick"}]；[param why_of] = `func(faction, pick) -> String`：现在不能选的原因，空 = 能选；[param picks_of] = `func(faction) -> [要挑的那几样]`（空 = 问专精自己）
func show_choice(book: CommissionBook, hired: Array[Dictionary], why_of: Callable, hidden_of: Callable = Callable(), picks_of: Callable = Callable()) -> void:
	UiTheme.clear_children(self)
	add_theme_constant_override("separation", 12)
	var ids := Specialties.ids_of(hired)
	var shown: Array[FactionDef] = []
	for f in Specialties.factions():
		if Specialties.status(book, f) != Specialties.LOCKED and (ids.has(f.id) or not (hidden_of.is_valid() and bool(hidden_of.call(f.id)))):     # FACTION-02：这张图用不着的不列；雇着的留着，好让人退
			shown.append(f)
	var cards := GridContainer.new()
	var many := shown.size() >= COLUMNS
	cards.columns = COLUMNS_MANY if many else COLUMNS
	_card_w = floorf((WIDTH - GAP * (COLUMNS_MANY - 1)) / COLUMNS_MANY if many else (WIDTH - NONE_W - GAP * (COLUMNS - 1)) / (COLUMNS - 1))
	cards.add_theme_constant_override("h_separation", GAP)
	cards.add_theme_constant_override("v_separation", 20)
	add_child(cards)
	var none := _key(UiText.t("spec.none"), hired.is_empty(), func(): picked.emit(&"", &""))
	none.name = "Spec_none"
	none.size_flags_horizontal = Control.SIZE_FILL
	none.custom_minimum_size.x = _card_w if many else NONE_W
	none.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cards.add_child(none)
	_detail = null
	_rest = ""
	if many:
		_detail = _line(Specialties.text_of(Commissions.faction(ids[-1])) if not ids.is_empty() else "", UiTheme.INK_DEFAULT)
		_detail.name = "Detail"
		_detail.custom_minimum_size = Vector2(WIDTH, DETAIL_H)
		_rest = _detail.text
		add_child(_detail)
	for f in shown:
		cards.add_child(_card(f, Specialties.status(book, f), ids.has(f.id), StringName(hired[ids.find(f.id)]["pick"]) if ids.has(f.id) else &"", why_of, picks_of))
	add_child(_bill(book, ids, _may_again(book, why_of) if hired.is_empty() else false))
	for key: Button in cards.find_children("*", "Button", true, false):     # 摆进来以后才量得准皮的边
		_fit(key, none.custom_minimum_size.x if key == none else _card_w)


## 自上而下：名字、哪一方、说明；试用和要挑的几样靠底，同一行的几张对得齐
func _card(f: FactionDef, st: StringName, on: bool, pick: StringName, why_of: Callable, picks_of: Callable) -> Control:
	var col := UiTheme.vbox(6)
	col.name = "Spec_%s" % f.id
	col.custom_minimum_size.x = _card_w
	var eff := Specialties.effect_of(f.id)
	var used := st == Specialties.USED
	var picks: Array[StringName] = picks_of.call(f.id) if picks_of.is_valid() else eff.picks()
	var no_pick := ""
	if picks.is_empty():
		no_pick = String(why_of.call(f.id, &"")) if eff.asks_pick() else ""
		var key := _key(Specialties.name_of(f), on, func(): picked.emit(f.id, &""))
		key.name = "Key"
		key.size_flags_horizontal = Control.SIZE_FILL
		_gate(key, used, String(why_of.call(f.id, &"")), on)
		col.add_child(key)
	else:
		var title := UiTheme.make_label(Specialties.name_of(f), 18, UiTheme.INK_DEFAULT)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.custom_minimum_size.y = KEY_H
		TextFit.shrink_label(title, _card_w, UiTheme.sz(18), 12)
		col.add_child(title)
	var side := UiTheme.make_label(Names.of(f), 14, UiTheme.INK_SOFT_DEFAULT)
	TextFit.shrink_label(side, _card_w, UiTheme.sz(14), 12)
	col.add_child(side)
	if _detail == null:
		var text := _line(Specialties.text_of(f), UiTheme.INK_DEFAULT)
		text.size_flags_vertical = Control.SIZE_EXPAND_FILL     # 下面的靠底
		text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		col.add_child(text)
	if no_pick != "":
		col.add_child(_line(no_pick, UiTheme.INK_WARN_DEFAULT))     # GUILD-01：这张图没有能挑的，原因直接写出来
	if st == Specialties.TRIAL:
		col.add_child(_line(UiText.t("spec.trial"), UiTheme.INK_WARN_DEFAULT))
	elif used:
		col.add_child(_line(UiText.t("spec.used") % Specialties.rep(f), UiTheme.INK_WARN_DEFAULT))
	if not picks.is_empty():
		var row := HFlowContainer.new()
		for p in picks:
			var key := _key(eff.pick_label(p), on and pick == p, func(): picked.emit(f.id, p))
			key.name = "Key_%s" % p
			_gate(key, used, String(why_of.call(f.id, p)), on and pick == p)
			row.add_child(key)
		col.add_child(row)
	if _detail != null:
		var told := _glue(Specialties.text_of(f))
		for key: Button in col.find_children("*", "Button", true, false):
			for sig: Signal in [key.mouse_entered, key.focus_entered]:
				sig.connect(_tell.bind(told))
			for sig: Signal in [key.mouse_exited, key.focus_exited]:
				sig.connect(_tell.bind(""))
	return col


## 底下一行：已雇几项、一共多少、再雇一项加多少；一项都没雇、上回雇过的，多一颗【沿用上次】
func _bill(book: CommissionBook, ids: Array[StringName], may_again: bool) -> Control:
	var row := HBoxContainer.new()
	row.name = "Bill"
	row.custom_minimum_size.y = BILL_H
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var cost := Specialties.quote(book, ids)
	row.add_child(UiTheme.make_label(UiText.t("spec.count") % [ids.size(), Specialties.MAX], 18, UiTheme.INK_DEFAULT))
	var total := CoinLabel.make(cost, 18, UiTheme.INK_DEFAULT)
	total.name = "Total"
	row.add_child(total)
	if ids.size() < Specialties.MAX:
		var gap := Control.new()
		gap.custom_minimum_size.x = GAP
		row.add_child(gap)
		row.add_child(UiTheme.make_label(UiText.t("spec.next"), 15, UiTheme.INK_SOFT_DEFAULT))
		var paid := Specialties.PRICES.find(cost)
		var more := CoinLabel.make(Specialties.PRICES[paid + 1] - cost, 15, UiTheme.INK_SOFT_DEFAULT)
		more.name = "Next"
		row.add_child(more)
	if may_again:
		var key := UiTheme.make_home_button(UiText.t("spec.again"), func(): again.emit(), false, Vector2(0, BILL_H), 16)
		key.name = "Again"
		row.add_child(key)
	return row


func _may_again(book: CommissionBook, why_of: Callable) -> bool:
	return book.last_hires.any(func(h: Dictionary) -> bool: return String(why_of.call(StringName(h["faction"]), StringName(h["pick"]))) == "")


## 空 = 写回选中的那项
func _tell(text: String) -> void:
	if is_instance_valid(_detail):
		_detail.text = text if text != "" else _rest


## 选着的照样能点（点了还是它）；别的做不成就灰着、悬停写原因
func _gate(key: Button, used: bool, why: String, on: bool) -> void:
	key.disabled = used or (why != "" and not on)
	key.tooltip_text = why


func _key(text: String, on: bool, handler: Callable) -> Button:
	var b := UiTheme.make_home_button(text, handler, on, Vector2(0, KEY_H), 18)
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	return b


## 英文名比中文长：缩到不超过 [param width]，不把整张卡撑宽
static func _fit(key: Button, width: float) -> void:
	var skin := key.get_theme_stylebox("normal")
	TextFit.shrink_button_to(key, width - (skin.get_minimum_size().x if skin != null else 0.0), 12)


func _line(text: String, color: Color) -> Label:
	var l := UiTheme.make_label(_glue(text), 15, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = _card_w
	return l


## 数字和后面的单位（「2 格」）之间换成不断行的空格
static func _glue(text: String) -> String:
	return RegEx.create_from_string("(\\d) ").sub(text, "$1\u00a0", true)
