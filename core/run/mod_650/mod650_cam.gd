## MOD-650：按住左键期间让镜头动，使屏幕上同一点压到指定的画布位置（目标不变 / 移出 / 换成另一点）。
## 三种动法：程序直接改平移（镜头跟随、回正这类代码路径）、滚轮缩放（围着滚轮所在点缩）、窗口改尺寸（视图把看着的那块留在正中）。
## 只算参数，不改视图的镜头策略；夹边后能不能到，由调用方按结果再查
class_name Mod650Cam
extends RefCounted

const WHEEL_IN := 1.15


## 程序平移：让屏幕点 [param p] 压到画布点 [param want] 的新平移
static func pan_for(view, p: Vector2, want: Vector2) -> Vector2:
	return p - want * float(view.zoom)


## 滚轮：围着哪个屏幕点放大一档，[param p] 下面就成了 [param want]（求不出返回 null）
static func wheel_for(view, p: Vector2, want: Vector2, factor: float = WHEEL_IN) -> Variant:
	if is_equal_approx(factor, 1.0):
		return null
	var z: float = float(view.zoom)
	var pan: Vector2 = view.pan
	return (want * z * factor + pan * factor - p) / (factor - 1.0)


## 滚轮：放大或缩小 1～8 格里，第一个滚轮点落在视图内的（离视图中心近的优先）。{ok, at, notches（正 = 放大）}
static func wheel_plan(view, p: Vector2, want: Vector2) -> Dictionary:
	var r := Rect2(Vector2.ZERO, Vector2(view.size)).grow(-4.0)
	var best := {}
	for k in range(1, 9):
		for sgn in [1, -1]:
			var f := pow(WHEEL_IN, float(k * sgn))
			var z: float = float(view.zoom) * f
			if z < float(view.zoom_min()) - 1e-6 or z > float(view.ZOOM_MAX) + 1e-6:
				continue
			var s = wheel_for(view, p, want, f)
			if s != null and r.has_point(s):
				var d := (s as Vector2).distance_to(r.get_center())
				if best.is_empty() or d < float(best["d"]):
					best = {"ok": true, "at": s, "notches": k * sgn, "d": d}
		if not best.is_empty():
			return best
	return {"ok": false, "at": p, "notches": 1}


## 改尺寸：视图按 (新 − 旧) / 2 挪平移；要挪 [param shift] 就把尺寸改成这样
## 窗口能缩到的最小尺寸（缩不到想要的就照实记录压着的是什么）
const MIN_SIZE := Vector2(640, 400)


static func size_for(view, shift: Vector2) -> Vector2:
	var want := Vector2(view.size) + shift * 2.0
	return Vector2(maxf(want.x, MIN_SIZE.x), maxf(want.y, MIN_SIZE.y))


## 屏幕点 [param p] 附近一块空白（画布坐标）：不压节点、不压路、不压空位
static func blank_near(view, p: Vector2) -> Vector2:
	var c: Vector2 = view.to_canvas(p)
	var step: float = 18.0 / float(view.zoom)
	for k in 160:
		var q := c + Vector2.from_angle(k * 0.61) * step * (1.0 + k * 0.35)
		if int(view.node_at(q)) < 0 and view.edge_at(q) == null and (view.slot_at(q) as Dictionary).is_empty():
			return q
	return c
