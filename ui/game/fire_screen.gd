## MAP05-B 火堆屏：叠在地图上的一层（[method GameFlow.open_fire]）。左边是火堆的小棋盘，下面写点了会降到几级、花多少倒计时；
## 右边是背包。拖进去、双击都行，放不进去的说原因。点火才烧；没点着的在关窗时退回背包，放不下落地
extends GameScreen

var _module: ChillModule = null
var _view: InventoryView = null
var _inv: InventoryPanelScript = null
var _change: Label = null
var _cost: Label = null
var _note: Label = null
var _light: Button = null


func open(_payload: Dictionary) -> void:
	_module = ChillModule.of(flow.run)
	var panel := _centered_panel(Vector2.ZERO)
	_frame_title(UiText.t("fire.title"))
	var row := _hbox(24)
	panel.add_child(row)

	var left := _vbox(8)
	row.add_child(left)
	_view = InventoryView.make(_module.pit, font)
	_view.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(_view)
	BoardFrame.wrap(_view)
	_change = _label("", 22, UiPalette.FG)
	_change.name = "Change"
	left.add_child(_change)
	_cost = _label("", 16, UiPalette.FG)
	_cost.name = "Cost"
	left.add_child(_cost)
	_note = _wrapped("", 16, UiTheme.INK_WARN, 260)
	_note.name = "Note"
	left.add_child(_note)
	var keys := _hbox(8)
	_light = ScrollKey.primary(UiText.t("fire.light"), light)
	keys.add_child(_light)
	var back := ScrollKey.make(UiText.t("fire.close"), to_map)
	back.tooltip_text = UiText.t("fire.close_tip")
	keys.add_child(back)
	left.add_child(keys)

	_inv = _mount_bag(row, _view, _module.pit)
	_inv.quick_pick = _pick_fire
	_view.item_double_clicked.connect(func(_v: ContainerView, uid: int): take_back(uid))
	_tip_double(_view, "act.take_back")
	_tip_quick(_inv, "act.to_fire", why_text)
	_drag.drop_filter = func(inst: ItemInstance, target: ItemContainer) -> bool:
		return target != _module.pit or _module.why_not(inst) == ""
	_drag.drag_finished.connect(_on_drag_finished)
	_module.pit.changed.connect(_refresh)
	var run := flow.run     # 收屏那一帧局已经放掉，撤回那份还会再看一眼
	_board_hands([_view, _inv.board_view], func() -> Array: return [[_module.pit, run.board, run.storage]], keys, 1)
	_refresh()


#region 公开动作
## 点火。成了回地图说一句；不成留在原处说原因
func light() -> bool:
	if flow.ignite_fire():
		say(UiText.t("fire.done") % [int(flow.last_fire["level"]), int(flow.last_fire["after"])])
		return true
	var why := String(flow.last_fire.get("reason", ""))
	if why in ["readonly", "save_failed", "busy", "no_time"]:
		warn(UiText.t("fire." + why))
	return false


## 火堆里的一件拿回来（放不下到地上）
func take_back(uid: int) -> bool:
	var inst := _module.pit.get_item(uid)
	if inst == null:
		return false
	var where := _take_to_player(_module.pit, uid)
	if where == "storage":
		say(UiText.t("fire.dropped") % ("「%s」" % Names.of(inst.def) if UiText.lang == "zh" else Names.of(inst.def)))
	return where != ""


## 收起：没点着的退回背包，落了地的说一声
func to_map() -> bool:
	flow.close_fire()
	if flow.last_fire_dropped > 0:
		say(UiText.t("fire.dropped") % (UiText.tn("unit.item", flow.last_fire_dropped) % flow.last_fire_dropped))
	return true


func escape() -> bool:
	return to_map()


## 这一件为什么放不进去，写给玩家看；能放返回空串
func why_text(inst: ItemInstance) -> String:
	var why := _module.why_not(inst)
	if why == "" and not _module.fits_empty(inst.def):
		why = ChillModule.WHY_SIZE
	if why == "":
		return ""
	var text := UiText.t("fire.why_" + why)
	return text % Names.of(inst.def) if text.contains("%s") else text
#endregion


## 双击：放得下就给火堆；放不下、烧不着都不动，说原因（[member InventoryPanel.quick_refused]）
func _pick_fire(inst: ItemInstance) -> ItemContainer:
	var why := why_text(inst)
	if why == "" and not _module.pit.can_admit(inst.def):
		why = UiText.t("fire.no_room") % Names.of(inst.def)
	_inv.quick_refused = why
	return _module.pit if why == "" else null


## 拖到火堆上却没放下：说原因
func _on_drag_finished(uid: int, dropped: bool) -> void:
	if dropped or not _view.get_global_rect().has_point(get_global_mouse_position()):
		return
	var from := flow.run.holder_of(uid)
	var inst := from.get_item(uid) if from != null else null
	if inst != null and why_text(inst) != "":
		say(why_text(inst))


func _refresh() -> void:
	var p := _module.preview()
	var why := String(p["reason"])
	var fed := _module.pit.item_count() > 0
	_change.text = UiText.t("fire.change") % [int(p["level"]), int(p["after"])] if fed and int(p["level"]) > 0 else UiText.t("fire.now") % int(p["level"])
	_cost.text = UiText.t("fire.countdown") % [int(p["left"]), int(p["left_after"])] if int(p["left"]) >= 0 else ""
	_cost.visible = fed and _cost.text != ""
	var notes: Array[String] = []
	if why in ["not_cold", "no_time", "busy"]:
		notes.append(UiText.t("fire." + why))
	elif not fed:
		notes.append(UiText.t("fire.hint"))
	else:
		if int(p["waste"]) > 0:
			notes.append(UiText.t("fire.waste") % int(p["waste"]))
		if int(p["closing_extract"]) >= 0:
			notes.append(UiText.t("fire.closes"))
	_note.text = "\n".join(notes)
	UiTheme.label(_note, 16, UiTheme.INK_SOFT if why == "empty" else UiTheme.INK_WARN)
	_note.visible = _note.text != ""
	_light.disabled = why != ""
