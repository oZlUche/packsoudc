## MOD-579：窗口变动时进图的布局记录。逐帧读数由调用方从真实窗口、根视口、地图视图上取（只读）；
## 这里只做汇总（首次宽高齐备帧、最后一次重排、首次接收输入帧、先宽后高）、尺寸来源分类和与固定尺寸对照的比较
class_name Mod579LayoutLog
extends RefCounted

## 比位置时容差（屏幕像素）
const TOL := 0.75


## 一帧里跟排版有关的那几项（比「这一帧重排了没有」用）
static func layout_key(fr: Dictionary) -> String:
	return "%s|%s|%s|%.4f|%s" % [fr.get("view", Vector2.ZERO), fr.get("safe", Rect2()), (fr.get("pan", Vector2.ZERO) as Vector2).round(), float(fr.get("zoom", 0.0)), fr.get("pending", false)]


## 汇总逐帧记录。每帧 {f, view: Vector2, safe: Rect2, zoom, pan: Vector2, pending, input: bool}；
## [param resizes] = 地图视图每次 resized 时的尺寸（按先后）
static func summarize(frames: Array, resizes: Array) -> Dictionary:
	var out := {"first_full": -1, "last_relayout": -1, "first_input": -1, "width_first": false, "steps": [] as Array[String], "frames": frames.size()}
	var last := ""
	for fr in frames:
		var v: Vector2 = fr.get("view", Vector2.ZERO)
		var f := int(fr.get("f", 0))
		if int(out["first_full"]) < 0 and v.x > 0.0 and v.y > 0.0:
			out["first_full"] = f
		var key := layout_key(fr)
		if key != last:
			if last != "":
				out["last_relayout"] = f
			last = key
		if int(out["first_input"]) < 0 and bool(fr.get("input", false)):
			out["first_input"] = f
	# 先宽后高：相邻两次 resized，前一次只变了宽、后一次才变高
	for i in range(1, resizes.size()):
		var a: Vector2 = resizes[i - 1]
		var b: Vector2 = resizes[i]
		var prev: Vector2 = resizes[i - 2] if i >= 2 else Vector2.ZERO
		if i >= 2 and a.x != prev.x and is_equal_approx(a.y, prev.y) and not is_equal_approx(b.y, a.y) and is_equal_approx(b.x, a.x):
			out["width_first"] = true
			(out["steps"] as Array[String]).append("%s → %s → %s" % [prev, a, b])
	return out


## 尺寸是从哪来的：系统缩放（屏幕倍率不是 1）、内容缩放（根视口按拉伸把窗口换成别的画布尺寸）、窗口本身
static func scale_kinds(screen_scale: float, window: Vector2, visible: Vector2, content_factor: float) -> Array[String]:
	var out: Array[String] = []
	if not is_equal_approx(screen_scale, 1.0):
		out.append("系统缩放 ×%.2f" % screen_scale)
	if not is_equal_approx(content_factor, 1.0):
		out.append("内容缩放因子 ×%.2f" % content_factor)
	if not window.is_equal_approx(visible):
		out.append("拉伸：窗口 %s → 画布 %s" % [window, visible])
	if out.is_empty():
		out.append("窗口即画布")
	return out


## 稳定后两份读数比一比（[param a] = 改过尺寸的，[param b] = 同尺寸固定启动的）：缩放、平移、安全区、各点在屏上的位置、鼠标探测结果
static func compare(a: Dictionary, b: Dictionary) -> Array[String]:
	var bad: Array[String] = []
	if not (a.get("view", Vector2.ZERO) as Vector2).is_equal_approx(b.get("view", Vector2.ZERO)):
		bad.append("视图 %s / %s" % [a.get("view"), b.get("view")])
	if absf(float(a.get("zoom", 0.0)) - float(b.get("zoom", 0.0))) > 0.0005:
		bad.append("缩放 %.4f / %.4f" % [float(a.get("zoom", 0.0)), float(b.get("zoom", 0.0))])
	if (a.get("pan", Vector2.ZERO) as Vector2).distance_to(b.get("pan", Vector2.ZERO)) > TOL:
		bad.append("平移 %s / %s" % [(a.get("pan") as Vector2).round(), (b.get("pan") as Vector2).round()])
	if a.get("safe", Rect2()) != b.get("safe", Rect2()):
		bad.append("安全区 %s / %s" % [a.get("safe"), b.get("safe")])
	for key in ["spawn_pos", "adj_pos"]:
		var pa: Dictionary = a.get(key, {})
		var pb: Dictionary = b.get(key, {})
		if pa.keys() != pb.keys():
			bad.append("%s 点不同 %s / %s" % [key, pa.keys(), pb.keys()])
			continue
		for id in pa:
			if (pa[id] as Vector2).distance_to(pb[id]) > TOL:
				bad.append("%s 点 %s 位置 %s / %s" % [key, id, (pa[id] as Vector2).round(), (pb[id] as Vector2).round()])
	for key in ["spawn_hit", "adj_hit"]:
		if a.get(key, {}) != b.get(key, {}):
			bad.append("%s %s / %s" % [key, a.get(key, {}), b.get(key, {})])
	return bad


## 一个点在不在安全区里（视图内坐标）
static func inside(rect: Rect2, p: Vector2) -> bool:
	return rect.grow(0.01).has_point(p)
