extends VBoxContainer

signal edit_requested(id: StringName, target: int)

var rows := UiTheme.vbox(4)
var scroll := ScrollContainer.new()


func _init() -> void:
	var title := UiTheme.label(Label.new(), 15)
	title.text = UiText.pick({"zh":"心愿 · 各项独立估算，不预留金币或仓位", "en":"Wishes · Separate estimates, no coins or space reserved"})
	add_child(title)
	scroll.custom_minimum_size.y = 94
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)


func show_plan(plan: Array) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	visible = not plan.is_empty()
	for entry: Dictionary in plan:
		var row := UiTheme.hbox(8)
		rows.add_child(row)
		var label := UiTheme.label(Label.new(), 16)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.text = describe(entry)
		row.add_child(label)
		var id := StringName(entry.id)
		var target := int(entry.target)
		row.add_child(UiTheme.make_button("−", _change.bind(id, target - 1)))
		row.get_child(-1).disabled = target <= 1
		var amount := UiTheme.label(Label.new(), 16)
		amount.text = UiText.pick({"zh":"目标 %d", "en":"Goal %d"}) % target
		row.add_child(amount)
		row.add_child(UiTheme.make_button("+", _change.bind(id, target + 1)))
		row.get_child(-1).disabled = target >= Market.QTY_OPEN
		row.add_child(UiTheme.make_button(UiText.pick({"zh":"移除", "en":"Remove"}), _change.bind(id, 0)))


static func describe(e: Dictionary) -> String:
	var h: Dictionary = e.held
	var text := UiText.pick({"zh":"%s · 入库 %d · 待整理 %d", "en":"%s · Stored %d · Unsorted %d"}) % [e.title, h.stored, h.returning]
	if h.uncertain:
		return text + UiText.pick({"zh":" · 请核对物品归属", "en":" · Check ownership"})
	if h.pending > 0:
		return text + UiText.pick({"zh":" · 待领 %d，领取后再核算", "en":" · Claim %d before pricing"}) % h.pending
	if e.need == 0:
		return text + UiText.pick({"zh":" · 已备齐", "en":" · Complete"})
	text += UiText.pick({"zh":" · 还差 %d", "en":" · Need %d"}) % e.need
	var q: Dictionary = e.offer
	if q.stalls.is_empty():
		return text + UiText.pick({"zh":" · 暂无货", "en":" · Out of stock"})
	var names := PackedStringArray()
	for stall in q.stalls:
		names.append(Names.of(Market.stall(stall)))
	text += UiText.pick({"zh":" · %s · 单价 %d · 可买 %d 件，预计 %d 金币", "en":" · %s · %d each · Can buy %d for %d coins"}) % [", ".join(names), q.unit, q.qty, q.cost]
	if q.short:
		text += UiText.pick({"zh":" · 货量不足", "en":" · Limited stock"})
	if q.space:
		text += UiText.pick({"zh":" · 仓位不足", "en":" · No room for full order"})
	if q.funds:
		text += UiText.pick({"zh":" · 金币不足", "en":" · Insufficient coins"})
	return text


func _change(id: StringName, target: int) -> void:
	edit_requested.emit(id, target)
