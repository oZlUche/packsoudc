## 选质变牌时铺满全屏的背景（作者 12-27：「A给信仰质变，B给非信仰，也就是角色的质变」；样图 docs/plans/2026-12-27-transform-pick/）：
## 信仰的质变是神殿，每张牌立在一个拱龛里，两旁是所奉的神的神像；开局那一次走进殿内。角色的质变是星空；开局那一次星座把牌串起来。
## 只画，照选牌页各块现在的位置画（[method LevelPickPanel.stage_rects]），不接鼠标。平时升级不画，露出石板框
class_name PickBackdrop
extends Control

const TEMPLE := &"temple"
const STARS := &"stars"
## 等级那排上面留多高：山花、星空
const GABLE := 74.0
const SKY := 30.0

const MARBLE := "pantheon/facade_marble"
const INK := Color("3b3228")
const BRONZE := Color("a8782f")
const CARVE := Color("8f897e")
const HALL: Array[Color] = [Color("2a1f16"), Color("6b4a24"), Color("c58c3c")]
const NICHE_TOP := Color("b9853a")
const NICHE_FOOT := Color("ffe9a8")
const NIGHT: Array[Color] = [Color("0c1230"), Color("25285c"), Color("7a4a6a")]
const HILL := Color("171433")
const GOLD := Color("d4a84f")
const STAR := Color("fff0c0")
const PILLAR := 30.0
const STATUE_RATIO := 0.76     # 神像图的宽 / 高
const STAR_COUNT := 260
const TEMPLES := [["brute", 0.07], ["nature", 0.24], ["sun", 0.75], ["skill", 0.86], ["hunt", 0.95]]
## 山脊：横向几成处、离底边多高
const RIDGE := [[0.0, 100.0], [0.09, 150.0], [0.17, 95.0], [0.265, 165.0], [0.36, 85.0], [0.485, 125.0], [0.61, 80.0], [0.715, 160.0], [0.805, 95.0], [0.905, 155.0], [1.0, 100.0]]

var panel: LevelPickPanel
var frame: OverlayFrame
var _slab_box: StyleBox
var _pads: Array[int] = []
var _glow: GradientTexture2D
var _drawn := {}


func _init(p_panel: LevelPickPanel, p_frame: OverlayFrame) -> void:
	name = "PickBackdrop"
	panel = p_panel
	frame = p_frame
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	clip_contents = true
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_top = -7.0     # 遮罩和顶栏之间那条露着地图的缝
	_slab_box = frame.get_theme_stylebox("panel")
	for side in ["left", "top", "right", "bottom"]:
		_pads.append(frame.content.get_theme_constant("margin_" + side))
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	_glow = GradientTexture2D.new()
	_glow.gradient = fade
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 256
	_glow.height = 256


func _ready() -> void:
	panel.dressed.connect(_follow)
	_follow()


## 牌的位置要等几层容器各自排完才定，窗口大小也会变：位置和上次画的不一样就重画
func _process(_delta: float) -> void:
	if visible and panel.stage_rects() != _drawn:
		queue_redraw()


func _follow() -> void:
	var on := panel.look != &""
	visible = on
	frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if on else _slab_box)
	UiTheme.margins(frame.content, 0 if on else _pads[0], 0 if on else _pads[1], 0 if on else _pads[2], 0 if on else _pads[3])
	queue_redraw()


func _draw() -> void:
	var at := panel.stage_rects()
	_drawn = at
	var back := get_global_transform().affine_inverse()
	var cards: Array[Rect2] = []
	for r: Rect2 in at["cards"]:
		cards.append(back * r)
	if cards.is_empty():
		return
	var steps: Rect2 = back * (at["steps"] as Rect2)
	var middle: Rect2 = back * (at["middle"] as Rect2)
	if panel.look == TEMPLE:
		if (at["sheet"] as Rect2).size.x > 0.0:
			cards.append(back * (at["sheet"] as Rect2))     # 说明板也占一个龛
		_temple(cards, steps, middle)
	elif panel.look == STARS:
		_stars(cards, steps)
	if panel.steps.visible:
		_light(Vector2(_now_x(steps), steps.get_center().y), Vector2.ONE * 62.0, Color("ffdf8f"), 0.85)


## 现在这一级在那排里的横坐标
func _now_x(steps: Rect2) -> float:
	var s := panel.steps
	return steps.get_center().x + (s.levels.find(s.current) - (s.levels.size() - 1) * 0.5) * LevelSteps.PITCH


