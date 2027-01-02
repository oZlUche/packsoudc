extends HBoxContainer
## 图标的点击范围固定，悬停只改变绘制位置。新技能通过 action() 复用动画。
const FONT = preload("res://assets/fonts/serif_bold.otf")
const SIDE := 64.0 * 1.8
const POUCH_ART_SCALE := 1.15
const POUCH_HINGE_Y := 20.0
const POUCH_MOUTH_Y := 36.0
const POUCH_LINING := Color("a37351")
const POUCH_LINING_EDGE := Color("66412c")
const POUCH_SLOT_INSET := Color("b58057")
var screen
var belt: BeltModule
var pouch: Button
var mouth := Control.new()
var front := TextureRect.new()
var flap := TextureRect.new()
var tray := Control.new()
var strip := PullBelt.new()
var opened := false
var slide: Tween
var skills := HBoxContainer.new()
var motion := true

class Action extends Button:
	var kind: String
	var count := ""
	var art: Texture2D
	var lift := 0.0
	var tween: Tween
	var motion := true

	func hover(on: bool):
		if tween: tween.kill()
		tween = create_tween().set_trans(Tween.TRANS_BACK if on else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_method(set_lift, lift, 1.0 if on else 0.0, (0.25 if on else 0.16) if motion else 0.0)

	func set_lift(v: float):
		lift = v
		queue_redraw()

	func _draw():
		var k = lift if motion else 0.0
		var center = size * 0.5 + Vector2(0, -9*k + (4 if is_pressed() else 0))
		var angle = k * (0.44 if kind == "restar" else (-0.14 if kind == "sign" else 0.07))
		var zoom = Vector2.ONE * (1.0 + k*0.06)
		if kind == "satchel":
			angle = 0.0
			zoom = Vector2.ONE
		var rect = Rect2(-size*0.5, size)
		draw_set_transform(center, angle, zoom)
		var bright = 1.0 if kind == "satchel" else 1.0 + lift * 0.18
		draw_texture_rect(art,rect,false,Color(bright,bright,bright))
		draw_set_transform(Vector2.ZERO)
		if not count.is_empty():
			var p = center + Vector2(32,32)
			draw_circle(p,19,Color("42291c"),true,-1,true)
			draw_arc(p,16.5,0,TAU,48,Color("f4c47d"),2,true)
			draw_string(FONT,p+Vector2(-17,9),count,HORIZONTAL_ALIGNMENT_CENTER,34,24,Color("fff0ce"))

func action(kind: String, hint: String, handler: Callable, count := "") -> Button:
	var key := Action.new()
	key.kind = kind
	key.art = icon(kind)
	key.count = count
	key.motion = motion
	key.custom_minimum_size = Vector2.ONE * SIDE
	key.flat = true
	key.theme = Theme.new()
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		key.theme.set_stylebox(state,"Button",StyleBoxEmpty.new())
	key.tooltip_text = hint
	key.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	key.mouse_entered.connect(key.hover.bind(true))
	key.mouse_exited.connect(key.hover.bind(false))
	key.focus_entered.connect(func():
		if not key.is_hovered(): key.hover(true))
	key.focus_exited.connect(key.hover.bind(false))
	key.pressed.connect(handler)
	return key

func setup(owner_screen):
	screen = owner_screen
	motion = UiMotion.enabled(screen.flow.settings)
	name = "MapActionDock"
	set_anchors_preset(PRESET_BOTTOM_RIGHT)
	grow_horizontal = GROW_DIRECTION_BEGIN
	grow_vertical = GROW_DIRECTION_BEGIN
	offset_right = -20
	offset_left = -20
	offset_bottom = -18
	offset_top = -18
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(skills)
	skills.mouse_filter = MOUSE_FILTER_IGNORE
	pouch = action("satchel",UiText.t("hud.belt"),toggle)
	pouch.name = "Pouch"
	add_child(pouch)
	# 包盖绕后沿翻起，抽带经过袋口时由前袋遮住下端。
	pouch.add_child(mouth)
	mouth.mouse_filter = MOUSE_FILTER_IGNORE
	mouth.size = Vector2.ONE * SIDE
	mouth.add_child(tray)
	tray.clip_contents = true
	tray.mouse_filter = MOUSE_FILTER_IGNORE
	for piece in [front, flap]:
		piece.mouse_filter = MOUSE_FILTER_IGNORE
		piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		piece.size = Vector2.ONE * SIDE
		mouth.add_child(piece)
	front.texture = icon("front")
	flap.texture = icon("flap")
	flap.pivot_offset = Vector2(SIDE/2, _pouch_art_y(POUCH_HINGE_Y))
	pouch.draw.connect(func():
		mouth.position.y = (-9*pouch.lift if motion else 0.0) + (4 if pouch.is_pressed() else 0)
		var light = 1.0 + pouch.lift*0.18
		front.modulate = Color(light,light,light)
		flap.modulate = Color.WHITE if flap.scale.y < 0.0 else front.modulate)
	tray.hide()
	tray.add_child(strip)
	strip.font = FONT
	strip.on_use = use_item
	minimum_size_changed.connect(reset_size)

## 单层皮带，槽位、数量、提示和双击沿用 BeltSlots。
class PullBelt extends BeltSlots:
	const WIDTH := 90.0
	const PITCH := 80.0
	const FIRST := 48.0
	var leather := StyleBoxFlat.new()

	func _init():
		flat = true
		_slot_tex = null
		leather.bg_color = POUCH_LINING
		leather.border_color = POUCH_LINING_EDGE
		leather.set_border_width_all(3)
		leather.set_corner_radius_all(13)

	func _on_changed():
		size = Vector2(WIDTH, FIRST + PITCH * (slot_count()-1) + 60)
		queue_redraw()

	func slot_center(i: int) -> Vector2:
		return Vector2(WIDTH/2, FIRST + i*PITCH)

	func _draw():
		draw_style_box(leather, Rect2(Vector2.ZERO, size))
		for i in slot_count():
			draw_circle(slot_center(i), 34, POUCH_LINING_EDGE, true, -1, true)
			draw_circle(slot_center(i)+Vector2(0,1.5), 32, POUCH_SLOT_INSET, true, -1, true)
		super._draw()

func use_item(id: StringName) -> String:
	if not screen._map_available(): return ""
	return screen._hud_host.widget(&"belt").use(id)

func bind_belt(next: BeltModule):
	if next == belt: return
	if belt: belt.changed.disconnect(rebuild)
	belt = next
	pouch.visible = belt != null
	strip.bind(belt)
	if belt: belt.changed.connect(rebuild)
	rebuild()

func rebuild():
	if not belt: return
	var k := minf(0.74, (get_viewport_rect().size.y - 240.0) / strip.size.y)
	strip.scale = Vector2.ONE * k
	tray.size.x = strip.size.x * k
	tray.position.x = (pouch.size.x - tray.size.x) / 2 if pouch.size.x > 0 else (SIDE - tray.size.x) / 2
	reveal(progress)

var progress := 0.0
func reveal(v: float):
	progress = v
	var turn := smoothstep(0.0, 0.32, v)
	flap.scale.y = cos(turn * PI)
	var inside := turn > 0.5
	flap.texture = icon("flap_lining" if inside else "flap")
	flap.modulate = Color.WHITE if inside else front.modulate
	flap.show_behind_parent = inside
	if inside:
		mouth.move_child(flap, 0)
	else:
		mouth.move_child(flap, -1)
	var pull := smoothstep(0.26, 1.0, v)
	tray.size.y = strip.size.y * strip.scale.y * pull
	tray.position.y = _pouch_art_y(POUCH_MOUTH_Y) - tray.size.y
	tray.visible = pull > 0.0
	strip.mouse_filter = MOUSE_FILTER_STOP if v >= 1.0 else MOUSE_FILTER_IGNORE

## 腰包在屏幕上的位置（教程指着它）；没有腰包返回空矩形
func pouch_rect() -> Rect2:
	return pouch.get_global_rect() if pouch.is_visible_in_tree() else Rect2()

func toggle():
	opened = not opened
	if slide: slide.kill()
	slide = create_tween().set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN_OUT)
	var target := 1.0 if opened else 0.0
	slide.tween_method(reveal,progress,target,(0.59 if opened else 0.50)*absf(target-progress) if motion else 0.0)

