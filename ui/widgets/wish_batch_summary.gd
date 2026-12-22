## Q119：心愿清单上的多目标试算摘要。只展示与定位，不代购、不预留。
class_name WishBatchSummary
extends VBoxContainer

signal locate_requested(stall_id: StringName, id: StringName, slot: int, market_seed: int)

var _panel: PanelContainer = null
var _box: VBoxContainer = null
var _last_plan: Dictionary = {}


func _init() -> void:
	_panel = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_SUMMARY_NOTE, 10, 6, 10, 6)
	UiTheme.apply_tone(_panel, UiTheme.PANEL_SUMMARY_NOTE)
	add_child(_panel)
	_box = UiTheme.vbox(3)
	_panel.add_child(_box)
	visible = false


func show_batch(plan: Dictionary) -> void:
	_last_plan = plan
	_clear()
	var rows: Array = plan.get("rows", []) as Array
	if rows.size() <= 1:
		visible = false
		return
	visible = true
	var title := UiTheme.label(Label.new(), 15)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.text = UiText.pick({"zh": "按下列顺序试算 · 仅本次估算，不保存顺序、不锁货、不占款", "en": "Trial in the order below · Estimate only; no order saved, stock held, or coins reserved"})
	_box.add_child(title)
	var main_rows: Array = []
	var separate_rows: Array = []
	for raw: Variant in rows:
		var entry: Dictionary = raw as Dictionary
		var state: StringName = StringName(String(entry.get("state", "")))
		if state == &"direct" or state == &"done":
			main_rows.append(entry)
		else:
			separate_rows.append(entry)
	for raw: Variant in main_rows:
		_add_main_row(raw as Dictionary)
	if not separate_rows.is_empty():
		var separate_title := UiTheme.label(Label.new(), 14)
		separate_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		separate_title.text = UiText.pick({"zh": "单列 · 暂不并入本次试算", "en": "Listed separately · Excluded from this trial"})
		_box.add_child(separate_title)
		for raw: Variant in separate_rows:
			_add_separate_row(raw as Dictionary)
	var total := UiTheme.label(Label.new(), 15)
	total.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	total.text = UiText.pick({"zh": "本次合计可买 %d 件 · 预计花费 %d 金币 · 试算余钱 %d 金币 · 直接项余缺 %d", "en": "This trial buys %d · Est. cost %d coins · Trial remainder %d coins · Direct gap %d"}) % [
		int(plan.get("total_buyable", 0)), int(plan.get("total_cost", 0)),
		int(plan.get("funds_after", 0)), int(plan.get("direct_remaining", 0))]
	_box.add_child(total)
	_add_warnings(rows)


func shown_plan() -> Dictionary:
	return _last_plan


func _add_main_row(entry: Dictionary) -> void:
	var row := UiTheme.hbox(8)
	_box.add_child(row)
	var label := UiTheme.label(Label.new(), 15)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text = _describe_main(entry)
	row.add_child(label)
	var locations: Array = entry.get("locations", []) as Array
	for raw: Variant in locations:
		var loc: Dictionary = raw as Dictionary
		var stall_id: StringName = StringName(String(loc.get("stall", "")))
		var slot: int = int(loc.get("slot", -1))
		var kind: StringName = StringName(String(loc.get("kind", "")))
		var market_seed: int = int(loc.get("market_seed", -1))
		var text: String = _stall_name(stall_id)
		if kind == &"loose" and slot >= 0:
			text += UiText.pick({"zh": " 第%d格", "en": " slot %d"}) % (slot + 1)
		var item_id: StringName = StringName(String(entry.get("id", "")))
		var button: Button = UiTheme.make_button(text, _locate.bind(stall_id, item_id, slot, market_seed))
		button.tooltip_text = UiText.pick({"zh": "只定位到摊位与货物，不购买", "en": "Locate stall and item only; does not buy"})
		row.add_child(button)


func _add_separate_row(entry: Dictionary) -> void:
	var label := UiTheme.label(Label.new(), 15)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = _describe_separate(entry)
	_box.add_child(label)


