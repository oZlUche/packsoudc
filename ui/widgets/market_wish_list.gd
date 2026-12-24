extends VBoxContainer

signal edit_requested(id: StringName, target: int)
signal plot_requested(plot: int)
signal locate_requested(stall_id: StringName, id: StringName, slot: int, market_seed: int)

var rows := UiTheme.vbox(4)
var scroll := ScrollContainer.new()
var summary: WishBatchSummary = null


func _init() -> void:
	var title := UiTheme.label(Label.new(), 15)
	title.text = UiText.pick({"zh":"心愿 · 各项独立估算，不预留金币或仓位", "en":"Wishes · Separate estimates, no coins or space reserved"})
	add_child(title)
	summary = WishBatchSummary.new()
	summary.locate_requested.connect(_relay_locate)
	var content := UiTheme.vbox(4)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(summary)
	scroll.custom_minimum_size.y = 94
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(rows)
	scroll.add_child(content)


func show_plan(plan: Array, batch: Dictionary = {}) -> void:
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
		var plots: Array = entry.get("plots", []) as Array
		var first_plot: int = -1
		for raw: Variant in plots:
			var source: Dictionary = raw as Dictionary
			var plot: int = int(source.get("plot", -1))
			if plot >= 0 and first_plot < 0:
				first_plot = plot
		if first_plot >= 0:
			label.mouse_filter = Control.MOUSE_FILTER_STOP
			label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			label.tooltip_text = UiText.pick({"zh":"查看对应苗圃地块", "en":"Open the nursery plot"})
			label.gui_input.connect(_label_input.bind(first_plot))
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
		var added: Dictionary = {}
		for raw: Variant in plots:
			var source: Dictionary = raw as Dictionary
			var plot: int = int(source.get("plot", -1))
			if plot < 0 or added.has(plot):
				continue
			added[plot] = true
			var go: Button = UiTheme.make_button(UiText.pick({"zh":"苗圃第 %d 片", "en":"Plot %d"}) % (plot + 1), _open_plot.bind(plot))
			go.name = "PlotLink_%d" % plot
			go.tooltip_text = UiText.pick({"zh":"前往这片苗圃", "en":"Open this nursery plot"})
			row.add_child(go)
	summary.show_batch(batch)


static func describe(e: Dictionary) -> String:
	var h: Dictionary = e.held
	var text: String = UiText.pick({"zh":"%s · 入库 %d · 待整理 %d", "en":"%s · Stored %d · Unsorted %d"}) % [e.title, h.stored, h.returning]
	if h.uncertain:
		return text + UiText.pick({"zh":" · 请核对物品归属", "en":" · Check ownership"})
	if h.pending > 0:
		return text + UiText.pick({"zh":" · 待领 %d，领取后再核算", "en":" · Claim %d before pricing"}) % h.pending
	if int(e.need) == 0:
		return text + UiText.pick({"zh":" · 已备齐", "en":" · Complete"})
	text += UiText.pick({"zh":" · 还差 %d", "en":" · Need %d"}) % int(e.need)
	var plots: Array = e.get("plots", []) as Array
	if plots.is_empty():
		return _append_offer(text, e.offer as Dictionary)
	var parts: Array[String] = []
	for raw: Variant in plots:
		var source: Dictionary = raw as Dictionary
		var plot_no: int = int(source.get("plot", 0)) + 1
		var qty: int = int(source.get("qty", 0))
		var state: String = String(source.get("status", "ok"))
		if state == "full":
			parts.append(UiText.pick({"zh":"苗圃第 %d 片可收 %d（整片放不下）", "en":"Plot %d can yield %d (does not fit)"}) % [plot_no, qty])
		elif state == "bonus" or state == "check":
			parts.append(UiText.pick({"zh":"苗圃第 %d 片可收 %d（先收后核）", "en":"Plot %d can yield %d (check after harvest)"}) % [plot_no, qty])
		else:
			parts.append(UiText.pick({"zh":"苗圃第 %d 片可收 %d", "en":"Plot %d can yield %d"}) % [plot_no, qty])
	var sep: String = UiText.pick({"zh":"、", "en":", "})
	text += " · " + sep.join(parts)
	var blocked: bool = bool(e.get("harvest_blocked", false))
	var checking: bool = bool(e.get("harvest_check", false))
	if blocked and checking:
		return text + UiText.pick({"zh":" · 整片放不下，请先腾位；额外收成可能影响放置，先收后核，暂不估算补买", "en":" · Entire plot does not fit; free space. Extra harvest may affect space: harvest, then check"})
	if blocked:
		return text + UiText.pick({"zh":" · 整片放不下，请先腾位，暂不估算补买", "en":" · Entire plot does not fit. Free space before estimating purchases"})
	if checking:
		return text + UiText.pick({"zh":" · 额外收成可能影响放置，先收后核，暂不估算补买", "en":" · Extra harvest may affect space. Harvest, then check before estimating purchases"})
	var after: int = int(e.get("post_need", e.need))
	if after <= 0:
		return text + UiText.pick({"zh":" · 收好后已够，不买", "en":" · Harvest covers the goal; no purchase"})
	text += UiText.pick({"zh":" · 收好后还需买 %d", "en":" · After harvest, buy %d"}) % after
	return _append_offer(text, e.offer as Dictionary)


static func _append_offer(text: String, q: Dictionary) -> String:
	if q.is_empty() or q.stalls.is_empty():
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


func batch_summary() -> WishBatchSummary:
	return summary


func _relay_locate(stall_id: StringName, id: StringName, slot: int, market_seed: int) -> void:
	locate_requested.emit(stall_id, id, slot, market_seed)


func _open_plot(plot: int) -> void:
	plot_requested.emit(plot)


func _label_input(e: InputEvent, plot: int) -> void:
	if e is InputEventMouseButton:
		var mb: InputEventMouseButton = e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			plot_requested.emit(plot)


func _change(id: StringName, target: int) -> void:
	edit_requested.emit(id, target)