#region 神殿
func _temple(cards: Array[Rect2], steps: Rect2, middle: Rect2) -> void:
	var tex := UiTheme.art_cached(MARBLE)
	if tex == null:
		return
	var left := cards[0].position.x
	var right := cards[0].end.x
	for r in cards:
		left = minf(left, r.position.x)
		right = maxf(right, r.end.x)
	var floor_y := minf(middle.end.y + 4.0, size.y - 20.0)
	_gradient(Rect2(Vector2.ZERO, size), HALL)
	_light(Vector2(size.x * 0.5, size.y * 0.55), Vector2(size.x * 0.56, size.y * 0.62), Color("f0b04c"), 0.7)
	if panel.grand:
		_hall(tex, left, steps, floor_y)
	else:
		_front(tex, cards, left, right, steps, minf(floor_y, size.y - 84.0))


## 殿外正面：山花、门头、拱龛、台阶
func _front(tex: Texture2D, cards: Array[Rect2], left: float, right: float, steps: Rect2, floor_y: float) -> void:
	var half := LevelPickPanel.PILLAR_GAP * 0.5
	var lintel := Rect2(left - half - 40.0, steps.position.y - 8.0, right - left + (half + 40.0) * 2.0, steps.size.y + 16.0)
	var god := UiTheme.art_cached("pantheon/statue_" + String(panel.level.god()))
	var tall := minf(400.0, (lintel.position.x - 24.0) / STATUE_RATIO)
	if god != null and tall >= 150.0:
		for x: float in [lintel.position.x * 0.5 - 6.0, size.x - lintel.position.x * 0.5 + 6.0]:
			draw_texture_rect(god, Rect2(x - tall * STATUE_RATIO * 0.5, floor_y + 44.0 - tall, tall * STATUE_RATIO, tall), false)
	draw_rect(Rect2(left - half, lintel.end.y, right - left + half * 2.0, floor_y - lintel.end.y), Color("5a4222"))
	for r in cards:
		_niche(Rect2(r.position.x - 5.0, lintel.end.y + 10.0, r.size.x + 10.0, floor_y - lintel.end.y - 10.0))
	for i in cards.size() + 1:
		_column(tex, cards[i].position.x - half if i < cards.size() else right + half, lintel.end.y, floor_y, PILLAR)
	var top := Vector2(size.x * 0.5, lintel.position.y - GABLE + 6.0)
	var gable := PackedVector2Array([Vector2(lintel.position.x, lintel.position.y), top, Vector2(lintel.end.x, lintel.position.y)])
	PantheonFacade.textured(self, tex, gable)
	var inner := PackedVector2Array([Vector2(lintel.position.x + 94.0, lintel.position.y - 6.0), top + Vector2(0, 15), Vector2(lintel.end.x - 94.0, lintel.position.y - 6.0)])
	draw_colored_polygon(inner, Color("d6cfbd"))
	_outline(inner, CARVE, 1.5)
	_outline(gable, INK, 2.5)
	PantheonFacade.slab(self, tex, lintel)
	_meanders(lintel, steps)
	var wide := 0.0
	for h: float in [26.0, 30.0, 200.0]:
		PantheonFacade.slab(self, tex, Rect2(lintel.position.x - wide, floor_y, lintel.size.x + wide * 2.0, h))
		floor_y += h
		wide += 34.0


## 殿内：整面的门头和地面，两旁大柱，后面一排暗拱和斜照进来的光
func _hall(tex: Texture2D, left: float, steps: Rect2, floor_y: float) -> void:
	var lintel := Rect2(-4.0, -4.0, size.x + 8.0, steps.end.y + 12.0)
	var god := UiTheme.art_cached("pantheon/statue_" + String(panel.level.god()) + "_sil")
	for i in 7:
		_arch(Rect2(size.x * 0.5 + (i - 3) * 230.0 - 90.0, lintel.end.y + 60.0, 180.0, floor_y - lintel.end.y - 60.0), Color(0.18, 0.12, 0.08, 0.34))
	for i in 5:
		var x := size.x * (0.17 + i * 0.165)
		draw_colored_polygon(PackedVector2Array([Vector2(x, lintel.end.y), Vector2(x + 74.0, lintel.end.y), Vector2(x - 60.0, floor_y), Vector2(x - 270.0, floor_y)]), Color(1.0, 0.91, 0.66, 0.09))
	var side := left - 14.0
	if god != null and side >= 330.0:     # 牌少、两边空：柱子里侧再立神像的影子
		var tall := minf(420.0, (side - 200.0) / STATUE_RATIO)
		for x: float in [side - tall * 0.42, size.x - side + tall * 0.42]:
			draw_texture_rect(god, Rect2(x - tall * STATUE_RATIO * 0.5, floor_y - tall, tall * STATUE_RATIO, tall), false, Color(1, 1, 1, 0.5))
	for x: float in _hall_columns(side):
		var w := minf(84.0, side * 0.62) if x < 70.0 else 58.0
		_column(tex, x, lintel.end.y, floor_y, w)
		_column(tex, size.x - x, lintel.end.y, floor_y, w)
	PantheonFacade.slab(self, tex, lintel)
	_meanders(Rect2(20.0, lintel.position.y, size.x - 40.0, lintel.size.y), steps)
	PantheonFacade.slab(self, tex, Rect2(-4.0, floor_y, size.x + 8.0, 24.0))
	PantheonFacade.slab(self, tex, Rect2(-4.0, floor_y + 24.0, size.x + 8.0, size.y))


