## 宝箱屏（154，作者定）：叠在地图上的一层，整屏背景随地图（章节的宝箱皮肤），中央一只放在地上的宝箱。
##
## 「点击宝箱开锁」：在宝箱上按下鼠标左键（或按住确认键，动作 `confirm`，默认空格 / 回车）—— 锁孔处出现开锁动画、锁孔外一圈环形进度条顺时针走；
## 按着的时候播「尝试开锁」，松手按二倍速回退（[LockHold]）。走满了环消失、宝箱打开，然后弹出搜索界面（[method GameFlow.open_chest]）。
## 越好的宝箱按得越久（[member ChestRules.hold_seconds]）。没开锁就走（Esc / 回地图）点不算用过。
## 154 补充一（作者定）：鼠标按着移出宝箱不算松手，只有松开才算。
##
## 美术还在画：皮肤里缺的图一律画占位（深底、方块宝箱随稀有度换色、圆锁孔），交互照样跑。不新增主题覆写，图形全在画布上。
extends GameScreen

## 宝箱打开之后（开箱序列帧播完，或没有序列帧时一开就算）停多久再弹搜索界面（秒）。
## 作者定（154）：开了的箱子里面一片漆黑，不显示里面的东西，停顿片刻再弹搜索界面
const OPEN_PAUSE_SECONDS := 0.45
## 没有闭箱图时占位宝箱的大小
const PLACEHOLDER_SIZE := Vector2(280, 220)
## 438：宝箱立绘按 2 倍画（800×640），显示一半；皮肤里的锁孔坐标也按原图像素写
const ART_SCALE := 0.5
## 438：进度环和悬浮窗钉住线同一套画法：暗底一整圈 + 走过的那段暗边、米白亮芯 + 线头光点
const RING_TRACK := Color(0.05, 0.03, 0.02, 0.45)
const RING_HALO := Color(0.08, 0.05, 0.03, 0.85)
const RING_CORE := Color("fff2c8")
const RING_GLOW := Color(1.0, 0.85, 0.45, 0.35)
## 438：开箱那一下箱子先放大一点再落回（秒、放大多少）
const OPEN_POP_SECONDS := 0.16
const OPEN_POP_SCALE := 0.05
## 宝箱图里「落地」那条线在图高的几成（占位宝箱地上影子的中心）：对着背景图的 `chest_foot_y` 摆
const FOOT_SHARE := 0.9
## 一进来告示卷轴说的那句（226 批二：箱子上下两行字删了，环形进度 + 抖动够说明；221 F1：用时按当前语言取）
const TEXT_IDLE := "chest.idle"

var node: MapNode = null
var rarity: int = 0
var skin: ChestSkinDef = null
var hold: LockHold = null
## 中央画宝箱的那块画布
var view: ChestView = null
## 锁开了、开箱动画在播
var opening: bool = false
## 已经交给流程开搜索了（只交一次）
var _handed: bool = false
var _open_time: float = 0.0
## 谁按着：鼠标、确认键（两个都松了才算松手）
var _by_mouse: bool = false
var _by_key: bool = false
var _unlock_strip: FrameStrip = null
var _trying_strip: FrameStrip = null
var _open_strip: FrameStrip = null
var _closed_tex: Texture2D = null
var _open_tex: Texture2D = null
## 背景图（作者 2026-10-17）：原图大小、宝箱落地线（原图像素，0 = 没写，居中排）、深浅
var _bg_size := Vector2.ZERO
var _foot_y := 0.0
var bg_tone: StringName = UiTheme.TONE_DARK
## 居中放宝箱那一列的容器（上下挪它让箱底落在背景的地上）
var _center: CenterContainer = null


## 236 第三项：整屏底图盖死地图
func covers_base() -> bool:
	return true


