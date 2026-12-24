## P05-6：铁匠铺「词条转移」页签砧位上的那块纸（[AffixTransfer]）。一步一步：
## 1. 没选件：「先选要保留的装备」（格子区点一件）
## 2. 选了保留件：左栏每条一颗【选这一位】（已锁位只亮那一位）；选好后右栏列能配对的来源（名字 + 仓库位置区分同名），每条一颗【转这条】
## 3. 选了来源那条：右栏预览「第 n 条：旧 → 新」、生效条件，标明保留 / 整件消耗，【查看消耗】/【取消】
## 4. 查看消耗：确认区写两件身份、锁位、随整件消失的其他词条和附魔、放弃的回收额、费用与付后余额、「…将永久消失…无法撤销」，
##    默认焦点在【取消】（回到预览），最终键写「消耗…并转移」
## 未确认什么都不动；改选目标或来源清掉旧确认
class_name TransferBox
extends PanelContainer

## 做完一步（转了、被拒）：给一句告示
signal said(text: String)

const FONT := 18
const SMALL := 16

var flow: GameFlow = null
var font: Font = null
## 保留件（-1 = 没选）
var uid := -1
## 保留件要换掉的那一位（-1 = 没选）
var slot := -1
## 来源件与那一条（-1 = 没选）
var source := -1
var source_slot := -1
## 正在看消耗（最终确认区）
var reviewing := false
## 正显示的报价指纹
var quote := ""
## 刚转完的一句
var done := ""
var _body: VBoxContainer = null
var _area: VBoxContainer = null
## 预览 / 最终确认那一行键（排版或滚动范围一变就把它滚进可视区）
var _keys_row: Control = null
## 键下面那块垫子（滚动时连它一起露出来）
var _keys_pad: Control = null
## QA-Transfer-Preview（Codex 采用 A）：进预览 / 最终确认时只定位一次 —— 上次自动滚到哪（-1 = 这一页还没滚过）；
## 玩家自己滚过（往上看完整变化）就不再抢回，换一页（[method rebuild]）才重来
var _auto_scroll := -1
var _player_scrolled := false
var _setting := false
## QA-Transfer-Preview（取消返回焦点）：刚从最终确认退回预览（取消或确认失败）—— 重建后把焦点放回「查看消耗」
var _back_from_review := false
## 这一次重建是不是那种退回（[method rebuild] 开头从上一项取出并清掉，别的重建不会误抢焦点）
var _focus_review_now := false
## 最终确认时默认拿焦点的键（空 = 没指定）
var focus_key := ""
var _buttons: Dictionary = {}


