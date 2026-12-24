## 同一张羊皮纸承载玩家棋盘和属性。进阶难度额外提供身体页签。
## 棋盘一格 72 px，至少预留九列，名牌和属性随棋盘宽度右移。
class_name BagWindow
extends FloatingWindow

const InventoryPanelScript := preload("res://ui/game/inventory_panel.gd")
const ART_DIR := "res://assets/ui/stats_strip/"
const LAYOUT := ART_DIR + "layout.json"
## 收起键的点击范围沿用原布局，按 `minimize.scale` 缩放
const MINIMIZE_SIDE := 56.0
## 没有 `layout.json` 时的摆位（和精修稿同一份）
const DEFAULTS := {
	"cell": 72, "board": [8, 6], "window_size": [984, 620], "window_center": [800, 510], "gap": 26, "header_h": 52,
	"board_cells_topleft_rel_window": [42, 82],
	"board_frame": {"file": "frame_player_72.png", "margin": 54, "cells_offset": 24},
	"minimize": {"scale": 0.72, "topleft_rel_window": [918, 13]},     # 221 F1：tooltip 没写 = UiText「bag.minimize」
	"divider_v": {"x": 660, "y0": 66, "y1": 606},
	"col": {"x": 686, "width": 272, "nameplate": {"y": 78, "size": [272, 112]}, "card": {"y": 202, "size": [272, 228]}},
}
const DESIGN := Vector2(1600, 1000)
## 218 补充一（217 批三）：背包窗教程能指的地方（[method control_rect]）
const COACH_TARGETS: Array[StringName] = [&"board", &"strip_stamina", &"strip_dps", &"strip_load", &"strips", &"character_card"]

## 窗里那块背包面板
var panel: InventoryPanelScript = null
var frame: NinePatchRect = null
## 223：右栏的名牌与角色卡
var nameplate: Nameplate = null
## 388：神恩栏（奉神时才有，窗跟着加宽）
var favor: FavorPanel = null
## 465 试做：右栏再右边一块人形身体棋盘（头、胸、腹、双臂、双腿）
var body_board: BodyPanel = null
## 465：身体棋盘离角色卡那一栏多远
const BODY_GAP := 24.0
var card: CharacterCard = null
## 局内界面布局方案 §6：查看方式（普通 / 联动 / 侵蚀）。381（作者 21:27）：管的是棋盘，所以贴在棋盘框左上角当三个小页签
var views: HBoxContainer = null
var _view_btns: Dictionary = {}
var _tools_open := false
var _trial_button: Button
var _god_keys: Array[StoneChip] = []
## 381：页签离棋盘框左边多远、压进框上沿多少
const VIEWS_INSET := 18.0
const VIEWS_OVERLAP := 4.0
## 381：名牌与角色卡等宽，下面的角色卡列全属性；名牌和卡之间隔多远
const PLATE_SCALE := 72.0 / 112.0
const CARD_GAP := 4.0
## 388：神恩栏离角色卡那一栏多远
const FAVOR_GAP := 20.0
## 385：名牌头像外圈黄铜
const PLATE_FRAME := "portrait_frame_gold"
## 218 补充一：开着的背包窗教程（没开 null）
var coach: CoachOverlay = null
## P04「试试留空」重看入口要记账号（开窗前由宿主设；没设就只看不记）
var demo_flow: GameFlow = null
## P04「试试留空」重看入口（构筑小样新局才有）
var demo_button: StoneChip = null
var _canvas: Control
## COLLECTOR-07 收藏家的展柜那几行，摆在右栏角色卡下面（别的角色 null）
var exhibit: VBoxContainer = null
const EXHIBIT_W := 440.0
var _font: Font = null
var _spec: Dictionary = {}
## 窗口唯一的纸面底图
var _back: NinePatchRect = null

