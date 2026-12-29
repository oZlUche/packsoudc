extends Node2D
# 装订线为转轴，沿页宽积分每条纸带的切向量。
const COVER = preload("res://assets/ui/level/journal/cover.png")
const PAGES = [
	preload("res://assets/ui/level/journal/map.png"),
	preload("res://assets/ui/level/journal/notes.png")
]
const LINING = preload("res://assets/ui/kit/parchment/body.png")
var time := 0.0


func leaf(t: float, hard: bool, sheet := 0):
	if t >= 1:
		return
	var width = 1242.0 if hard else 1119.0
	var height = 614.0 if hard else 539.0
	var pivot = Vector2(-30, 338) if hard else Vector2(31, 328)
	var a = lerpf(0, 1.5 * PI, smoothstep(0, 1, t))
	# 纸根沿装订环绕向背面，离开内页的投影范围后才向后收起。
	if not hard:
		pivot.x -= 61.0 * smoothstep(.72 * PI, PI, a)
	var bend = 0.0 if hard else minf(sin(maxf(t, 0) * PI) * .87, a * 2.0)
	var verts = PackedVector2Array()
	var colors = PackedColorArray()
	var uv = PackedVector2Array()
	var indices = PackedInt32Array()
	var x = 0.0
	var z = 0.0
	var count = 96
	for i in count + 1:
		var u = float(i) / count
		var angle = a + bend * (u - .42)
		if i:
			x += width / count * cos(angle)
			z += width / count * sin(angle)
		var k = 4100.0 / (4100.0 - z)
		var value = .76 + .24 * cos(angle) + .14 * sin(angle * 2.0)
		if cos(angle) < 0:
			value = .75 - .14 * cos(angle)
		var tint = Color.WHITE if hard else Color("fffbf5")
		if not hard:
			value *= 1.0 - .17 * exp(-u * 30) - .07 * exp((u - 1) * 42)
		for side in 2:
			var yy = (side - .5) * height
			var curl = bend * width * .057 * u * u * (side - .5)
			verts.append(pivot + Vector2(x + curl, yy) * k)
			uv.append(Vector2(u, side))
			colors.append(Color(value, value, value, 1) * tint)
		if i:
			var j = i * 2
			indices.append_array([j - 2, j - 1, j, j, j - 1, j + 1])
	var tip = verts[-1].x
	var shadow = clampf(sin(a) * 1.6, 0, 1)
	if tip > pivot.x and shadow > 0:
		draw_rect(
			Rect2(pivot.x, 59, minf(tip, 1150) - pivot.x, 539), Color(.14, .06, .02, .28 * shadow)
		)
		for i in 42:
			if tip + i < 1150:
				draw_line(
					Vector2(tip + i, 59),
					Vector2(tip + i, 598),
					Color(.14, .06, .02, .28 * shadow * (1 - i / 42.0)),
					1
				)
	RenderingServer.canvas_item_add_triangle_array(
		get_canvas_item(),
		indices,
		verts,
		colors,
		uv,
		PackedInt32Array(),
		PackedFloat32Array(),
		(PAGES[sheet] if not hard else (COVER if a < PI / 2 else LINING)).get_rid()
	)
	draw_line(
		verts[-2],
		verts[-1],
		Color("713a1e") if hard else Color("cda465"),
		2 + absf(sin(a)) * (9 if hard else 1),
		true
	)


func _draw():
	# 趁前一层已经翻到左边、后一层还在右边时换序，避免重叠时跳变。
	var lid := (time - .32) / 1.12
	var first := (time - .56) / 1.04
	var second := (time - .81) / 1.02
	if lid < .5:
		leaf(second, false, 1)
		leaf(first, false)
		leaf(lid, true)
	else:
		leaf(lid, true)
		if first < .5:
			leaf(second, false, 1)
			leaf(first, false)
		else:
			leaf(first, false)
			leaf(second, false, 1)
