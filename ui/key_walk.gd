## KEYS-01 键盘和手柄走遍全游戏：方向键、十字键、左摇杆走到那边最近的一样东西，画面上框着它；确认 = 用鼠标在那儿点一下。
## 走得到的 = 这一刻鼠标点得到的（[method _hit] 照引擎找控件的顺序找），所以被弹窗盖住的走不过去，不接焦点的键和自绘的控件也走得到。
## 鼠标跟着挪到框着的地方（藏起来），悬停说明因此照常出。真的动了鼠标就全收起来。
##
## 全游戏的键：确认 = 回车 / 空格 / A，返回 = Esc / B，翻页 = PageUp、PageDown / 左右肩键，看详细 = I / View（等于右键）。
## 棋盘里按格走归 [BoardCursor]，走出边再回到这里。
##
## 控件可以自己说：`key_spots() -> Array[Rect2]`（一个控件里几处能点的，本地坐标），`key_show(i)`（把第几处挪进视野）；
## 说明文字里点得开的词（带下划线的）一个词是一处；键、牌面上的字要先看详细才走得进去。
## [method home] 标一屏打开时停在哪颗，[method pages] 标翻页的一对键
class_name KeyWalk
extends Node

const RING := Color("ffe08a")
## 自己发的鼠标事件记这个设备号，[BoardCursor] 不当成有人动了鼠标
const DEVICE := -77
const HOME := &"key_home"
const RISKY := &"key_risky"
const PAGE := &"key_page"
const DEAD := 0.5
const REPEAT_FIRST := 0.38
const REPEAT_NEXT := 0.11
const DIRS := {&"ui_left": Vector2.LEFT, &"ui_right": Vector2.RIGHT, &"ui_up": Vector2.UP, &"ui_down": Vector2.DOWN}
const PAD_DIRS := {JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT, JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN}
## 大过这么多（占视口）又包着别的能点的东西 = 底板，不算一颗键
const BACKDROP := 0.25
## 找字里的词时隔几个像素看一眼
const WORD_STEP := 4.0

## 正用键盘、手柄走着
static var on := false
static var _now: KeyWalk = null

## 框着的那个控件（空 = 没有）和它里面的第几处
var target: Control = null
var spot := 0

var _rect := Rect2()     # 框着的那块，在它那个视口里的坐标
var _view: Viewport = null
var _ring: Ring = null
var _aim := Vector2.INF     # 鼠标挪到了主窗口的哪儿（像素）
var _held := false     # 左键替玩家按着（手上拿着东西）
var _tick := 0
var _seen := {}     # 上一次看到的能走到的东西
var _past: Array[Dictionary] = []     # 走过的，弹窗关了回到原来那颗
var _repeat := 0.0
var _way := Vector2.ZERO     # 手柄推着的方向
var _fresh := 0     # 刚进一屏的这几下里，东西还在一样样摆出来：玩家没动过就重新挑默认的那颗
var _wish: WeakRef = null     # [method turn_to]
var _new_in := 0     # 看详细之后几帧里新冒出来的窗，走进去
var _inside: Control = null     # 看详细走进了这颗键里的字
var _words := {}     # 字块 id → 上一次量的词 {text, size, rects}


## 接到 [param tree] 上（重复调用不重复接）
static func install(tree: SceneTree) -> void:
	if tree == null or is_instance_valid(_now):
		return
	_now = KeyWalk.new()
	_now.name = "KeyWalk"
	_now.process_mode = Node.PROCESS_MODE_ALWAYS
	_join.call_deferred(tree)


static func _join(tree: SceneTree) -> void:
	if is_instance_valid(_now) and _now.get_parent() == null:
		tree.root.add_child(_now)


## 还没接上就要退出了：不接了（场景正在拆，根节点接不了新的）
static func drop_join() -> void:
	if is_instance_valid(_now) and _now.get_parent() == null:
		uninstall()


## 拆下来（测试：上一个套件开过整个游戏，别管到下一个套件的键）
static func uninstall() -> void:
	if is_instance_valid(_now):
		_now.free()
	_now = null


## 这一屏打开时先停在 [param c] 上；一屏标了几处，停在 [param rank] 最大的
static func home(c: Control, rank: int = 2) -> Control:
	if c != null:
		c.set_meta(HOME, rank)
	return c


## 事情做完了，框自己挪到下一颗该按的 [param c]
static func turn_to(c: Control) -> void:
	if on and is_instance_valid(_now) and c != null:
		_now._wish = weakref(c)


## 同一屏里换了一页：重新挑停哪儿
static func anew() -> void:
	if on and is_instance_valid(_now):
		_now.target = null
		_now._rect = Rect2()
		_now._past.clear()
		_now._seen.clear()
		_now._fresh = 20


## 会丢东西、花东西的键：打开时不停在它上面
static func risky(c: Control) -> Control:
	c.set_meta(RISKY, true)
	return c


## 页签、导航这类换地方的键：这一屏有别的可停就不默认停在它上面
static func aside(c: Control) -> Control:
	c.set_meta(HOME, -1)
	return c


## 翻页的一对键：上一页、下一页
static func pages(back: Control, next: Control) -> void:
	back.set_meta(PAGE, -1)
	next.set_meta(PAGE, 1)


## 棋盘的光标走出了边
static func leave_board(from: Control, way: Vector2i) -> bool:
	return on and is_instance_valid(_now) and _now._from_board(from, Vector2(way))


## 棋盘的光标停在 [param from] 上时按了看详细、翻页之类
static func walking() -> bool:
	return on and is_instance_valid(_now)


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	if _now == self:
		_now = null
		_set_on(false)