enum Sidebar { STATS, BODY, BOTH }
const PAGE := preload("res://assets/ui/board/journal_page.png")
var sidebar := Sidebar.STATS
var show_fold := true:
	set(value):
		show_fold = value
		if _canvas != null:
			_canvas.queue_redraw()
var _tabs: HBoxContainer


func set_sidebar(mode: Sidebar) -> void:
	if body_board == null:
		return
	sidebar = mode
	card.visible = mode != Sidebar.BODY
	nameplate.visible = card.visible
	body_board.visible = mode != Sidebar.STATS
	for i in _tabs.get_child_count():
		(_tabs.get_child(i) as Button).set_pressed_no_signal(i == mode)
	_layout()


func _build_sidebar() -> void:
	_tabs = HBoxContainer.new()
	var group := ButtonGroup.new()
	_tabs.add_theme_constant_override("separation", 4)
	_canvas.add_child(_tabs)
	for key_ in ["pack.tab_stats", "pack.tab_body", "pack.tab_all"]:
		var tab := StoneChip.make(UiText.t(key_), set_sidebar.bind(_tabs.get_child_count())) as StoneChip
		tab.restone(UiTheme.ART_STONE_TAB, UiTheme.ART_STONE_TAB_ON)
		tab.button_group = group
		_tabs.add_child(tab)
	_tabs.reset_size()