func open(payload: Dictionary) -> void:
	node = payload.get("node", null)
	if node == null and flow != null and flow.run != null:
		node = flow.run.current_node()
	rarity = ChestPlacer.rarity_of(node)
	skin = _load_skin(ChestPlacer.skin_of(node))
	var seconds := 1.0
	var decay := 2.0
	if flow != null and flow.run != null:
		seconds = flow.run.events.chest_hold_seconds(node)
		decay = flow.run.events.chest_rules().release_decay
	hold = LockHold.new(seconds, decay)
	_closed_tex = EventImage.load_texture(skin.closed_for(rarity))
	_open_tex = EventImage.load_texture(skin.open_for(rarity))
	_unlock_strip = FrameStrip.from_paths(skin.unlock_frames, skin.unlock_fps)
	_trying_strip = FrameStrip.from_paths(skin.trying_frames, skin.trying_fps)
	_open_strip = FrameStrip.from_paths(skin.open_frames, skin.open_fps, true)

	_backdrop(Color("0d0f12"))     # 叠层挡住底下的地图；有背景图就盖在上面
	var bg_tex := EventImage.load_texture(skin.background)
	if bg_tex != null:
		var bg := UiTheme.picture(bg_tex, TextureRect.STRETCH_KEEP_ASPECT_COVERED)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(bg)
		var meta := skin.background_meta()
		var wh: Array = meta.get("size", [])
		_bg_size = Vector2(float(wh[0]), float(wh[1])) if wh.size() == 2 else bg_tex.get_size()
		_foot_y = float(meta.get("chest_foot_y", 0.0))
		bg_tone = UiTheme.TONE_LIGHT if String(meta.get("tone", "")) == "light" else UiTheme.TONE_DARK
	set_meta(&"tone", bg_tone)     # 字直接写在背景图上：浅图墨字、深图白字

	var center := _full_center()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_center = center
	# 226 批二：「稀有宝箱」标题（箱子按稀有度换图换色）与「点击宝箱开锁 / 尝试开锁」那行字删了；进来时告示卷轴说一次
	view = ChestView.new()
	view.screen = self
	view.custom_minimum_size = _closed_tex.get_size() * ART_SCALE if _closed_tex != null else PLACEHOLDER_SIZE
	center.add_child(view)

	_close_corner(UiText.t("chest.back_tip"), leave)     # 作者 12-05：右上角 ×（不抢焦点：确认键是开锁键），左下的「回地图」删了
	resized.connect(place_chest)
	place_chest()
	say(UiText.t(TEXT_IDLE))


## 背景图写了落地线：把宝箱那一列上下挪，让箱底（[constant FOOT_SHARE]）落在图上那块亮处（背景按 cover 铺，跟着窗口算）。
## 没写落地线就照旧整列居中。按最小尺寸算，不等容器排版
func place_chest() -> void:
	if _center == null or view == null:
		return
	var shift := 0.0
	if _foot_y > 0.0 and _bg_size.y > 0.0 and size.y > 0.0:
		var s := maxf(size.x / _bg_size.x, size.y / _bg_size.y)
		var want := (size.y - _bg_size.y * s) * 0.5 + _foot_y * s
		var foot := (size.y - view.custom_minimum_size.y) * 0.5 + view.custom_minimum_size.y * FOOT_SHARE
		shift = want - foot
	_center.offset_top = shift
	_center.offset_bottom = shift


## 箱底现在落在屏上哪一行（测试看；按最小尺寸算，和 [method place_chest] 同一套）
func chest_foot_y() -> float:
	if _center == null or view == null:
		return 0.0
	return _center.offset_top + (size.y - view.custom_minimum_size.y) * 0.5 + view.custom_minimum_size.y * FOOT_SHARE


static func _load_skin(id: StringName) -> ChestSkinDef:
	var res := ContentPaths.load_asset("chest_skins", String(id)) if id != &"" else null
	if res == null and id != &"ruins":
		res = ContentPaths.load_asset("chest_skins", "ruins")
	return res as ChestSkinDef if res is ChestSkinDef else ChestSkinDef.new()


#region 公开动作（测试直接调）
## 按下（鼠标在宝箱上按下 / 确认键按下）
func press(by_key: bool = false) -> bool:
	if hold == null or opening:
		return false
	if by_key:
		_by_key = true
	else:
		_by_mouse = true
	if hold.press():
		_unlock_strip.reset()
		_trying_strip.reset()
	return true


## 松手（两路都松了才真松）
func release(by_key: bool = false) -> bool:
	if hold == null:
		return false
	if by_key:
		_by_key = false
	else:
		_by_mouse = false
	if _by_key or _by_mouse:
		return false
	var changed := hold.release()
	return changed