func _input(e):
	if not opened or not is_visible_in_tree(): return
	if e.is_action_pressed("ui_cancel"):
		if ModalFocus.top_in(get_viewport()) != null: return     # 上面开着背包或弹窗：这一下 Esc 归它
		toggle()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and not tray.get_global_rect().has_point(e.position) and not pouch.get_global_rect().has_point(e.position):
		toggle()

static func _pouch_art_y(svg_y: float) -> float:
	return SIDE * (36.0 + (svg_y - 36.0) * POUCH_ART_SCALE) / 72.0

static var cache := {}
static func icon(kind: String) -> Texture2D:
	if not cache.has(kind):
		var im := Image.new()
		var svg: String = ART[kind]
		if kind in ["satchel", "front", "flap", "flap_lining"]:
			var transform := '<g transform="translate(36 36) scale(%s) translate(-36 -36)">' % POUCH_ART_SCALE
			svg = svg.insert(svg.find(">") + 1, transform).replace("</svg>", "</g></svg>")
			svg = svg.replace("LINING_COLOR", "#" + POUCH_LINING.to_html(false))
			svg = svg.replace("LINING_EDGE", "#" + POUCH_LINING_EDGE.to_html(false))
		im.load_svg_from_string(svg,4.0)
		cache[kind] = ImageTexture.create_from_image(im)
	return cache[kind]

