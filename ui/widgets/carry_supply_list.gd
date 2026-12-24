## Q119：本次补给清单。只展示核对结果、缺口与货源定位；不代购、不预留、不装包。
class_name CarrySupplyList
extends VBoxContainer

signal locate_requested(stall_id: StringName, id: StringName, slot: int, market_seed: int)
signal plot_requested(plot: int)
signal close_requested()
signal return_requested()

var _plan: Dictionary = {}
var _scope: Label
var _summary: Label
var _rows: VBoxContainer
var _close_btn: Button
var _return_btn: Button
var _locate_buttons: Array[Button] = []
var _plot_buttons: Array[Button] = []


func _init() -> void:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	var head: HBoxContainer = UiTheme.hbox(8)
	add_child(head)
	var title: Label = UiTheme.label(Label.new(), 18)
	title.text = UiText.pick({"zh": "本次补给 · 仅补上回实际携带的同款", "en": "This trip's supplies · only previously carried items"})
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_close_btn = UiTheme.make_button(UiText.pick({"zh": "收起清单", "en": "Hide list"}), _request_close)
	_close_btn.name = "CarrySupplyClose"
	head.add_child(_close_btn)
	_return_btn = UiTheme.make_button(UiText.pick({"zh": "回出征页", "en": "Back to expedition"}), _request_return)
	_return_btn.name = "CarrySupplyReturn"
	head.add_child(_return_btn)
	_scope = UiTheme.label(Label.new(), 15)
	_scope.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_scope)
	_summary = UiTheme.label(Label.new(), 15)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_summary)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size.y = 150
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_rows = UiTheme.vbox(6)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	visible = false


func show_plan(plan: Dictionary) -> void:
	_plan = plan
	_locate_buttons.clear()
	_plot_buttons.clear()
	UiTheme.clear_children(_rows)
	if not bool(plan.get("available", false)):
		_scope.text = UiText.pick({"zh": "当前没有可核对的本次补给清单。", "en": "No current carry supply list is available."})
		_summary.text = ""
		return
	var excluded: Array = plan.get("excluded", []) as Array
	var excluded_total: int = 0
	var parts: Array[String] = []
	for raw: Variant in excluded:
		var entry: Dictionary = raw as Dictionary
		var qty: int = maxi(1, int(entry.get("qty", 1)))
		excluded_total += qty
		var reason_text: String = _reason_label(String(entry.get("reason", "")))
		var id_text: String = String(entry.get("id", ""))
		if id_text.is_empty():
			parts.append("%s×%d" % [reason_text, qty])
		else:
			parts.append("%s（%s）×%d" % [id_text, reason_text, qty])
	if excluded_total > 0:
		_scope.text = UiText.pick({"zh": "范围：仅上回携带的常规材料与盾。另有 %d 件未纳入：%s；不代表整套已齐。", "en": "Scope: ordinary materials and shields carried last time. %d omitted: %s. This does not mean the full load is complete."}) % [excluded_total, "、".join(parts)]
	else:
		_scope.text = UiText.pick({"zh": "范围：仅上回携带的常规材料与盾；不代表整套已齐。", "en": "Scope: only ordinary materials and shields carried last time; this does not mean the full load is complete."})
	var batch: Dictionary = plan.get("batch", {}) as Dictionary
	var buyable_total: int = int(batch.get("total_buyable", 0))
	if not bool(plan.get("has_gap", false)):
		_summary.text = UiText.pick({"zh":"清单内同款数量已足，出征前请核对实物。", "en":"Listed quantities covered. Check your items before departure."})
	elif buyable_total > 0:
		_summary.text = UiText.pick({"zh": "只读试算（不含长期心愿）：本次可买 %d 件，预计 %d 金币，买后余 %d；只定位货源，不代购、不预留。", "en": "Read-only estimate (long-term wishes excluded): %d buyable, about %d coins, %d left; locate only, no purchase or reservation."}) % [buyable_total, int(batch.get("total_cost", 0)), int(batch.get("funds_after", 0))]
	else:
		_summary.text = UiText.pick({"zh": "只读试算（不含长期心愿）：当前无直接可买项；先整理、领取或收获后再按实入仓重算。", "en": "Read-only estimate (long-term wishes excluded): nothing directly buyable now; organize, claim or harvest before recalculating."})
	if bool(plan.get("scope_warning", false)):
		_summary.text += UiText.pick({"zh": " 当前角色带入上限不足，请自行取舍。", "en": " Current character carry limit is lower; choose items manually."})
	var rows: Array = plan.get("rows", []) as Array
	for row_index: int in rows.size():
		var row: Dictionary = rows[row_index] as Dictionary
		_rows.add_child(_make_row(row, row_index))


