## MOD-611：盯着一个地图视图（宿主或本卡的副本，由调用方造好、注入；core 不认识界面）看改尺寸前后的视野。
## 每次改尺寸记：尺寸、缩放、平移、窗口中央对着的地图点（锚点）、是否整图放得下、纸面夹边量、
## 最小缩放修正，并按「局部图保留中央所看的位置、整图放得下照常居中」自己判；再点中央最近的点与它的一个邻点。
class_name Mod611Probe
extends RefCounted

## 锚点漂移不超过这么多屏幕像素算保留
const KEEP_PX := 0.5

var view = null
## 视图点出来的节点号（node_pressed）
var hits: Array[int] = []


func _init(v) -> void:
	view = v
	view.node_pressed.connect(func(id: int, _b: int, _s: bool) -> void: hits.append(id))


func snap() -> Dictionary:
	var sz: Vector2 = view.size
	var safe: Rect2 = view.safe_rect()
	return {"size": sz, "zoom": float(view.zoom), "pan": view.pan, "anchor": view.to_canvas(sz / 2.0),
		"safe_anchor": view.to_canvas(safe.get_center()), "last": view.get("_last_size"), "fits": bool(view._fits()),
		"paper": view.paper(), "zoom_min": float(view.zoom_min())}


## 本卡自己算的「纸面夹边」：照 192 的软限制，纸的任一边不越过安全区中线
func clamp_pan(p: Vector2, zoom: float) -> Vector2:
	var paper: Rect2 = view.paper()
	if not paper.has_area():
		return p
	var c: Vector2 = view.safe_rect().get_center()
	return Vector2(clampf(p.x, c.x - paper.end.x * zoom, c.x - paper.position.x * zoom),
		clampf(p.y, c.y - paper.end.y * zoom, c.y - paper.position.y * zoom))


## 整图居中时的平移
func center_pan(zoom: float) -> Vector2:
	var safe: Rect2 = view.safe_rect()
	return safe.position + (safe.size - view.canvas_rect().size * zoom) / 2.0


## 一次改尺寸的判定。before / after = snap()；[param lock_id] ≥ 0 = 按住空格锁在这个点上（该看见的是它在正中）
func judge(before: Dictionary, after: Dictionary, lock_id := -1) -> Dictionary:
	var z := float(after.zoom)
	var keep: Vector2 = (after.size as Vector2) / 2.0 - (before.anchor as Vector2) * z
	var drift := ((after.anchor as Vector2) - (before.anchor as Vector2)) * z
	var want := "整图居中" if bool(after.fits) else "保留中央"
	var got := ""
	var pan: Vector2 = after.pan
	if lock_id >= 0:
		want = "锁定回正"
		got = "锁定回正" if pan.distance_to(view.focus_pan(lock_id)) <= KEEP_PX else "跳走"
	elif not is_equal_approx(z, float(before.zoom)):
		got = "最小缩放修正"
	elif bool(after.fits) and pan.distance_to(center_pan(z)) <= KEEP_PX:
		got = "整图居中"
	elif drift.length() <= KEEP_PX:
		got = "保留中央"
	elif pan.distance_to(clamp_pan(keep, z)) <= KEEP_PX:
		got = "纸面夹边"
	elif (before.last as Vector2) == Vector2.ZERO and pan.distance_to(center_pan(z)) <= KEEP_PX:
		got = "首次尺寸：整图居中"
	elif pan.distance_to(center_pan(z)) <= KEEP_PX:
		got = "整图居中"
	else:
		got = "跳走"
	return {"want": want, "got": got, "ok": want == got or got == "纸面夹边" or got == "最小缩放修正",
		"drift": drift, "clamp": pan - keep if got == "纸面夹边" else Vector2.ZERO,
		"zoom_fix": z - float(before.zoom)}


## 点一下屏幕上的某点（左键按下、松开），返回这一下点出来的节点号（没点中 -1）
func click_at(at: Vector2) -> int:
	var n := hits.size()
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = at
	view._gui_input(down)
	var up := down.duplicate() as InputEventMouseButton
	up.pressed = false
	view._gui_input(up)
	return hits[n] if hits.size() > n else -1


## 中央最近的点与它的一个邻点：→ [[想点, 点出来], …]
func neighbor_clicks() -> Array:
	var pos: Dictionary = view.positions()
	var c: Vector2 = view.to_canvas((view.size as Vector2) / 2.0)
	var best := -1
	for id in pos:
		if best < 0 or (pos[id] as Vector2).distance_to(c) < (pos[best] as Vector2).distance_to(c):
			best = id
	if best < 0:
		return []
	var out: Array = [[best, click_at(view.to_screen(pos[best]))]]
	var nb: Array = view.graph.neighbors(best)
	nb.sort()
	for o in nb:
		var sp: Vector2 = view.to_screen(pos[o])
		if Rect2(Vector2.ZERO, view.size).has_point(sp):
			out.append([o, click_at(sp)])
			break
	return out


## 左键拖：按下、挪过拖动门槛、松开
func drag(delta: Vector2) -> void:
	var c: Vector2 = (view.size as Vector2) / 2.0
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = c
	view._gui_input(down)
	var mm := InputEventMouseMotion.new()
	mm.position = c + delta
	mm.relative = delta
	view._gui_input(mm)
	var up := down.duplicate() as InputEventMouseButton
	up.pressed = false
	up.position = c + delta
	view._gui_input(up)


## 滚轮放大 n 格（围着 at；n 为负 = 缩小）
func wheel(at: Vector2, n: int) -> void:
	for i in absi(n):
		var w := InputEventMouseButton.new()
		w.button_index = MOUSE_BUTTON_WHEEL_UP if n > 0 else MOUSE_BUTTON_WHEEL_DOWN
		w.pressed = true
		w.position = at
		view._gui_input(w)