const ART := {
	"restar": """<svg xmlns="http://www.w3.org/2000/svg" width="72" height="72" viewBox="0 0 72 72">
<g stroke="#52311e" stroke-linejoin="round" stroke-width="2.35">
<circle cx="36" cy="8" r="6" fill="#e1a74d"/><circle cx="36" cy="8" r="2" fill="#412a21" stroke="none"/>
<circle cx="36" cy="39" r="28" fill="#a4582e"/><circle cx="36" cy="36" r="27" fill="#daa052"/>
<circle cx="36" cy="36" r="22" fill="#344957"/><path fill="#40647a" stroke="none" d="M16 36a20 20 0 0 1 36-12Q32 21 17 42Z"/>
<path d="M36 14L41 31 56 36 41 41 36 56 31 41 16 36 31 31Z" fill="#ffe29a" stroke-width="2"/>
<path d="M36 36V17L41 31ZM36 36H53L41 41ZM36 36V54L31 41ZM36 36H19L31 31Z" fill="#d28737" stroke="none"/>
<g fill="#ffdc8a" stroke="none"><circle cx="24" cy="25" r="2.3"/><circle cx="48" cy="25" r="2.3"/><circle cx="24" cy="47" r="2.3"/><circle cx="48" cy="47" r="2.3"/></g>
</g></svg>""",
	"sign": """<svg xmlns="http://www.w3.org/2000/svg" width="72" height="72" viewBox="0 0 72 72">
<g stroke="#53311e" stroke-width="2.35" stroke-linejoin="round">
<path fill="#9d522c" d="M30 7L42 5 41 62 35 68 30 63Z"/><path fill="#ecaf60" d="M8 16L52 11 67 21 54 34 8 38 11 31 7 28Z"/>
<path fill="#c67b3a" d="M53 37L15 40 4 51 18 59 55 55 52 49 56 45Z"/>
<path fill="none" stroke="#ffe0a0" d="M11 19L51 14 62 21M10 50L17 43 51 40"/>
<path fill="#97412a" stroke="none" d="M16 25L45 22 44 17 56 23 46 32 46 27 16 30Z"/>
<path stroke="#884322" d="M19 51L32 50M40 48L49 47"/>
<circle cx="35" cy="25" r="2.4" fill="#ffe698" stroke-width="2"/><circle cx="36" cy="48" r="2.5" fill="#ffe698" stroke-width="2"/>
</g></svg>""",
	"satchel": """<svg xmlns="http://www.w3.org/2000/svg" width="72" height="72" viewBox="0 0 72 72">
<g stroke="#58341f" stroke-width="2" stroke-linejoin="round">
<path fill="#996036" d="M5 27L18 29H54L67 27V35L55 38H17L5 35Z"/>
<path fill="LINING_COLOR" stroke="LINING_EDGE" stroke-width="1.8" d="M13 20 C13 26 12 30 12 34 Q36 41 60 34 C60 30 59 26 59 20"/>
</g></svg>""",
	"front": """<svg xmlns="http://www.w3.org/2000/svg" width="72" height="72" viewBox="0 0 72 72">
<path fill="#b96e3c" stroke="#57321f" stroke-width="2.1" d="M11 32Q19 37 36 37Q53 37 61 32L58 46Q56 55 47 57H25Q16 55 14 46Z"/>
<path fill="#d88c4c" d="M15 37Q23 41 36 41Q49 41 57 37L54 46Q52 53 45 54H27Q20 53 18 46Z"/>
<circle cx="36" cy="40" r="2.6" fill="#744026"/>
</svg>""",
	"flap_lining": """<svg xmlns="http://www.w3.org/2000/svg" width="72" height="72" viewBox="0 0 72 72">
<path fill="LINING_COLOR" stroke="LINING_EDGE" stroke-width="1.8" stroke-linecap="round" d="M13 19.5 C13 29 14 33 20 36.5 C24 39 31 42.5 36 42.5 C41 42.5 48 39 52 36.5 C58 33 59 29 59 19.5"/>
</svg>""",
	"flap": """<svg xmlns="http://www.w3.org/2000/svg" width="72" height="72" viewBox="0 0 72 72">
<path stroke="#57321f" stroke-width="2" stroke-linejoin="round" fill="#dfa15b" d="M12 24Q12 18 20 18Q36 16 52 18Q60 18 60 24C60 32 57 35 52 37.5C46 40.5 41 43 36 43C31 43 26 40.5 20 37.5C15 35 12 32 12 24Z"/>
<path d="M15 24Q16 21 21 21Q36 19 51 21Q56 21 57 24Q47 22 36 23Q25 23 15 24Z" fill="#f3bf80"/>
<circle cx="36" cy="40" r="3.3" stroke="#6b4025" stroke-width="1.6" fill="#f9ce70"/>
</svg>""",
}