static func _hall_columns(side: float) -> Array[float]:
	if side < 50.0:
		return []
	return [side * 0.5] if side < 230.0 else [64.0, 186.0]


## 门头两头的回纹，不碰中间那排等级
func _meanders(lintel: Rect2, steps: Rect2) -> void:
	var from := steps.get_center().x - (panel.steps.levels.size() * 0.5) * LevelSteps.PITCH - 6.0
	var room := from - lintel.position.x - 16.0
	var n := floori(room / 19.0)
	for i in n:
		for x: float in [lintel.position.x + 16.0 + i * 19.0, lintel.end.x - 16.0 - (i + 1) * 19.0 + 4.0]:
			var y := lintel.end.y - 24.0
			draw_polyline(PackedVector2Array([Vector2(x, y + 12), Vector2(x, y), Vector2(x + 14, y), Vector2(x + 14, y + 8), Vector2(x + 6, y + 8), Vector2(x + 6, y + 5)]), BRONZE, 1.6)


func _column(tex: Texture2D, cx: float, top: float, bottom: float, w: float) -> void:
	var shaft := Rect2(cx - w * 0.5, top + 26.0, w, bottom - top - 52.0)
	PantheonFacade.slab(self, tex, shaft)
	for k in range(1, 5):
		var x := shaft.position.x + w * k / 5.0
		draw_line(Vector2(x, shaft.position.y + 8.0), Vector2(x, shaft.end.y - 8.0), CARVE, 1.5)
		draw_line(Vector2(x + 1.5, shaft.position.y + 8.0), Vector2(x + 1.5, shaft.end.y - 8.0), Color(1, 1, 1, 0.8), 1.0)
	draw_polygon(PackedVector2Array([Vector2(cx, shaft.position.y), Vector2(shaft.end.x, shaft.position.y), shaft.end, Vector2(cx, shaft.end.y)]),
		PackedColorArray([Color(0.29, 0.23, 0.13, 0.0), Color(0.29, 0.23, 0.13, 0.42), Color(0.29, 0.23, 0.13, 0.42), Color(0.29, 0.23, 0.13, 0.0)]))
	for cap: Rect2 in [Rect2(cx - w * 0.72, top, w * 1.44, 16.0), Rect2(cx - w * 0.6, top + 16.0, w * 1.2, 11.0), Rect2(cx - w * 0.6, bottom - 27.0, w * 1.2, 11.0), Rect2(cx - w * 0.72, bottom - 16.0, w * 1.44, 16.0)]:
		PantheonFacade.slab(self, tex, cap)


static func _arch_points(r: Rect2) -> PackedVector2Array:
	var rise := minf(r.size.x * 0.5, 90.0)
	var pts := PackedVector2Array([Vector2(r.position.x, r.end.y)])
	for k in 25:
		var a := PI + PI * k / 24.0
		pts.append(Vector2(r.get_center().x + cos(a) * r.size.x * 0.5, r.position.y + rise + sin(a) * rise))
	pts.append(r.end)
	return pts


func _arch(r: Rect2, color: Color) -> void:
	draw_colored_polygon(_arch_points(r), color)


func _niche(r: Rect2) -> void:
	var pts := _arch_points(r)
	var cols := PackedColorArray()
	for p in pts:
		cols.append(NICHE_TOP.lerp(NICHE_FOOT, clampf((p.y - r.position.y) / r.size.y, 0.0, 1.0)))
	draw_polygon(pts, cols)
	_outline(pts, INK, 2.0)
#endregion