func _make_row(row: Dictionary, row_index: int) -> PanelContainer:
	var panel: PanelContainer = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_HOME_BOX, 10, 8, 10, 8)
	var col: VBoxContainer = UiTheme.vbox(4)
	panel.add_child(col)
	var line: Label = UiTheme.label(Label.new(), 16)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.text = describe(row)
	col.add_child(line)
	var long_term: int = int(row.get("long_term", 0))
	if long_term > 0:
		var long_label: Label = UiTheme.label(Label.new(), 14)
		long_label.text = UiText.pick({"zh": "长期心愿目标 %d（独立另算，不计入本次补给）", "en": "Long-term wish goal %d (independent, not part of this supply estimate)"}) % long_term
		col.add_child(long_label)
	var manual: Dictionary = row.get("manual", {}) as Dictionary
	var manual_count: int = int(manual.get("count", 0))
	if manual_count > 0:
		var reasons: Array[String] = []
		if int(manual.get("locked", 0)) > 0:
			reasons.append(UiText.pick({"zh": "锁定", "en": "locked"}))
		if int(manual.get("favorite", 0)) > 0:
			reasons.append(UiText.pick({"zh": "收藏", "en": "favorite"}))
		if int(manual.get("state", 0)) > 0:
			reasons.append(UiText.pick({"zh": "特殊状态", "en": "special state"}))
		var manual_label: Label = UiTheme.label(Label.new(), 14)
		manual_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		manual_label.text = UiText.pick({"zh": "已计入持有，但有 %d 件需手动核对：%s；不能当成可直接装包。", "en": "Counted as held, but %d item(s) need manual review: %s; do not treat as ready to pack."}) % [manual_count, "、".join(reasons)]
		col.add_child(manual_label)
	var held: Dictionary = row.get("held", {}) as Dictionary
	if bool(held.get("uncertain", false)):
		var uncertain: Label = UiTheme.label(Label.new(), 14)
		uncertain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		uncertain.text = UiText.pick({"zh": "编号重复或归属不明：请先整理仓库并核对，再按实际入仓重算。", "en": "Duplicate UID or unclear ownership: organize and check storage first."})
		col.add_child(uncertain)
	if int(held.get("pending", 0)) > 0:
		var pending: Label = UiTheme.label(Label.new(), 14)
		pending.text = UiText.pick({"zh": "有待领物品：请先领取，再按实际入仓重算。", "en": "There are pending rewards: claim them before recalculating."})
		col.add_child(pending)
	if int(held.get("returning", 0)) > 0:
		var returning := UiTheme.label(Label.new(), 14)
		returning.text = UiText.pick({"zh":"请先收好带回的物品，再核对缺口。", "en":"Store returned items first, then check the shortage."})
		col.add_child(returning)
	_append_harvest(col, row, row_index)
	_append_batch(col, row, row_index)
	return panel


func _append_harvest(col: VBoxContainer, row: Dictionary, row_index: int) -> void:
	var plots: Array = row.get("plots", []) as Array
	if plots.is_empty():
		return
	var parts: Array[String] = []
	var seen_plot: Dictionary = {}
	for raw: Variant in plots:
		var source: Dictionary = raw as Dictionary
		var plot: int = int(source.get("plot", -1))
		var qty: int = int(source.get("qty", 0))
		var status: String = String(source.get("status", "ok"))
		var state_text: String = UiText.pick({"zh": "可收", "en": "ready"})
		if status == "full":
			state_text = UiText.pick({"zh": "整片放不下", "en": "whole plot does not fit"})
		elif status == "check" or status == "bonus":
			state_text = UiText.pick({"zh": "先收后核", "en": "harvest then check"})
		parts.append(UiText.pick({"zh": "第 %d 片×%d（%s）", "en": "plot %d x%d (%s)"}) % [plot + 1, qty, state_text])
		if plot >= 0 and not seen_plot.has(plot):
			seen_plot[plot] = true
			var plot_btn: Button = UiTheme.make_button(UiText.pick({"zh": "去苗圃第 %d 片", "en": "Open nursery plot %d"}) % (plot + 1), _emit_plot.bind(plot))
			plot_btn.name = "CarryPlot_%d_%d" % [row_index, plot]
			col.add_child(plot_btn)
			_plot_buttons.append(plot_btn)
	var harvest_label: Label = UiTheme.label(Label.new(), 14)
	harvest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	harvest_label.text = UiText.pick({"zh": "成熟作物：%s；请先收获，再按实际入仓重算。", "en": "Mature crops: %s; harvest first, then recalculate from actual storage."}) % "、".join(parts)
	col.add_child(harvest_label)


