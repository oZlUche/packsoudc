## 166（作者定）：顶端栏 —— 横贯顶部的一条底。它本身不写字：栏里摆什么由布局里锚在 `bar_left / bar_center / bar_right` 的条目决定（[HudHost] 排），
## 所以「摆读数」时照样能把东西拖进拖出、换槽，栏自己也能藏。大小由宿主定（整屏宽 × 栏高）；宿主把它排成第一个子节点，垫在栏里的组件下面
##
## 235（作者 2026-10-22「按推荐来」）：石刻栏皮 —— 浅色石刻一整条，图与数值在 `hud/topbar/`（`topbar.json`）：
## 中间平铺段从日晷底座左右两边往外铺、只铺在两头之间；正中下半圆日晷底座（刻度在图里，扇面 / 指针 / 轴心归倒计时那件画，
## 底座下凸压在地图上、不占布局高度）；两头最后盖上去。两头是真按钮（[IconButton] 三态，热区是那块凸起的石块）：
## 左 = 本局菜单（等同 Esc），右 = 背包（右槽的小背包钮并进来了）。按下发 [signal end_pressed]，接到所在屏的 `hud_end(side)`。
## 两头不进 150 的布局（不能拖、不能藏）
## 作者 10-22 13:31「两头的浮雕和下方边缘重合了，扩张顶端栏的下缘」：石面 86 → 100，回纹带挪到 y 87～95 整条贯通；
## 两头石块与读数仍在 y 8～78（[method band_margins] 按石块上下沿算，不按石面居中）
## 473（作者 2026-12-12：排版 A + 浅色石刻，GPT 画分件）：新皮在 `hud/topbar2/`，2 倍图按 `art_scale` 0.5 画 —— 石面 64 + 线脚 8，
## 横栏从 x 0 起整条平铺；日晷贴着屏幕上缘（作者 12-25，`dial.top` 0）、和栏是同一块石头：刻度刻在石面上，晷面是凹进石面的浅盆，外缘一圈凸起的绳纹；两头不再是石块，是两颗圆钮（左菜单、右背包）；
## 组与组之间用石柱分隔（`divider`，位置由 [HudHost] 摆完后给 [method set_dividers]）
extends HudWidget

## 两头按下：[constant LEFT] / [constant RIGHT]
signal end_pressed(side: StringName)

const SKIN := "hud/topbar2/"
const LEFT := &"left"
const RIGHT := &"right"

## side → 那一头的按钮
var _ends: Dictionary = {}
var _meta: Dictionary = {}
## 石柱图从左到右为多立克、爱奥尼。每格 80×120，按半尺寸绘制。
const COLUMNS := preload("res://assets/ui/hud/topbar2/columns.svg")
const IONIC_OFFSET := 134.0
var _ionic: Array[float] = []
var _dividers: Array[float] = []
var _plates: Array[Rect2] = []


func _init() -> void:
	super()
	theme_type_variation = UiTheme.PANEL_HUD_BAR
	UiTheme.apply_tone(self, UiTheme.PANEL_HUD_BAR)
	_text.visible = false
	_meta = skin()
	# 两头放在一块不排版的底上（栏是 PanelContainer，直接挂的子节点会被撑满）
	var box := Control.new()
	box.name = "Ends"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	resized.connect(_place_ends)     # 按栏宽摆（底空着，那块底和栏一样大；不等容器排）
	var bag := UiText.t("map.bag") + UiText.t("ui.hotkey") % "B" + "\n" + UiText.t("map.bag_hint")
	var menu := UiText.t("map.menu_end") + UiText.t("ui.hotkey") % "Esc" + "\n" + UiText.t("map.menu_end_hint")
	var files: Dictionary = (_meta.get("ends", {}) as Dictionary).get("files", {})
	for side in [LEFT, RIGHT]:
		var b := IconButton.make_art(UiTheme.asset_root + SKIN, String(files.get(String(side), "knob_" + String(side))),
			UiText.t("map.menu_end" if side == LEFT else "map.bag"), menu if side == LEFT else bag, func(): end_pressed.emit(side))
		b.name = "End_" + String(side)
		fit_knob(b)
		if not b.has_art():
			b.custom_minimum_size = Vector2.ONE * end_size()
		box.add_child(b)
		_ends[side] = b