## 推进 [param delta] 秒（`_process` 每帧调；测试一步推完）
func step(delta: float) -> void:
	if hold == null or _handed:
		return
	if opening:
		_open_time += delta
		_open_strip.advance(delta)
		var done := _open_time >= _open_strip.duration() + OPEN_PAUSE_SECONDS     # 没有序列帧时 duration 为 0
		if done:
			_hand_over()
		view.queue_redraw()
		return
	if hold.is_holding():
		_unlock_strip.advance(delta)
		_trying_strip.advance(delta)
	if hold.advance(delta):
		opening = true
		_by_mouse = false
		_by_key = false
		_open_strip.reset()
	view.queue_redraw()


## 没开锁就走（回退中也能走；按着的时候不走）
func leave() -> bool:
	if hold == null or not hold.can_leave() or opening:
		return false
	return flow.leave_chest()
#endregion


func _hand_over() -> void:
	_handed = true
	flow.open_chest(node)


func _process(delta: float) -> void:
	step(delta)


func _input(event: InputEvent) -> void:
	if hold == null or _handed:
		return
	var key := event as InputEventKey
	if key != null and not key.echo and key.is_action(InputKeys.CONFIRM):     # 154 补充一：确认键（可改键）
		if key.pressed:
			press(true)
		else:
			release(true)
		get_viewport().set_input_as_handled()
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _by_mouse:
		release()     # 松在哪儿都算松手；按着移出宝箱不算（154 补充一）


## 090：Esc —— 按着先松手；没按着就回地图
func escape() -> bool:
	if hold == null:
		return false
	if hold.is_holding():
		_by_mouse = false
		_by_key = false
		hold.release()
		return true
	leave()
	return true