## 搭好整块窗并返回里面的面板。[param drag] 同 [method InventoryPanelScript.setup]；[param hint_sink] 是面板回话的去处
func setup_bag(run: RunState, font: Font, on_close: Callable, drag: DragLayer = null, hint_sink: Callable = Callable()) -> InventoryPanelScript:
	key = "bag"
	_font = font
	_spec = spec()
	UiTheme.panel(self, 0, UiTheme.PANEL_BARE)     # 内边距 0：子节点按窗左上的设计像素摆
	mouse_filter = Control.MOUSE_FILTER_STOP
	center_shift = _vec(_spec["window_center"]) - DESIGN * 0.5
	_build_back()

	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_divider)
	add_child(_canvas)
	var grip := Control.new()     # 标题行空着，整行都是把手
	grip.name = "Grip"
	_grip(grip)
	grip.tooltip_text = UiText.t("pack.header_hint")
	_canvas.add_child(grip)

	frame = BoardFrame.player_frame()
	_canvas.add_child(frame)

	panel = InventoryPanelScript.new()
	panel.cell_px = float(_spec["cell"])
	panel.hint_sink = hint_sink
	panel.setup(run, font, drag)
	BoardFrame.dress_player(panel.board_view, frame)
	if panel.strip != null:
		panel.strip.use_player_row()
	panel.hold_nine()     # 255 补充一：棋盘坐进九格宽的位子，窗不随棋盘宽窄变
	_canvas.add_child(panel)
	exhibit = panel.detach_exhibit(EXHIBIT_W)
	if exhibit != null:
		_canvas.add_child(exhibit)

	var ch := run.character
	nameplate = Nameplate.new().setup(Names.of(ch) if ch != null else UiText.t("battle.me"), "", Nameplate.character_face(ch.id) if ch != null else null,
		Nameplate.COMPACT_PORTRAIT, PLATE_FRAME)
	var pad := StyleBoxEmpty.new()
	pad.content_margin_left = 16
	nameplate.add_theme_stylebox_override("panel", pad)
	nameplate.name_label.add_theme_color_override("font_color", Color("fff0cc"))
	nameplate.name_label.add_theme_font_override("font", UiPalette.cjk_font_bold())
	nameplate.name_label.add_theme_font_size_override("font_size", 23)
	nameplate.badge_slot.hide()
	_canvas.add_child(nameplate)
	card = CharacterCard.new()
	card.tip = panel.tip
	_canvas.add_child(card)
	card.refresh(run)
	run.board.changed.connect(card.refresh.bind(run))     # 局外 / 一局里的加成跟包无关，但开着窗时便宜地跟一下
	if panel.guard_note != null:     # P07-L1-20：协防那一行挪到人物卡下面（棋盘下的数值栏已经贴着窗底）
		panel.guard_note.get_parent().remove_child(panel.guard_note)
		_canvas.add_child(panel.guard_note)
	if run.difficulty != null and run.difficulty.level > 0:
		body_board = BodyPanel.new().setup(font)
		_canvas.add_child(body_board)
	favor = FavorPanel.new()     # 388：奉神时右边加一栏神恩
	favor.name = "Favor"
	favor.tip = panel.tip
	_canvas.add_child(favor)
	_refresh_favor(run)
	run.board.changed.connect(_refresh_favor.bind(run))     # 信物拿下来 = 联系中断，神恩栏跟着藏
	var lvm := LevelModule.of(run)
	if lvm != null:
		lvm.level_changed.connect(_refresh_favor.bind(run))
	visibility_changed.connect(func():
		if visible:
			card.refresh(run)
			_refresh_favor(run))

	_build_views()
	if run.progress_on(Mod09Keys.TRIAL):     # MOD-10：试算关 = 不给试算台，直接在真背包上摆
		_trial_button = StoneChip.make(UiText.t("trial.open"), _open_trial.bind(run)) as StoneChip
		_trial_button.name = "TrialChip"
		_trial_button.toggle_mode = false
		_trial_button.restone(UiTheme.ART_STONE_TAB, UiTheme.ART_STONE_TAB_ON)
		views.add_child(_trial_button)
	if run.star_core.borrowed_uid > 0:     # LIVE-STAR-09：借了经尺才有，停用 / 恢复两条线路
		for id in ["AA", "ABA"]:
			views.add_child(_star_key(run, id, StarLines.name_of(id)))
	if run.build_sample and EmptySlotDemo.available(run):     # P04：帮助重看「试试留空」
		demo_button = StoneChip.make(UiText.t("trial.demo_open"), _open_demo.bind(run)) as StoneChip
		demo_button.toggle_mode = false
		demo_button.restone(UiTheme.ART_STONE_TAB, UiTheme.ART_STONE_TAB_ON)
		views.add_child(demo_button)
	if demo_flow != null and demo_flow.book_open():     # BOOK-01
		book_chip = StoneChip.make(UiText.t("book.title"), _toggle_book.bind(run)) as StoneChip
		book_chip.name = "BookChip"
		book_chip.restone(UiTheme.ART_STONE_TAB, UiTheme.ART_STONE_TAB_ON)
		views.add_child(book_chip)
		panel.board_view.follow_drag(panel._drag)
	_refresh_views(run)
	run.board.changed.connect(_refresh_views.bind(run))
	visibility_changed.connect(func():
		_tools_open = false
		if visible:
			_refresh_views(run))

	var ms: Dictionary = _spec["minimize"]
	var side := MINIMIZE_SIDE * float(ms.get("scale", 0.72))
	var b := UiTheme.cross_key(side, String(ms.get("tooltip", UiText.t("bag.minimize"))) if UiText.lang == "zh" else UiText.t("bag.minimize"), on_close)
	b.size = b.custom_minimum_size
	close_button = b
	_canvas.add_child(b)

	panel.board_view.resized.connect(_layout)
	card.resized.connect(_layout)
	resized.connect(_clamp)
	if not is_inside_tree():
		tree_entered.connect(_layout, CONNECT_ONE_SHOT)
	if body_board != null:
		_build_sidebar()
		set_sidebar(sidebar)
	else:
		_layout()
	return panel


## 218 补充一：这一章写了背包窗教程（章节 `coaches` 的 `bag`）、这个存档还没看过就放 —— 窗摆稳了再放（等一帧），铺满 [param host]（压暗那一层）
func maybe_coach(flow: GameFlow, host: Control) -> void:
	if not CoachOverlay.due(flow, coach_id(flow)) or not is_inside_tree():
		return
	get_tree().process_frame.connect(show_coach.bind(flow, host), CONNECT_ONE_SHOT)     # 窗关了连接跟着断


