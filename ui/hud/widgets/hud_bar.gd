## 166（作者定）：顶端栏 —— 横贯顶部的一条底。它本身不写字：栏里摆什么由布局里锚在 `bar_left / bar_center / bar_right` 的条目决定（[HudHost] 排），
## 所以「摆读数」时照样能把东西拖进拖出、换槽，栏自己也能藏。大小由宿主定（整屏宽 × 栏高）；宿主把它排成第一个子节点，垫在栏里的组件下面
##
## 浅石横栏画上檐、柱子、两端器物和读数底牌。独立日晷由倒计时组件承载，压在横栏与经验槽前。
## 两端是本局菜单和背包，不进可拖动布局。两倍图按 topbar.json 的 art_scale 缩放。
extends HudWidget

## 两头按下：[constant LEFT] / [constant RIGHT]
signal end_pressed(side: StringName)

const SKIN := "hud/topbar2/"
const LEFT := &"left"
const RIGHT := &"right"

## side → 那一头的按钮
var _ends: Dictionary = {}
var _meta: Dictionary = {}
## 分隔柱与日晷两侧共用素面托斯卡纳柱。
const COLUMN := preload("res://assets/ui/hud/topbar2/columns.svg")
const DIAL_COLUMN_OFFSET := 134.0
var _dial_columns: Array[float] = []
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


## 两头的器物（left / right）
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
	return float(skin().get("design_height", 82))


## 器物多大（设计像素）
static func end_size() -> float:
	return float((skin().get("ends", {}) as Dictionary).get("size", 56))


## 器物中心离屏边多远
static func _end_center() -> Vector2:
	var e: Dictionary = skin().get("ends", {})
	return Vector2(float(e.get("center_x", 36)), float(e.get("center_y", 40)))


## 栏里的组左右各让多宽：器物外沿 + 间隙
static func side_inset() -> float:
	return _end_center().x + end_size() * 0.5 + float(skin().get("gap", 12))


## 栏里的组竖向居中的那一段的上、下留白（器物的上下沿：组跟器物一条中线）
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
	return float((skin().get("dial", {}) as Dictionary).get("bottom", 120))


## 日晷轴心（栏的坐标）
func dial_pivot() -> Vector2:
	var d: Dictionary = _meta.get("dial", {})
	var p: Array = d.get("pivot", [132, 0])
	return Vector2(roundf(size.x * 0.5) - float(d.get("center_x", 132)) + float(p[0]), float(d.get("top", 0)) + float(p[1]))


## 日晷的数（`topbar.json` 的 `dial`）
func dial_meta() -> Dictionary:
	return _meta.get("dial", {})


## 473：宿主摆完组以后给分隔柱和日晷侧柱的位置（栏的坐标）
func set_dividers(xs: Array[float], dial_columns: Array[float]) -> void:
	if xs == _dividers and dial_columns == _dial_columns:
		return
	_dividers = xs.duplicate()
	_dial_columns = dial_columns.duplicate()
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


## 去掉原图顶部透明区，只露出绳纹下方约七成。
func _draw_rope(k: float) -> void:
	var m: Dictionary = _meta.get("rope", {})
	var tex := UiTheme.art_cached(SKIN + String(m.get("file", "rope"))) if not m.is_empty() else null
	if tex == null:
		return
	var mid := roundf(size.x * 0.5)
	var ts := tex.get_size() * k * Vector2(1.25, 1.5)
	var x := mid - ceilf(mid / ts.x) * ts.x
	while x < size.x:
		draw_texture_rect(tex, Rect2(Vector2(x, -4.5), ts), false)
		x += ts.x


## 凹槽用不透明的暖灰石色盖住底纹，檐下阴影和下沿切面分色平涂。
func _draw_recess(foot: float) -> void:
	draw_rect(Rect2(0, 5, size.x, 2), Color("513a28"))
	draw_rect(Rect2(0, 7, size.x, 4), Color("97795b"))
	draw_rect(Rect2(0, 11, size.x, foot - 16), Color("c5ae91"))
	draw_rect(Rect2(0, foot - 5, size.x, 2), Color("755539"))
	draw_rect(Rect2(0, foot - 3, size.x, 3), Color("ecd7ae"))


func _draw_column(x: float) -> void:
	draw_texture_rect(COLUMN, Rect2(Vector2(x - 14, 4), COLUMN.get_size() * art_scale()), false)


## 柱脚嵌入下沿斜面，柱头压在上檐下。
func _draw() -> void:
	var k := art_scale()
	const TRIM := 8.0
	var foot := design_height() - TRIM
	var tile := UiTheme.art_cached(SKIN + "bar_tile")
	if tile != null:
		var tw := tile.get_width() * k
		# 只取上檐和底部回纹，石壁增高时保持两端纹样原尺寸。
		var trim_y := tile.get_height() - TRIM / k
		var x := 0.0
		while x < size.x:
			var w := minf(tw, size.x - x)
			draw_texture_rect_region(tile, Rect2(x, 0, w, 5), Rect2(0, 0, w / k, 5 / k))
			draw_texture_rect_region(tile, Rect2(x, foot, w, TRIM), Rect2(0, trim_y, w / k, TRIM / k))
			x += tw
	_draw_recess(foot)
	for x in _dividers:
		_draw_column(x)
	for x in _dial_columns:
		_draw_column(x)
	_draw_plates(k)
	_draw_rope(k)
	super()


static var _key_theme: Theme


## 角色短键和抽屉直接刻在石壁上，按下时文字下移。
static func style_key(button: Button) -> void:
	if _key_theme == null:
		_key_theme = _make_key_theme()
	button.theme = _key_theme


static func _make_key_theme() -> Theme:
	var t := Theme.new()
	t.set_type_variation(UiTheme.BUTTON_DIM, "Button")
	t.set_color("font_shadow_color", UiTheme.BUTTON_DIM, Color("f6dfb8"))
	t.set_constant("shadow_offset_x", UiTheme.BUTTON_DIM, 0)
	t.set_constant("shadow_offset_y", UiTheme.BUTTON_DIM, 1)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var down: bool = state in ["pressed", "hover_pressed"]
		var box := StyleBoxEmpty.new()
		box.set_content_margin_all(7)
		box.content_margin_top = 7 if down else 5
		box.content_margin_bottom = 5 if down else 7
		t.set_stylebox(state, UiTheme.BUTTON_DIM, box)
		var ink := Color("412916") if down else Color("5d412b")
		if state == "hover":
			ink = Color("a65c0d")
		elif state == "disabled":
			ink = Color("91795a")
		t.set_color("font_" + state + "_color" if state != "normal" else "font_color", UiTheme.BUTTON_DIM, ink)
	return t


## 沿用原热区，卷轴、书和皮袋播放可倒放的悬停动画。
static func fit_knob(button: IconButton) -> void:
	button.art_scale = art_scale()
	match button.icon_id:
		"knob_menu":
			button.set_hover_strip(preload("res://assets/ui/hud/topbar2/menu_motion.png"))
		"knob_bag":
			button.set_hover_strip(preload("res://assets/ui/hud/topbar2/bag_motion.png"))
		"knob_replay":
			button.set_hover_strip(preload("res://assets/ui/hud/topbar2/replay_motion.png"))