## 两头的圆钮（left / right）
func end_key(side: StringName) -> Control:
	return _ends.get(side, null)


func title() -> String:
	return "顶端栏"


func text_of() -> String:
	return "顶端栏"     # 只要这一局在就显示


## 两头接到所在屏（地图屏：左 = 暂停菜单，右 = 背包）
func setup(p_run: RunState, p_screen: Control) -> void:
	super(p_run, p_screen)
	if p_screen != null and p_screen.has_method("hud_end") and not end_pressed.is_connected(p_screen.hud_end):
		end_pressed.connect(p_screen.hud_end)


func _sync_visible() -> void:
	visible = editing or (shown and run != null)


## 宿主按整屏宽摆它：最小尺寸不参与（不然一排读数会被它撑开）
func _get_minimum_size() -> Vector2:
	return Vector2.ZERO


#region 皮
## `topbar.json`（没有 = 空）
static func skin() -> Dictionary:
	return UiTheme.art_meta(SKIN + "topbar")


## 473：图按几倍画（2 倍图 = 0.5）
static func art_scale() -> float:
	return float(skin().get("art_scale", 1.0))


## 石面 + 线脚多高（栏在布局里占的高；投影与日晷下凸不算）
static func design_height() -> float:
	return float(skin().get("design_height", 72))


## 圆钮多大（设计像素）
static func end_size() -> float:
	return float((skin().get("ends", {}) as Dictionary).get("size", 56))


## 圆钮中心离屏边多远
static func _end_center() -> Vector2:
	var e: Dictionary = skin().get("ends", {})
	return Vector2(float(e.get("center_x", 36)), float(e.get("center_y", 35)))


## 栏里的组左右各让多宽：圆钮外沿 + 间隙
static func side_inset() -> float:
	return _end_center().x + end_size() * 0.5 + float(skin().get("gap", 12))


## 栏里的组竖向居中的那一段的上、下留白（圆钮的上下沿：组跟圆钮一条中线）
static func band_margins() -> Vector2:
	var c := _end_center()
	var top := c.y - end_size() * 0.5
	return Vector2(top, design_height() - (c.y + end_size() * 0.5))


## 组与组之间留给柱头的间距
static func divider_gap() -> float:
	var d: Dictionary = skin().get("divider", {})
	return float(d.get("gap", 0.0))


## 日晷底座下凸的石面下沿（栏的坐标；下面还有一截投影）。告示卷排在它下面
static func dial_bottom() -> float:
	return float((skin().get("dial", {}) as Dictionary).get("bottom", 172))


## 日晷轴心（栏的坐标）
func dial_pivot() -> Vector2:
	var d: Dictionary = _meta.get("dial", {})
	var p: Array = d.get("pivot", [122, 23])
	return Vector2(roundf(size.x * 0.5) - float(d.get("center_x", 122)) + float(p[0]), float(d.get("top", 0)) + float(p[1]))


## 日晷的数（`topbar.json` 的 `dial`）
func dial_meta() -> Dictionary:
	return _meta.get("dial", {})


## 473：宿主摆完组以后给两种石柱的位置（栏的坐标）
func set_dividers(xs: Array[float], ionic: Array[float]) -> void:
	if xs == _dividers and ionic == _ionic:
		return
	_dividers = xs.duplicate()
	_ionic = ionic.duplicate()
	queue_redraw()


func dividers() -> Array[float]:
	return _dividers


## 每件读数底下的一块石牌（栏的坐标；宿主摆完组以后给）
func set_plates(rects: Array[Rect2]) -> void:
	if rects == _plates:
		return
	_plates = rects.duplicate()
	queue_redraw()


func plates() -> Array[Rect2]:
	return _plates


