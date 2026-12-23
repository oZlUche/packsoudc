## MOD-650：一条按住期间动镜头的走法，拆成逐帧的小步（工具每帧走一步，测试一口气走完）。
## 每步之后记一行：屏幕坐标、镜头变换（缩放、平移、视图尺寸）、指针下的节点、这一帧发出的地图信号、站在哪、走了几步、费用。
## 宿主给：push（事件交给视口真分发）、resize（改视口尺寸）、state（{cur, steps, cost}）、walkable（此刻能走的点）。
## 视图不写类型（核心层不认界面类名）
class_name Mod650Bench
extends RefCounted

var view = null
var host: Dictionary = {}
var gate: Mod650Gate = null
var plan: Dictionary = {}
var steps: Array = []
var rows: Array = []
var signals: Array = []
var p := Vector2.ZERO
var want := Vector2.ZERO
var intent := ""
var achieved := ""
var note := ""
var _b := -1
var _next_at := Vector2.ZERO
var _next_id := -1


## [param p_plan]：{target: walk/blank/current, change: same/out/other, cam: pan/wheel/resize/none, move: 像素, cancel: 右键取消, next: 之后正常点一下}
const WHEEL_NOTCHES := 3


func setup(p_view, p_host: Dictionary, p_plan: Dictionary, p_gate: Mod650Gate = null) -> Mod650Bench:
	view = p_view
	host = p_host
	plan = p_plan
	gate = p_gate
	for sg in ["node_pressed", "empty_pressed", "edge_pressed", "slot_pressed", "right_pressed"]:
		view.connect(sg, _on_signal.bind(sg))
	_pick()
	steps = [["指针挪到按下点", _motion.bind(p)], ["左键按下", _button.bind(MOUSE_BUTTON_LEFT, true, p)],
		["镜头：%s" % _cam_name(), _cam]]
	var mv := int(plan.get("move", 0))
	if mv != 0:
		steps.append(["指针挪 %d 像素" % mv, _motion.bind(p + Vector2(mv, 0))])
	if bool(plan.get("cancel", false)):
		steps.append(["右键按下（取消）", _button.bind(MOUSE_BUTTON_RIGHT, true, p + Vector2(mv, 0))])
		steps.append(["右键松开", _button.bind(MOUSE_BUTTON_RIGHT, false, p + Vector2(mv, 0))])
	steps.append(["左键松开", _button.bind(MOUSE_BUTTON_LEFT, false, p + Vector2(mv, 0))])
	steps.append(["看结果", func() -> void: pass])
	if bool(plan.get("next", false)):
		steps.append(["下一次：指针挪到可走点", _next_motion])
		steps.append(["下一次：左键按下", func() -> void: _button(MOUSE_BUTTON_LEFT, true, _next_at)])
		steps.append(["下一次：左键松开", func() -> void: _button(MOUSE_BUTTON_LEFT, false, _next_at)])
		steps.append(["下一次：看结果", func() -> void: pass])
	return self


func done() -> bool:
	return rows.size() >= steps.size()


## 走一步、记一行
func step() -> void:
	act()
	record()


## 只做这一步的动作（整局场景里要等几帧让布局、跟随跑完再 [method record]）
func act() -> void:
	signals.clear()
	(steps[rows.size()][1] as Callable).call()


func record() -> void:
	_record(String(steps[rows.size()][0]))


func run_all() -> Mod650Bench:
	while not done():
		step()
	return self


func detach() -> void:
	for sg in ["node_pressed", "empty_pressed", "edge_pressed", "slot_pressed", "right_pressed"]:
		for c in view.get_signal_connection_list(sg):
			if (c["callable"] as Callable).get_object() == self:
				view.disconnect(sg, c["callable"])


func _on_signal(a = null, b = null, c = null, sg: String = "") -> void:
	var args: Array = [a, b, c]
	var name_ := sg
	if a is String:
		name_ = a
		args = []
	elif b is String:
		name_ = b
		args = [a]
	elif c is String:
		name_ = c
		args = [a, b]
	var parts: Array[String] = []
	for x in args:
		parts.append(("%d—%d" % [int(x.from_id), int(x.to_id)]) if x is Object else str(x))
	signals.append("%s(%s)" % [name_, ", ".join(parts)])