## 弹出来的窗自己收键：每扇挂一个听键的
func _on_node_added(n: Node) -> void:
	if n is Window and (n as Window).theme_type_variation != &"TooltipPanel" and n != get_tree().root:
		var ear := Ear.new()
		ear.walk = self
		n.add_child.call_deferred(ear, false, Node.INTERNAL_MODE_BACK)


#region 键
func _input(event: InputEvent) -> void:
	take(event, get_tree().root)


## 收到一下。[param at] = 从哪扇窗来的
func take(event: InputEvent, at: Viewport) -> void:
	if event.device == DEVICE:
		return
	if event is InputEventMouse:
		_mouse(event as InputEventMouse, at)
		return
	var pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	if event is InputEventKey and (event as InputEventKey).pressed:
		InputKeys.use_pad(false)
	elif pad and _loud(event):
		InputKeys.use_pad(true)
	if _do(event, at):
		at.set_input_as_handled()


static func _loud(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or absf((event as InputEventJoypadMotion).axis_value) > DEAD


func _mouse(event: InputEventMouse, at: Viewport) -> void:
	if not on:
		return
	if event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative == Vector2.ZERO or (_aim.is_finite() and _to_window(event.position, at).distance_to(_aim) < 4.0):
			return     # 自己挪过去的
	_set_on(false)
	InputKeys.use_pad(false)


## 做这一下。返回接没接
func _do(event: InputEvent, at: Viewport) -> bool:
	if not is_instance_valid(target):
		target = null     # 清单 174：刚关掉的窗上那颗键已经没了
	var top := front_view()
	if top is PopupMenu:     # 下拉单自己认方向键和回车，只差手柄的两颗
		if _pad(event, JOY_BUTTON_A):
			_type(KEY_ENTER)
		elif _pad(event, JOY_BUTTON_B):
			_type(KEY_ESCAPE)
		else:
			return false
		return true
	var way := _direction(event)
	var focus := at.gui_get_focus_owner()
	if _on_board(focus):
		return _board_key(event, focus)
	if way != Vector2.ZERO:
		if _typing(focus) and way.y == 0.0:
			return false
		if event is InputEventJoypadButton or event is InputEventJoypadMotion:
			_way = way
			_repeat = REPEAT_FIRST
		if not on:
			_set_on(true)
			_settle(true)
		elif target is Range and way.y == 0.0:
			_nudge(target as Range, way.x)
		else:
			step(way)
		return true
	var pad := event as InputEventJoypadButton
	var key := event as InputEventKey
	if key != null and key.echo:
		return on and key.is_action(InputKeys.CONFIRM) and not _typing(focus)
	if _is(event, InputKeys.CONFIRM, JOY_BUTTON_A):
		if pad != null and not on:
			_set_on(true)
			_settle(true)
		if not on or _typing(focus) or not _reachable():
			return pad != null
		if key != null and key.keycode == KEY_SPACE and target is MapView:
			return false     # 地图上空格是镜头回到自己
		if event.is_pressed():
			if _fresh > 0:
				_settle(false)
			if key != null and key.shift_pressed:
				_double()
			else:
				_press()
		else:
			_release()
		return true
	if pad != null:
		return _pad_key(pad)
	if key == null or not key.pressed:
		return false
	if on and key.keycode == KEY_TAB:
		_tab(-1 if key.shift_pressed else 1)
		return true
	if key.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
		return page(-1 if key.keycode == KEY_PAGEUP else 1)
	if on and InputKeys.is_key_of(key, InputKeys.DETAIL) and not _typing(focus):
		_detail()
		return true
	return false


func _pad_key(pad: InputEventJoypadButton) -> bool:
	if not pad.pressed:
		return false
	if not on:
		_set_on(true)
		_settle(true)
	match pad.button_index:
		JOY_BUTTON_B:
			_type(KEY_ESCAPE)
		JOY_BUTTON_BACK:
			_detail()
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
			var by := 1 if pad.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1
			if _carrying():
				_drag().rotate_dragged(by)
			elif target is MapView:
				return false     # 地图上是画路的笔
			else:
				page(by)
		JOY_BUTTON_X:
			if target is MapView:
				return false
			_double()
		_:
			return false
	return true


## 焦点在棋盘上：方向和确认归它自己，看详细归这里
func _board_key(event: InputEvent, board: Control) -> bool:
	var way := _direction(event)
	if way != Vector2.ZERO or _pad(event, JOY_BUTTON_A):
		if not on:
			_set_on(true)
			target = board
		if event is InputEventJoypadButton:
			_way = way
			_repeat = REPEAT_FIRST
		return false
	if on and not _carrying():     # 手上空着：两颗肩键、两颗翻页键照样翻页
		target = board
		for by: int in [-1, 1]:
			if _pad(event, JOY_BUTTON_LEFT_SHOULDER if by < 0 else JOY_BUTTON_RIGHT_SHOULDER) or (event is InputEventKey and event.is_pressed() and (event as InputEventKey).keycode == (KEY_PAGEUP if by < 0 else KEY_PAGEDOWN)):
				return page(by)
	if on and (_pad(event, JOY_BUTTON_BACK) or (event is InputEventKey and event.is_pressed() and not event.is_echo() and InputKeys.is_key_of(event as InputEventKey, InputKeys.DETAIL))):
		_detail()
		return true
	return false


static func _pad(event: InputEvent, button: JoyButton) -> bool:
	return event is InputEventJoypadButton and event.is_pressed() and (event as InputEventJoypadButton).button_index == button


static func _is(event: InputEvent, action: StringName, button: JoyButton) -> bool:
	return (event is InputEventKey and event.is_action(action)) or (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == button)


## 往哪边（松开不算；摇杆推住只算一下，接着推由 [method _process] 重复）
func _direction(event: InputEvent) -> Vector2:
	if event is InputEventJoypadMotion:
		var m := event as InputEventJoypadMotion
		if m.axis != JOY_AXIS_LEFT_X and m.axis != JOY_AXIS_LEFT_Y:
			return Vector2.ZERO
		var along := Vector2.RIGHT if m.axis == JOY_AXIS_LEFT_X else Vector2.DOWN
		if absf(m.axis_value) <= DEAD:
			if _way.dot(along) != 0.0:
				_way = Vector2.ZERO
			return Vector2.ZERO
		var way := along * signf(m.axis_value)
		return Vector2.ZERO if way == _way else way
	if event is InputEventJoypadButton:
		var b := (event as InputEventJoypadButton).button_index
		if PAD_DIRS.has(b) and not event.is_pressed():
			_way = Vector2.ZERO
		return PAD_DIRS.get(b, Vector2.ZERO) if event.is_pressed() else Vector2.ZERO
	if event is InputEventKey and not (event as InputEventKey).is_command_or_control_pressed():
		for action: StringName in DIRS:
			if event.is_action_pressed(action, true):
				return DIRS[action]
	return Vector2.ZERO


static func _typing(c: Control) -> bool:
	return c is TextEdit or (c is LineEdit and (c as LineEdit).is_editing())


static func _on_board(c: Control) -> bool:
	return c != null and c.has_node("Cursor") and (c.get_node("Cursor") as Object) is BoardCursor


## 替他按一下键盘上的键
func _type(code: Key) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.device = DEVICE
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		Input.parse_input_event(key)
#endregion


#region 走
func _set_on(v: bool) -> void:
	if on == v:
		return
	on = v
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if v else Input.MOUSE_MODE_VISIBLE
	if not v:
		_held = false
		_way = Vector2.ZERO
		_aim = Vector2.INF
		_past.clear()
		target = null
		_draw_ring()


func _process(delta: float) -> void:
	if not on:
		return
	if _way != Vector2.ZERO:
		_repeat -= delta
		if _repeat <= 0.0:
			_repeat = REPEAT_NEXT
			var focus := _focus()
			if _on_board(focus):
				(focus.get_node("Cursor") as BoardCursor).walk(Vector2i(_way))
			elif is_instance_valid(target) and target is Range and _way.y == 0.0:
				_nudge(target as Range, _way.x)
			else:
				step(_way)
	_tick += 1
	if _tick % (2 if _fresh > 0 else 6) == 0 or not is_instance_valid(target) or not target.is_visible_in_tree():
		_settle(false)
	else:
		_follow()
	if _tick % 12 == 0 and InputKeys.pad:
		KeyNames.relabel(get_tree().root)


## 现在收键的那个视口：最上面那扇开着的窗，没有就是主窗口
func front_view() -> Viewport:
	var root := get_tree().root
	var top: Viewport = root
	while true:
		var next: Viewport = null
		for w: Window in top.get_embedded_subwindows():
			if w.visible and w.theme_type_variation != &"TooltipPanel" and not w.unfocusable:
				next = w
		if next == null:
			return top
		top = next
	return top


func _focus() -> Control:
	return front_view().gui_get_focus_owner()


## 往 [param way] 走一处
func step(way: Vector2) -> void:
	_fresh = 0
	var all := spots()
	if not _still(all):
		_choose(all, true)
		return
	var here := {"c": target, "i": spot, "rect": _rect}
	var best := {}
	if _reading and _in_tip(target):     # 说明窗里先走窗里的，那边没有了才走出去
		best = next_of(all.filter(func(s: Dictionary) -> bool: return _in_tip(s["c"])), here, way)
	if best.is_empty():
		best = next_of(all, here, way)
	if not best.is_empty():
		_go(best)


## 从 [param at] 往 [param way] 走到 [param all] 里的哪处；没有 {}
static func next_of(all: Array[Dictionary], at: Dictionary, way: Vector2) -> Dictionary:
	var scroll := _scroller(at["c"])
	var best := {}
	var least := INF
	for s: Dictionary in all:
		if s["c"] == at["c"] and s["i"] == at["i"]:
			continue
		if s["off"] and not (s["c"] == at["c"] or (scroll != null and _scroller(s["c"]) == scroll)):
			continue
		var far := _far(at["rect"], s["rect"], way)
		if s["off"]:
			far += 1.0
		if far < least:
			least = far
			best = s
	return best


## [param to] 在 [param from] 的 [param way] 那边有多远；不在那边 INF
static func _far(from: Rect2, to: Rect2, way: Vector2) -> float:
	var gap := to.get_center() - from.get_center()
	var ahead := gap.dot(way)
	if ahead <= 4.0:
		return INF
	var across := way.orthogonal().abs()
	var a := Vector2(from.position.dot(across), from.end.dot(across))
	var b := Vector2(to.position.dot(across), to.end.dot(across))
	var side := maxf(0.0, maxf(b.x - a.y, a.x - b.y))
	var ends := maxf(0.0, (to.position.dot(way) - from.end.dot(way)) if way.x + way.y > 0.0 else (to.end.dot(way) - from.position.dot(way)))
	if ahead < side * 0.2:
		return INF
	var beside := 2000.0 if ends == 0.0 and side > ahead else 0.0     # 基本是旁边那一列的：这个方向上没别的才去
	return beside + ends + side * 2.5 + absf(gap.dot(across)) * 0.15 + ahead * 0.1


func _tab(by: int) -> void:
	var all := spots().filter(func(s: Dictionary) -> bool: return not s["off"])
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var p: Vector2 = a["rect"].position
		var q: Vector2 = b["rect"].position
		return p.x < q.x if absf(p.y - q.y) < 8.0 else p.y < q.y)
	if all.is_empty():
		return
	var at := all.find_custom(func(s: Dictionary) -> bool: return s["c"] == target and s["i"] == spot)
	_go(all[posmod(at + by, all.size())])