## 中央的宝箱：有图画图，没图画占位；锁孔处的开锁动画与进度环
class ChestView extends Control:
	var screen: Node = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	## 宝箱的矩形（本地坐标）：就是这块画布
	func chest_rect() -> Rect2:
		return Rect2(Vector2.ZERO, size)

	## 锁孔（本地坐标）：皮肤给了按皮肤；占位时在箱体中下
	func lock_point() -> Vector2:
		var s: ChestSkinDef = screen.skin
		if screen._closed_tex != null and s != null and s.lock_offset != Vector2.ZERO:
			return s.lock_offset * screen.ART_SCALE
		return Vector2(size.x * 0.5, size.y * 0.58)

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and chest_rect().has_point(mb.position):
			screen.press()
			accept_event()

	func _draw() -> void:
		var hold: LockHold = screen.hold
		if hold == null:
			return
		var opened: bool = screen.opening
		var shake := Vector2.ZERO
		var trying: FrameStrip = screen._trying_strip
		if hold.is_holding() and trying.is_empty():
			# 「尝试开锁」占位：箱子轻轻抖
			var t := Time.get_ticks_msec() / 1000.0
			shake = Vector2(sin(t * 38.0), cos(t * 31.0)) * 1.6
		var art: Texture2D = screen._open_tex if opened else screen._closed_tex
		if art != null and (not opened or screen._open_strip.is_empty()):
			_draw_shadow()     # 438：立绘不带地上影子，影子程序画（不跟着抖）
		draw_set_transform(shake)
		if opened:
			_draw_opened()
		elif screen._closed_tex != null:
			draw_texture_rect(screen._closed_tex, chest_rect(), false)
		else:
			_draw_placeholder()
		draw_set_transform(Vector2.ZERO)
		if opened:
			return
		var s: ChestSkinDef = screen.skin
		var lock := lock_point()
		if hold.is_holding() and not trying.is_empty():
			_draw_centered(trying.frame(), size * 0.5)
		if hold.is_holding() or hold.progress > 0.0:
			var unlock: FrameStrip = screen._unlock_strip
			if hold.is_holding():
				if not unlock.is_empty():
					_draw_centered(unlock.frame(), lock)
				else:
					# 「开锁」占位：锁孔里一根拨片来回转
					var a := sin(Time.get_ticks_msec() / 1000.0 * 9.0) * 0.6 - PI * 0.5
					draw_line(lock, lock + Vector2.from_angle(a) * 18.0, Color("e8e2d0"), 2.0)
			_draw_ring(lock, s.ring_radius, s.ring_width, hold.progress)

	## 438：开锁进度环（和悬浮窗钉住线同一套：任何背景、任何箱子上都看得清）
	func _draw_ring(at: Vector2, radius: float, width: float, progress: float) -> void:
		draw_arc(at, radius, 0.0, TAU, 64, RING_TRACK, width + 4.0, true)
		if progress <= 0.0:
			return
		var end := -PI * 0.5 + TAU * clampf(progress, 0.0, 1.0)
		draw_arc(at, radius, -PI * 0.5, end, 64, RING_HALO, width + 4.0, true)
		draw_arc(at, radius, -PI * 0.5, end, 64, RING_CORE, width, true)
		var head := at + Vector2.from_angle(end) * radius
		draw_circle(head, width * 2.4, RING_GLOW)
		draw_circle(head, width * 1.3, RING_CORE)

	func _draw_centered(tex: Texture2D, at: Vector2) -> void:
		if tex != null:
			draw_texture(tex, at - tex.get_size() * 0.5)

	## 占位宝箱：地上的影子、箱体、箱盖、包边随稀有度换色、锁片和圆锁孔
	func _draw_placeholder() -> void:
		var r: int = screen.rarity
		var trim: Color = ItemPainter.RARITY_COLORS[r]
		var wood := Color("5a3b22").lerp(Color("2e2a3a"), r / 5.0 * 0.6)
		var w := size.x
		var h := size.y
		_draw_shadow()
		var body := Rect2(w * 0.1, h * 0.42, w * 0.8, h * 0.46)
		var lid := Rect2(w * 0.08, h * 0.16, w * 0.84, h * 0.28)
		draw_rect(body, wood, true)
		draw_rect(lid, wood.lightened(0.08), true)
		for rect in [body, lid]:
			draw_rect(rect, trim.darkened(0.25), false, 3.0)
		# 竖向包边：越稀有越多道
		var bands := 2 + floori(r / 2.0)
		for i in bands:
			var x := w * 0.1 + w * 0.8 * (i + 1) / (bands + 1)
			draw_rect(Rect2(x - 4.0, lid.position.y, 8.0, body.end.y - lid.position.y), trim.darkened(0.15), true)
		var lock := lock_point()
		draw_rect(Rect2(lock - Vector2(16, 18), Vector2(32, 38)), trim.lightened(0.15), true)
		draw_circle(lock, 6.0, Color("0b0b0d"))
		draw_rect(Rect2(lock + Vector2(-2, 2), Vector2(4, 10)), Color("0b0b0d"), true)

	func _draw_shadow() -> void:
		var c := Vector2(size.x * 0.5, size.y * 0.9)
		draw_set_transform(c, 0.0, Vector2(1.0, 0.18))
		draw_circle(Vector2.ZERO, size.x * 0.46, Color(0, 0, 0, 0.45))
		draw_set_transform(Vector2.ZERO)

	## 开箱：有开箱序列帧播帧；没有就用开箱图；再没有画占位（掀起的盖子、箱口一片漆黑 —— 作者定：不显示里面的东西，也不透光）
	func _draw_opened() -> void:
		var strip: FrameStrip = screen._open_strip
		if not strip.is_empty():
			draw_texture_rect(strip.frame(), chest_rect(), false)
			return
		if screen._open_tex != null:
			# 438：先放大一点再落回，以箱底中点为准（落地线不动）
			var k := clampf(1.0 - screen._open_time / OPEN_POP_SECONDS, 0.0, 1.0)
			var foot := Vector2(size.x * 0.5, size.y * FOOT_SHARE)
			draw_set_transform(foot * (-OPEN_POP_SCALE * k), 0.0, Vector2.ONE * (1.0 + OPEN_POP_SCALE * k))
			draw_texture_rect(screen._open_tex, chest_rect(), false)
			draw_set_transform(Vector2.ZERO)
			return
		var r: int = screen.rarity
		var trim: Color = ItemPainter.RARITY_COLORS[r]
		var wood := Color("5a3b22").lerp(Color("2e2a3a"), r / 5.0 * 0.6)
		var w := size.x
		var h := size.y
		_draw_shadow()
		var lid := Rect2(w * 0.08, h * 0.04, w * 0.84, h * 0.2)     # 掀起来立在后面的盖子
		var mouth := Rect2(w * 0.1, h * 0.24, w * 0.8, h * 0.18)     # 箱口：一片漆黑
		var body := Rect2(w * 0.1, h * 0.42, w * 0.8, h * 0.46)
		draw_rect(lid, wood.darkened(0.15), true)
		draw_rect(lid, trim.darkened(0.25), false, 3.0)
		draw_rect(mouth, Color.BLACK, true)
		draw_rect(body, wood, true)
		draw_rect(body, trim.darkened(0.25), false, 3.0)
