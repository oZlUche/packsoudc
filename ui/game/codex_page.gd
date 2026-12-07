## 百科的那一页（作者 11-28 认可 v4）：调浅的深石板页底 + 正中一枚这一页所属大类的淡底纹。
## 底纹画在页上、不跟着正文滚，字在它上面；图在 `assets/ui/codex/<类 id>.png`（不透明线描，淡下去由这里调）。
class_name CodexPage
extends PanelContainer

const TOP := Color("5c554b")
const BOTTOM := Color("4b453c")
const EDGE := Color("8f8470")
const EDGE_IN := Color("3a352d")
const RADIUS := 4.0
const TEXT := Color("f1e9d8")
const LINK := Color("ffd776")
const BRASS := Color("c9a04e")
const MOTIF_ALPHA := 0.15
## 底纹占页宽的比例
const MOTIF_SIZE := 0.65
const ART_DIR := "res://assets/ui/codex/%s.png"

## 现在画的是哪一类（类 id：flow / bag / combat / faith / map / meta / terms）
var motif: String = ""
var _tex: Texture2D = null


## 右缩进那一层的主题变体（MarginContainer）
const INSET := &"CodexInset"
## 正文那栏的右缩进：比 [constant INSET] 多 [constant BODY_GAP]
const INSET_BODY := &"CodexInsetBody"
const BODY_GAP := 20
## 外面一圈框的正文变体（富文本正文）
const FRAMED_BODY := &"CodexFramedBody"
const FRAME_W := 2


func _init(pad_x: int = 0, pad_y: int = 0, pad_right: int = -1) -> void:
	theme = page_theme(pad_x, pad_y, pad_right)
	theme_type_variation = &"CodexPage"
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_meta(&"tone", UiTheme.TONE_DARK)
	resized.connect(queue_redraw)


## 这一页的小主题：外框是浅石头、挂着墨字小主题，这里在全局浅色字（[method UiTheme.bright_text_theme]）上
## 再把正文定成 [constant TEXT]，页底的边距写进这一页自己的空底（底是 [method _draw] 自己画的）
## [param pad_right] 小于 0 = 和左边一样（作者 12-07：百科页的滚动条贴右边，右边距单独给）
static func page_theme(pad_x: int, pad_y: int, pad_right: int = -1) -> Theme:
	var t := Theme.new()
	t.merge_with(UiTheme.bright_text_theme())
	var box := StyleBoxEmpty.new()
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x if pad_right < 0 else pad_right
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	t.set_type_variation(&"CodexPage", &"PanelContainer")
	t.set_stylebox("panel", &"CodexPage", box)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_color("default_color", UiTheme.RICH_BODY, TEXT)
	# 作者 12-07：滚动条贴右缘后，标题与正文往里退回原来的右边距（[constant INSET]）
	t.set_type_variation(INSET, &"MarginContainer")
	t.set_constant("margin_right", INSET, maxi(0, pad_x - pad_right) if pad_right >= 0 else 0)
	# 作者 12-07（滚动条重绘选 B 时）：正文和滚动条之间再多留 [constant BODY_GAP]
	t.set_type_variation(INSET_BODY, &"MarginContainer")
	t.set_constant("margin_right", INSET_BODY, (maxi(0, pad_x - pad_right) if pad_right >= 0 else 0) + BODY_GAP)
	# 作者 12-07「表格也要有外框线条」：带表的那一页正文外面一圈（[constant FRAMED_BODY]）
	t.set_type_variation(FRAMED_BODY, UiTheme.RICH_BODY)
	var frame := StyleBoxFlat.new()
	frame.draw_center = false
	frame.border_color = Color(StatTable.BORDER)
	frame.set_border_width_all(FRAME_W)
	frame.set_content_margin_all(FRAME_W)
	t.set_stylebox("normal", FRAMED_BODY, frame)
	return t


## 换这一页的大类
func set_motif(id: String) -> void:
	if id == motif:
		return
	motif = id
	var p := ART_DIR % id
	_tex = load(p) as Texture2D if id != "" and ResourceLoader.exists(p) else null
	queue_redraw()


## 测试看：这一类的底纹图在
func has_motif() -> bool:
	return _tex != null


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	_draw_slate(r)
	_draw_motif(r)


func _draw_slate(r: Rect2) -> void:
	var frame := StyleBoxFlat.new()
	frame.bg_color = EDGE
	frame.set_corner_radius_all(int(RADIUS))
	draw_style_box(frame, r)
	var ring := r.grow(-2.0)
	draw_rect(ring, EDGE_IN)
	var inner := ring.grow(-3.0)
	# 160° 斜渐变：沿 (sin 20°, cos 20°) 方向投影
	var dir := Vector2(sin(deg_to_rad(20.0)), cos(deg_to_rad(20.0)))
	var corners := [inner.position, inner.position + Vector2(inner.size.x, 0), inner.end, inner.position + Vector2(0, inner.size.y)]
	var lo := INF
	var hi := -INF
	for c in corners:
		lo = minf(lo, (c as Vector2).dot(dir))
		hi = maxf(hi, (c as Vector2).dot(dir))
	var cols := PackedColorArray()
	for c in corners:
		cols.append(TOP.lerp(BOTTOM, ((c as Vector2).dot(dir) - lo) / maxf(1.0, hi - lo)))
	draw_polygon(PackedVector2Array(corners), cols)
	# 内阴影：上沿往下 3 像素、糊 12 像素，黑约 40%；左右下沿淡一些
	var blur := 12
	for i in blur:
		var a := 0.4 * pow(1.0 - float(i) / blur, 2.0)
		draw_rect(Rect2(inner.position.x, inner.position.y + i, inner.size.x, 1), Color(0, 0, 0, a if i >= 3 else 0.4))
		var s := a * 0.35
		draw_rect(Rect2(inner.position.x + i, inner.position.y, 1, inner.size.y), Color(0, 0, 0, s))
		draw_rect(Rect2(inner.end.x - 1 - i, inner.position.y, 1, inner.size.y), Color(0, 0, 0, s))
		draw_rect(Rect2(inner.position.x, inner.end.y - 1 - i, inner.size.x, 1), Color(0, 0, 0, s * 0.5))


func _draw_motif(r: Rect2) -> void:
	if _tex == null:
		return
	var side := r.size.x * MOTIF_SIZE
	draw_texture_rect(_tex, Rect2(r.get_center() - Vector2(side, side) * 0.5, Vector2(side, side)), false, Color(1, 1, 1, MOTIF_ALPHA))


## 黄铜线：标题下面那道，#C9A04E 往右渐淡（2 像素）
class BrassRule:
	extends Control

	func _init() -> void:
		custom_minimum_size.y = 2
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var pts := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, 2), Vector2(0, 2)])
		var a := Color(BRASS)
		var b := Color(BRASS, 0.25)
		draw_polygon(pts, PackedColorArray([a, b, b, a]))