func _go(s: Dictionary) -> void:
	var was: Control = target if is_instance_valid(target) else null
	if was != null:
		_remember()
	if not (_reading and _in_tip(s["c"])):
		_shut_tips()
	if _inside != null and not (is_instance_valid(_inside) and _inside.is_ancestor_of(s["c"])):
		_inside = null
	target = s["c"]
	spot = s["i"]
	_rect = s["rect"]
	_view = target.get_viewport()
	if s["off"]:
		_show()
	if _on_board(target) and not _carrying():
		if was != null and was != target:
			_park()
		(target.get_node("Cursor") as BoardCursor).enter(_local_to_global(was, s))
	else:
		_let_go()
		_point()
	_draw_ring()


## 从哪儿走进棋盘：上一处的正中（没有就是那块棋盘的正中）
func _local_to_global(was: Control, s: Dictionary) -> Vector2:
	if is_instance_valid(was) and was != target and was.get_viewport() == _view and not _past.is_empty():
		return _view.get_canvas_transform().affine_inverse() * (_past[-1]["rect"] as Rect2).get_center()
	return _view.get_canvas_transform().affine_inverse() * (s["rect"] as Rect2).position


static func _in_tip(c: Node) -> bool:
	while c != null:
		if c is HoverTip.TipWindow:
			return true
		c = c.get_parent()
	return false