## 放背包窗教程（调试 / 测试也直接叫）。没有步骤、已经开着返回 false
func show_coach(flow: GameFlow, host: Control) -> bool:
	if coach != null or not is_inside_tree() or not is_instance_valid(host):
		return false
	coach = CoachOverlay.run_on(host, coach_id(flow), flow, _font, control_rect)
	if coach == null:
		return false
	coach.closed.connect(func(): coach = null)
	return true


static func coach_id(flow: GameFlow) -> StringName:
	return flow.run.chapter.coach_for(&"bag") if flow != null and flow.run != null and flow.run.chapter != null else &""


## 218 补充一：教程目标的全局包围盒（[constant COACH_TARGETS]）；没有 / 不在屏上 = 空矩形
func control_rect(id: StringName) -> Rect2:
	if panel == null or not is_inside_tree():
		return Rect2()
	if id == &"board":
		return panel.board_view.get_global_rect() if panel.board_view.is_visible_in_tree() else Rect2()
	if id == &"character_card":
		return card.get_global_rect() if card != null and card.is_visible_in_tree() else Rect2()
	if id == &"strips":     # FIRST-HOUR-01：一步讲三枚签，就框三枚
		var all := Rect2()
		for one: StringName in [&"strip_stamina", &"strip_dps", &"strip_load"]:
			var r := control_rect(one)
			if r.size != Vector2.ZERO:
				all = r if all.size == Vector2.ZERO else all.merge(r)
		return all
	var kind := StringName(String(id).trim_prefix("strip_"))
	var strip: StatsStrip = panel.strip
	if not COACH_TARGETS.has(id) or strip == null or not strip.is_visible_in_tree() or not strip.shown().has(kind):
		return Rect2()
	return strip.get_global_transform() * strip.tag_rect(kind)


## 封皮和内页都位于窗口控件下方。
func _build_back() -> void:
	_back = UiTheme.nine_rect(PAGE, 36)
	_back.name = "Stone"
	add_child(_back)
	UiTheme.set_tone(self, UiTheme.art_tone(UiTheme.ART_STONE_FRAME))


## 窗框随窗大小（W、H = [method window_size]）
func _layout_back(want: Vector2) -> void:
	if _back != null:
		_back.position = Vector2.ZERO
		_back.size = want


## 拖动把手：窗顶标题行（精修稿 `header_h` 高，整行空着）
func grip_rect() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(window_size().x, float(_spec.get("header_h", 52))))


## 精修稿的 `bag_window`（缺的键按 [constant DEFAULTS]）
static func spec() -> Dictionary:
	var out := DEFAULTS.duplicate(true)
	if FileAccess.file_exists(LAYOUT):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
		if parsed is Dictionary:
			out.merge((parsed as Dictionary).get("bag_window", {}), true)
	return out


## 窗多大：精修稿是 8×6 棋盘的尺寸，按 [method board_slot] 比它多出的格子数 × 一格；388：有神恩栏再加它那么宽
## 以 1920×1080 对应的 1778×1000 逻辑画布为参考，按可用空间分配格宽。
func _fit_cells() -> void:
	var area := _area() if is_inside_tree() else DESIGN
	if area.x <= 0 or area.y <= 0:
		area = DESIGN
	var extra := body_width()
	if favor != null and favor.visible:
		extra += FavorPanel.W + FAVOR_GAP
	var slot := board_slot()
	var room := area - Vector2(532 + extra, 268)
	var cell := clampf(floorf(minf(room.x / slot.x, room.y / slot.y)), 60, 96)
	if panel.cell_px == cell:
		return
	panel.cell_px = cell
	panel.board_view.cell_px = cell
	panel.strip.set_width(panel.strip_width())


