## AREA-EVEN-01 三选一：叠在地图上的一层。规则在 [SidePick]，这里只画和转交
class_name SidePickScreen
extends GameScreen


func open(_payload: Dictionary) -> void:
	var page := _centered_panel(Vector2.ZERO, 20)
	_frame_title(UiText.t("side_pick.title"))
	var ids: Array = flow.run.side_pick.items
	var row := StillLoftBox.drawer_row(flow.run, ids, "", true, func(_act: StringName, i: int) -> void: pick(i))
	page.add_child(row)
	_drawer_tips(row, ids)


## 挑一件：弹「获得」，确认了再往下
func pick(i: int) -> bool:
	var got := flow.side_pick_take(i)
	if got == null:
		return false
	_tip.hide_tip()
	_gift_page([got] as Array[ItemInstance], flow.side_pick_go)
	return true
