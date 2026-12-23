## P04「试试留空」的入口卡（非阻塞，右下角）与开演示窗的共用入口（地图上的入口卡、背包窗里的重看都走 [method open_demo]）。
## 体验状态只记账号（[EmptySlotDemo.mark]）：按「跳过」或演示窗关掉 / 完成记处理过；演示里成功改变过布局才记「真摆过」；之后给一句来源提示
class_name EmptySlotOffer
extends PanelContainer

const TrialWindow := preload("res://ui/game/layout_trial_window.gd")
const WIDTH := 560.0

## 卡收起（试试 / 跳过）
signal resolved(tried: bool)

var _run: RunState
var _flow: GameFlow
var _notify := Callable()
var label := Label.new()
var try_button: Button
var skip_button: Button


## [param notify]：拿一句话给玩家看（地图上是告示卷）
func setup(run: RunState, flow: GameFlow, notify: Callable) -> EmptySlotOffer:
	_run = run
	_flow = flow
	_notify = notify
	name = "EmptySlotOffer"
	UiTheme.stone(self, UiTheme.ART_STONE_SLATE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var row := UiTheme.hbox(12)
	add_child(row)
	label.text = UiText.t("trial.demo_offer")
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(WIDTH - 220.0, 0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiTheme.label(label, 17, Color("f6e8cd"))
	row.add_child(label)
	try_button = UiTheme.make_stone_button(UiText.t("trial.demo_try"), _try, true)
	skip_button = UiTheme.make_stone_button(UiText.t("trial.demo_skip"), _skip)
	for b in [try_button, skip_button]:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
	custom_minimum_size = Vector2(WIDTH, 0)
	if _flow != null:
		_flow.empty_slot_settled.connect(_on_settled)     # 别的入口（背包里的重看）先做完了：这张卡收起，不再处理第二次
	return self


func _on_settled() -> void:
	if is_instance_valid(self) and not is_queued_for_deletion():
		_dismiss(false)


func _try() -> void:
	var host := get_parent()
	_dismiss(true)
	open_demo(host, _run, _flow, _notify)


func _skip() -> void:
	_dismiss(false)
	settle(_flow, _run, false, _notify)


func _dismiss(tried: bool) -> void:
	if _flow != null and _flow.empty_slot_settled.is_connected(_on_settled):
		_flow.empty_slot_settled.disconnect(_on_settled)
	resolved.emit(tried)
	hide()
	queue_free()


## 开演示窗（草稿局 + 隔离试摆）。四件定义缺一件返回 null。关窗时记体验状态、给来源提示
static func open_demo(host: Node, run: RunState, flow: GameFlow, notify: Callable) -> Window:
	var scratch := EmptySlotDemo.build(run)
	if host == null or scratch == null:
		return null
	var w := TrialWindow.new()
	w.demo = true
	w.on_end = func(did: bool) -> void: settle(flow, run, did, notify)
	host.add_child(w)
	w.start(scratch)
	return w


## 记处理过（[param did] = 这次成功改变过布局）、存账号、给来源提示。返回记账落盘了没有（没变化也算成）。
## P04 返修（Codex 7d45d69db）：存不上（只读档不写 / 写入失败）就把这次新加的标记撤回，内存和磁盘一致，下次还会再给入口卡（保留重试）；
## 落盘成功才发 [signal GameFlow.empty_slot_settled]，地图上还开着的入口卡据此收起（背包里先做完的不会再被那张卡处理一次）
static func settle(flow: GameFlow, run: RunState, did: bool, notify: Callable) -> bool:
	var ok := true
	var meta: MetaState = flow.meta if flow != null else null
	if meta != null:
		var had_seen := meta.coach_seen.has(EmptySlotDemo.SEEN)
		var had_done := meta.coach_done.has(EmptySlotDemo.DONE)
		if EmptySlotDemo.mark(meta, did) and not flow.save_meta():
			ok = false
			if not had_seen:
				meta.coach_seen.erase(EmptySlotDemo.SEEN)
			if not had_done:
				meta.coach_done.erase(EmptySlotDemo.DONE)
		if ok:
			flow.empty_slot_settled.emit()
	if notify.is_valid():
		notify.call(source_text(run))
	return ok


static func source_text(run: RunState) -> String:
	if run == null or run.items == null:
		return ""
	return UiText.t("trial.demo_source") % [Names.of(run.items.get_def(EmptySlotDemo.PACK)), Names.of(run.items.get_def(EmptySlotDemo.SATCHEL))]
