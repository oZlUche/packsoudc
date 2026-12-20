extends RefCounted

const Model = preload("res://core/run/mod_665/scroll_hit.gd")

static func run_scroll(t: TestCase) -> void:
	t.begin("MOD-665 滚动命中与滚轮")
	var m := Model.new()
	var view := Rect2(100, 100, 120, 100)
	var clip := Rect2(100, 100, 120, 80)
	var grid := Vector2i(6, 5)
	# 视图上移 20 且嵌套裁剪：同一屏幕点落到下一行
	var a: Dictionary = m.sample(view, [clip], Vector2(150, 150), 20.0, grid, Vector2i.ONE, Vector2i.ZERO, false)
	var b: Dictionary = m.sample(Rect2(100, 80, 120, 100), [clip, Rect2(90, 90, 200, 200)], Vector2(150, 150), 20.0, grid, Vector2i.ONE, Vector2i.ZERO, false)
	t.check(a["cell"] == Vector2i(2, 2) and b["cell"] == Vector2i(2, 3), "上移后同一点格子下移一行")
	t.check(b["visible"] == clip and b["path"] == "pointer", "嵌套裁剪交集正确且为指针路径")
	# 单屏无滚动条：滚轮旋转，双向回绕
	t.check(a["wheel"] == "rotate", "无滚动条时滚轮为旋转")
	t.check(m.rotation(3, true, "rotate") == 0 and m.rotation(0, false, "rotate") == 3, "旋转双向回绕")
	# 多出一行有滚动条：滚轮滚动，不旋转
	var c: Dictionary = m.sample(view, [clip], Vector2(150, 170), 20.0, grid, Vector2i.ONE, Vector2i.ZERO, true)
	t.check(c["wheel"] == "scroll" and m.rotation(1, true, c["wheel"]) == 1, "有滚动条时滚轮滚动且不旋转")
	# 竖向 (1,2) 抓取 0，略高于顶部：footprint 并夹紧
	var d: Dictionary = m.sample(view, [clip], Vector2(150, 98), 20.0, grid, Vector2i(1, 2), Vector2i.ZERO, false)
	t.check(d["path"] == "footprint" and d["cell"] == Vector2i(2, -1), "顶部上方走 footprint")
	t.check(d["origin"] == Vector2i(2, 0), "footprint 原点夹紧到网格")
	# 恰好半格，长条覆盖仍大于一半时允许回退
	var edge := m.sample(view, [clip], Vector2(150, 90), 20.0, grid, Vector2i(1, 4), Vector2i.ZERO, false)
	t.check(edge["path"] == "footprint", "距边半格且超过一半可见")
	# 底边恰好 50%：不命中
	var e: Dictionary = m.sample(view, [clip], Vector2(150, 180), 20.0, grid, Vector2i.ONE, Vector2i.ZERO, true)
	t.check(e["path"] == "none" and e["wheel"] == "rotate", "恰好 50% 不算命中")
	# 完全裁剪：无可见区
	var f: Dictionary = m.sample(view, [clip, Rect2(400, 400, 10, 10)], Vector2(150, 150), 20.0, grid, Vector2i.ONE, Vector2i.ZERO, false)
	t.check(f["path"] == "none", "完全裁剪时不命中")
	# 距离超过半格：即使长跨度面积足够也不命中
	var g: Dictionary = m.sample(view, [clip], Vector2(150, 89), 20.0, grid, Vector2i(1, 4), Vector2i.ZERO, false)
	t.check(g["path"] == "none", "距离超半格即使跨度长也不命中")
	# 指针在内：不夹紧
	var h: Dictionary = m.sample(view, [clip], Vector2(110, 110), 20.0, grid, Vector2i(2, 2), Vector2i(1, 1), false)
	t.check(h["path"] == "pointer" and h["origin"] == Vector2i(-1, -1), "指针在内时原点不夹紧")
	# 非法参数
	t.check(m.sample(view, [clip], Vector2(150, 150), 0.0, grid, Vector2i.ONE, Vector2i.ZERO, false).is_empty(), "像素尺寸为 0 返回空")
	t.check(m.sample(view, [clip, 5], Vector2(150, 150), 20.0, grid, Vector2i.ONE, Vector2i.ZERO, false).is_empty(), "非矩形裁剪返回空")
	t.check(m.sample(view, [clip], Vector2(150, 150), 20.0, grid, Vector2i(0, 1), Vector2i.ZERO, false).is_empty(), "跨度非法返回空")
	# 禁用
	m.enabled = false
	t.check(m.sample(view, [clip], Vector2(150, 150), 20.0, grid, Vector2i.ONE, Vector2i.ZERO, false).is_empty(), "禁用时采样为空")
	t.check(m.rotation(2, true, "rotate") == 2, "禁用时旋转不变")
