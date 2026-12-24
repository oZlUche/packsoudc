## P06-1 信使托付屏：叠在地图上的一层（[method GameFlow.open_remote_entrust]）。不用站在撤离点上。
## 左边是托付格（和撤离点的托付共用一块，已交出去的压灰），右边是自己的背包与地上的东西：点一件 = 选它，
## 托付格上框出它按真实形状落在哪；右栏写已交出几件、它占几格、这一趟还剩几次、送出拿不回来。
## 【取消】只放下这次的选择，【确认送出】才动东西（[method GameFlow.remote_entrust]：核对、拿出、封存、记次、存档一起做完）。
## 这一屏只读预览，不拖不放：格子、背包、地上一件都不会因为看了而变
class_name MessengerScreen
extends GameScreen

var _module: SafeModule = null
var _safe_view: InventoryView = null
var _board_view: InventoryView = null
var _ground_box: HFlowContainer = null
var _info: Label = null
var _why: Label = null
var _confirm: Button = null
var _cancel: Button = null
## 现在选的那一件（-1 = 没选）和它的预览
var _picked := -1
var _plan: Dictionary = {}


func open(_payload: Dictionary) -> void:
	_module = SafeModule.of(flow.run)
	var safe := _module.inventory if _module != null else null
	var panel := _centered_panel(Vector2(0, 0))
	_close_corner(UiText.t("entrust_remote.close"), to_map)
	var row := _hbox(24)
	panel.add_child(row)

	var left := _vbox(8)
	row.add_child(left)
	left.add_child(_label(UiText.t("entrust_remote.box"), 14, UiPalette.DIM))
	_safe_view = InventoryView.make(safe, font)
	_safe_view.dim_filter = func(it: ItemInstance) -> bool: return _module == null or not _module.is_sealed(it.uid)
	_safe_view.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_safe_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(_safe_view)
	BoardFrame.wrap(_safe_view)
	_info = _wrapped("", 13, UiPalette.FG, 340)
	_info.name = "Info"
	left.add_child(_info)

	var right := _vbox(8)
	row.add_child(right)
	right.add_child(_label(UiText.t("entrust_remote.pick"), 14, UiPalette.DIM))
	_board_view = InventoryView.make(flow.run.board, font, true)
	KeyWalk.home(_board_view, 1)
	_board_view.select_mode = true     # 单击 = 选，不拿起、不拖
	_board_view.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_board_view.item_picked.connect(func(_v: InventoryView, uid: int): pick(uid))
	right.add_child(_board_view)
	BoardFrame.wrap(_board_view, "player")
	BoardFrame.brown(_board_view)
	right.add_child(_label(UiText.t("entrust_remote.ground"), 13, UiPalette.DIM))
	_ground_box = HFlowContainer.new()
	_ground_box.name = "Ground"
	_ground_box.custom_minimum_size.x = 360
	right.add_child(_ground_box)
	_why = _wrapped("", 13, UiPalette.HP, 360)
	_why.name = "Why"
	right.add_child(_why)
	var keys := _hbox(8)
	_cancel = ScrollKey.make(UiText.t("entrust_remote.cancel"), cancel)
	keys.add_child(_cancel)
	_confirm = ScrollKey.make(UiText.t("entrust_remote.confirm"), func(): confirm())
	keys.add_child(_confirm)
	right.add_child(keys)
	_fill_ground()
	_refresh()


func _fill_ground() -> void:
	for c in _ground_box.get_children():
		c.queue_free()
	for raw in flow.run.storage.items():
		var inst := raw as ItemInstance
		var chip := StoneChip.toggle(Names.of(inst.def), func(): pick(inst.uid))
		chip.name = "G%d" % inst.uid
		chip.set_meta(&"uid", inst.uid)
		_ground_box.add_child(chip)


