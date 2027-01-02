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
## CHEST-01：特别的箱子（[ChestTemper]）：箱子底下那一条（缠铃的键 / 夹层的轮廓和撬开键）、秤盘箱的两块棋盘
var temper: StringName = &""
var lower_open := false     # 上层拿完了，箱子开着，看得见夹层
var act_key: ScrollKey = null
var lower_view: LootView = null
var pan: GridInventory = null
var picked: Array[int] = []     # 放上秤盘的，背包里的编号
var _pan_view: InventoryView = null
var _bag_view: InventoryView = null
var _pan_uids := {}     # 秤盘上的预览编号 → 背包里的编号
const PAN_SIZE := Vector2i(6, 5)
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
	skin = load_skin(ChestPlacer.skin_of(node))
	temper = ChestTemper.of(node)
	lower_open = ChestTemper.lower_waiting(node)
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
	KeyWalk.home(view)

	if temper == ChestTemper.SCALE:
		_center.visible = false
		_build_scale()
	elif temper != &"":
		_build_strip()
	_close_corner(UiText.t("chest.back_tip"), leave)     # 作者 12-05：右上角 ×（不抢焦点：确认键是开锁键），左下的「回地图」删了
	resized.connect(place_chest)
	place_chest()
	say(UiText.t("chest.%s_say" % ("lower" if lower_open else String(temper))) if temper != &"" else UiText.t(TEXT_IDLE))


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


static func load_skin(id: StringName) -> ChestSkinDef:
	var res := ContentPaths.load_asset("chest_skins", String(id)) if id != &"" else null
	if res == null and id != &"ruins":
		res = ContentPaths.load_asset("chest_skins", "ruins")
	return res as ChestSkinDef if res is ChestSkinDef else ChestSkinDef.new()


#region 公开动作（测试直接调）
## 按下（鼠标在宝箱上按下 / 确认键按下）
func press(by_key: bool = false) -> bool:
	if hold == null or opening or lower_open or temper == ChestTemper.SCALE:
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
		if flow != null and SeenEvents.quick_chest(flow.meta, flow.settings.seen_slow):     # SEEN-01：整段压到 0.2 秒
			delta *= maxf(1.0, (_open_strip.duration() + OPEN_PAUSE_SECONDS) / SeenEvents.SHORT)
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


#region CHEST-01 特别的箱子
func first_things() -> Array:
	match temper:
		ChestTemper.BELL:
			return [[&"chest_bell", FirstMetNote.rect_of.bind(act_key)]]
		ChestTemper.SCALE:
			return [[&"chest_scale", FirstMetNote.rect_of.bind(_pan_view)]]
		&"":
			return []
	return [] if lower_open else [[&"chest_twin", FirstMetNote.rect_of.bind(view)]]


## 箱子底下那一条：拴着铃的 = 缠铃的键；有夹层的上层拿完了 = 两件的轮廓和撬开键
func _build_strip() -> void:
	var row := _hbox(16)
	row.name = "TemperStrip"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -120.0
	row.offset_bottom = -20.0
	if temper == ChestTemper.BELL:
		act_key = ScrollKey.make("", muffle)
		_sync_bell()
	elif lower_open:
		var box := GridInventory.new(PAN_SIZE, 0, false)
		var ids := ChestTemper.lower(node)
		for i in ids.size():
			var def := flow.items.get_def(ids[i])
			if def != null:
				box.try_add(ItemInstance.create_preview(def, 0, i + 1), true)
		lower_view = LootView.new()     # 没亮出来的只画轮廓
		lower_view.label_font = font
		lower_view.inventory = _fit(box)
		lower_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)     # 箱子右边：底下那点地方摆不下两件的轮廓
		row.anchor_left = 0.5
		row.offset_left = PLACEHOLDER_SIZE.x * 0.5
		row.offset_right = 0.0
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		row.offset_top = 40.0
		row.offset_bottom = 280.0
		lower_view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lower_view)
		act_key = ScrollKey.primary(UiText.t("chest.pry"), pry, true)
		act_key.sub = UiText.t("chest.pry_cost") % flow.run.events.chest_rules().pry_cost
		act_key.custom_minimum_size.y = 64.0
	if act_key != null:
		act_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(act_key)


## 按里面的东西裁到刚好
func _fit(box: GridInventory) -> GridInventory:
	var far := Vector2i.ONE
	for raw in box.items():
		for c in (raw as ItemInstance).cells():
			far = far.max(c + (raw as ItemInstance).origin + Vector2i.ONE)
	var out := GridInventory.new(far, 0, false)
	for raw in box.items():
		var inst := raw as ItemInstance
		out.place(inst, inst.origin, inst.rotation)
	return out