func _info_scale() -> float:
	var height := board_slot().y * panel.cell_px + 2.0 * (float(_spec["board_frame"]["cells_offset"]) - BoardFrame.RECESS_INSET)
	var fit := (height - 18.0 - CARD_GAP) / (card.size.y + Nameplate.COMPACT_PORTRAIT)
	return minf(fit, clampf(panel.cell_px / 72.0, 1.0, 1.25))


func _info_extra() -> float:
	return 272.0 * (_info_scale() - 1.0)


func window_size() -> Vector2:
	var cell := float(_spec["cell"])
	var drawn: Vector2 = _vec(_spec["board"]) * cell
	var w := _vec(_spec["window_size"]) + (Vector2(board_slot()) * panel.cell_px - drawn)
	w.x += _info_extra()
	w.y = maxf(w.y, 620.0 * _info_scale())
	w.x += body_width()
	if favor != null and favor.visible:
		w.x += FavorPanel.W + FAVOR_GAP
	return w


## 465：身体棋盘那一栏加的窗宽（含间距；没有 = 0）
func body_width() -> float:
	if body_board == null:
		return 0.0
	if sidebar != Sidebar.BOTH:
		return maxf(96.0, _tabs.get_combined_minimum_size().x - 214.0)
	return maxf(360.0, body_board.custom_minimum_size.x) + BODY_GAP


## 388：神恩栏重算；出现 / 藏起来时窗宽跟着变
func _refresh_favor(run: RunState) -> void:
	if favor == null:
		return
	var was := favor.visible
	favor.refresh(run)
	if was != favor.visible and panel != null and close_button != null:
		_layout()


## 255 补充一（作者 10:51）：棋盘那块位子按几格算 —— 宽永远九格（窄的棋盘居中），高照棋盘行数（神坛训练会加行）
func board_slot() -> Vector2i:
	var rows := panel.board_view.inventory.size.y if panel != null else int(_vec(_spec["board"]).y)
	var cols := panel.board_view.inventory.size.x if panel != null else 0
	return Vector2i(maxi(CharacterDef.BOARD_MAX_W, cols), rows)


## 棋盘格子左上（窗里的设计像素）
func board_cells_at() -> Vector2:
	return _vec(_spec["board_cells_topleft_rel_window"])


## P07-L1-21：右栏人物卡上盖一块说明（拖军功牌时的那几行，平时藏着）
var _held_note: Control = null


func hold_note(c: Control) -> void:
	_held_note = c
	_canvas.add_child(c)
	_layout()


## MAP07-A：船身切换摆在棋盘框上沿的右头，和查看方式同一排
var _hull_keys: Control = null


func hold_hull(c: Control) -> void:
	_hull_keys = c
	_canvas.add_child(c)
	_layout()