## 这一下的目标与镜头要压到的画布点
func _pick() -> void:
	var cur: int = int(host["state"].call()["cur"])
	var walk: Array = host["walkable"].call()
	var pos: Dictionary = view.positions()
	var a := -1
	var other := -1
	for id in walk:
		if int(id) != cur and pos.has(int(id)) and _visible(view.to_screen(pos[int(id)])):
			if a < 0:
				a = int(id)
			elif other < 0:
				other = int(id)
	var t := String(plan["target"])
	if t == "walk":
		_b = a
		p = view.to_screen(pos[a])
	elif t == "current":
		_b = cur
		p = view.to_screen(pos[cur])
	else:
		_b = -1
		var near: Vector2 = view.to_screen(pos[cur]).lerp(view.to_screen(pos[a]), 0.5) + Vector2(0, 46)
		p = view.to_screen(Mod650Cam.blank_near(view, near))
	var ch := String(plan["change"])
	if ch == "same":
		intent = "目标不变"
		want = view.to_canvas(p) + Vector2(3.0, 2.0) / float(view.zoom)
		if _b < 0:
			want = Mod650Cam.blank_near(view, p + Vector2(30, 20))
	elif ch == "out":
		if _b < 0:
			intent = "空白换成当前点"
			want = pos[cur]
		else:
			intent = "移出"
			want = Mod650Cam.blank_near(view, p + Vector2(0, 40))
	else:
		var to := other if _b == a else a
		if to < 0:
			intent = "换成另一可走点（视图里没有第二个可走点，改成移出）"
			want = Mod650Cam.blank_near(view, p + Vector2(0, 40))
		else:
			intent = "换成另一可走点 %d" % to
			want = pos[to]


func _visible(s: Vector2) -> bool:
	var r := Rect2(Vector2.ZERO, Vector2(view.size)).grow(-60.0)
	return r.has_point(s)


func _cam_name() -> String:
	return {"pan": "程序平移", "zoom": "程序缩放", "wheel": "滚轮缩放", "resize": "窗口改尺寸", "none": "不动"}.get(String(plan.get("cam", "none")), "不动")


func _cam() -> void:
	var cam := String(plan.get("cam", "none"))
	if cam == "pan":
		view.pan = Mod650Cam.pan_for(view, p, want)
		view.call("_clamp_pan")
		view.queue_redraw()
	elif cam == "zoom":
		var pick := Mod650Cam.wheel_plan(view, p, want)
		var f := pow(Mod650Cam.WHEEL_IN, float(int(pick["notches"])))
		note = "程序缩放：围着 %s ×%.2f" % [str((pick["at"] as Vector2).round()), f]
		view.zoom_at(pick["at"], f)
	elif cam == "wheel":
		note = "指针原地滚 %d 格" % WHEEL_NOTCHES
		for _i in WHEEL_NOTCHES:
			_button(MOUSE_BUTTON_WHEEL_UP, true, p)
			_button(MOUSE_BUTTON_WHEEL_UP, false, p)
	elif cam == "resize":
		var shift: Vector2 = p - (want * float(view.zoom) + Vector2(view.pan))
		host["resize"].call(Mod650Cam.size_for(view, shift))
	var now := int(view.node_at(view.to_canvas(p)))
	achieved = "压着 %s" % (("节点 %d" % now) if now >= 0 else "空白")


func _next_motion() -> void:
	var cur: int = int(host["state"].call()["cur"])
	var pos: Dictionary = view.positions()
	_next_id = -1
	for id in host["walkable"].call():
		if int(id) != cur and pos.has(int(id)) and _visible(view.to_screen(pos[int(id)])):
			_next_id = int(id)
			break
	_next_at = view.to_screen(pos[_next_id]) if _next_id >= 0 else Vector2(view.size) * 0.5
	_motion(_next_at)


func _motion(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	host["push"].call(e)


func _button(button: int, down: bool, at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button as MouseButton
	e.pressed = down
	e.position = at
	e.global_position = at
	if down and button == MOUSE_BUTTON_LEFT:
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
	host["push"].call(e)


func _record(what: String) -> void:
	var st: Dictionary = host["state"].call()
	var at := p + Vector2(int(plan.get("move", 0)), 0)
	if what.begins_with("下一次"):
		at = _next_at
	var under := int(view.node_at(view.to_canvas(at)))
	rows.append({"step": what, "screen": at, "zoom": float(view.zoom), "pan": Vector2(view.pan), "size": Vector2(view.size),
		"under": under, "signals": ", ".join(signals), "cur": int(st["cur"]), "steps": int(st["steps"]), "cost": st.get("cost", 0),
		"held": bool(view.get("_left_down")), "drag": bool(view.get("_dragging")), "note": note if what.begins_with("镜头") else ""})
