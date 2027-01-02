## 个人质变在凿开的石面上选牌，信仰质变拉开神殿帷幕。普通升级翻开记录册。
## STARS 保留原场景标识，供等级条与卡框识别个人质变。
class_name PickBackdrop
extends Control

const TEMPLE := &"temple"
const STARS := &"stars"
const GABLE := 74.0
const SKY := 30.0
## 记录册下沿留多宽。牌下面还有字和键时多留一截，都收在下面那条装饰线以上（CHK-1225-101）
const PAGE_FOOT := 94
const PAGE_FOOT_LINE := 156
const Journal = preload("res://ui/game/journal/stage.gd")
var _journal: Journal
static var _opened := ""
const StoneStage = preload("res://ui/game/carve/stage.gd")
const FaithVeil = preload("res://ui/game/veil/stage.gd")
var _veil: FaithVeil
static var _unveiled := ""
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


func _ready() -> void:
	panel.dressed.connect(_follow)
	panel.sort_children.connect(_fit_page)     # 键和试用那几块是窗口摆好以后才露出来的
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
	_follow_veil()
	var on := panel.look != &""
	visible = on
	frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if on or panel.journal else _slab_box)
	UiTheme.margins(frame.content, 0 if on else _pads[0], 0 if on else _pads[1], 0 if on else _pads[2], 0 if on else _pads[3])
	_follow_journal()
	queue_redraw()


## 开场动画（翻书、拉帷幕、凿石）里按这一下算不算跳过：鼠标左右键，或确认键
static func skips(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	if click != null:
		return click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	return event.is_action_pressed(&"ui_accept")


func _fit_page() -> void:
	if not panel.journal or panel.counter:
		return
	var foot := PAGE_FOOT_LINE if panel.has_foot() else PAGE_FOOT
	if foot != frame.content.get_theme_constant("margin_bottom") or frame.content.get_theme_constant("margin_top") != 82:
		UiTheme.margins(frame.content, 72, 82, 14, foot)


func _follow_journal() -> void:
	var pick := _pick_key() if panel.journal and not panel.counter else ""
	_fit_page()
	if _journal != null:
		if _journal.key == pick:
			return
		_journal.finish()
		_journal.hide()
		_journal.queue_free()
		_journal = null
	if pick.is_empty():
		return
	_journal = Journal.new(frame, pick)
	frame.add_child(_journal)
	frame.move_child(_journal, 0)
	if _motion and _opened != pick:
		_journal.play(get_parent())
	_opened = pick


func _follow_veil() -> void:
	var faith := panel.level.god() if panel.look == TEMPLE else &""
	var pick := _pick_key() + "|" + String(faith) if FaithVeil.PALETTES.has(faith) else ""
	if _veil != null:
		if _veil.key == pick:
			return
		_veil.finish()
		_veil.hide()
		_veil.queue_free()
		_veil = null
	if pick.is_empty():
		return
	_veil = FaithVeil.new(faith, pick, panel.grand)
	add_child(_veil)
	if _motion and pick != _unveiled:
		_veil.play()
	_unveiled = pick


## 哪一局的第几次选牌。升级、刷新、删牌都不算换了一次
func _pick_key() -> String:
	var lv := panel.level
	return "%d|%d|%d|%d|%d" % [lv.run_state().get_instance_id() if lv.run_state() != null else 0, lv.qual_done, lv.picks_done, lv.sacrifice_due(), int(lv.god_state.get(LevelModule.REPICK_QUAL, 0))]


func _draw() -> void:
	var at := panel.stage_rects()
	_drawn = at
	var back := get_global_transform().affine_inverse()
	var temple := panel.look == TEMPLE
	# 两侧廊柱和下沿工具要同时看得见，整张画随窗口铺开。
	if not temple:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.035,0.045,0.075,0.23))
		return
	draw_texture_rect(TEMPLE_ART, Rect2(Vector2.ZERO, size), false)
	if not panel.grand:
		for r: Rect2 in at["cards"]:
			_shrine(back * r)
		var head: Rect2 = back * (at["head"] as Rect2)
		if head.size.y >= 60:
			var seal := UiTheme.art_cached("faith/" + String(panel.level.god()))
			if seal != null:
				draw_texture_rect(seal, Rect2(head.get_center() - Vector2(30, 30), Vector2(60, 60)), false)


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
