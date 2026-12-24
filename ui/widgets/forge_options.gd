## 铁匠铺底栏上那一排开关：标准制作的做法（补缺 / 尘制 / 真料 / 混料）、【拼单】【现炼】【并排】【备料】【抵】，和一句报价说明。
## 用得上的才露，一颗都没有整排不占地方；按了做什么由 [SmithyPanel] 定
class_name ForgeOptions
extends HFlowContainer

## P05-3 标准制作：选做法 —— 补缺（空串）/ 尘制 / 真料 / 混料
signal mode_picked(mode: String)
## FACTION-03：点了【拼单】
signal share_toggled(on: bool)
## TECH-TREE-03：点了【现炼】/【并排】
signal smelt_toggled(on: bool)
signal compare_toggled(on: bool)
## TECH-LAB-01：点了【备料】/ 某一样的【抵】
signal prep_toggled(on: bool)
signal swap_toggled(key: String, on: bool)

const KEY := Vector2(64, 34)
const FONT := 15

## 现炼那几块要的钱、拼单省的钱
var smelt_funds := 0
var cut := 0
var _modes: Dictionary = {}     # 做法 → Button
var _share: Button = null
var _smelt: Button = null
var _compare: Button = null
var _prep: Button = null
## 至多两颗：现在能抵的那几样
var _swaps: Array[Button] = []
var _notice: Label = null


func _init() -> void:
	name = "ForgeOptions"
	add_theme_constant_override("h_separation", 6)
	add_theme_constant_override("v_separation", 4)
	for m: String in [""] + StandardCraft.MODES:
		var b := _key("Mode_" + m, UiText.t("craft.mode_" + (m if m != "" else "patch")))
		b.pressed.connect(func() -> void: mode_picked.emit(m))
		_modes[m] = b
	_share = _key("ShareOrder")
	_share.toggled.connect(func(on: bool) -> void: share_toggled.emit(on))
	_smelt = _key("SmeltShort")
	_smelt.toggled.connect(func(on: bool) -> void: smelt_toggled.emit(on))
	_compare = _key("Compare", UiText.t("compare.key"))
	_compare.tooltip_text = UiText.t("compare.tip")
	_compare.toggled.connect(func(on: bool) -> void: compare_toggled.emit(on))
	_prep = _key("PrepList", UiText.t("prep.key"))
	_prep.toggled.connect(func(on: bool) -> void: prep_toggled.emit(on))
	for i in 2:
		var s := _key("Swap%d" % i)
		s.toggled.connect(func(on: bool) -> void: swap_toggled.emit(String(s.get_meta(&"line", "")), on))
		_swaps.append(s)
	_notice = UiTheme.make_label("", FONT, StoneKit.DIM)
	_notice.name = "CraftNotice"
	_notice.custom_minimum_size = Vector2(160, KEY.y)
	_notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice.clip_text = true     # 说明再长也不把底栏撑宽，放不下的收成省略号，悬停看全文
	_notice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_notice.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_notice)


func _key(p_name: String, text: String = "") -> Button:
	var b := UiTheme.make_stone_button(text, func(): pass, false, KEY, FONT)
	b.name = p_name
	b.toggle_mode = true
	b.visible = false
	add_child(b)
	return b


## 整排露不露：跟着里面有没有露着的
func settle() -> void:
	visible = get_children().any(func(c: Node) -> bool: return (c as Control).visible)


## [param p_cut] 金 = 0 用不上，不露
func show_share(p_cut: int, on: bool) -> void:
	cut = p_cut
	_share.visible = cut > 0
	_share.set_pressed_no_signal(on and cut > 0)
	_share.text = UiText.t("deal.share") % cut
	_share.tooltip_text = UiText.t("deal.share_tip") % cut


## [param q] 见 [method GameFlow.smelt_quote]，n = 0 不露；炼不成（缺银锭、钱不够）灰着写原因
func show_smelt(q: Dictionary, on: bool) -> void:
	var n := int(q.get("n", 0))
	smelt_funds = int(q.get("funds", 0))
	_smelt.visible = n > 0
	_smelt.disabled = String(q.get("smelt_why", "")) != ""
	_smelt.set_pressed_no_signal(on and n > 0 and not _smelt.disabled)
	_smelt.text = UiText.t("smelt.key") % [n, smelt_funds]
	_smelt.tooltip_text = UiText.t("smelt.tip") % [int(q.get("silver", 0)), smelt_funds]
	if _smelt.disabled:
		_smelt.tooltip_text += "\n" + String(q["smelt_why"])


func show_compare(shown: bool, on: bool) -> void:
	_compare.visible = shown
	_compare.set_pressed_no_signal(on)


## [param on] = 正给这一张留着；[param note] = 还差什么（没有别的说明时写在这排末尾）
func show_prep(shown: bool, on: bool = false, tip: String = "", note: String = "") -> void:
	_prep.visible = shown
	_prep.set_pressed_no_signal(on)
	_prep.tooltip_text = tip
	if on and note != "" and not _notice.visible:
		_say(note)


## [param rows] 见 [method CraftSwap.options]，多带 name、tip；[param on] = 开着的几样
func show_swaps(rows: Array[Dictionary], on: Array[String]) -> void:
	for i in _swaps.size():
		var b := _swaps[i]
		b.visible = i < rows.size()
		if not b.visible:
			continue
		var r := rows[i]
		b.set_meta(&"line", r["key"])
		b.text = UiText.t("swap.key") % r["name"]
		b.tooltip_text = r["tip"] + ("\n" + String(r["why"]) if String(r["why"]) != "" else "")
		b.disabled = String(r["why"]) != ""
		b.set_pressed_no_signal(on.has(String(r["key"])))


## [param listed] 假 = 这张不在标准制作清单里，做法不露；[param mode] = 现在选的做法（空 = 补缺）
func show_standard(listed: bool, mode: String = "", notice: String = "") -> void:
	for m in _modes:
		(_modes[m] as Button).visible = listed
		(_modes[m] as Button).set_pressed_no_signal(m == mode)
	_say(notice if listed and mode != "" else "")


func _say(text: String) -> void:
	_notice.visible = text != ""
	_notice.text = text
	_notice.tooltip_text = text


func mode_key(mode: String) -> Button:
	return _modes.get(mode, null)


func notice_label() -> Label:
	return _notice


func smelt_key() -> Button:
	return _smelt


func prep_key() -> Button:
	return _prep


func compare_key() -> Button:
	return _compare


func share_key() -> Button:
	return _share


func swap_keys() -> Array[Button]:
	return _swaps.filter(func(b: Button) -> bool: return b.visible)