func _layout() -> void:
	if panel == null:
		return
	_fit_cells()
	var want := window_size()
	_canvas.custom_minimum_size = want
	_layout_back(want)
	var grip := grip_rect()
	_header.position = grip.position
	_header.size = grip.size
	var cells := board_cells_at()
	var cells_size := Vector2(panel.board_view.inventory.size) * panel.cell_px
	var off := float((_spec["board_frame"] as Dictionary).get("cells_offset", 24))
	var shift := Vector2(BoardNine.offset_for(panel.board_view.inventory.size.x, panel.cell_px), 0.0)     # 九格的位子里居中
	frame.position = cells + shift - Vector2(off, off)
	frame.size = cells_size + Vector2(off, off) * 2.0
	panel.position = cells     # 棋盘的九格位子在面板左上
	var grow := want - _vec(_spec["window_size"])     # 棋盘比精修稿大多出来的
	if favor != null and favor.visible:
		grow.x -= FavorPanel.W + FAVOR_GAP     # 神恩栏加的宽不挪右栏，只挪收起键
	grow.x -= body_width() + _info_extra()     # 465：身体棋盘加的宽也不挪右栏
	var col: Dictionary = _spec["col"]
	var col_x := float(col.get("x", 686)) + grow.x
	var inset := body_width() * 0.5 if sidebar != Sidebar.BOTH else 0.0
	var zoom := _info_scale()
	if _tabs != null:
		_tabs.position = Vector2(col_x, 23)
	var plate: Dictionary = col.get("nameplate", {})
	nameplate.position = Vector2(col_x + inset, frame.position.y + BoardFrame.RECESS_INSET + 10.0)
	# 保持名牌和属性等宽，只缩减名牌高度。
	var want_plate := _vec(plate.get("size", [272, 112]))
	want_plate.y *= PLATE_SCALE
	var k := minf(1.0, want_plate.y / maxf(1.0, nameplate.get_combined_minimum_size().y))
	nameplate.scale = Vector2(k, k) * zoom
	card.scale = Vector2.ONE * zoom
	nameplate.custom_minimum_size = Vector2(want_plate.x / k, 0.0)
	nameplate.size = Vector2(want_plate.x / k, want_plate.y / k)
	card.position = Vector2(col_x + inset, nameplate.position.y + want_plate.y * zoom + CARD_GAP)
	if panel.guard_note != null and panel.guard_note.get_parent() == _canvas:
		panel.guard_note.position = card.position + Vector2(0.0, card.get_combined_minimum_size().y * card.scale.y + CARD_GAP)
	if _held_note != null and is_instance_valid(_held_note):
		_held_note.position = card.position     # 拖着时盖在人物卡上（卡下面没地方放几行）
	var right_x := col_x + float(col.get("width", 272)) + _info_extra()
	if body_board != null:
		var compact_x := col_x + (272.0 + _info_extra() + body_width() - body_board.frame.size.x) * 0.5
		body_board.position = Vector2(right_x + BODY_GAP if sidebar == Sidebar.BOTH else compact_x, 79)
		body_board.size = body_board.custom_minimum_size
		right_x += body_width()
	if exhibit != null:
		var under := card.position.y + card.get_combined_minimum_size().y
		if body_board != null:
			under = maxf(under, body_board.position.y + body_board.size.y)
		exhibit.position = Vector2(col_x, under + CARD_GAP)
	if favor != null:
		favor.position = Vector2(right_x + FAVOR_GAP, float(plate.get("y", 78)))
		favor.size = Vector2(FavorPanel.W, maxf(favor.custom_minimum_size.y, want.y - favor.position.y - 30.0))
	if views != null:
		views.reset_size()
		views.position = Vector2(frame.position.x + VIEWS_INSET, frame.position.y - views.size.y + VIEWS_OVERLAP)
	if _hull_keys != null:
		_hull_keys.reset_size()
		_hull_keys.position = Vector2(frame.position.x + frame.size.x - VIEWS_INSET - _hull_keys.size.x, frame.position.y - _hull_keys.size.y + VIEWS_OVERLAP)
	var ms: Dictionary = _spec["minimize"]
	var at: Array = ms.get("topleft_rel_window", [918, 13])
	close_button.position = _vec(at) + Vector2(want.x - _vec(_spec["window_size"]).x, 0.0)     # 贴着窗右上（含神恩栏）
	_canvas.queue_redraw()
	reset_size()


func _on_header_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and not is_dragging() and not panel.drag_layer().is_dragging():
		_tools_open = not _tools_open
		_sync_tools()
		_header.accept_event()
		return
	super._on_header_input(event)


func _input(event: InputEvent) -> void:
	if not _tools_open or not event is InputEventMouseButton or not event.pressed:
		return
	if not views.get_global_rect().has_point(event.position) and not (_header.get_global_rect().has_point(event.position) and event.button_index == MOUSE_BUTTON_RIGHT):
		_tools_open = false
		_sync_tools()


