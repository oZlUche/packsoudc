## 个人质变在凿开的石面上选牌，信仰质变进入开着门的神殿。普通升级沿用窗口。
## STARS 保留原场景标识，供等级条与卡框识别个人质变。
class_name PickBackdrop
extends Control

const TEMPLE := &"temple"
const STARS := &"stars"
const GABLE := 74.0
const SKY := 30.0
const StoneStage = preload("res://ui/game/carve/stage.gd")
var _stone: StoneStage
var _motion: bool
## 放过雕石开场的那一次选牌：点进小页再回来、收起再打开都不重放（CHK-1225-95）
static var _carved := ""
const TEMPLE_ART := preload("res://assets/ui/level/pick_temple.png")
const GOLD := Color("d9b670")

var panel: LevelPickPanel
var frame: OverlayFrame
var _slab_box: StyleBox
var _pads: Array[int] = []
var _glow: GradientTexture2D
var _drawn := {}


func _init(p_panel: LevelPickPanel, p_frame: OverlayFrame, motion := false) -> void:
	name = "PickBackdrop"
	panel = p_panel
	_motion = motion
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
	if panel.look == STARS:
		var pick := _pick_key()
		var fresh := pick != _carved
		_carved = pick
		if _stone == null:
			_stone = StoneStage.new(frame)
			add_child(_stone)
			if _motion and fresh:
				_stone.play()
	elif _stone != null:
		_stone._stop()
		_stone.hide()
		_stone.queue_free()
		_stone = null
	var on := panel.look != &""
	visible = on
	frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if on else _slab_box)
	UiTheme.margins(frame.content, 0 if on else _pads[0], 0 if on else _pads[1], 0 if on else _pads[2], 0 if on else _pads[3])
	queue_redraw()


## 哪一局的第几次选牌。升级、刷新、删牌都不算换了一次
func _pick_key() -> String:
	var lv := panel.level
	return "%d|%d|%d|%d|%d" % [lv.run_state().get_instance_id() if lv.run_state() != null else 0, lv.qual_done, lv.picks_done, lv.sacrifice_due(), int(lv.god_state.get(LevelModule.REPICK_QUAL, 0))]


func _draw() -> void:
	var at := panel.stage_rects()
	_drawn = at
	var back := get_global_transform().affine_inverse()
	var temple := panel.look == TEMPLE
	# 两侧门扇和下沿工具要同时看得见，整张画随窗口铺开。
	if not temple:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.035,0.045,0.075,0.23))
		return
	draw_texture_rect(TEMPLE_ART, Rect2(Vector2.ZERO, size), false)
	var steps: Rect2 = back * (at["steps"] as Rect2)
	if temple:
		if not panel.grand:
			for r: Rect2 in at["cards"]:
				_shrine(back * r)
		var seal := UiTheme.art_cached("faith/" + String(panel.level.god()))
		if seal != null and panel.steps.visible and steps.position.y >= 72:
			draw_texture_rect(seal, Rect2(steps.get_center().x - 30, steps.position.y - 68, 60, 60), false)
	if panel.steps.visible:
		_light(Vector2(_now_x(steps), steps.get_center().y), Vector2.ONE * 62.0, Color("ffdf8f"), 0.85)


## 现在这一级在那排里的横坐标
func _now_x(steps: Rect2) -> float:
	var s := panel.steps
	return steps.get_center().x + (s.levels.find(s.current) - (s.levels.size() - 1) * 0.5) * LevelSteps.PITCH


## 单排时按实际卡位画拱龛，多排开局留出行间空间。
func _shrine(card: Rect2) -> void:
	var crown := minf(90.0, card.position.y)
	var foot := minf(74.0, size.y - card.end.y)
	var r := card.grow_individual(5, crown, 5, foot)
	var arch := _arch_points(r)
	draw_colored_polygon(arch, Color("202f30df"))
	draw_polyline(arch, GOLD, 2.0, true)
	draw_polyline(_arch_points(r.grow(-8)), Color("968059"), 1.5, true)
	var mid := Vector2(card.get_center().x, card.position.y)
	for k in range(1, 18):
		var ray := Vector2.LEFT.rotated(k * PI / 18)
		draw_line(mid + ray * 31, mid + ray * (67 if k % 2 else 54), GOLD, 1.5, true)
	draw_arc(mid, 38, PI, TAU, 40, GOLD, 2.0, true)
	if foot >= 50:
		var base := Vector2(mid.x, card.end.y + foot * 0.5)
		for side in [-1, 1]:
			draw_line(base + Vector2(side * 24, 0), base + Vector2(side * card.size.x * 0.31, 0), GOLD, 1.0, true)
		PickCardTrim.diamond(self, base, 9.0, GOLD, Color("263738"))


static func _arch_points(r: Rect2) -> PackedVector2Array:
	var rise := minf(r.size.x * 0.5, 90.0)
	var pts := PackedVector2Array([Vector2(r.position.x, r.end.y)])
	for k in 25:
		var a := PI + PI * k / 24.0
		pts.append(Vector2(r.get_center().x + cos(a) * r.size.x * 0.5, r.position.y + rise + sin(a) * rise))
	pts.append(r.end)
	return pts


## 一团光（或暗），[param radius] 横竖各多大
func _light(at: Vector2, radius: Vector2, color: Color, alpha: float) -> void:
	draw_texture_rect(_glow, Rect2(at - radius, radius * 2.0), false, Color(color, alpha))