func _shut_tips() -> void:
	_reading = false
	for t in _tips:
		if is_instance_valid(t):
			(t as HoverTip).hide_tip()
	_tips.clear()


func _from_board(from: Control, way: Vector2) -> bool:
	target = from
	spot = 0
	var cur := from.get_node("Cursor") as BoardCursor
	_rect = from.get_global_transform_with_canvas() * cur.hand.rect(cur.cell)
	_view = from.get_viewport()
	var before := _rect
	step(way)
	return target != from or _rect != before


## 键盘走着的时候，引擎自己的焦点只留给打字的和棋盘
func _let_go() -> void:
	var f := _view.gui_get_focus_owner()
	if f != null and not (f == target and _typing(f)):
		f.release_focus()


func _remember() -> void:
	_past.append({"c": weakref(target), "i": spot, "rect": _rect, "kind": target.get_class(), "id": target.get_instance_id()})
	if _past.size() > 24:
		_past.pop_front()


## 看看框着的那处还在不在；不在就挑一处。[param fresh] = 刚开始走
func _settle(fresh: bool) -> void:
	var focus := _focus()
	if _typing(focus) and focus == target:
		_follow()
		return
	var all := spots()
	if _on_board(focus) and _carrying():
		target = focus
	elif fresh or not _still(all):
		_choose(all, fresh)
	else:
		var jump := _new_home(all)
		if jump.is_empty() and _fresh > 0:
			_fresh -= 1
			var h := home_of(all.filter(func(s: Dictionary) -> bool: return not s["off"]))
			if h["c"] != target and (int(h["c"].get_meta(HOME, 0)) > 0 or _is_main(h["c"])):
				jump = h
		if not jump.is_empty():
			_go(jump)
		elif _on_board(target) and target != focus and not _carrying():
			(target.get_node("Cursor") as BoardCursor).enter()
	_seen.clear()
	for s: Dictionary in all:
		if not s["off"]:
			_seen[s["c"].get_instance_id()] = true
	_new_in = maxi(0, _new_in - 1)
	_follow()


## 新开的一块里标了 [method home] 的那颗；看详细开出来的窗没标也算
func _new_home(all: Array[Dictionary]) -> Dictionary:
	if _wish != null:
		var c: Variant = _wish.get_ref()
		if c == null or not is_instance_valid(c) or (c as Control).is_queued_for_deletion():
			_wish = null
		for s: Dictionary in all:     # 正被弹窗盖着就等它关了再过去
			if s["c"] == c and not s["off"]:
				_wish = null
				_fresh = 0
				return s
	if _seen.is_empty() or _carrying():
		return {}
	for s: Dictionary in all:
		if not _seen.has(s["c"].get_instance_id()) and not s["off"] and (int(s["c"].get_meta(HOME, 0)) > 0 or (_new_in > 0 and s["c"] is BaseButton)):
			if _reading and not _in_tip(s["c"]):
				continue
			_new_in = 0
			return s
	if _new_in == 1 and _reading:     # 窗里一颗键都没有：停在第一处能点的上
		for s: Dictionary in all:
			if not s["off"] and _in_tip(s["c"]):
				return s
	return {}


func _still(all: Array[Dictionary]) -> bool:
	if not is_instance_valid(target):
		return false
	for s: Dictionary in all:
		if s["c"] == target and s["i"] == spot:
			_rect = s["rect"]
			return true
	return false


