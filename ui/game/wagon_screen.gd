## EXTRACT-01 货车的车厢：左边 4×4，右边背包，拖进去、双击都行（做法同 [CartScreen]）。
## 有装不上的，走之前列出来再问一声。收起就全退回背包
class_name WagonScreen
extends CartScreen

const LIST_MAX := 320.0

var _count: Label = null
var _ask_shade: Control = null


func open(payload: Dictionary) -> void:
	super.open(payload)
	flow.run.board.changed.connect(_refresh)


func _title() -> String:
	return WaysOutText.tx("wagon")


func _push_text() -> String:
	return WaysOutText.tx("go")


func _add_notes(left: Container) -> void:
	left.add_child(_wrapped(WaysOutText.tx("bed"), 16, UiPalette.FG, 300))
	_count = _wrapped("", 16, UiPalette.FG, 300)
	_count.name = "Count"
	left.add_child(_count)


## 搭车离开。有会丢的先列出来问；没有就直接走
func push() -> bool:
	if _ask_shade != null:
		return false
	var lost := RoadWagon.left_behind(flow.run)
	if lost.is_empty():
		return go()
	_ask_shade = _shade(0.7, true)
	_ask_shade.name = "WagonAsk"
	_ask_shade.z_index = 70     # 盖住悬浮窗
	var panel := _modal_panel(WaysOutText.tx("lose"), 20)
	_ask_shade.get_child(0).add_child(panel)
	var col := _vbox(12)
	panel.content.add_child(col)
	var rows := LedgerRows.new()
	rows.name = "Losses"
	for inst in lost:
		rows.add_row(Names.of_item(inst) + (" ×%d" % inst.stack_count() if inst.stack_count() > 1 else ""), "%d%s" % [ItemValue.of_instance(inst), LedgerRows.COIN])
	var scroll := UiTheme.vscroll()
	scroll.size_flags_vertical = Control.SIZE_FILL
	scroll.add_child(rows)
	scroll.custom_minimum_size = Vector2(420, minf(rows.get_combined_minimum_size().y, LIST_MAX))
	col.add_child(scroll)
	var sum := LedgerRows.new()
	sum.name = "Total"
	sum.add_row(WaysOutText.tx("total"), "%d%s" % [RoadWagon.worth(lost), LedgerRows.COIN])
	col.add_child(sum)
	var keys := _hbox(8)
	col.add_child(keys)
	var yes := ScrollKey.primary(WaysOutText.tx("lose_go"), go)
	KeyWalk.risky(yes)
	yes.name = "Go"
	keys.add_child(yes)
	keys.add_child(ScrollKey.make(WaysOutText.tx("back"), close_ask))
	return false


func close_ask() -> void:
	if _ask_shade != null:
		_ask_shade.queue_free()
		_ask_shade = null


func asking() -> bool:
	return _ask_shade != null


func go() -> bool:
	close_ask()
	var why := flow.leave_by_wagon()
	if why != "":
		warn(WaysOutText.tx("readonly" if why == "readonly" else "gone"))
	return why == ""


func escape() -> bool:
	if asking():
		close_ask()
		return true
	return to_map()


func _refresh() -> void:
	if _count == null or flow.run == null or flow.run.cart != _cart:
		return
	var lost := RoadWagon.left_behind(flow.run)
	_count.text = WaysOutText.tx("all_in") if lost.is_empty() else WaysOutText.tx("left") % [lost.size(), RoadWagon.worth(lost)]