#region 星空
func _stars(cards: Array[Rect2], steps: Rect2) -> void:
	_gradient(Rect2(Vector2.ZERO, size), NIGHT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in STAR_COUNT:
		draw_circle(Vector2(rng.randf() * size.x, rng.randf() * (size.y - 100.0)), 0.7 + rng.randf() * 1.6, Color(1.0, 0.95, 0.81, 0.3 + rng.randf() * 0.6))
	var mid := Vector2(size.x * 0.5, size.y * 0.52)
	_ring(mid, 800.0 if panel.grand else 640.0)
	if panel.grand:
		_strung(cards)
	else:
		_beside(cards)
	_hills()
	if steps.size.x > 0.0:
		_light(steps.get_center(), Vector2(steps.size.x * 0.7, 90.0), Color("0c1230"), 0.6)     # 那排等级底下压暗，不和星星混


## 星盘：两圈刻度，十二格各一颗星
func _ring(mid: Vector2, radius: float) -> void:
	var line := Color(GOLD, 0.7)
	for pair: Array in [[0.0, 3.0], [18.0, 1.5], [90.0, 1.5], [104.0, 3.0]]:
		draw_arc(mid, radius - pair[0], 0.0, TAU, 160, line, pair[1], true)
	for i in 72:
		var dir := Vector2.from_angle(TAU * i / 72.0)
		draw_line(mid + dir * radius, mid + dir * (radius - (10.0 if i % 6 != 0 else 90.0)), line, 1.5, true)
	for i in 12:
		_star(mid + Vector2.from_angle(TAU * (i + 0.5) / 12.0) * (radius - 54.0), 16.0, Color("f0d58a"))


## 开局：一条星座线按牌的先后穿过去，两头连到屏边的星
func _strung(cards: Array[Rect2]) -> void:
	var pts := PackedVector2Array([Vector2(44.0, size.y * 0.27)])
	var row := 0
	for i in cards.size():
		if i > 0 and cards[i].position.y > cards[i - 1].position.y + 4.0:
			pts.append(Vector2(size.x - 44.0, size.y * 0.42))
			pts.append(Vector2(size.x - 90.0, size.y * 0.72))
			row = i
			break
		pts.append(cards[i].get_center())
	if row > 0:
		for i in range(cards.size() - 1, row - 1, -1):
			pts.append(cards[i].get_center())
		pts.append(Vector2(50.0, size.y * 0.76))
	else:
		pts.append(Vector2(size.x - 44.0, size.y * 0.62))
	draw_polyline(pts, Color("f0d58a"), 2.5, true)
	for p in pts:
		_star(p, 20.0, STAR)


## 三选一：两旁各一串星座，牌太宽、两边没地方就不画
func _beside(cards: Array[Rect2]) -> void:
	var room := cards[0].position.x - 30.0
	if room < 120.0:
		return
	var wide := minf(room - 40.0, 230.0)
	for flip in [false, true]:
		var pts := PackedVector2Array()
		for p: Vector2 in [Vector2(0.05, 0.24), Vector2(0.75, 0.38), Vector2(0.4, 0.58), Vector2(1.0, 0.7), Vector2(0.15, 0.8)]:
			var x := 40.0 + p.x * wide
			pts.append(Vector2(size.x - x if flip else x, p.y * size.y))
		draw_polyline(pts, Color(0.94, 0.84, 0.54, 0.8), 2.0, true)
		for p in pts:
			_star(p, 14.0, STAR)


func _hills() -> void:
	for row: Array in TEMPLES:
		var tex := UiTheme.art_cached("pantheon/temple_%s_sil" % row[0])
		if tex != null:
			draw_texture_rect(tex, Rect2(float(row[1]) * size.x - 46.0, _ridge(row[1]) - 112.0, 91.0, 120.0), false, HILL.lightened(0.02) * Color(1, 1, 1, 0.95))
	var pts := PackedVector2Array([Vector2(0.0, size.y)])
	for row: Array in RIDGE:
		pts.append(Vector2(float(row[0]) * size.x, size.y - float(row[1])))
	pts.append(size)
	draw_colored_polygon(pts, HILL)


func _ridge(x: float) -> float:
	for i in range(1, RIDGE.size()):
		if x <= RIDGE[i][0]:
			return size.y - lerpf(RIDGE[i - 1][1], RIDGE[i][1], inverse_lerp(RIDGE[i - 1][0], RIDGE[i][0], x))
	return size.y


func _star(at: Vector2, radius: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for k in 8:
		pts.append(at + Vector2.from_angle(PI * 0.25 * k - PI * 0.5) * (radius if k % 2 == 0 else radius * 0.28))
	draw_colored_polygon(pts, color)
#endregion


## 三段竖着渐变
func _gradient(r: Rect2, colors: Array[Color]) -> void:
	var mid := r.position.y + r.size.y * 0.58
	for part: Array in [[r.position.y, mid, colors[0], colors[1]], [mid, r.end.y, colors[1], colors[2]]]:
		draw_polygon(PackedVector2Array([Vector2(r.position.x, part[0]), Vector2(r.end.x, part[0]), Vector2(r.end.x, part[1]), Vector2(r.position.x, part[1])]),
			PackedColorArray([part[2], part[2], part[3], part[3]]))


## 一团光（或暗），[param radius] 横竖各多大
func _light(at: Vector2, radius: Vector2, color: Color, alpha: float) -> void:
	draw_texture_rect(_glow, Rect2(at - radius, radius * 2.0), false, Color(color, alpha))


func _outline(pts: PackedVector2Array, color: Color, width: float) -> void:
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, color, width, true)