func _choose(all: Array[Dictionary], fresh: bool) -> void:
	var seen_all := all.filter(func(s: Dictionary) -> bool: return not s["off"])
	if seen_all.is_empty():
		target = null
		_draw_ring()
		return
	# 同一个地方重新摆了一遍：还停在那儿
	if not fresh and _rect.has_area():
		for s: Dictionary in seen_all:
			if (s["rect"] as Rect2).get_center().distance_to(_rect.get_center()) < 5.0 and int(s["c"].get_meta(HOME, 0)) <= 0:
				_go(s)
				return
	var body := seen_all.filter(func(s: Dictionary) -> bool: return int(s["c"].get_meta(HOME, 0)) >= 0)     # 导航一直在，不算
	var new_ones := body.filter(func(s: Dictionary) -> bool: return not _seen.has(s["c"].get_instance_id()))
	if fresh or new_ones.size() * 2 >= body.size() and not new_ones.is_empty():
		_fresh = 20
		_go(home_of(seen_all if fresh or new_ones.is_empty() else new_ones))
		return
	while not _past.is_empty():     # 弹窗关了：回到开它之前的那颗
		var p: Dictionary = _past.pop_back()
		for s: Dictionary in seen_all:
			if s["c"].get_instance_id() == p["id"] and s["i"] == p["i"]:
				_go(s)
				return
	var best: Dictionary = seen_all[0]
	for s: Dictionary in seen_all:
		if (s["rect"] as Rect2).get_center().distance_to(_rect.get_center()) < (best["rect"] as Rect2).get_center().distance_to(_rect.get_center()):
			best = s
	_go(best)


## 打开时停在哪颗：标过的；没标就是主键；再没有就是最靠上的那颗能按的。
## 灰着的不停
static func home_of(all: Array) -> Dictionary:
	var main := {}
	var first := {}
	var any := {}
	var marked := {}
	var rank := 0
	var spot_home := {}     # 地图：自己脚下那个点
	for s: Dictionary in all:
		var c: Control = s["c"]
		if (c is BaseButton and (c as BaseButton).disabled) or c.has_meta(RISKY):
			continue
		if c.has_method("key_home"):
			if c.call("key_home") == s["i"]:
				spot_home = s
			continue
		if int(c.get_meta(HOME, 0)) > rank:
			rank = int(c.get_meta(HOME))
			marked = s
		if main.is_empty() and _is_main(c):
			main = s
		if c is CrossKey or c.name == &"Close" or int(c.get_meta(HOME, 0)) < 0:
			continue     # 关闭键、导航不当默认
		if any.is_empty():
			any = s
		if not c is BaseButton:
			continue
		if first.is_empty() or (s["rect"] as Rect2).position.y < (first["rect"] as Rect2).position.y - 8.0:
			first = s
	if not marked.is_empty():
		return marked
	if not spot_home.is_empty():
		return spot_home
	if not main.is_empty():
		return main
	if first.is_empty():
		first = any
	if not first.is_empty():
		return first
	for s: Dictionary in all:     # 只剩导航和要小心的键：停在按下的那颗页签上
		if s["c"] is BaseButton and (s["c"] as BaseButton).button_pressed:
			all[0] = s
	return all[0]


static func _is_main(c: Control) -> bool:
	return (c is ScrollKey and (c as ScrollKey).primary_key) or c.theme_type_variation in [UiTheme.BUTTON_PRIMARY, UiTheme.BUTTON_HOME_PRIMARY, UiTheme.BUTTON_STONE_PRIMARY, UiTheme.BUTTON_SETUP_GO]
#endregion


#region 点
func _reachable() -> bool:
	var all := spots()
	if _still(all):
		return true
	_choose(all, true)
	return false     # 刚换了地方：这一下只让他看见停在哪儿


func _press() -> void:
	_fresh = 0
	if _held:     # 手上拿着：这一下是放下
		_held = false
		_mouse_button(MOUSE_BUTTON_LEFT, false)
		return
	var edit := target as LineEdit
	if edit != null:
		edit.grab_focus()
		edit.edit()
		return
	_point()
	_mouse_button(MOUSE_BUTTON_LEFT, true)
	_held = true


func _release() -> void:
	if not _held or _carrying():
		return     # 拿起来了：等下一次确认再放
	_held = false
	_mouse_button(MOUSE_BUTTON_LEFT, false)


func _double() -> void:
	if target is BaseButton:
		return     # 双击只管棋盘上的东西；按键归确认
	_point()
	_mouse_button(MOUSE_BUTTON_LEFT, true, true)
	_mouse_button(MOUSE_BUTTON_LEFT, false)


## 看详细：一件东西 = 钉住它的说明，走进那几颗键；别的 = 右键点一下
func _detail() -> void:
	var focus := _focus()
	if _on_board(focus):
		var cur := focus.get_node("Cursor") as BoardCursor
		target = focus
		_rect = focus.get_global_transform_with_canvas() * cur.hand.rect(cur.cell)
		_view = focus.get_viewport()
	elif not _reachable():
		return
	if _carrying():
		return
	_new_in = 4
	var view := target as ContainerView
	var tip := HoverTip.host_for(view) if view != null else null
	if tip != null:
		var at := view.get_global_transform_with_canvas().affine_inverse() * _rect.get_center()
		var uid := (view as InventoryView).uid_at_cell((view as InventoryView).cell_at_local(at)) if view is InventoryView else (view as GroundLayer).uid_at_local(at) if view is GroundLayer else -1
		if uid > 0:
			tip.pin_actions(view, uid)
			_reading = true
		return
	if _read_words():
		return
	_point()
	_mouse_button(MOUSE_BUTTON_RIGHT, true)
	_mouse_button(MOUSE_BUTTON_RIGHT, false)


