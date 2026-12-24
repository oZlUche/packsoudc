## P05-5：铁匠铺「补一条」页签砧位上的那块纸（[AffixFill]）。两种样子：
## - 没选件：一句「选一件装备补一条词条」
## - 选了件：左栏现有词条（加工位、补槽来的标出来）和「词条 n / 容量」；右栏先是确认区 —— 每条费用、现有余额、
##   「随机追加一条，直接生效，不能重选」，然后【付费补一条】/【取消】（放在最上面，大字号也不用滚就看得到）；再往下是可能补上的结果（概率、生效条件）。
##   不能补的写原因、付款键灰着。付了直接写上，下面一句「补上了：…」
## 未确认不抽取；取消、关窗、切语言什么都不动
class_name FillBox
extends PanelContainer

## 做完一步（补上了、被拒）：给一句告示
signal said(text: String)

const FONT := 18
const SMALL := 16

var flow: GameFlow = null
var font: Font = null
## 选中的件（-1 = 没选）
var uid := -1
## 正显示的报价指纹（[method AffixFill.plan]）
var quote := ""
## 刚补上的那一条的文字（换件清掉）
var added := ""
var _body: VBoxContainer = null
## 确认区（费用、余额、提示、付款键）
var _area: VBoxContainer = null
var _buttons: Dictionary = {}


static func make(p_flow: GameFlow, p_font: Font) -> FillBox:
	var b := FillBox.new()
	b.flow = p_flow
	b.font = p_font
	b.name = "FillBox"
	UiTheme.panel_margins(b, UiTheme.PANEL_PARCHMENT, 30, 12, 30, 12)
	UiTheme.set_tone(b, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_child(scroll)
	b._body = UiTheme.vbox(6)
	b._body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(b._body)
	return b


## 换一件看（同一件再点收起）
func pick_item(p_uid: int) -> void:
	uid = -1 if uid == p_uid else p_uid
	quote = ""
	added = ""
	rebuild()


## 【取消】：收起这件，什么都不动
func cancel() -> void:
	uid = -1
	quote = ""
	added = ""
	rebuild()


## 【付费补一条】：交给 [method GameFlow.fill_affix]（带着玩家看到的报价）。返回空串 = 补上了
func confirm() -> String:
	var inst := flow.meta.warehouse.get_item(uid)
	var src := AffixFill.src_of(inst) if inst != null else ""
	var got := flow.fill_affix(uid, quote)
	var why := String(got["why"])
	if why == "":
		var roll: Dictionary = got["roll"]
		added = UiText.t("fill.added") % AffixRefresh.line_text(inst.def, src, String(roll["id"]), int(roll["value"]))
		said.emit(added)
	else:
		said.emit(why)
	rebuild()
	return why


func button(key: String) -> Button:
	return _buttons.get(key, null) as Button


func confirm_area() -> Control:
	return _area if _area != null and is_instance_valid(_area) else null


func rebuild() -> void:
	if _body == null or flow == null:
		return
	UiTheme.clear_children(_body)
	_buttons.clear()
	_area = null
	(get_child(0) as ScrollContainer).scroll_vertical = 0     # 换件、付完都从顶上看：确认区在右栏最上面，不靠滚动露出来
	var inst := flow.meta.warehouse.get_item(uid) if uid >= 0 else null
	if inst == null:
		uid = -1
		_line(_body, UiText.t("fill.pick_item"), FONT)
		return
	var cols := UiTheme.hbox(24)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(cols)
	var left := UiTheme.vbox(6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left)
	var right := UiTheme.vbox(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	var p := AffixFill.plan(flow.meta, uid, flow.items)
	quote = String(p["key"])
	_left(left, inst, p)
	_right(right, inst, p)


func _left(col: VBoxContainer, inst: ItemInstance, p: Dictionary) -> void:
	_line(col, Names.of_item(inst), FONT + 2)
	var data := ItemAffixes.of(inst)
	var rolls: Array = data.get("rolls", [])
	var cap := ItemAffixes.process_cap(inst.def)
	_line(col, UiText.t("fill.slots") % [rolls.size(), cap], SMALL)
	if rolls.is_empty():
		_line(col, UiText.t("fill.none"), SMALL)
	var lock := AffixRefresh.lock_of(inst)
	var src := AffixFill.src_of(inst)
	for i in rolls.size():
		var roll: Dictionary = rolls[i]
		var text := AffixRefresh.line_text(inst.def, src, String(roll.get("id", "")), int(roll.get("value", 0)))
		if i == lock:
			text += "  [%s]" % UiText.t("refresh.locked_mark")
		if String(roll.get("src", "")) == AffixRefresh.ROLL_SRC:
			text += UiText.t("fill.src_process")
		_line(col, text, FONT)
	if added != "":
		_line(col, added, FONT)
	if String(p["why"]) != "":
		_line(col, String(p["why"]), SMALL, UiTheme.INK_CRIMSON)


func _right(col: VBoxContainer, inst: ItemInstance, p: Dictionary) -> void:
	var meta := flow.meta
	var area := UiTheme.vbox(6)
	area.name = "ConfirmArea"
	col.add_child(area)
	var f: Dictionary = p["fee"]
	if not f.is_empty():
		_line(area, UiText.t("fill.fee") % [int(f["funds"]), int(f["dust"])], FONT)
	_line(area, UiText.t("refresh.balance") % [meta.funds, meta.dust], SMALL)
	_line(area, UiText.t("fill.warn"), SMALL, UiTheme.INK_WARN_DEFAULT)
	var keys := UiTheme.hbox(10)
	var ok := UiTheme.make_stone_button(UiText.t("fill.confirm"), func(): confirm(), true)
	KeyWalk.risky(ok)
	ok.disabled = String(p["why"]) != ""
	_buttons["confirm"] = ok
	keys.add_child(ok)
	var no := UiTheme.make_stone_button(UiText.t("refresh.cancel"), func(): cancel())
	_buttons["cancel"] = no
	keys.add_child(no)
	area.add_child(keys)
	_area = area
	var cands: Array = p["cands"]
	if cands.is_empty():
		return
	var src := String(p["src"])
	_line(col, UiText.t("fill.cands"), SMALL)
	for id in cands:
		var pct := roundi(float((p["odds"] as Dictionary)[id]) * 100.0)
		_line(col, "  " + UiText.t("refresh.chance") % [AffixRefresh.line_text(inst.def, src, String(id), int((p["values"] as Dictionary)[id])), pct], SMALL)
		var need := AffixRefresh.need_text(String(id))
		if need != "":
			_line(col, "    " + UiText.t("refresh.need") % need, SMALL, UiTheme.INK_WARN_DEFAULT)


func _line(parent: Control, text: String, p_size: int, color: Color = UiTheme.INK) -> Label:
	var l := UiTheme.make_label(text, p_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l