## 有石牌的图就给读数垫牌
static func plate_meta() -> Dictionary:
	var d: Dictionary = skin().get("plate", {})
	return d if not d.is_empty() and UiTheme.has_art(SKIN + String(d.get("file", "plate"))) else {}


## 石牌三段画：两头照原样，中间横着拉
func _draw_plates(k: float) -> void:
	var m := plate_meta()
	if m.is_empty():
		return
	var tex := UiTheme.art_cached(SKIN + String(m.get("file", "plate")))
	var cap := float(m.get("end", 14))
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	for r in _plates:
		draw_texture_rect_region(tex, Rect2(r.position, Vector2(cap, r.size.y)), Rect2(0, 0, cap / k, th))
		draw_texture_rect_region(tex, Rect2(r.position.x + cap, r.position.y, r.size.x - cap * 2.0, r.size.y), Rect2(cap / k, 0, tw - cap * 2.0 / k, th))
		draw_texture_rect_region(tex, Rect2(r.end.x - cap, r.position.y, cap, r.size.y), Rect2(tw - cap / k, 0, cap / k, th))
#endregion


## 那一头的按钮（测试与教程挖洞用）
func end_button(side: StringName) -> IconButton:
	return _ends.get(side, null)


## 那一头能点的那块（屏幕坐标；教程挖洞）
func end_rect(side: StringName) -> Rect2:
	var b := end_button(side)
	if b == null or not b.is_visible_in_tree():
		return Rect2()
	return b.get_global_rect()


func _place_ends() -> void:
	var w := size.x
	var c := _end_center()
	for side in _ends:
		var b := _ends[side] as IconButton
		b.size = b.get_combined_minimum_size()
		var cx := c.x if side == LEFT else w - c.x
		b.position = (Vector2(cx, c.y) - b.size * 0.5).round()


## 作者 2026-12-29：贴着屏幕上缘一条凸起的绳纹，到日晷两侧拐下来沿外缘绕一圈（拐弯和绕晷那段画在日晷底座图里，两头的花对得上）；
## 桂叶填满绳子围出的那一条，茎尾压在绳子底下，左右对称
func _draw_rope(k: float) -> void:
	var m: Dictionary = _meta.get("rope", {})
	var tex := UiTheme.art_cached(SKIN + String(m.get("file", "rope"))) if not m.is_empty() else null
	if tex == null:
		return
	var mid := roundf(size.x * 0.5)
	var bend := float(m.get("bend_half", 121))
	var ts := tex.get_size() * k     # 图顶 = 屏幕上缘，下面留着影子
	var x := mid - bend
	while x > 0.0:
		x -= ts.x
		draw_texture_rect(tex, Rect2(Vector2(x, 0.0), ts), false)
	x = mid + bend
	while x < size.x:
		draw_texture_rect(tex, Rect2(Vector2(x, 0.0), ts), false)
		x += ts.x
	var laurel := UiTheme.art_cached(SKIN + String(m.get("laurel", "laurel")))
	if laurel == null:
		return
	var ls := laurel.get_size() * k
	var at := Rect2(Vector2(-float(m.get("laurel_half", 112)), float(m.get("laurel_y", 7.5)) - ls.y * 0.5), ls)
	for side: float in [1.0, -1.0]:
		draw_set_transform(Vector2(mid, 0.0), 0.0, Vector2(side, 1.0))
		draw_texture_rect(laurel, at, false)
	draw_set_transform(Vector2.ZERO)


## 石壁从上檐下方向内退，底部一道受光的斜面接回原有回纹。
func _shade_band(top: float, bottom: float, a: Color, b: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(size.x, top),
		Vector2(size.x, bottom), Vector2(0, bottom)]), PackedColorArray([a, a, b, b]))


func _draw_recess() -> void:
	_shade_band(6, 9, Color("4a301ce6"), Color("704624b0"))
	_shade_band(9, 22, Color("503119a8"), Color("79533146"))
	_shade_band(22, 59, Color("79533146"), Color("95683f32"))
	_shade_band(59, 61, Color("95683f32"), Color("6743268a"))
	_shade_band(61, 64, Color("fff5d9"), Color("baa17c"))