func _describe_main(entry: Dictionary) -> String:
	var order: int = int(entry.get("order", 0))
	var title: String = String(entry.get("title", ""))
	var stored: int = int(entry.get("stored", 0))
	var returning: int = int(entry.get("returning", 0))
	var held: int = stored + returning
	var pending: int = int(entry.get("pending", 0))
	var harvest: int = int(entry.get("harvest_gain", 0))
	var need: int = int(entry.get("need", 0))
	var bought: int = int(entry.get("buyable", 0))
	var cost: int = int(entry.get("cost", 0))
	var remaining: int = int(entry.get("remaining", 0))
	var target: int = int(entry.get("target", held + need))
	if StringName(String(entry.get("state", ""))) == &"done":
		return UiText.pick({"zh": "%d. %s · 已有 %d · 已备齐", "en": "%d. %s · Have %d · Complete"}) % [order, title, held]
	var total_now: int = held + harvest + bought
	return UiText.pick({"zh": "%d. %s · 已有 %d · 待领 %d · 需先收取 %d · 本次可买 %d/%d · 花费 %d · 合计 %d/%d · 余缺 %d", "en": "%d. %s · Have %d · Pending %d · Harvest first %d · Buy %d/%d · Cost %d · Total %d/%d · Gap %d"}) % [
		order, title, held, pending, harvest, bought, need, cost, total_now, target, remaining]


func _describe_separate(entry: Dictionary) -> String:
	var order: int = int(entry.get("order", 0))
	var title: String = String(entry.get("title", ""))
	var stored: int = int(entry.get("stored", 0))
	var returning: int = int(entry.get("returning", 0))
	var held: int = stored + returning
	var pending: int = int(entry.get("pending", 0))
	var harvest: int = int(entry.get("harvest_gain", 0))
	var state: StringName = StringName(String(entry.get("state", "")))
	if state == &"pending":
		return UiText.pick({"zh": "%d. %s · 已有 %d · 待领 %d，领取后再核算", "en": "%d. %s · Have %d · Claim %d before pricing"}) % [order, title, held, pending]
	if state == &"uncertain":
		return UiText.pick({"zh": "%d. %s · 已有 %d · 身份不明，核对归属后再核算", "en": "%d. %s · Have %d · Ownership uncertain; check before pricing"}) % [order, title, held]
	if state == &"harvest_blocked":
		return UiText.pick({"zh": "%d. %s · 已有 %d · 苗圃收成整片放不下，请先腾位；暂不并入", "en": "%d. %s · Have %d · Nursery yield does not fit; free space before trial"}) % [order, title, held]
	if state == &"harvest_check":
		return UiText.pick({"zh": "%d. %s · 已有 %d · 需先去苗圃实际收取后核对；暂不并入", "en": "%d. %s · Have %d · Harvest in the nursery and check before trial"}) % [order, title, held]
	if state == &"harvest":
		return UiText.pick({"zh": "%d. %s · 已有 %d · 需先收取 %d（苗圃），实际收取后重算", "en": "%d. %s · Have %d · Harvest %d first in the nursery, then recalculate"}) % [order, title, held, harvest]
	return UiText.pick({"zh": "%d. %s · 已有 %d · 暂不并入本次试算", "en": "%d. %s · Have %d · Excluded from this trial"}) % [order, title, held]


func _add_warnings(rows: Array) -> void:
	for raw: Variant in rows:
		var entry: Dictionary = raw as Dictionary
		var state: StringName = StringName(String(entry.get("state", "")))
		if state != &"direct" or int(entry.get("remaining", 0)) <= 0:
			continue
		var stop: String = String(entry.get("stop_reason", ""))
		var title: String = String(entry.get("title", ""))
		var text: String = ""
		if stop == "funds":
			text = UiText.pick({"zh": "按此顺序先买前面的项后，「%s」还缺 %d 金币", "en": "After buying earlier items in this order, %s is short %d coins"}) % [title, int(entry.get("missing_funds", 0))]
		elif stop == "space":
			var raw_shape: Variant = entry.get("shape", Vector2i.ONE)
			var shape: Vector2i = raw_shape if raw_shape is Vector2i else Vector2i.ONE
			text = UiText.pick({"zh": "按此顺序先买前面的项后，「%s」还缺一处可旋转的 %d×%d 连续空间", "en": "After buying earlier items in this order, %s needs a rotatable %d×%d contiguous area"}) % [title, shape.x, shape.y]
		elif stop == "supply":
			text = UiText.pick({"zh": "「%s」当前货源不足，余缺 %d 件", "en": "%s has insufficient stock; gap %d"}) % [title, int(entry.get("remaining", 0))]
		if text == "":
			continue
		var warning := UiTheme.label(Label.new(), 14)
		warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warning.text = text
		_box.add_child(warning)


func _stall_name(stall_id: StringName) -> String:
	var stall: StallDef = Market.stall(stall_id)
	return Names.of(stall) if stall != null else String(stall_id)


func _locate(stall_id: StringName, id: StringName, slot: int, market_seed: int) -> void:
	locate_requested.emit(stall_id, id, slot, market_seed)


func _clear() -> void:
	for child: Node in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
