## 433（作者 12-09）：事件书翻到下一页 —— 右页像一张纸从书脊翻到左边。
## 新页就是底下已经开好的新屏（活的，照常画）；旧页是换屏前最后一帧的整屏截图（[method GameDirector._page_turn_snapshot]）。
## 这一层只在书的范围里画：左页在纸翻过去之前还是旧的（贴旧截图）；上面是翻着的那张纸 ——
## 正面 = 旧右页（旧截图），背面 = 新左页（先把屏幕抄一份到后台缓冲，再镜像着取，这时旧左页还没盖上去）。
## 纸从外缘先起（外缘比书脊那头转得快），透视按离镜头的高度放大一点，背光的一面压暗，纸边外面落一道影子。
class_name PageTurn
extends Control

signal finished

## 一倍速单步不过 0.6 s（[UiMotion] 守则 1）
const SEC := 0.6
## 纸分成多少竖条来弯
const STRIPS := 32
## 外缘领先书脊多少（0 = 整张硬板翻）
const BEND := 0.42
## 镜头离书面的距离（画布 px）：越小，翻起来的纸放大得越多
const EYE := 6000.0
## 背光面最暗压到多少
const SHADE := 0.38
## 纸背面：从抄下来的屏幕取（UV 是屏幕上的位置）
const BACK_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
void fragment() { COLOR = vec4(texture(screen_tex, UV).rgb, 1.0) * COLOR; }
"""
static var _back_shader: Shader = null

var progress := 0.0
var _t := 0.0
var _old: Texture2D = null
var _book := Rect2()
var _spine := 0.0
## 每样东西画在自己的一层上（同一层里先贴截图再画别的，兼容渲染器会串用截图当贴图）
var _cover: Control = null
var _shadow: Control = null
var _front: Control = null
var _back: Control = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP     # 翻的 0.6 s 里不让点穿到新页
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var grab := BackBufferCopy.new()     # 先抄屏：这时屏上是活的新页，旧左页还没盖上
	grab.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(grab)
	_cover = _layer(_draw_cover)
	_shadow = _layer(_draw_shadow)
	_front = _layer(_draw_front)
	_back = _layer(_draw_back)
	if _back_shader == null:
		_back_shader = Shader.new()
		_back_shader.code = BACK_SHADER
	var m := ShaderMaterial.new()
	m.shader = _back_shader
	_back.material = m


func _layer(painter: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.draw.connect(painter)
	add_child(c)
	return c


## 开翻：旧页截图、书的纸面与书脊（全局 = 画布坐标）
func start(old_img: Image, book: Rect2, spine: float) -> void:
	_old = ImageTexture.create_from_image(old_img)
	_book = book
	_spine = spine
	set_progress(0.0)


func _process(delta: float) -> void:
	if _old == null:
		return
	_t += delta
	set_progress(minf(_t / SEC, 1.0))
	if _t >= SEC:
		set_process(false)
		finished.emit()
		queue_free()


## 测试 / 录屏：直接定到第几成
func set_progress(p: float) -> void:
	progress = clampf(p, 0.0, 1.0)
	for c in [_cover, _shadow, _front, _back]:
		(c as Control).queue_redraw()


static func _ease(x: float) -> float:
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) * 0.5


## 第 i 条竖线（u = i / STRIPS，0 在书脊）转过的角度
func _angle(u: float, p: float) -> float:
	return PI * clampf(p + BEND * u * sin(PI * p), 0.0, 1.0)


## 旧左页（纸还没翻过去的那部分）
func _draw_cover() -> void:
	if _old == null:
		return
	var r := Rect2(_book.position, Vector2(_spine - _book.position.x, _book.size.y))
	var k := Vector2(_old.get_size()) / size     # 截图像素 / 画布单位（canvas_items 拉伸）
	_cover.draw_texture_rect_region(_old, r, Rect2(r.position * k, r.size * k))


## 沿纸面累加出每条竖线的位置（x 往外，z 朝镜头）；th = 每一条转过的角度
func _curve(p: float) -> Array[PackedFloat32Array]:
	var w := _book.end.x - _spine
	var xs := PackedFloat32Array([_spine])
	var zs := PackedFloat32Array([0.0])
	var th := PackedFloat32Array()
	var du := 1.0 / STRIPS
	for i in STRIPS:
		var a := _angle((i + 0.5) * du, p)
		th.append(a)
		xs.append(xs[i] + cos(a) * du * w)
		zs.append(zs[i] + sin(a) * du * w)
	return [xs, zs, th]


## 纸边外的影子：落在纸还没盖住的那页上，翻到一半最浓
func _draw_shadow() -> void:
	if _old == null:
		return
	var p := _ease(progress)
	var lift := sin(PI * p)
	if lift <= 0.01:
		return
	var cv := _curve(p)
	var c := _book.get_center()
	var edge := c.x + (cv[0][STRIPS] - c.x) * EYE / (EYE - cv[1][STRIPS])
	var sw := 26.0 + 60.0 * lift
	var r := Rect2(edge, _book.position.y, sw, _book.size.y) if edge >= _spine else Rect2(edge - sw, _book.position.y, sw, _book.size.y)
	r = r.intersection(_book)
	if not r.has_area():
		return
	if edge < _spine:     # 影子往左：横条倒过来（宽为负 = 左右翻）
		r = Rect2(r.end.x, r.position.y, -r.size.x, r.size.y)
	_shadow.draw_texture_rect(_ramp(), r, false, Color(1, 1, 1, 0.34 * lift))


func _draw_front() -> void:
	_draw_strips(_front, true)


func _draw_back() -> void:
	_draw_strips(_back, false)


## 正面的条都靠书脊（转得少、离镜头远），背面的条都在外头（转得多、离镜头近）：先画完正面再画背面，远近就对了
func _draw_strips(layer: Control, front: bool) -> void:
	if _old == null:
		return
	var p := _ease(progress)
	var w := _book.end.x - _spine
	var top := _book.position.y
	var bot := _book.end.y
	var c := _book.get_center()
	var cv := _curve(p)
	var xs: PackedFloat32Array = cv[0]
	var zs: PackedFloat32Array = cv[1]
	var th: PackedFloat32Array = cv[2]
	var du := 1.0 / STRIPS
	var k := Vector2.ONE / size
	for i in STRIPS:
		var a := th[i]
		if (cos(a) >= 0.0) != front:
			continue
		# 正面取旧右页的那一条；背面取新左页镜像过来的那一条
		var u0 := _spine + (i * du) * w if front else _spine - (i * du) * w
		var u1 := _spine + ((i + 1) * du) * w if front else _spine - ((i + 1) * du) * w
		var lit := 1.0 - SHADE * (1.0 - absf(cos(a)))
		var col := Color(lit, lit, lit)
		var pts := PackedVector2Array([
			_project(xs[i], top, zs[i], c), _project(xs[i + 1], top, zs[i + 1], c),
			_project(xs[i + 1], bot, zs[i + 1], c), _project(xs[i], bot, zs[i], c)])
		var uvs := PackedVector2Array([Vector2(u0, top) * k, Vector2(u1, top) * k, Vector2(u1, bot) * k, Vector2(u0, bot) * k])
		layer.draw_polygon(pts, PackedColorArray([col, col, col, col]), uvs, _old if front else null)


## 影子横条：左浓右淡
static var _ramp_tex: Texture2D = null


static func _ramp() -> Texture2D:
	if _ramp_tex == null:
		var img := Image.create(64, 1, false, Image.FORMAT_RGBA8)
		for x in 64:
			img.set_pixel(x, 0, Color(0.08, 0.05, 0.02, pow(1.0 - x / 63.0, 1.6)))
		_ramp_tex = ImageTexture.create_from_image(img)
	return _ramp_tex


func _project(x: float, y: float, z: float, c: Vector2) -> Vector2:
	var s := EYE / (EYE - z)
	return c + (Vector2(x, y) - c) * s
