## MARK-01：地图屏上的那支笔 —— 右键插旗拔旗；按住画路的键拖或者点，画打算走的路。规则在 [MapPen]，画在 [PenMarks]。
##
## 手柄：方向键在点之间挪，X 插旗，Y 往后画一步，左肩键退一步，右肩键换旗
class_name MapMarks
extends Node

## 地图屏（[code]map_screen.gd[/code] 没有类名）
var screen: Variant
var bar: PenBar
var _view: MapView
## 笔压着的那个点；-1 = 没压着
var _at := -1
## 从脚下起笔、还没拖出去
var _fresh := false
## 这一下右键已经用来停住连走了
var _stopped := false


func setup(p_screen: Variant, view: MapView) -> void:
	name = "MapMarks"
	screen = p_screen
	_view = view
	bar = PenBar.new()
	bar.visible = false
	screen.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -16
	bar.picked.connect(pick)
	bar.wiped.connect(wipe)
	view.pen_pressed.connect(press)
	view.pen_dragged.connect(drag)
	view.pen_released.connect(release)
	view.right_pressed.connect(func() -> void: _stopped = screen.stop_walk())


func pen() -> MapPen:
	return (screen.flow.run as RunState).pen if screen.flow.run != null else null


## 照现在的局面重算、重画
func sync() -> void:
	var p := pen()
	_view.pen = p
	_view.pen_bill = p.bill(screen.flow.run) if p != null else {}
	_view.queue_redraw()
	if p != null:
		bar.show_pen(p)


func _done() -> void:
	sync()
	screen.flow.save()


#region 旗
func flag(id: int) -> void:
	if _stopped:
		_stopped = false
		return
	if not pen().toggle_flag(id):
		screen.say(UiText.t("pen.full") % MapPen.FLAGS)
		return
	_done()


func pick(kind: int) -> void:
	pen().kind = kind
	_done()


func wipe() -> void:
	pen().erase_route()
	_done()
#endregion


#region 路
func _foot() -> int:
	var run: RunState = screen.flow.run
	return run.travel.current_id if run != null and run.phase == RunState.Phase.ON_MAP and run.travel != null else -1


func press(id: int) -> void:
	if _foot() < 0 or screen.walking():
		return
	_at = id
	_fresh = id == _foot()
	if not _fresh:
		_add(id)
	sync()


func drag(id: int) -> void:
	if _at < 0 or id == _at:
		return
	var p := pen()
	if _fresh:
		_fresh = false
		p.start(_foot())
	_at = id
	if p.route.size() >= 2 and p.route[-2] == id:
		p.route.pop_back()     # 往回拖 = 擦掉刚画的
	else:
		_add(id)
	sync()


func release() -> void:
	if _at < 0:
		return
	if _fresh and pen().steps() > 0:
		_add(_at)     # 点脚下 = 画回脚下
	_at = -1
	_fresh = false
	pen().tidy()
	_done()


func _add(id: int) -> void:
	var p := pen()
	if p.route.is_empty():
		p.start(_foot())
	if p.steps() >= MapPen.STEPS and id != p.route[-1]:
		screen.say(UiText.t("pen.long") % MapPen.STEPS)
		return
	p.add(screen.flow.run.map, id)
#endregion


#region 手柄
## 用掉了返回 true
func pad(button: int) -> bool:
	var dirs := {JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT}
	if dirs.has(button):
		_view.point_at(_view.next_node(_view.hovered() if _view.hovered() >= 0 else _view.current_id, dirs[button]))
		return true
	match button:
		JOY_BUTTON_X:
			_stopped = screen.stop_walk()
			if _view.hovered() >= 0:
				flag(_view.hovered())
		JOY_BUTTON_Y:
			if _view.hovered() >= 0:
				press(_view.hovered())
				release()
		JOY_BUTTON_LEFT_SHOULDER:
			pen().back()
			_done()
		JOY_BUTTON_RIGHT_SHOULDER:
			pick((pen().kind + 1) % MapPen.KINDS)
		_:
			return false
	return true
#endregion
