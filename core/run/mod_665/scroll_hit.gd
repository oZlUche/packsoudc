extends RefCounted

# 是否启用参考模型
var enabled: bool = true

# 采样指针命中：返回可见区域、格子、路径、原点与滚轮模式
func sample(view: Rect2, clips: Array, point: Vector2, px: float, grid: Vector2i, span: Vector2i, grab: Vector2i, bar: bool) -> Dictionary:
	if not enabled:
		return {}
	# 参数校验
	if px <= 0.0 or grid.x <= 0 or grid.y <= 0 or span.x <= 0 or span.y <= 0:
		return {}
	# 可见区域 = 视图与所有裁剪矩形的交集
	var visible: Rect2 = view
	for c in clips:
		if typeof(c) != TYPE_RECT2:
			return {}
		visible = visible.intersection(c)
	var cell: Vector2i = Vector2i(((point - view.position) / px).floor())
	var path: String = "none"
	if visible.has_point(point):
		path = "pointer"
	else:
		# 点到可见区域的最大轴向外部距离
		var dx: float = maxf(maxf(visible.position.x - point.x, point.x - visible.end.x), 0.0)
		var dy: float = maxf(maxf(visible.position.y - point.y, point.y - visible.end.y), 0.0)
		if maxf(dx, dy) <= 0.5 * px:
			# 持有物包围矩形，需严格超过一半面积在可见区内
			var held := Rect2(point - (Vector2(grab) + Vector2(0.5, 0.5)) * px, Vector2(span) * px)
			var inside: float = held.intersection(visible).get_area()
			if inside > 0.5 * held.get_area():
				path = "footprint"
	var origin: Vector2i = cell - grab
	# 仅在 footprint 且尺寸可容纳时夹紧到网格
	if path == "footprint" and span.x <= grid.x and span.y <= grid.y:
		origin = Vector2i(clampi(origin.x, 0, grid.x - span.x), clampi(origin.y, 0, grid.y - span.y))
	var wheel: String = "scroll" if path != "none" and bar else "rotate"
	return {"visible": visible, "cell": cell, "path": path, "origin": origin, "wheel": wheel}

# 滚轮旋转：仅在启用且为 rotate 模式时变化
func rotation(rot: int, up: bool, wheel: String) -> int:
	if not enabled or wheel != "rotate":
		return rot
	return posmod(rot + (1 if up else -1), 4)