#region 公开动作（测试直接调）
## 选 [param uid]（棋盘或地上的一件）：只读预览它的落点。再点同一件 = 放下选择
func pick(uid: int) -> void:
	_picked = -1 if uid == _picked else uid
	_plan = flow.remote_entrust_plan(_picked) if _picked >= 0 else {}
	_refresh()


## 【取消】：放下这次的选择，什么都不动
func cancel() -> void:
	_picked = -1
	_plan = {}
	_refresh()


## 【确认送出】：交给 [method GameFlow.remote_entrust]（会再核对一遍）。返回原因，空 = 送出了
func confirm() -> String:
	if _picked < 0 or _plan.is_empty():
		return SafeModule.WHY_GONE
	_confirm.disabled = true     # 连点只走一次
	var name_ := Names.of(flow.items.get_def(StringName(String(_plan.get("def", ""))))) if flow.items != null else ""
	var why := flow.remote_entrust(_picked, String(_plan.get("key", "")))
	if why == "":
		say(UiText.t("entrust_remote.done") % name_)
		_picked = -1
		_plan = {}
		_fill_ground()
	else:
		say(why_text(why))
		_plan = flow.remote_entrust_plan(_picked) if _picked >= 0 else {}
	_refresh()
	return why


func to_map() -> bool:
	flow.hide_overlay()
	return true


func escape() -> bool:
	return to_map()


func picked() -> int:
	return _picked


func plan() -> Dictionary:
	return _plan


func send_key() -> Button:
	return _confirm


func cancel_key() -> Button:
	return _cancel


func info_text() -> String:
	return _info.text


func why_label() -> Label:
	return _why


func safe_view() -> InventoryView:
	return _safe_view


func board_view() -> InventoryView:
	return _board_view
#endregion


static func why_text(why: String) -> String:
	return UiText.t("entrust_remote.why_" + why) if UiText.TEXT.has("entrust_remote.why_" + why) else why


func _refresh() -> void:
	var safe := _module.inventory if _module != null else null
	if safe == null:
		return
	_frame_title(UiText.t("entrust_remote.title") % _module.remote_left())
	var sealed_cells := 0
	var sealed_n := 0
	for raw in safe.items():
		var inst := raw as ItemInstance
		if _module.is_sealed(inst.uid):
			sealed_n += 1
			sealed_cells += inst.def.shape.cell_count()
	var lines: Array[String] = [UiText.t("entrust_remote.sealed") % [safe.size.x, safe.size.y, sealed_n, sealed_cells, safe.free_cell_count()]]
	var why := String(_plan.get("why", "")) if not _plan.is_empty() else ""
	if not _plan.is_empty() and why == "":
		var cells: Array = _plan["cells"]
		lines.append(UiText.t("entrust_remote.item") % [Names.of(flow.items.get_def(StringName(String(_plan["def"])))), cells.size()])
		var typed: Array[Vector2i] = []     # 视图的落点框按锚点的相对格画
		for c in cells:
			typed.append((c as Vector2i) - (_plan["origin"] as Vector2i))
		_safe_view.set_preview(typed, _plan["origin"], true)
	else:
		_safe_view.clear_preview()
	lines.append(UiText.t("entrust_remote.uses") % _module.remote_left())
	lines.append(UiText.t("entrust_remote.final"))
	_info.text = "\n".join(lines)
	var base := flow.remote_entrust_why()
	_why.text = why_text(base) if base != "" else (why_text(why) if why != "" else ("" if _picked >= 0 else UiText.t("entrust_remote.none")))
	_confirm.disabled = _picked < 0 or _plan.is_empty() or why != "" or base != ""
	_cancel.disabled = _picked < 0
	_board_view.selected = {_picked: true} if _picked >= 0 and flow.run.board.has_item(_picked) else {}
	_board_view.queue_redraw()
	for c in _ground_box.get_children():
		(c as BaseButton).set_pressed_no_signal(int(c.get_meta(&"uid", -1)) == _picked)