static func make(p_flow: GameFlow, p_font: Font) -> TransferBox:
	var b := TransferBox.new()
	b.flow = p_flow
	b.font = p_font
	b.name = "TransferBox"
	UiTheme.panel_margins(b, UiTheme.PANEL_PARCHMENT, 30, 12, 30, 12)
	UiTheme.set_tone(b, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_child(scroll)
	b._body = UiTheme.vbox(6)
	b._body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(b._body)
	scroll.get_v_scroll_bar().changed.connect(b._reveal_keys)
	b._body.resized.connect(b._reveal_keys)
	scroll.get_v_scroll_bar().value_changed.connect(b._on_scrolled)
	return b


## 换保留件（同一件再点收起）
func pick_item(p_uid: int) -> void:
	uid = -1 if uid == p_uid else p_uid
	slot = -1
	done = ""
	_clear_source()
	rebuild()


## 选保留件要换掉的那一位
func pick_slot(i: int) -> void:
	slot = i
	_clear_source()
	rebuild()


## 选来源件的那一条
func pick_source(p_uid: int, i: int) -> void:
	source = p_uid
	source_slot = i
	reviewing = false
	rebuild()


## 【查看消耗】
func review() -> void:
	reviewing = true
	rebuild()


## 【取消】：看消耗时回到预览；预览时放下来源
func cancel() -> void:
	if reviewing:
		reviewing = false
		_back_from_review = true
	else:
		_clear_source()
	rebuild()


## 最终键：交给 [method GameFlow.transfer_affix]（带着玩家看到的报价）。返回空串 = 转了
func confirm() -> String:
	var target := flow.meta.warehouse.get_item(uid)
	var got := flow.transfer_affix(uid, slot, source, source_slot, quote)
	var why := String(got["why"])
	if why == "":
		var neu: Dictionary = got["new"]
		done = UiText.t("transfer.done") % [Names.of_item(target), slot + 1, _roll_text(target, String(neu["id"]), int(neu["value"]))]
		said.emit(done)
		_clear_source()
	else:
		said.emit(why)
		reviewing = false
		_back_from_review = true
	rebuild()
	return why


func _clear_source() -> void:
	source = -1
	source_slot = -1
	reviewing = false
	quote = ""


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
	_keys_row = null
	_keys_pad = null
	_auto_scroll = -1
	_player_scrolled = false
	focus_key = ""
	_focus_review_now = _back_from_review
	_back_from_review = false
	(get_child(0) as ScrollContainer).scroll_vertical = 0     # 预览 / 确认区都在右栏最上，从顶上看
	var target := flow.meta.warehouse.get_item(uid) if uid >= 0 else null
	if target == null:
		uid = -1
		_line(_body, UiText.t("transfer.pick_item"), FONT)
		return
	if source >= 0 and flow.meta.warehouse.get_item(source) == null:
		_clear_source()
	if reviewing:     # 看消耗：整块纸只放确认区（一栏全宽，少折行），选位那栏先收起
		_line(_body, "%s  [%s]" % [Names.of_item(target), UiText.t("transfer.keep")], FONT + 2)
		_preview(_body, target)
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
	_left(left, target)
	if slot < 0:
		return
	if source < 0:
		_sources(right, target)
	else:
		_preview(right, target)


func _left(col: VBoxContainer, target: ItemInstance) -> void:
	_line(col, "%s  [%s]" % [Names.of_item(target), UiText.t("transfer.keep")], FONT + 2)
	if done != "":
		_line(col, done, FONT)
	var why := AffixTransfer.item_why(flow.meta, target)
	if why == "" and not flow.meta.process_pending.is_empty():
		why = UiText.t("fill.pending")
	if why != "":
		_line(col, why, SMALL, UiTheme.INK_CRIMSON)
		return
	var data := ItemAffixes.of(target)
	var rolls: Array = data["rolls"]
	var lock := AffixRefresh.lock_of(target)
	_line(col, UiText.t("transfer.pick_slot"), SMALL)
	for i in rolls.size():
		var row := UiTheme.hbox(8)
		var roll: Dictionary = rolls[i]
		var text := _roll_text(target, String(roll.get("id", "")), int(roll.get("value", 0)))
		if i == lock:
			text += "  [%s]" % UiText.t("refresh.locked_mark")
		var l := _label(text, FONT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var idx := i
		var b := UiTheme.make_stone_button(UiText.t("transfer.slot_btn"), func(): pick_slot(idx))
		b.toggle_mode = true
		b.set_pressed_no_signal(i == slot)
		b.disabled = lock >= 0 and lock != i
		if b.disabled:
			b.tooltip_text = UiText.t("refresh.locked_other") % (lock + 1)
		_buttons["slot_%d" % i] = b
		row.add_child(b)
		col.add_child(row)


## 右栏：能配对的来源（同名的靠仓库位置区分），每条一颗【转这条】；这一位转不了的那条压灰、悬浮窗写原因
func _sources(col: VBoxContainer, target: ItemInstance) -> void:
	_line(col, UiText.t("transfer.pick_source"), SMALL)
	var any := false
	var list: Array = flow.meta.warehouse.items().duplicate()
	list.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	for raw in list:
		var inst := raw as ItemInstance
		if inst == target or AffixTransfer.pair_why(flow.meta, target, inst) != "":
			continue
		any = true
		_line(col, "%s  [%s]" % [Names.of_item(inst), UiText.t("transfer.eaten")], FONT)
		_line(col, "  " + where_of(inst), SMALL)
		var rolls: Array = ItemAffixes.of(inst)["rolls"]
		for i in rolls.size():
			var roll: Dictionary = rolls[i]
			var row := UiTheme.hbox(8)
			var l := _label("  " + _roll_text(inst, String(roll.get("id", "")), int(roll.get("value", 0))), FONT)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			var p := AffixTransfer.plan(flow.meta, uid, slot, inst.uid, i, flow.items)
			var why := String(p["why"])
			var shortage := why == UiText.t("refresh.no_funds") or why == UiText.t("refresh.no_dust")     # 钱尘不够照样能看预览
			var u := inst.uid
			var idx := i
			var b := UiTheme.make_stone_button(UiText.t("transfer.take_btn"), func(): pick_source(u, idx))
			b.disabled = why != "" and not shortage
			if why != "":
				b.tooltip_text = why
			_buttons["take_%d_%d" % [inst.uid, i]] = b
			row.add_child(b)
			col.add_child(row)
	if not any:
		_line(col, UiText.t("transfer.no_source"), SMALL, UiTheme.INK_CRIMSON)


func _preview(col: VBoxContainer, target: ItemInstance) -> void:
	var src := flow.meta.warehouse.get_item(source)
	var p := AffixTransfer.plan(flow.meta, uid, slot, source, source_slot, flow.items)
	quote = String(p["key"])
	var why := String(p["why"])
	var area := UiTheme.vbox(6)
	area.name = "ConfirmArea"
	col.add_child(area)
	_area = area
	var old: Dictionary = p["old"]
	var neu: Dictionary = p["new"]
	var old_t := _roll_text(target, String(old.get("id", "")), int(old.get("value", 0)))
	var new_t := _roll_text(target, String(neu.get("id", "")), int(neu.get("value", 0)))
	_line(area, UiText.t("transfer.preview") % [slot + 1, old_t, new_t], FONT)
	var need := AffixRefresh.need_text(String(neu.get("id", "")))
	if need != "":
		_line(area, UiText.t("refresh.need") % need, SMALL, UiTheme.INK_WARN_DEFAULT)
	if not reviewing:
		_who_line(area, target, src)
	if why != "":
		_line(area, why, SMALL, UiTheme.INK_CRIMSON)
	if reviewing:
		_review_lines(area, target, src, p)
	var keys := UiTheme.hbox(10)
	var no := UiTheme.make_stone_button(UiText.t("refresh.cancel"), func(): cancel())
	_buttons["cancel"] = no
	if reviewing:
		keys.add_child(no)
		var ok := UiTheme.make_stone_button(UiText.t("transfer.confirm") % Names.of_item(src), func(): confirm(), true)
		KeyWalk.risky(ok)
		ok.disabled = why != ""
		_buttons["confirm"] = ok
		keys.add_child(ok)
		focus_key = "cancel"
		_focus.call_deferred(no)     # 默认焦点在取消
	else:
		var look := UiTheme.make_stone_button(UiText.t("transfer.view_cost"), func(): review(), true)
		look.disabled = why != ""
		_buttons["review"] = look
		keys.add_child(look)
		keys.add_child(no)
		if _focus_review_now:     # 从最终确认退回：焦点回到「查看消耗」（按不了就放在取消），键盘不会掉到侧栏
			focus_key = "cancel" if look.disabled else "review"
			_focus.call_deferred(no if look.disabled else look)
	area.add_child(keys)
	_keys_row = keys     # QA-Transfer-Preview：预览和最终确认一样，排版稳了把键滚进可视区
	var pad := Control.new()     # 键下垫几像素：滚动按整像素摆，视口高带小数会把最底那 1 像素切掉
	pad.custom_minimum_size = Vector2(0, 6)
	area.add_child(pad)
	_keys_pad = pad


## 最终确认区：锁位、随整件消失的、放弃的回收额、费用与付后余额、不可撤销提示
func _review_lines(area: VBoxContainer, target: ItemInstance, src: ItemInstance, p: Dictionary) -> void:
	if int(p["lock"]) < 0:
		_line(area, UiText.t("transfer.lock_note") % (slot + 1), SMALL)
	var loss: Dictionary = p["loss"]
	var lost: Array[String] = []
	for raw in loss.get("rolls", []):
		lost.append(_roll_text(src, String((raw as Dictionary).get("id", "")), int((raw as Dictionary).get("value", 0))))
	if not lost.is_empty():
		_line(area, UiText.t("transfer.lose_rolls") % ("、" if UiText.lang == "zh" else ", ").join(lost), SMALL)
	if bool(loss.get("enchant", false)):
		_line(area, UiText.t("transfer.lose_enchant"), SMALL)
	_line(area, UiText.t("transfer.lose_back") % [int(loss.get("funds", 0)), int(loss.get("dust", 0))], SMALL)
	var f: Dictionary = p["fee"]
	if not f.is_empty():
		_line(area, UiText.t("transfer.fee") % [int(f["funds"]), int(f["dust"]), flow.meta.funds - int(f["funds"]), flow.meta.dust - int(f["dust"])], FONT)
	var old: Dictionary = p["old"]
	var neu: Dictionary = p["new"]
	_line(area, UiText.t("transfer.warn") % [Names.of_item(src), Names.of_item(target), slot + 1,
		_roll_text(target, String(old.get("id", "")), int(old.get("value", 0))), _roll_text(target, String(neu.get("id", "")), int(neu.get("value", 0)))],
		SMALL, UiTheme.INK_WARN_DEFAULT)
	_who_line(area, target, src)     # QA-Transfer-Confirm：紧挨最终键，滚到键时一起在可视区


## 保留件与消耗件各写名称和仓库位置（同名同条的两件靠位置区分）
func _who_line(area: VBoxContainer, target: ItemInstance, src: ItemInstance) -> void:
	_line(area, UiText.t("transfer.who") % [Names.of_item(target), where_of(target), Names.of_item(src), where_of(src)], SMALL)


## 一件在仓库里的位置文字（第几页、坐标从 1 数）
func where_of(inst: ItemInstance) -> String:
	if inst == null:
		return ""
	return UiText.t("transfer.where") % [flow.meta.warehouse.page_of(inst.uid) + 1, inst.origin.x + 1, inst.origin.y + 1]


## 预览 / 最终确认：键（连同下面的垫子）滚进可视区；来源、费用、提示在键的上方紧挨着，一起露出来。
## 放得下就不动（停在顶上）。预览时键在右栏，左栏可能更高，所以按键的实际位置滚，不直接滚到底
func _reveal_keys() -> void:
	if _keys_row == null or not is_instance_valid(_keys_row) or not _keys_row.is_inside_tree():
		return
	var last: Control = _keys_pad if _keys_pad != null and is_instance_valid(_keys_pad) and _keys_pad.is_inside_tree() else _keys_row
	var box := scroll_box()
	var bar := box.get_v_scroll_bar()
	var bottom := last.get_global_rect().end.y - _body.get_global_rect().position.y     # 内容里的位置，和现在滚到哪无关
	var top := int(ceil(bar.max_value - bar.page))
	if _player_scrolled:
		return     # 玩家自己滚过：不抢回
	_auto_scroll = clampi(int(ceil(bottom - bar.page)), 0, maxi(top, 0))
	_setting = true
	box.scroll_vertical = _auto_scroll
	_setting = false


## 滚动位置变了：不是自己设的、也不是排版收缩把位置夹到底的，就是玩家滚的
func _on_scrolled(v: float) -> void:
	if _setting or _keys_row == null:
		return
	var bar := scroll_box().get_v_scroll_bar()
	if int(round(v)) != clampi(maxi(_auto_scroll, 0), 0, maxi(int(ceil(bar.max_value - bar.page)), 0)):
		_player_scrolled = true


func scroll_box() -> ScrollContainer:
	return get_child(0) as ScrollContainer


func _focus(b: Button) -> void:
	if is_instance_valid(b) and b.is_visible_in_tree():
		b.grab_focus()


func _roll_text(inst: ItemInstance, id: String, value: int) -> String:
	return AffixRefresh.line_text(inst.def, String(ItemAffixes.of(inst).get("src", "")), id, value)


func _line(parent: Control, text: String, p_size: int, color: Color = UiTheme.INK) -> Label:
	var l := _label(text, p_size, color)
	parent.add_child(l)
	return l


func _label(text: String, p_size: int, color: Color = UiTheme.INK) -> Label:
	var l := UiTheme.make_label(text, p_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
