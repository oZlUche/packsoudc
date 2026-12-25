## 在地图上直接选点（作者 12-25）：能选的点亮着、套一圈转着的星环，别的压暗；点一个 = 选中，再点一次或点旁边那颗键 = 定下。
## 盖在地图屏最上面接住鼠标：点、拖、滚轮转给底下的 [MapView]，读数和别的键这时按不到。亮着的画在地图那一层（[method paint]）。
##
## 用法：[method open]，要选几个点给 [member need]，每一步哪些点能选由 [member offer] 回答；选齐并确认发 [signal confirmed]。
## 键盘和手柄（[KeyWalk]）只在亮着的点和这一层的键之间走。[method fan] 是另一种样子：点已经定了，几张牌围着它摆
class_name MapPick
extends Control

signal confirmed(chosen: Array[int])
signal cancelled
## 点了亮着、但现在用不了的
signal refused

const GOLD := Color("ffd978")
const DIM := Color(0.04, 0.05, 0.07, 0.62)
const RING := MapView.NODE_RADIUS + 10.0
## 选点时镜头四边留的空，底下多留一条给取消键
const ROOM := 64.0
const FOOT := 40.0
## 两个亮着的点在屏上至少隔这么远，再近就放大
const APART := MapView.NODE_RADIUS * 2.8
const MOVE_SEC := 0.25
const ARROW := 19.0
const BURST_SEC := 0.9

var view: MapView = null
var need := 1
## func(已选的点: Array[int]) -> Array：下一步能选哪些点
var offer: Callable
## func(已选的点: Array[int]) -> Dictionary：点 id → 会变成的几种，画在点旁边
var preview: Callable
var usable := true
var lit: Array[int] = []
var chosen: Array[int] = []

## 顶端栏连日晷伸到哪：镜头把点摆在它下面
var top := 0.0

var _go_text := ""
var _beside: Control = null     # 跟着点走的那一小块：确认键，或者围着点的几张牌
var _beside_id := -1
var _fanned := false
var _cancel: Button = null
var _before := []     # 进来时的镜头 [缩放, 平移]
var _put := []     # 这里摆的镜头；玩家自己动过就不还原
var _move: Tween = null
var _turn := 0.0


static func open(host: Control, on: MapView, go_text: String) -> MapPick:
	var me := MapPick.new()
	me.name = "MapPick"
	me.view = on
	me._go_text = go_text
	me.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(me)
	me.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	me._before = [on.zoom, on.pan]
	on.picker = me
	on.set_meta(&"key_skip", true)
	on.node_pressed.connect(me._on_node)
	return me


## 开始选。先设好 [member need]、[member offer]、[member preview]、[member usable]
func start() -> void:
	_cancel = UiTheme.make_stone_button(UiText.t("role.cancel"), cancelled.emit, false, Vector2(150, 46))
	_cancel.name = "Cancel"
	add_child(_cancel)
	_sync()


## 点 [param id] 已经定了：[param cards] 围着它摆，等玩家挑
func fan(id: int, cards: Control) -> void:
	_fanned = true
	lit = [id]
	chosen = [id]
	_put_beside(cards, id)
	_frame()


## 收掉。[param restore] = 镜头还原到进来时（玩家自己拖过、缩放过就不动）
func close(restore: bool) -> void:
	if view == null:
		return
	if _move != null:
		_move.kill()
	view.node_pressed.disconnect(_on_node)
	view.remove_meta(&"key_skip")
	view.picker = null
	view.star_forecast.clear()
	if restore and not _put.is_empty() and is_equal_approx(view.zoom, _put[0]) and view.pan.is_equal_approx(_put[1]):
		view.zoom = _before[0]
		view.pan = _before[1]
	view.queue_redraw()
	view = null
	hide()


#region 选
func _on_node(id: int, button: int, _shift: bool) -> void:
	if button == MOUSE_BUTTON_LEFT:
		press(id)


func press(id: int) -> void:
	if _fanned or view == null:
		return
	if id in chosen:
		if chosen.size() == need and id == chosen[-1]:
			confirm()
		else:
			chosen.resize(chosen.find(id))
			_sync()
	elif id in lit:
		if not usable:
			refused.emit()
			return
		if chosen.size() == need:
			chosen.pop_back()
		chosen.append(id)
		_sync()


func confirm() -> void:
	if chosen.size() == need:
		confirmed.emit(chosen.duplicate())


## 退一步：选了的先松开，没选就整个取消
func back() -> void:
	if _fanned:
		return
	if chosen.is_empty():
		cancelled.emit()
		return
	chosen.pop_back()
	_sync()