func _sync_tools() -> void:
	if _trial_button == null:
		return
	var links := view_mode() == InventoryView.VIEW_LINKS
	views.visible = _tools_open or links or _view_btns[InventoryView.VIEW_EROSION].visible
	_view_btns[InventoryView.VIEW_LINKS].visible = _tools_open or links
	_trial_button.visible = _tools_open
	if demo_button != null:
		demo_button.visible = _tools_open
	views.reset_size()



## §6：三种查看方式（一排小签，同一时间按下一个）。切换只改棋盘怎么画
func _build_views() -> void:
	views = HBoxContainer.new()
	views.name = "Views"
	views.add_theme_constant_override("separation", 4)
	_canvas.add_child(views)
	var group := ButtonGroup.new()
	# 游戏测试 v6.51：英文大字号折成两行时，下一行签的悬浮说明盖住上一行、点不到。签名自己就说清了，不配说明
	for pair in [[InventoryView.VIEW_NORMAL, "inv.view_normal"], [InventoryView.VIEW_LINKS, "inv.view_links"], [InventoryView.VIEW_EROSION, "inv.view_erosion"]]:
		var mode: StringName = pair[0]
		var b := StoneChip.make(UiText.t(pair[1]), func(): set_view(mode))
		(b as StoneChip).restone(UiTheme.ART_STONE_TAB, UiTheme.ART_STONE_TAB_ON)     # 385：浅石页签；选中的是深石板加黄铜线
		b.button_group = group
		_view_btns[mode] = b
		views.add_child(b)
	set_view(InventoryView.VIEW_NORMAL)


## BOOK-01 摆法册：局内点一页只看影子，自己照着摆；影子开着再点一下收起
var book_chip: StoneChip = null
var book_sheet: LayoutBookSheet = null


func _toggle_book(run: RunState) -> void:
	var view := panel.board_view
	if book_sheet != null:
		return
	if not view.ghost_rows.is_empty():
		view.show_ghosts([], demo_flow.items)
		return
	book_sheet = LayoutBookSheet.open(get_parent() as Control, demo_flow, run.board, run.character, UiText.t("book.look"))
	book_sheet.chosen.connect(func(rows: Array) -> void: view.show_ghosts(rows, demo_flow.items))
	book_sheet.closed.connect(func() -> void:
		book_sheet = null
		(func() -> void: book_chip.set_pressed_no_signal(not view.ghost_rows.is_empty())).call_deferred())


## §6：切到 [param mode]（[constant InventoryView.VIEW_NORMAL] 等）
func set_view(mode: StringName) -> void:
	if panel == null or panel.board_view == null:
		return
	panel.board_view.view_mode = mode
	if panel.hull_view != null:
		panel.hull_view.refresh()     # MAP07-A：滑过以后的那层跟着换查看方式
	for m in _view_btns:
		(_view_btns[m] as Button).set_pressed_no_signal(m == mode)
	_tools_open = false
	_sync_tools()


## 星轨线路的开关：跟查看方式那排签同一副样子，按下 = 开着
func _star_key(run: RunState, id: String, text: String) -> StoneChip:
	var chip := StoneChip.make(text, _flip_star.bind(run, id)) as StoneChip
	chip.restone(UiTheme.ART_STONE_TAB, UiTheme.ART_STONE_TAB_ON)
	chip.set_pressed_no_signal(not run.star_core.disabled.has(id))
	return chip


func _flip_star(run: RunState, id: String) -> void:
	run.star_core.set_enabled(id, run.star_core.disabled.has(id))


## ASTRO-GOD-01：摆出了渎神的次序才有一个开关，关掉就用回普通星轨
func _refresh_gods(run: RunState) -> void:
	for old in _god_keys:
		views.remove_child(old)
		old.queue_free()
	_god_keys.clear()
	for id in StarLinesFill.laid_out(run):     # STAR-LINES-01：摆成了哪条才出哪条的开关
		if run.star_core.borrowed_uid > 0 and id in ["AA", "ABA"]:
			continue
		var line := _star_key(run, id, StarLines.name_of(id))
		line.name = "Star" + id
		line.tooltip_text = StarRoad.tip(run, id)
		views.add_child(line)
		_god_keys.append(line)
	for row in StarGods.laid_out(run):
		var order := String(row[0])
		if _god_keys.any(func(k: StoneChip) -> bool: return k.name == "God" + order):
			continue
		var chip := _star_key(run, order, StarGods.god_name(run, order))
		chip.name = "God" + order
		views.add_child(chip)
		_god_keys.append(chip)