func _draw_column(x: float, ionic: bool) -> void:
	# 光从左上方照下，柱身右侧在凹面上投下一道渐淡的影子。
	var shadow := Color("47281062")
	var fade := Color(shadow, 0.0)
	draw_polygon(PackedVector2Array([Vector2(x + 6, 11), Vector2(x + 17, 15),
		Vector2(x + 17, 60), Vector2(x + 6, 60)]), PackedColorArray([shadow, fade, fade, shadow]))
	var src := Rect2(80 if ionic else 0, 0, 80, 120)
	draw_texture_rect_region(COLUMNS, Rect2(x - 20, 4, 40, 60), src)


## 石壁和上檐 → 石柱 → 成长石牌与日晷。柱脚落在回纹上，经验槽仍贴着栏底。
func _draw() -> void:
	var k := art_scale()
	var tile := UiTheme.art_cached(SKIN + "bar_tile")
	if tile != null:
		var tw := tile.get_width() * k
		var th := tile.get_height() * k
		var x := 0.0
		while x < size.x:
			var w := minf(tw, size.x - x)
			draw_texture_rect_region(tile, Rect2(x, 0, w, th), Rect2(0, 0, w / k, tile.get_height()))
			x += tw
	_draw_recess()
	_draw_rope(k)
	for x in _dividers:
		_draw_column(x, false)
	for x in _ionic:
		_draw_column(x, true)
	_draw_plates(k)
	var dial := UiTheme.art_cached(SKIN + String(dial_meta().get("file", "dial_base")))
	if dial != null:
		var x0 := roundf(size.x * 0.5) - float(dial_meta().get("center_x", 122))
		draw_texture_rect(dial, Rect2(x0, float(dial_meta().get("top", 0)), dial.get_width() * k, dial.get_height() * k), false)
	super()


static var _key_theme: Theme


## 角色短键和抽屉沿用两端浮雕的切角与石色，按下时翻转上下沿的明暗。
static func style_key(button: Button) -> void:
	if _key_theme == null:
		_key_theme = _make_key_theme()
	button.theme = _key_theme


static func _make_key_theme() -> Theme:
	var t := Theme.new()
	t.set_type_variation(UiTheme.BUTTON_DIM, "Button")
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var down: bool = state in ["pressed", "hover_pressed"]
		var box := StyleBoxFlat.new()
		box.bg_color = Color("c5a67c") if down else (Color("fff0c8") if state == "hover" else Color("ecd9b6"))
		box.border_color = Color("886344")
		box.set_border_width_all(1)
		box.border_width_top = 3 if down else 1
		box.border_width_bottom = 1 if down else 3
		box.set_corner_radius_all(7)
		box.corner_detail = 1
		box.set_content_margin_all(7)
		box.content_margin_top = 7 if down else 5
		box.content_margin_bottom = 5 if down else 7
		t.set_stylebox(state, UiTheme.BUTTON_DIM, box)
		var ink := Color("90795c") if state == "disabled" else Color("503521")
		t.set_color("font_" + state + "_color" if state != "normal" else "font_color", UiTheme.BUTTON_DIM, ink)
	return t


## 菜单、回放、背包两侧的铜钉与成长石牌的菱形刻纹呼应。
static func fit_knob(button: IconButton) -> void:
	button.art_scale = art_scale()
	if button.has_art():
		button.draw.connect(_draw_studs.bind(button))


static func _draw_studs(button: IconButton) -> void:
	var center := button.size * 0.5
	if button.state() == "_pressed":
		center.y += 2.0
	for side: float in [-1.0, 1.0]:
		var c := center + Vector2(side * 18.0, 0)
		button.draw_colored_polygon(PackedVector2Array([c + Vector2.LEFT * 2, c + Vector2.UP * 3,
			c + Vector2.RIGHT * 2, c + Vector2.DOWN * 3]), Color("86522e"))
		button.draw_circle(c, 1.0, Color("f6ca7e"), true, -1, true)