func _sync() -> void:
	var was := lit
	lit = []
	lit.assign(offer.call(chosen.slice(0, need - 1)))
	view.star_forecast = preview.call(chosen) if preview.is_valid() else {}
	_put_beside(null, -1)
	if chosen.size() == need:
		var go := UiTheme.make_stone_button(_go_text, confirm, true)
		go.name = "Go"
		_put_beside(go, chosen[-1])
	if lit != was:
		_frame()
	view.queue_redraw()


func _put_beside(what: Control, id: int) -> void:
	if _beside != null:
		_beside.queue_free()
	_beside = what
	_beside_id = id
	if what != null:
		add_child(what)
		_place()
#endregion


#region 镜头和摆位
func _room() -> Rect2:
	var r := view.safe_rect().grow(-ROOM)
	var head := maxf(top + RING + 12.0, r.position.y)
	r.size.y -= FOOT + head - r.position.y
	r.position.y = head
	return r


## 亮着的点（连同自己脚下）有的在画面外、或者挤在一起，就把镜头挪到都看得清的地方
func _frame() -> void:
	var pos := view.positions()
	var room := _room()
	var box := Rect2()
	var spots: Array[Vector2] = []
	for id: int in lit + chosen + [view.current_id]:
		if pos.has(id) and not pos[id] in spots:
			box = box.expand(pos[id]) if not spots.is_empty() else Rect2(pos[id], Vector2.ZERO)
			spots.append(pos[id])
	if spots.is_empty() or room.size.x <= 0.0 or room.size.y <= 0.0:
		return
	var near := INF
	for i in spots.size():
		for j in i:
			near = minf(near, spots[i].distance_to(spots[j]))
	var fit := minf(room.size.x / maxf(box.size.x, 1.0), room.size.y / maxf(box.size.y, 1.0))
	var zoom := clampf(minf(maxf(view.zoom, APART / maxf(near, 1.0)), fit), view.zoom_min(), MapView.ZOOM_MAX)
	var seen := Rect2(view.to_screen(box.position), box.size * view.zoom)
	if is_equal_approx(zoom, view.zoom) and room.encloses(seen):
		return
	_put = [zoom, room.get_center() - box.get_center() * zoom]
	view.stop_follow()
	if _move != null:
		_move.kill()
	if not view.animate_moves:
		_step_camera(1.0, zoom, _put[1])
		return
	_move = create_tween()
	_move.tween_method(_step_camera.bind(_put[0], _put[1], view.zoom, view.pan), 0.0, 1.0, MOVE_SEC).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _step_camera(k: float, zoom: float, pan: Vector2, from_zoom := 0.0, from_pan := Vector2.ZERO) -> void:
	if view == null:
		return
	view.zoom = lerpf(from_zoom, zoom, k)
	view.pan = from_pan.lerp(pan, k)
	view._clamp_pan()
	if k >= 1.0:
		_put = [view.zoom, view.pan]     # 纸边会把镜头夹回来一点，记夹过的
	view.queue_redraw()


func _process(delta: float) -> void:
	if view == null:
		return
	_turn = fmod(_turn + delta * 0.6, TAU)
	_place()


func _place() -> void:
	if _cancel != null:
		_cancel.size = _cancel.get_combined_minimum_size()
		_cancel.position = Vector2((size.x - _cancel.size.x) * 0.5, size.y - _cancel.size.y - 28.0)
	var pos := view.positions()
	if _beside == null or not pos.has(_beside_id):
		return
	var at := view.to_screen(pos[_beside_id])
	var box := _beside.get_combined_minimum_size()
	var gap := RING + (26.0 if _fanned else 22.0)
	var area := view.visible_rect().grow(-8.0)
	var p := Vector2(at.x - box.x * 0.5, at.y - gap - box.y)
	if p.y < area.position.y:
		p.y = at.y + gap + (30.0 if not view.star_forecast.is_empty() else 0.0)
	_beside.size = box
	_beside.position = p.clamp(area.position, (area.end - box).max(area.position))
#endregion


#region 鼠标、键盘
func _gui_input(event: InputEvent) -> void:
	if view == null:
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed:
		if _move != null:
			_move.kill()
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if view._left_down:
				view.cancel_left()     # 左键按着时右键 = 这一下不算（409）
			else:
				back()
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			for id in lit:
				if _arrow_at(id).distance_to(mb.position) <= ARROW:
					view.focus(id)
					accept_event()
					return
	if mb != null and mb.button_index == MOUSE_BUTTON_RIGHT:
		return
	if event is InputEventMouse:
		view._gui_input(event)
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and view != null:
		view.clear_hover()


