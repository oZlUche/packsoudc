## P05-4：铁匠铺「词条刷新」页签砧位上的那块纸（[AffixRefresh]）。三种样子：
## - 没选件：一句「选一件带词条的装备」
## - 选了件：每条词条一行（加工位标出来，别的位锁住时灰键），点一行的【刷新】看报价：可能换成什么（概率、生效条件）、每次费用、现有余额、
##   首次锁位与留旧也收费的提示放在【付费刷新】/【取消】之前（同一块确认区，选位后滚进可视区）。未确认不抽取
## - 有待选：原词条 / 新词条并排（效果、来源、生效条件），已付多少、现有余额，【保留原词条】/【换用新词条】。关窗、切语言、退出都不代选
class_name RefreshBox
extends PanelContainer

## 做完一步（付了费、选好了、被拒）：给一句告示
signal said(text: String)

const FONT := 18
const SMALL := 16

var flow: GameFlow = null
var font: Font = null
## 选中的件（-1 = 没选）
var uid := -1
## 选中看报价的那一位（-1 = 没看）
var slot := -1
## FACTION-05：这次报价用不用【对照试验】
var twin := false
## LINE-01：这次报价用哪条词条线索（空 = 不用）
var clue := ""
## 正显示的报价指纹（[method AffixRefresh.plan]）
var quote := ""
var _body: VBoxContainer = null
## 选位后的确认区（费用、提示、付款键）
var _area: VBoxContainer = null
## 确认区还要跟着布局滚进可视区（换页 / 收起时清掉）
var _want_reveal := false
## 第几次选位（旧回调拿着旧号，对不上就不滚）
var _gen := 0
## 测试和界面按键查找用
var _buttons: Dictionary = {}


