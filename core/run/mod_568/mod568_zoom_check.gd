## MOD-568：地图缩放锚点、边界和屏外回中的独立算式。只用数（缩放、平移、纸的画布矩形、安全区、可见区），不读界面：
## 滚轮缩放前指针底下的画布点在缩放后应仍在指针底下（理想平移）；再按「纸的任何一边不越过安全区中心线」夹住（实际平移），
## 夹住的那一向就是限位造成的偏移；屏外指示点 = 人到安全区（内缩一圈）中心的连线与内缩边框的交点；回中落点 = 把人摆到安全区正中、
## 靠纸边时让纸盖满安全区、纸比安全区小的那一向居中，再夹一次。只读，不改宿主。
class_name Mod568ZoomCheck
extends RefCounted

const EPS := 0.01


## 纸刚好装进安全区的缩放；没有纸 = [param lo]
static func zoom_min(paper: Rect2, safe: Rect2, lo: float, hi: float) -> float:
	if not paper.has_area() or safe.size.x <= 0.0 or safe.size.y <= 0.0:
		return lo
	return clampf(minf(safe.size.x / paper.size.x, safe.size.y / paper.size.y), lo, hi)


## 中心线限位：返回 [夹后的平移, 碰到的边（"x-" 往左夹 / "x+" / "y-" / "y+"）]
static func clamp_pan(p: Vector2, paper: Rect2, safe: Rect2, z: float) -> Array:
	var hits: Array[String] = []
	if not paper.has_area():
		return [p, hits]
	var c := safe.get_center()
	var out := p
	var axes := ["x", "y"]
	for i in 2:
		var lo := c[i] - paper.end[i] * z
		var hi := c[i] - paper.position[i] * z
		if out[i] < lo - EPS:
			out[i] = lo
			hits.append(axes[i] + "+")     # 往回推（纸的远边不能越过中心线）
		elif out[i] > hi + EPS:
			out[i] = hi
			hits.append(axes[i] + "-")
	return [out, hits]


## 滚轮一下：{zoom, anchor（画布）, ideal（锚点不动的平移）, pan（夹后）, hits}
static func wheel(z0: float, pan0: Vector2, screen: Vector2, factor: float, paper: Rect2, safe: Rect2, lo: float, hi: float) -> Dictionary:
	var anchor := (screen - pan0) / z0
	var z1 := clampf(z0 * factor, zoom_min(paper, safe, lo, hi), hi)
	var ideal := screen - anchor * z1
	var cl := clamp_pan(ideal, paper, safe, z1)
	return {"zoom": z1, "anchor": anchor, "ideal": ideal, "pan": cl[0], "hits": cl[1]}


## 锚点误差：缩放后锚点落在屏幕哪里、离指针多远
static func anchor_error(anchor: Vector2, z: float, p: Vector2, screen: Vector2) -> float:
	return (anchor * z + p).distance_to(screen)


## 回中：把画布点 [param at] 摆到安全区正中（有纸时纸盖满安全区，纸小的那一向居中），再按中心线夹
static func recenter(at: Vector2, z: float, paper: Rect2, safe: Rect2) -> Vector2:
	var p := safe.get_center() - at * z
	if paper.has_area():
		for i in 2:
			var pz := paper.size[i] * z
			if pz <= safe.size[i]:
				p[i] = safe.position[i] + (safe.size[i] - pz) / 2.0 - paper.position[i] * z
			else:
				p[i] = clampf(p[i], safe.end[i] - paper.end[i] * z, safe.position[i] - paper.position[i] * z)
	return clamp_pan(p, paper, safe, z)[0]


## 屏外指示点：人在可见区里 = INF；否则人到内缩安全区中心的连线与内缩边框的交点
static func offscreen_point(player: Vector2, visible: Rect2, safe: Rect2, inset: float) -> Vector2:
	if visible.has_point(player):
		return Vector2.INF
	var inner := safe.grow(-inset)
	var c := inner.get_center()
	var d := player - c
	var k := INF
	for i in 2:
		if absf(d[i]) > 0.001:
			k = minf(k, (inner.size[i] * 0.5) / absf(d[i]))
	return c + d * minf(k, 1.0)