## 每个点占一处，不能选的给空的 —— 第几处对哪个点始终不变
func key_spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if view == null or _fanned:
		return out
	var pos := view.positions()
	for id: int in pos:
		out.append(Rect2(view.to_screen(pos[id]), Vector2.ZERO).grow(MapView.KEY_HALF) if id in lit or id in chosen else Rect2())
	return out


func key_show(i: int) -> void:
	var pos := view.positions()
	var id: int = pos.keys()[i]
	if not view.visible_rect().grow(-MapView.KEY_HALF).has_point(view.to_screen(pos[id])):
		view.focus(id)


func key_home() -> int:
	return view.positions().keys().find(lit[0]) if view != null and not lit.is_empty() else 0
#endregion


#region 画（由 [method MapView._draw] 叫，画在地图那一层）
func paint(pos: Dictionary) -> void:
	view.draw_rect(Rect2(Vector2.ZERO, view.size), DIM)
	if chosen.size() == 2:
		_paint_link(view.to_screen(pos[chosen[0]]), view.to_screen(pos[chosen[1]]))
	for id: int in lit + chosen.filter(func(c: int) -> bool: return not c in lit):
		if pos.has(id):
			_paint_node(id, view.to_screen(pos[id]))
	var pawn := view.pawn_at()
	if not pawn.is_empty():
		view._draw_pawn(pawn["at"], MapView.PAWN_H, 1.0, 1.0, UiTheme.ART_MAP_PAWN)
	if _fanned and _beside != null:
		var from := view.to_screen(pos[_beside_id])
		for card: Control in _beside.get_children():
			var mid := _beside.position + card.position + Vector2(card.size.x * 0.5, card.size.y if _beside.position.y < from.y else 0.0)
			view.draw_line(from + (mid - from).normalized() * RING, mid, Color(GOLD, 0.8), 2.0, true)
	for id in lit:
		_paint_arrow(id, pos)


func _paint_node(id: int, p: Vector2) -> void:
	var on := id in chosen
	var hot := on or id == view.hovered()
	var beat := 0.5 + 0.5 * sin(view._pulse * 2.0)
	if usable:
		for i in 3:
			view.draw_circle(p, RING + 4.0 + i * 5.0, Color(GOLD, (0.16 if hot else 0.07) + 0.05 * beat))
	view._draw_node(view.graph.get_node(id), p)
	var ink := Color(GOLD, 1.0 if usable else 0.45)
	view.draw_arc(p, RING, 0.0, TAU, 56, ink, 4.0 if on else 2.5, true)
	if not usable:
		return
	for i in 4:     # 四颗星绕着环走
		star(view, p + Vector2.from_angle(_turn + TAU * i / 4.0) * RING, 8.0 if hot else 6.0 + beat, ink)


func _paint_link(a: Vector2, b: Vector2) -> void:
	var dir := (b - a).normalized()
	view._march_line(PackedVector2Array([a + dir * RING, b - dir * RING]), 5.0, Color(GOLD, 0.95), view._march)


static func star(on: CanvasItem, p: Vector2, r: float, ink: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(p + Vector2.from_angle(TAU * i / 8.0) * (r if i % 2 == 0 else r * 0.36))
	on.draw_colored_polygon(pts, ink)


## 亮着却在画面外的点：屏边箭头指过去；看得见 = INF
func _arrow_at(id: int) -> Vector2:
	var pos := view.positions()
	if not pos.has(id) or view.visible_rect().has_point(view.to_screen(pos[id])):
		return Vector2.INF
	var inner := view.safe_rect().grow(-ARROW - 18.0)
	return view.to_screen(pos[id]).clamp(inner.position, inner.end)


func _paint_arrow(id: int, pos: Dictionary) -> void:
	var at := _arrow_at(id)
	if at == Vector2.INF:
		return
	var dir := (view.to_screen(pos[id]) - at).normalized()
	var side := dir.orthogonal() * 8.0
	view.draw_colored_polygon(PackedVector2Array([at + dir * (ARROW + 13.0), at + dir * ARROW + side, at + dir * ARROW - side]), GOLD)
	view._draw_node(view.graph.get_node(id), at)
	view.draw_arc(at, ARROW + 2.0, 0.0, TAU, 40, GOLD, 2.0, true)


## 刚变过的点：一圈星光散开。[param left] = 还剩几秒
static func burst(on: MapView, p: Vector2, left: float) -> void:
	var k := 1.0 - left / BURST_SEC
	on.draw_arc(p, RING + 34.0 * k, 0.0, TAU, 56, Color(GOLD, 1.0 - k), 4.0 * (1.0 - k) + 1.0, true)
	for i in 8:
		star(on, p + Vector2.from_angle(TAU * i / 8.0 + k) * (RING + 44.0 * k), 9.0 * (1.0 - k) + 1.0, Color(GOLD, 1.0 - k))
#endregion
