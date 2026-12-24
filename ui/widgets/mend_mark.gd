## TRACE-01：修好的六样东西（美术留空，先用线条画）。图例一枚、地图上那处一枚；废墟的桥另画成铺在路上的桥板
class_name MendMark
extends RefCounted

const EDGE := Color("2b2018")
const PLANK := Color("c8975a")


## [param key] 见 [constant MendedPlaces.PLACES]：桥 = 三块板两根栏；钟 = 钟面；绳梯；通风井 = 井口和往上的风；灯塔 = 塔和光；路牌
static func draw_kind(on: CanvasItem, key: String, r: Rect2, ink: Color) -> void:
	for pass_: Array in [[EDGE, 5.6], [ink, 2.4]]:     # 先描一圈深边，浅底深底上都看得清
		_lines(on, key, r, pass_[0], float(pass_[1]) * r.size.x / 32.0)


static func _lines(on: CanvasItem, key: String, r: Rect2, ink: Color, w: float) -> void:
	var u := r.size.x / 32.0
	var o := r.position
	var rows: Array = []
	match key:
		"bridge":
			rows = [[4, 20, 28, 20], [4, 12, 28, 12], [8, 9, 8, 25], [16, 9, 16, 25], [24, 9, 24, 25]]
		"clock":
			on.draw_arc(o + Vector2(16, 16) * u, 11.0 * u, 0.0, TAU, 28, ink, w, true)
			rows = [[16, 16, 16, 9], [16, 16, 21, 18]]
		"ladder":
			rows = [[11, 3, 10, 29], [21, 3, 22, 29], [11, 8, 21, 8], [11, 15, 21, 15], [10, 22, 22, 22]]
		"vent":
			rows = [[6, 28, 6, 20], [26, 28, 26, 20], [6, 20, 26, 20], [11, 15, 11, 7], [21, 15, 21, 7], [16, 16, 16, 3], [16, 3, 12, 7], [16, 3, 20, 7]]
		"light":
			rows = [[12, 28, 14, 12], [20, 28, 18, 12], [10, 28, 22, 28], [13, 12, 19, 12], [14, 7, 18, 7], [14, 7, 14, 12], [18, 7, 18, 12], [23, 9, 29, 6], [9, 9, 3, 6]]
		"sign":
			rows = [[16, 4, 16, 29], [7, 8, 24, 8], [24, 8, 27, 11], [27, 11, 24, 14], [24, 14, 7, 14], [7, 14, 7, 8], [16, 18, 9, 18], [9, 18, 6, 20], [6, 20, 9, 23], [9, 23, 16, 23]]
	for l: Array in rows:
		on.draw_line(o + Vector2(l[0], l[1]) * u, o + Vector2(l[2], l[3]) * u, ink, w, true)


## 沿着 [param path] 中段横着铺桥板（画布坐标）
static func draw_bridge(on: CanvasItem, path: PackedVector2Array) -> void:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	var from := total * 0.28
	var count := maxi(3, int(total * 0.44 / 9.0))
	for k in count:
		var at := from + total * 0.44 * (float(k) + 0.5) / count
		var walked := 0.0
		for i in range(1, path.size()):
			var step := path[i - 1].distance_to(path[i])
			if walked + step >= at:
				var p := path[i - 1].lerp(path[i], (at - walked) / maxf(step, 0.001))
				var side := (path[i] - path[i - 1]).normalized().orthogonal() * 9.0
				on.draw_line(p - side, p + side, EDGE, 7.5, true)
				on.draw_line(p - side * 0.88, p + side * 0.88, PLANK, 5.0, true)
				break
			walked += step