static func make(p_flow: GameFlow, p_font: Font) -> RefreshBox:
	var b := RefreshBox.new()
	b.flow = p_flow
	b.font = p_font
	b.name = "RefreshBox"
	UiTheme.panel_margins(b, UiTheme.PANEL_PARCHMENT, 30, 12, 30, 12)
	UiTheme.set_tone(b, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_child(scroll)
	scroll.get_v_scroll_bar().changed.connect(b._on_range_changed)
	b._body = UiTheme.vbox(6)
	b._body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(b._body)
	return b


## 换一件看（同一件再点收起）
func pick_item(p_uid: int) -> void:
	uid = -1 if uid == p_uid else p_uid
	slot = -1
	twin = false
	clue = ""
	quote = ""
	rebuild()


## 看第 [param i] 条的报价（预览不推进操作号、不抽取）
func pick_slot(i: int) -> void:
	slot = i
	twin = false
	clue = ""
	rebuild()


## 【对照试验】开 / 关：只换报价，不抽取
func set_twin(on: bool) -> void:
	twin = on
	clue = ""
	rebuild()


## 用哪条词条线索；再点一次不用
func set_clue(id: String) -> void:
	clue = "" if clue == id else id
	twin = false
	rebuild()


func cancel() -> void:
	slot = -1
	twin = false
	clue = ""
	quote = ""
	rebuild()


## 【付费刷新】：交给 [method GameFlow.refresh_affix]（带着玩家看到的报价）。返回空串 = 付了
func confirm() -> String:
	var why := flow.refresh_affix(uid, slot, quote, twin, clue)
	if why != "":
		said.emit(why)
	rebuild()
	return why


## 【保留原词条】/【换用新词条】
func choose(take_new: bool, alt := false) -> String:
	var op := int(flow.meta.process_pending.get("op", -1))
	var why := flow.choose_refresh(op, take_new, alt)
	said.emit(why if why != "" else UiText.t("refresh.took" if take_new else "refresh.kept"))
	if why == "":
		slot = -1
		twin = false
		clue = ""
		quote = ""
	rebuild()
	return why


func button(key: String) -> Button:
	return _buttons.get(key, null) as Button


func rebuild() -> void:
	if _body == null or flow == null:
		return
	UiTheme.clear_children(_body)
	_buttons.clear()
	_area = null
	_want_reveal = false
	_gen += 1
	var meta := flow.meta
	if not meta.process_pending.is_empty():
		_show_pending()
		return
	var inst := meta.warehouse.get_item(uid) if uid >= 0 else null
	if inst == null:
		uid = -1
		_line(UiText.t("refresh.pick_item"), FONT)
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
	var body := _body
	_body = left
	_line(Names.of_item(inst), FONT + 2)
	_item_view(inst, right)
	_body = body


func _item_view(inst: ItemInstance, right: VBoxContainer) -> void:
	var meta := flow.meta
	var why_item := AffixRefresh.item_why(meta, inst, flow.items)
	if why_item != "":
		_line(why_item, SMALL, UiTheme.INK_CRIMSON)
		return
	var data := ItemAffixes.of(inst)
	var rolls: Array = data["rolls"]
	var lock := AffixRefresh.lock_of(inst)
	_line(UiText.t("refresh.pick_slot"), SMALL)
	for i in rolls.size():
		var row := UiTheme.hbox(8)
		var roll: Dictionary = rolls[i]
		var text := AffixRefresh.line_text(inst.def, String(data.get("src", "")), String(roll.get("id", "")), int(roll.get("value", 0)))
		if i == lock:
			text += "  [%s]" % UiText.t("refresh.locked_mark")
		var l := _label(text, FONT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var idx := i
		var b := UiTheme.make_stone_button(UiText.t("refresh.slot_btn"), func(): pick_slot(idx))
		b.toggle_mode = true
		b.set_pressed_no_signal(i == slot)
		b.disabled = lock >= 0 and lock != i
		if b.disabled:
			b.tooltip_text = UiText.t("refresh.locked_other") % (lock + 1)
		_buttons["slot_%d" % i] = b
		row.add_child(b)
		_body.add_child(row)
	if slot < 0 or slot >= rolls.size():
		return
	_body = right
	var p := AffixRefresh.plan(meta, uid, slot, flow.items, ItemAffixes.rules(), twin, clue)
	quote = String(p["key"])
	# 确认区：费用、余额、（首次）锁位 / 留旧也收费的提示，然后才是【付费刷新】—— 先看到限制再看到付款键（QA-Refresh-Warn）
	var area := UiTheme.vbox(6)
	area.name = "ConfirmArea"
	_body.add_child(area)
	_body = area
	if TwinTrial.ready(meta) and AffixRefresh.drawable(p["cands"]) >= 2:     # FACTION-05：没有第二种结果就不摆
		var tw := UiTheme.make_stone_button(UiText.t("refresh.twin"), func(): set_twin(not twin))
		tw.toggle_mode = true
		tw.set_pressed_no_signal(twin)
		tw.tooltip_text = UiText.t("refresh.twin_tip")
		tw.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_buttons["twin"] = tw
		_body.add_child(tw)
	if AffixRefresh.drawable(p["cands"]) >= 2:
		for id in AffixClues.usable(meta, p["cands"]):     # LINE-01
			var known := AffixRefresh.line_text(inst.def, String(data.get("src", "")), id, int((p["values"] as Dictionary)[id]))
			var ck := UiTheme.make_stone_button(UiText.t("refresh.clue") % known, set_clue.bind(id))
			ck.toggle_mode = true
			ck.set_pressed_no_signal(clue == id)
			ck.tooltip_text = UiText.t("refresh.clue_tip") % AffixClues.left(meta, id)
			ck.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			_buttons["clue_" + id] = ck
			_body.add_child(ck)
	var f: Dictionary = p["fee"]
	if not f.is_empty():
		_line(UiText.t("refresh.fee") % [int(f["funds"]), int(f["dust"])], FONT)
	_line(UiText.t("refresh.balance") % [meta.funds, meta.dust], SMALL)
	if lock < 0:
		_line(UiText.t("refresh.warn"), SMALL, UiTheme.INK_WARN_DEFAULT)
	if String(p["why"]) != "":
		_line(String(p["why"]), SMALL, UiTheme.INK_CRIMSON)
	var keys := UiTheme.hbox(10)
	var ok := UiTheme.make_stone_button(UiText.t("refresh.confirm"), func(): confirm(), true)
	KeyWalk.risky(ok)
	ok.disabled = String(p["why"]) != ""
	_buttons["confirm"] = ok
	keys.add_child(ok)
	var no := UiTheme.make_stone_button(UiText.t("refresh.cancel"), func(): cancel())
	_buttons["cancel"] = no
	keys.add_child(no)
	_body.add_child(keys)
	var tail := Control.new()     # 底边留几像素：滚动值取整会少滚不到 1 像素，别让付款键底边被裁
	tail.custom_minimum_size = Vector2(0, 6)
	_body.add_child(tail)
	_body = right     # 候选列在确认区下面：八条新词缀后最多七条，列在上面会把付款键挤出视口（AFFIX-01，和补一条同一排法）
	var cands: Array = p["cands"]
	if not cands.is_empty():
		_line(UiText.t("refresh.cands"), SMALL)
		for id in cands:
			var pct := roundi(float((p["odds"] as Dictionary)[id]) * 100.0)
			_line("  " + UiText.t("refresh.chance") % [AffixRefresh.line_text(inst.def, String(data.get("src", "")), String(id), int((p["values"] as Dictionary)[id])), pct], SMALL)
			var need := AffixRefresh.need_text(String(id))
			if need != "":
				_line("    " + UiText.t("refresh.need") % need, SMALL, UiTheme.INK_WARN_DEFAULT)
	_area = area
	_want_reveal = true
	_gen += 1
	var gen := _gen
	area.resized.connect(func() -> void: _reveal_if(gen))     # 确认区排好尺寸
	keys.resized.connect(func() -> void: _reveal_if(gen))     # 付款键那一行排好位置
	_reveal_if.call_deferred(gen)


## 只响应本次选位：换页 / 取消 / 切语言 / 换件后 [member _gen] 变了，旧回调作废
func _reveal_if(gen: int) -> void:
	if gen == _gen and _want_reveal:
		reveal()


## 滚动范围（内容高 / 视口高）更新了：布局刚排完，按最终矩形再定位一次（QA-Refresh-Warn 复测：只在 call_deferred 里滚时
## 容器还没排完，滚动范围是旧的，滚了等于没滚）
func _on_range_changed() -> void:
	_reveal_if(_gen)


## 把确认区（提示 + 付款键）滚进可视区；选位后自动调（大字号下纸放不下时，提示不会落在视口外）
func reveal() -> void:
	if _area == null or not is_instance_valid(_area) or not _area.is_inside_tree():
		return
	scroll_box().ensure_control_visible(_area)


func scroll_box() -> ScrollContainer:
	return get_child(0) as ScrollContainer


func confirm_area() -> Control:
	return _area if _area != null and is_instance_valid(_area) else null


func _show_pending() -> void:
	var meta := flow.meta
	var pend := meta.process_pending
	var inst := AffixRefresh.pending_target(meta)
	var def := flow.items.get_def(StringName(String(pend.get("def", ""))))
	_line(Names.of_item(inst) if inst != null else (Names.of(def) if def != null else String(pend.get("def", ""))), FONT + 2)
	var why := AffixRefresh.pending_why(meta, flow.items)
	var src := String((pend.get("before", {}) as Dictionary).get("src", ""))
	var cols := UiTheme.hbox(16)
	var twins := pend.has(AffixRefresh.ALT)     # FACTION-05：原词条和两条新的并排，各自一颗键
	var shown := [["old", "refresh.old", "refresh.src_orig"], ["new", "refresh.new_a" if twins else "refresh.new", "refresh.src_process"]]
	if twins:
		shown.append([AffixRefresh.ALT, "refresh.new_b", "refresh.src_process"])
	for pair in shown:
		var col := UiTheme.vbox(4)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var roll: Dictionary = pend.get(String(pair[0]), {})
		col.add_child(_label(UiText.t(String(pair[1])), FONT))
		if def != null:
			col.add_child(_label(AffixRefresh.line_text(def, src, String(roll.get("id", "")), int(roll.get("value", 0))), FONT))
		col.add_child(_label(UiText.t(String(pair[2])), SMALL))
		var need := AffixRefresh.need_text(String(roll.get("id", "")))
		if need != "":
			col.add_child(_label(UiText.t("refresh.need") % need, SMALL, UiTheme.INK_WARN_DEFAULT))
		cols.add_child(col)
	_body.add_child(cols)
	var paid: Dictionary = pend.get("paid", {})
	_line(UiText.t("refresh.paid") % [int(paid.get("funds", 0)), int(paid.get("dust", 0))], SMALL)
	_line(UiText.t("refresh.balance") % [meta.funds, meta.dust], SMALL)
	if why != "":
		_line(why, SMALL, UiTheme.INK_CRIMSON)
	var keys := UiTheme.hbox(10)
	var keep := UiTheme.make_stone_button(UiText.t("refresh.keep"), func(): choose(false))
	_buttons["keep"] = keep
	keys.add_child(keep)
	var take := UiTheme.make_stone_button(UiText.t("refresh.take_a" if twins else "refresh.take"), func(): choose(true), true)
	take.disabled = why != ""
	_buttons["take"] = take
	keys.add_child(take)
	if twins:
		var other := UiTheme.make_stone_button(UiText.t("refresh.take_b"), func(): choose(true, true), true)
		other.disabled = why != ""
		_buttons["take_b"] = other
		keys.add_child(other)
	_body.add_child(keys)


func _line(text: String, p_size: int, color: Color = UiTheme.INK) -> Label:
	var l := _label(text, p_size, color)
	_body.add_child(l)
	return l


func _label(text: String, p_size: int, color: Color = UiTheme.INK) -> Label:
	var l := UiTheme.make_label(text, p_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