func _append_batch(col: VBoxContainer, row: Dictionary, row_index: int) -> void:
	var batch: Dictionary = row.get("batch", {}) as Dictionary
	if batch.is_empty():
		return
	var state: String = String(batch.get("state", ""))
	if state == "done" and not batch.get("uncertain", false) and not batch.get("returning", 0) and not batch.get("pending", 0):
		var done_label: Label = UiTheme.label(Label.new(), 14)
		done_label.text = UiText.pick({"zh": "本次同款数量已备齐。", "en": "This supply quantity is complete."})
		col.add_child(done_label)
		return
	if state == "uncertain" or state == "pending" or state == "harvest" or state == "harvest_blocked" or state == "harvest_check":
		return
	if state != "direct":
		return
	var buyable: int = int(batch.get("buyable", 0))
	var cost: int = int(batch.get("cost", 0))
	var remaining: int = int(batch.get("remaining", 0))
	var stop_reason: String = String(batch.get("stop_reason", ""))
	if buyable > 0:
		var estimate: Label = UiTheme.label(Label.new(), 14)
		estimate.text = UiText.pick({"zh": "只读试算：本项可买 %d 件，预计 %d 金币；实际以原入口成交现价为准。", "en": "Read-only estimate: %d buyable for about %d coins; the original stall settles the real price."}) % [buyable, cost]
		col.add_child(estimate)
	if stop_reason == "funds":
		var funds_label: Label = UiTheme.label(Label.new(), 14)
		funds_label.text = UiText.pick({"zh": "当前余额不足，约缺 %d 金币；可自行调整购买顺序。", "en": "Insufficient coins, about %d short; change purchase order if desired."}) % int(batch.get("missing_funds", 0))
		col.add_child(funds_label)
	elif stop_reason == "space":
		var space_label: Label = UiTheme.label(Label.new(), 14)
		space_label.text = UiText.pick({"zh": "当前连续仓位放不下余下数量；可先腾位或改买顺序。", "en": "Not enough continuous storage for the remainder; free space or change order."})
		col.add_child(space_label)
	elif stop_reason == "supply":
		var supply_label: Label = UiTheme.label(Label.new(), 14)
		supply_label.text = UiText.pick({"zh": "当前货源不足 %d 件。", "en": "Current stock is short by %d."}) % remaining
		col.add_child(supply_label)
	var locations: Array = batch.get("locations", []) as Array
	if not locations.is_empty():
		var hint: Label = UiTheme.label(Label.new(), 14)
		hint.text = UiText.pick({"zh": "只定位原摊位/原格；请回原入口手动购买，售罄或换轮后需按最新清单重算。", "en": "Locate only; buy manually at the original stall. Recalculate after sell-out or restock."})
		col.add_child(hint)
	var id: StringName = StringName(String(row.get("id", "")))
	for loc_index: int in locations.size():
		var loc: Dictionary = locations[loc_index] as Dictionary
		var kind: StringName = StringName(String(loc.get("kind", "")))
		var stall_id: StringName = StringName(String(loc.get("stall", "")))
		var slot: int = int(loc.get("slot", -1))
		var qty_loc: int = int(loc.get("qty", 0))
		var seed_value: int = int(loc.get("market_seed", -1))
		var text: String = UiText.pick({"zh": "定位货源", "en": "Locate stock"})
		if kind == &"loose":
			text = UiText.pick({"zh": "定位 · 散货摊第 %d 格（%d 件）", "en": "Locate · loose slot %d (%d)"}) % [slot + 1, qty_loc]
		else:
			var stall_def: StallDef = Market.stall(stall_id)
			var stall_name: String = Names.of(stall_def) if stall_def != null else String(stall_id)
			text = UiText.pick({"zh": "定位 · %s（%d 件）", "en": "Locate · %s (%d)"}) % [stall_name, qty_loc]
		if qty_loc == 0:
			text = UiText.pick({"zh":"定位 · %s（可改为先买）", "en":"Locate · %s (change order)"}) % Names.of(Market.stall(stall_id))
		var btn: Button = UiTheme.make_button(text, _emit_locate.bind(stall_id, id, slot, seed_value))
		btn.name = "CarryLocate_%d_%d" % [row_index, loc_index]
		col.add_child(btn)
		_locate_buttons.append(btn)


static func describe(row: Dictionary) -> String:
	var held: Dictionary = row.get("held", {}) as Dictionary
	return UiText.pick({"zh": "%s · 上回 %d · 已入仓 %d · 待收好 %d · 待领 %d · 本次缺口 %d", "en": "%s · last %d · stored %d · returning %d · pending %d · short %d"}) % [
		String(row.get("title", "")), int(row.get("target", 0)), int(held.get("stored", 0)),
		int(held.get("returning", 0)), int(held.get("pending", 0)), int(row.get("need", 0))]


static func _reason_label(reason: String) -> String:
	match reason:
		"unknown":
			return UiText.pick({"zh": "不明物品", "en": "unknown item"})
		"special":
			return UiText.pick({"zh": "特殊或禁带物", "en": "special or prohibited"})
		"carry":
			return UiText.pick({"zh": "当前角色禁带", "en": "blocked by character"})
		_:
			return UiText.pick({"zh": "不明记录", "en": "malformed record"})


func _emit_locate(stall_id: StringName, id: StringName, slot: int, market_seed: int) -> void:
	locate_requested.emit(stall_id, id, slot, market_seed)


func _emit_plot(plot: int) -> void:
	plot_requested.emit(plot)


func _request_close() -> void:
	close_requested.emit()


func _request_return() -> void:
	return_requested.emit()


func shown_plan() -> Dictionary:
	return _plan


func locate_buttons() -> Array[Button]:
	return _locate_buttons


func plot_buttons() -> Array[Button]:
	return _plot_buttons


func return_button() -> Button:
	return _return_btn


func close_button() -> Button:
	return _close_btn