## 键、牌面上带着能点开的词：走进去
func _read_words() -> bool:
	if not target is BaseButton:
		return false
	_inside = target
	for s: Dictionary in spots():
		if s["c"] is RichTextLabel and target.is_ancestor_of(s["c"]) and not s["off"]:
			_go(s)
			return true
	_inside = null
	return false


func _nudge(r: Range, by: float) -> void:
	if r is StoneSlider and not (r as StoneSlider).enabled:
		return
	var span := r.max_value - r.min_value     # 长的一下走二十分之一
	r.value += by * (span / 20.0 if r.step <= 0.0 else r.step * maxf(1.0, floorf(span / r.step / 20.0)))


## 翻页：标过的一对键；没有就问它所在的那一屏（`key_page(by) -> bool`）；再没有就滚一屏
func page(by: int) -> bool:
	var all := spots()
	for s: Dictionary in all:
		if int(s["c"].get_meta(PAGE, 0)) == by and not s["off"] and not (s["c"] as BaseButton).disabled:
			(s["c"] as BaseButton).pressed.emit()
			return true
	var n: Node = target if is_instance_valid(target) else (all[0]["c"] as Node if not all.is_empty() else null)
	while n != null:
		if n.has_method("key_page") and n.call("key_page", by):
			return true
		if n is HoverTip.TipWindow and (n as HoverTip.TipWindow).body.scroll_active:
			return roll((n as HoverTip.TipWindow).body, by)     # 正读着的长说明：只翻它，底下那一屏不动
		if n is ColorRect and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP and (n as Control).size.x >= (n as Control).get_viewport_rect().size.x:
			break     # 弹窗的压暗层：底下那一屏的页不动
		n = n.get_parent()
	var scroll: Control = null
	if is_instance_valid(target):
		scroll = target if target is RichTextLabel and can_roll(target, by) else _scroller(target)
	return roll(scroll if can_roll(scroll, by) else _big_scroll(by), by)


## 能上下滚的那根条：滚动框的，或自己带滚动条的长文字（战记）的；没有就是 null
static func _bar_of(c: Control) -> VScrollBar:
	if c is ScrollContainer and (c as ScrollContainer).vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		return (c as ScrollContainer).get_v_scroll_bar()
	if c is RichTextLabel and (c as RichTextLabel).scroll_active:
		return (c as RichTextLabel).get_v_scroll_bar()
	return null


## 往 [param by] 那边还滚得动吗
static func can_roll(c: Control, by: int) -> bool:
	var bar := _bar_of(c)
	if bar == null or not c.is_visible_in_tree():
		return false
	return bar.value > bar.min_value if by < 0 else bar.value + bar.page < bar.max_value - 1.0


static func roll(c: Control, by: int) -> bool:
	if not can_roll(c, by):
		return false
	_bar_of(c).value += int(by * c.size.y * 0.8)
	return true


## 露在最上面、还滚得动的那块里最大的一块（里面没有键的长文字也滚得到）
func _big_scroll(by: int) -> Control:
	var best: Control = null
	for row: Dictionary in _stack:
		var c := row["c"] as Control
		if not can_roll(c, by) or best != null and best.size.x * best.size.y >= c.size.x * c.size.y:
			continue
		var h: Node = _hit(c.get_global_transform_with_canvas() * (c.size * 0.5))
		while h != null and h != c:
			h = h.get_parent()
		if h == c:
			best = c
	return best


## 鼠标挪到框着的那块正中
func _point() -> void:
	var at := _rect.get_center()
	if is_instance_valid(target) and not _stack.is_empty():
		var open_at := _best_point(target, _rect)
		if open_at.is_finite():
			at = open_at
	_warp(at, _view)


func _warp(at: Vector2, view: Viewport) -> void:
	var px := _to_window(at, view)
	if _aim.is_finite() and px.distance_to(_aim) < 0.5:
		return
	var was := _aim if _aim.is_finite() else px - Vector2.ONE
	_aim = px
	Input.warp_mouse(px)
	var m := InputEventMouseMotion.new()
	m.device = DEVICE
	m.position = px
	m.global_position = px
	m.relative = px - was
	m.button_mask = MOUSE_BUTTON_MASK_LEFT if _held else 0
	Input.parse_input_event(m)


## 进了棋盘：鼠标让到角上，免得两处都亮
func _park() -> void:
	_warp(get_tree().root.get_visible_rect().size - Vector2.ONE, get_tree().root)


func _to_window(at: Vector2, view: Viewport) -> Vector2:
	var p := at
	var v := view
	while v is Window and v != get_tree().root:
		p = (v as Window).get_final_transform() * p + Vector2((v as Window).position)
		v = (v as Window).get_parent().get_viewport()
	return get_tree().root.get_final_transform() * p


func _mouse_button(which: MouseButton, down: bool, twice: bool = false) -> void:
	var b := InputEventMouseButton.new()
	b.device = DEVICE
	b.button_index = which
	b.pressed = down
	b.double_click = twice
	b.position = _aim
	b.global_position = _aim
	b.button_mask = (1 << (which - 1)) if down else 0
	Input.parse_input_event(b)


func _drag() -> DragLayer:
	for d in get_tree().get_nodes_in_group(DragLayer.GROUP):
		if (d as DragLayer).is_dragging():
			return d as DragLayer
	return null


func _carrying() -> bool:
	return _drag() != null
#endregion


#region 框
## 框着的那块挪了（滚动、展开、地图拖动）：框和鼠标跟过去
func _follow() -> void:
	if not is_instance_valid(target) or not target.is_visible_in_tree():
		return
	if _held and not _carrying() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_held = false     # 拿着的那件被 Esc 放回去了
	var r := _spot_rect(target, spot)
	if r.is_equal_approx(_rect) and _ring != null and _ring.shown == _lit():
		return
	_rect = r
	if _lit():
		_point()
	_draw_ring()


