extends RefCounted

# 框选规划：纯函数，不修改输入
static func plan(size: Vector2i, px: float, items: Array, start: Vector2, moves: Array, finish: Vector2, sale: bool, prior: Array) -> Dictionary:
	# 任一移动点距起点 >= 6 即激活（粘性），松手点不计
	var active := false
	for m in moves:
		if (m as Vector2).distance_to(start) >= 6.0:
			active = true
			break
	# 起点与终点向下取整为格坐标，两端包含
	var a := Vector2i(floori(start.x / px), floori(start.y / px))
	var b := Vector2i(floori(finish.x / px), floori(finish.y / px))
	var lo := Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	var hi := Vector2i(maxi(a.x, b.x), maxi(a.y, b.y))
	var rect := Rect2i(lo, hi - lo + Vector2i.ONE).intersection(Rect2i(Vector2i.ZERO, size))
	if not rect.has_area():
		rect = Rect2i()
	# 几何命中与激活无关，排除背包与保留物品
	var hits: Array[int] = []
	for it in items:
		var d: Dictionary = it
		if d.get("bag", false) or d.get("kept", false):
			continue
		var uid: int = d["uid"]
		if hits.has(uid):
			continue
		for c in d["cells"]:
			if rect.has_point(c as Vector2i):
				hits.append(uid)
				break
	hits.sort()
	var picked: Array[int] = []
	var final: Array[int] = []
	if sale:
		# 出售模式：保留已有选择，激活时按 UID 升序补充新命中
		for p in prior:
			if not final.has(int(p)):
				final.append(int(p))
		if active:
			for h in hits:
				if not final.has(h):
					picked.append(h)
					final.append(h)
	elif active:
		# 普通模式：激活时结果即命中
		final.assign(hits)
	final.sort()
	return {"active": active, "rect": rect, "hits": hits, "picked": picked, "final": final}