## 作者 11-30：「侵蚀」签只在本局有道具侵蚀时出现（[method ItemErosion.in_play]）；藏起来时正看着侵蚀就退回普通
func _refresh_views(run: RunState) -> void:
	_refresh_gods(run)
	if demo_flow != null and is_visible_in_tree() and FirstMetNote.due(demo_flow, StarHint.FORMED):     # STAR-READ-01
		FirstMetNote.offer(get_parent() as Control, demo_flow, FirstMetNote.board_things(demo_flow, run.board, panel.board_view, false).filter(
			func(x: Array) -> bool: return x[0] == StarHint.FORMED))
	var b: Button = _view_btns.get(InventoryView.VIEW_EROSION)
	if b == null:
		return
	b.visible = ItemErosion.in_play(run)
	if not b.visible and view_mode() == InventoryView.VIEW_EROSION:
		set_view(InventoryView.VIEW_NORMAL)
	_sync_tools()


func view_mode() -> StringName:
	return panel.board_view.view_mode if panel != null and panel.board_view != null else InventoryView.VIEW_NORMAL


## 属性底板跟随凹槽可见边缘，底部统计条单独布局。
func attribute_rect() -> Rect2:
	var board := frame.get_rect().grow(-BoardFrame.RECESS_INSET)
	return Rect2(nameplate.position.x, board.position.y, card.size.x * card.scale.x, board.size.y)


func _draw_divider() -> void:
	if card != null and card.visible:
		var slate := StyleBoxFlat.new()
		slate.bg_color = Color("352d28")
		slate.set_corner_radius_all(8)
		_canvas.draw_style_box(slate, attribute_rect())
	if show_fold:
		var x := divider_v()[0].x
		_canvas.draw_line(Vector2(x, 20), Vector2(x, size.y - 20), Color("733e2140"), 2)
		_canvas.draw_line(Vector2(x + 2, 20), Vector2(x + 2, size.y - 20), Color("fff7dc99"), 2)


## 223：竖分隔线的两端（窗里的设计像素）
func divider_v() -> Array[Vector2]:
	var dv: Dictionary = _spec["divider_v"]
	var grow := window_size() - _vec(_spec["window_size"])
	if favor != null and favor.visible:
		grow.x -= FavorPanel.W + FAVOR_GAP     # 388：神恩栏加的宽不挪竖线
	grow.x -= body_width() + _info_extra()     # 465
	var x := float(dv.get("x", 660)) + grow.x
	return [Vector2(x, float(dv.get("y0", 66))), Vector2(x, float(dv.get("y1", 606)) + grow.y)] as Array[Vector2]


static func _vec(a) -> Vector2:
	return Vector2(float(a[0]), float(a[1])) if a is Array and (a as Array).size() >= 2 else Vector2.ZERO

func _open_demo(run: RunState) -> void:
	_tools_open = false
	_sync_tools()
	if panel.drag_layer().is_dragging():
		return
	EmptySlotOffer.open_demo(self, run, demo_flow, func(text: String): panel._hint_text(text))


func _open_trial(run: RunState) -> void:
	if not run.progress_on(Mod09Keys.TRIAL):
		return
	_tools_open = false
	_sync_tools()
	if panel.drag_layer().is_dragging() or run.is_over() or run.events.current_shop != null:
		panel._hint_text(UiText.t("trial.stale"))
		return
	var planner := preload("res://ui/game/layout_trial_window.gd").new()
	add_child(planner)
	planner.start(run)