func _lit() -> bool:
	return on and is_instance_valid(target) and not (_on_board(target) and not _held)


func _draw_ring() -> void:
	if _ring == null:
		_ring = Ring.new()
	var home_view := _view if _view != null and is_instance_valid(_view) else get_tree().root
	if _ring.get_parent() != home_view:
		if _ring.get_parent() != null:
			_ring.get_parent().remove_child(_ring)
		home_view.add_child.call_deferred(_ring)
	_ring.shown = _lit()
	_ring.at = _rect
	_ring.refresh()


func _show() -> void:
	if target.has_method("key_show"):
		target.call("key_show", spot)
	var s := _scroller(target)
	while s != null:
		s.ensure_control_visible(target)
		if target.has_method("key_spots"):
			var r := _spot_rect(target, spot)
			var box := s.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, s.size)
			if r.end.y > box.end.y:
				s.scroll_vertical += int(r.end.y - box.end.y)
			elif r.position.y < box.position.y:
				s.scroll_vertical -= int(box.position.y - r.position.y)
		s = _scroller(s)
	_rect = _spot_rect(target, spot)


static func _scroller(c: Node) -> ScrollContainer:
	var n := c.get_parent()
	while n != null:
		if n is ScrollContainer:
			return n as ScrollContainer
		n = n.get_parent()
	return null


func _spot_rect(c: Control, i: int) -> Rect2:
	var local := Rect2(Vector2.ZERO, c.size)
	var several := _several(c)
	if i < several.size():
		local = several[i]
	return c.get_global_transform_with_canvas() * local


## 一个控件里的几处；空 = 整个是一处
func _several(c: Control) -> Array:
	if c is GroundLayer and _carrying():     # 拿着东西：底下正中那一块地，放下就是扔到地上
		return [Rect2(c.size.x * 0.5 - 60.0, c.size.y - 80.0, 120.0, 60.0)] if _drag().drop_outside_to_stash else []
	if c.has_method("key_spots"):
		return c.call("key_spots")
	if c is RichTextLabel:
		return _words_of(c as RichTextLabel)
	if _on_board(c) and _carrying():
		var hand := (c.get_node("Cursor") as BoardCursor).hand
		var out: Array[Rect2] = []
		for y in hand.size().y:
			for x in hand.size().x:
				out.append(hand.rect(Vector2i(x, y)))
		return out
	return []


## 字块里点得开的词各在哪（折成两行的算两处）。引擎不报词的位置，只报某一点上鼠标是不是手形，所以一行行扫过去
func _words_of(l: RichTextLabel) -> Array[Rect2]:
	if l.meta_clicked.get_connections().is_empty() or not l.text.contains("[url="):
		return []
	var top := l.get_v_scroll_bar().value if l.scroll_active else 0.0
	var had: Dictionary = _words.get(l.get_instance_id(), {})
	if not had.is_empty() and had["text"] == l.text and had["size"] == l.size and had["top"] == top:
		return had["rects"]
	var out: Array[Rect2] = []
	for i in l.get_line_count():
		var y := l.get_line_offset(i) - top
		var h := float(l.get_line_height(i))
		if y + h * 0.5 < 0.0 or y + h * 0.5 > l.size.y:
			continue
		var from := -1.0
		var x := 0.0
		while x <= l.size.x + WORD_STEP:
			var on_word := x < l.size.x and l.get_cursor_shape(Vector2(x, y + h * 0.5)) == Control.CURSOR_POINTING_HAND
			if on_word and from < 0.0:
				from = x
			elif not on_word and from >= 0.0:
				out.append(Rect2(from, y, x - from, h))
				from = -1.0
			x += WORD_STEP
	if _words.size() > 200:
		_words.clear()
	_words[l.get_instance_id()] = {"text": l.text, "size": l.size, "top": top, "rects": out}
	return out


## 这块字里的词现在走得到吗：键、牌面上的要先看详细（不然走一排牌要一个词一个词地过）
func _walks_words(l: RichTextLabel) -> bool:
	if _words_of(l).is_empty():
		return false
	var n := l.get_parent()
	while n != null:
		if n is BaseButton:
			return n == _inside
		n = n.get_parent()
	return true
#endregion


#region 哪些走得到
var _tips := {}     # 开着说明窗的 [HoverTip]
var _reading := false     # 按了看详细，正走在说明窗里
var _stack: Array[Dictionary] = []     # 这一刻接鼠标的控件，后面的在上面