func _sync_bell() -> void:
	var cloth := ChestTemper.cloth(flow.run)
	act_key.disabled = cloth == null or not ChestTemper.will_ring(node)
	if not ChestTemper.will_ring(node):
		act_key.text = UiText.t("chest.quiet" if ChestTemper.flag(node, "muffled") else "chest.rung")
	else:
		act_key.text = UiText.t("chest.muffle") % Names.of(cloth.def) if cloth != null else UiText.t("chest.no_cloth")


## 用一件布缠住铃
func muffle() -> bool:
	var ok := not opening and flow.muffle_chest(node)
	_sync_bell()
	return ok


## 撬开夹层
func pry() -> bool:
	return lower_open and flow.pry_chest(node)


## 秤盘箱：左边秤盘，右边背包。点一件放上去，再点拿回来；按了「放进去」才算数，在那之前背包一件都不动
func _build_scale() -> void:
	var panel := _centered_panel(Vector2.ZERO)
	var row := _hbox(24)
	panel.add_child(row)
	var left := _vbox(10)
	row.add_child(left)
	pan = GridInventory.new(PAN_SIZE, 0, false)
	_pan_view = InventoryView.make(pan, font)
	_pan_view.select_mode = true
	_pan_view.item_picked.connect(func(_v: InventoryView, uid: int) -> void: put_on(int(_pan_uids.get(uid, -1))))
	_pan_view.tip_item = func(uid: int) -> ItemInstance: return flow.run.board.get_item(int(_pan_uids.get(uid, -1))) if flow.run != null else null
	_pan_view.tip_board = flow.run.board
	left.add_child(_pan_view)
	BoardFrame.wrap(_pan_view)
	act_key = ScrollKey.primary(UiText.t("chest.scale_put"), weigh)
	left.add_child(act_key)
	_bag_view = InventoryView.make(flow.run.board, font, true)
	_bag_view.select_mode = true
	_bag_view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bag_view.dim_filter = func(it: ItemInstance) -> bool: return flow.run != null and ChestTemper.refusal(flow.run, it) == ""
	_bag_view.item_picked.connect(func(_v: InventoryView, uid: int) -> void: put_on(uid))
	row.add_child(_bag_view)
	BoardFrame.wrap(_bag_view, "player")
	BoardFrame.brown(_bag_view)
	_sync_scale()


## 背包里 [param uid] 这一件：没放就放上秤盘，放着就拿回来。返回秤盘变了没有
func put_on(uid: int) -> bool:
	var inst := flow.run.board.get_item(uid)
	if inst == null:
		return false
	if picked.has(uid):
		picked.erase(uid)
	else:
		var why := ChestTemper.refusal(flow.run, inst)
		if why != "":
			say(UiText.t("chest.x_full") if why == "x_full" else EscapeBag.tx(why))
			return false
		picked.append(uid)
		if not _fill_pan():
			picked.erase(uid)
			say(UiText.t("chest.scale_no_room"))
			_sync_scale()
			return false
	_sync_scale()
	return true


## 按 [member picked] 重摆秤盘；摆不下返回 false
func _fill_pan() -> bool:
	for raw in pan.items().duplicate():
		pan.remove((raw as ItemInstance).uid)
	_pan_uids.clear()
	for i in picked.size():
		var real := flow.run.board.get_item(picked[i])
		var shown := ItemInstance.create_preview(real.def, 0, i + 1)
		shown.state = real.state.duplicate(true)     # 成摞的「×N」、词条照画
		shown.state.erase(BoardStack.KEY)     # 秤盘上各占各的格
		if not pan.try_add(shown, true):
			return false
		_pan_uids[shown.uid] = picked[i]
	return true


func _sync_scale() -> void:
	_fill_pan()
	var need := ChestTemper.needs(node, flow.run.events.chest_rules())
	var now := ChestTemper.total(flow.run, picked)
	_overlay_frame.set_title(UiText.t("chest.scale_weight") % [now, need])
	act_key.disabled = now < need
	act_key.text = UiText.t("chest.scale_short") % (need - now) if now < need else UiText.t("chest.scale_put")
	var each := ChestTemper.weights(flow.run)
	var on_pan := {}
	for uid: int in _pan_uids:
		on_pan[uid] = each.get(_pan_uids[uid], 0)
	_pan_view.weights = on_pan
	_bag_view.weights = each
	_bag_view.selected = {}
	for uid in picked:
		_bag_view.selected[uid] = true
	_bag_view.queue_redraw()
	_pan_view.queue_redraw()


## 放进去，开箱
func weigh() -> bool:
	return flow.pay_scale(node, picked)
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
		var opened: bool = screen.opening or screen.lower_open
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