## 现在走得到的：[c 控件, i 第几处, rect 在视口里的框, off 滚到外面去了]
func spots() -> Array[Dictionary]:
	var view := front_view()
	_stack.clear()
	_tips.clear()
	var layers := {}
	_gather(view, Rect2(-1e6, -1e6, 2e6, 2e6), 0, layers)
	var order := layers.keys()
	order.sort()
	for l: int in order:
		_stack.append_array(layers[l])
	var room := view.get_visible_rect()
	var kinds := {}
	for e: Dictionary in _stack:
		var k := _kind(e["c"])
		if e["c"] is RichTextLabel and _walks_words(e["c"]):
			k = 3
		if k > 0:
			kinds[e["c"]] = k
	var holds := {}     # 里面还包着能点的东西
	var wraps := {}     # 里面那个自己报了好几处：外框不再另算一处
	for c: Control in kinds:
		var n := c.get_parent()
		if c.has_method("key_spots") or c is RichTextLabel:
			while n is Control and not wraps.has(n):
				wraps[n] = true
				n = n.get_parent()
			n = c.get_parent()
		while n != null and not holds.has(n):
			holds[n] = true
			n = n.get_parent()
	var out: Array[Dictionary] = []
	var carrying := _carrying()
	for e: Dictionary in _stack:
		var c: Control = e["c"]
		if not kinds.has(c):
			continue
		var whole := c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)
		var many := c.has_method("key_spots") or c is RichTextLabel
		if not many and (holds.has(c) and kinds[c] == 1 or wraps.has(c) and kinds[c] < 3):
			continue
		if not many and holds.has(c) and whole.get_area() > room.get_area() * BACKDROP:
			continue
		if not many and kinds[c] < 3 and whole.get_area() > room.get_area() * BACKDROP:
			continue
		var several := _several(c)
		if carrying and several.is_empty():
			continue     # 手上拿着东西只走能放的地方
		if several.is_empty() and not many:
			several = [Rect2(Vector2.ZERO, c.size)]
		var clip: Rect2 = (e["clip"] as Rect2).intersection(room)
		var to := c.get_global_transform_with_canvas()
		for i in several.size():
			var r: Rect2 = to * (several[i] as Rect2)
			if not r.has_area():
				continue
			var cut := r.intersection(clip)
			var off := cut.get_area() < r.get_area() * 0.5
			if off:
				if _scroller(c) == null and not c.has_method("key_show"):
					continue
			elif not (carrying and c is GroundLayer) and not _best_point(c, cut).is_finite():
				continue
			out.append({"c": c, "i": i, "rect": r, "off": off})
	return out


## 能走到的几种：3 = 键、输入框、滑条、棋盘；2 = 自己收鼠标的；1 = 只有悬停说明；0 = 不是
static func _kind(c: Control) -> int:
	if c.has_meta(&"key_skip"):
		return 0
	if c is ScrollBar or c is ProgressBar or c is RichTextLabel:
		return 0
	if c is BaseButton or c is LineEdit or c is TextEdit or c is Range or c.has_method("key_spots") or _on_board(c):
		return 3
	if c.gui_input.get_connections().size() > 0 or (c.get_script() != null and c.has_method("_gui_input")) or c.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND:
		return 2
	if c.tooltip_text != "" or c.mouse_entered.get_connections().size() > 0:
		return 1
	return 0


func _gather(n: Node, clip: Rect2, layer: int, layers: Dictionary) -> void:
	for child in n.get_children(true):
		if child is Window or child == _ring:
			continue
		if child is HoverTip.TipWindow and (child as Control).visible and child.get_parent() is HoverTip:
			_tips[child.get_parent()] = true
			if not _reading:
				continue     # 自己停出来的说明不挡路，一走就收
		var on_layer := layer
		var inside := clip
		if child is CanvasLayer:
			if not (child as CanvasLayer).visible:
				continue
			on_layer = (child as CanvasLayer).layer
		elif child is CanvasItem and not (child as CanvasItem).visible:
			continue
		var c := child as Control
		if c != null:
			if c.get_mouse_filter_with_override() != Control.MOUSE_FILTER_IGNORE:
				if not layers.has(on_layer):
					layers[on_layer] = []
				layers[on_layer].append({"c": c, "clip": clip})
			if c.clip_contents:
				inside = clip.intersection(c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size))
		_gather(child, inside, on_layer, layers)


## 鼠标点 [param at] 会点到谁
func _hit(at: Vector2) -> Control:
	for i in range(_stack.size() - 1, -1, -1):
		var c: Control = _stack[i]["c"]
		if not is_instance_valid(c) or not (_stack[i]["clip"] as Rect2).has_point(at):
			continue
		var p := c.get_global_transform_with_canvas().affine_inverse() * at
		if c.get_script() != null and c.has_method("_has_point"):
			if c.call("_has_point", p):
				return c
		elif Rect2(Vector2.ZERO, c.size).has_point(p):
			return c
	return null


## [param r] 里哪一点点得到 [param c]：先试正中，再试四角往里；都不行 = 被盖着
func _best_point(c: Control, r: Rect2) -> Vector2:
	for k: Vector2 in [Vector2(0.5, 0.5), Vector2(0.5, 0.2), Vector2(0.2, 0.5), Vector2(0.8, 0.5), Vector2(0.5, 0.8), Vector2(0.1, 0.1), Vector2(0.9, 0.9), Vector2(0.9, 0.1), Vector2(0.1, 0.9)]:
		var p := r.position + r.size * k
		var h := _hit(p)
		while h != null and h != c and h.mouse_filter == Control.MOUSE_FILTER_PASS:
			h = h.get_parent() as Control
		if h == c:
			return p
	return Vector2.INF
#endregion


## 弹窗里收键的那只
class Ear extends Node:
	var walk: KeyWalk = null

	func _input(event: InputEvent) -> void:
		if is_instance_valid(walk) and walk.is_inside_tree():
			walk.take(event, get_viewport())


## 画在最上面的那圈
class Ring extends CanvasLayer:
	var shown := false
	var at := Rect2()
	var _pen := Control.new()

	func _init() -> void:
		layer = 120
		_pen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pen.draw.connect(_paint)
		add_child(_pen)

	func refresh() -> void:
		visible = shown
		_pen.queue_redraw()

	func _paint() -> void:
		var r := at.grow(3.0)
		_pen.draw_rect(r, Color(0, 0, 0, 0.7), false, 5.0)
		_pen.draw_rect(r, RING, false, 2.5)
