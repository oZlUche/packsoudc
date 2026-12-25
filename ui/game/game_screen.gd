## 场景流里每一屏的底座（架构文档 8 节，M6）。
##
## 导演造它、给它 [member flow] 与字体、加进树、调 [method open]。屏只做两件事：把 flow 的状态画出来；
## 把玩家的动作转成 flow 的方法调用（1.2 命令进、信号出）。屏不认识导演 —— 需要导演做的事发信号。
##
## 全屏铺满；叠层（战斗、战利品……）在 [method _backdrop] 上再摆一块面板，底下的地图还在、镜头还在。
class_name GameScreen
extends Control

## 主题尺寸变化后请求导演重建视图；不改变流程和存档。
@warning_ignore("unused_signal")
signal remake_requested(payload: Dictionary)

const InventoryPanelScript := preload("res://ui/game/inventory_panel.gd")

## 这一屏是 GameFlow.Screen 里的哪个，导演设
var screen: int = -1
var flow: GameFlow = null
var font: Font = null
var map_notice: NoticeModal = null


## 091：底屏 / 叠层的整块底色（跟设置里的底色走）；换了底色 [method refresh_backdrop] 刷
var _bg_rect: ColorRect = null
## 盖住整屏的那一层拖拽（节点屏由 [method _mount_bag] 造；开局屏自己造一层盖在格子上）
var _drag: DragLayer = null
## 停在道具上的悬浮说明（节点屏由 [method _mount_bag] 造；地图屏的背包浮窗自己造）
var _tip: HoverTip = null
## 这一屏小棋盘的光标和【撤回】（没有小棋盘 = null）
var hands: BoardHands = null
## 157：叠层的石板框（[method _centered_panel] 造）；底屏没有
var _overlay_frame: OverlayFrame = null
## 157 补充三：底屏的那一整块大石板（[method _slab_screen] 造）；叠层、基地、地图没有
var _screen_slab: PanelContainer = null
## 179：整屏一幅画时的内容区（[method _painted_screen] 造）；别的屏没有
var _painted: Control = null

## 226 批一：没有导演时这一屏自己挂的告示层（[method notice_layer]）
var _own_notices: NoticeLayer = null
## 背包浮窗的那层遮罩（没开 null）与窗里那块面板（[method _open_bag] 造；地图、事件、营地三屏有）
var _bag: Control = null
var _bag_panel: Control = null

## 157 补充三：底屏的大石板占屏幕多少（宽高各九成、居中，板外是纯色底）
const SLAB_SHARE := 0.9
## 叠层的暗罩（底下的地图压暗透出来，石板像浮在地图上）
const OVERLAY_SHADE := 0.6


func _ready() -> void:
	if font == null:
		font = UiPalette.cjk_font()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## 战利品页优先，跳过掉落或中断后由结算、下次出征补显。
func show_map_notice() -> void:
	var ch := flow.pending_map()
	if ch == null:
		return
	map_notice = NoticeModal.open(self, UiText.t("loot.map_open") % Names.of(ch), UiText.t("loot.map_choice"),
			[[UiText.t("coach.ok"), flow.acknowledge_map.bind(ch.id), true]])
	map_notice.keys[0].grab_focus()


## 226 批一（作者「去掉所有界面里的裸露文字」）：这一屏的回话都走告示层 —— 导演盖在所有屏上的那层（[method NoticeLayer.current]），
## 没有导演（单测里单独造的屏）就在屏上自己挂一层
func notice_layer() -> NoticeLayer:
	var layer := NoticeLayer.current()
	if layer != null:
		return layer
	if not is_instance_valid(_own_notices) or _own_notices.get_parent() != self:
		_own_notices = NoticeLayer.new()
		_own_notices.z_index = 50
		add_child(_own_notices)
	return _own_notices


## 回玩家刚做的事（小纸签）
func say(text: String) -> void:
	notice_layer().push(text, false, notice_cap(), notice_beside(), notice_top())


## 要你知道的一条（告示卷轴，同时最多一条，战斗和要选的窗完了再出）
func tell(text: String) -> void:
	NoticeLayer.post(self, text, false, NoticeLayer.Kind.KNOW)


## 首次操作纸签。固定阅读宽度，允许玩家继续操作或自行合上。
var _guide: PanelContainer = null


func say_once(flag: StringName, text: String, help_page: String = "") -> void:
	if flow.meta == null or flow.meta.flag(flag) != 0 or not is_visible_in_tree():
		return
	if FirstMetNote.showing() or notice_layer().busy() or (flow.settings != null and not flow.settings.first_hints):     # HINT-01：同时最多一句；关了就不说
		return
	close_guide()
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 28, 12, 28, 10)
	_guide = paper
	paper.name = "FirstUseGuide"
	paper.z_index = 25
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)     # FIRST-HOUR-01：原来挂在上边，压住各页的标题和第一排卡片
	paper.grow_horizontal = Control.GROW_DIRECTION_BOTH
	paper.grow_vertical = Control.GROW_DIRECTION_BEGIN
	paper.offset_bottom = -20
	var col := UiTheme.vbox(4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(col)
	var line := UiTheme.make_wrapped(text, 16, UiTheme.INK, minf(520.0, get_viewport_rect().size.x * 0.62))
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(line)
	var keys := UiTheme.hbox(8)
	keys.alignment = BoxContainer.ALIGNMENT_END
	keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(keys)
	if help_page != "" and HoverTip.open_codex.is_valid():
		keys.add_child(ScrollKey.short(UiText.t("guide.read"), HoverTip.open_codex.bind(help_page)))
	keys.add_child(ScrollKey.short(UiText.t("coach.ok"), close_guide))
	flow.meta.set_flag(flag, 1)
	notice_layer().yield_to_news(paper)


## HINT-01：这一屏上可能头一回见到的东西，要紧的在前（[member FirstMetNote.things]）
func first_things() -> Array:
	return []


## 有没见过的就在旁边说一句
func hint_first(avoid: Callable = Callable()) -> FirstMetNote:
	return FirstMetNote.offer(self, flow, first_things(), avoid)


## 首次操作的纸签开着吗
func guiding() -> bool:
	return _guide != null


func close_guide() -> void:
	if _guide != null:
		_guide.hide()
		_guide.queue_free()
		_guide = null


## 回玩家：做不成（朱红字、停得久）
func warn(text: String) -> void:
	notice_layer().push(text, true, notice_cap(), notice_beside(), notice_top())


## 这一屏告示最多叠几卷：帐篷（233）窗顶紧挨顶端栏，第二卷会压住布招牌 —— 只留一卷，新的顶掉旧的
func notice_cap() -> int:
	return 1 if _overlay_frame != null and (_overlay_frame.tent or _overlay_frame.stele) else NoticeLayer.MAX_LINES


## 告示卷从屏中线往右多远起排（0 = 居中）：神坛碑顶的神徽正在卷的位置上，卷挪到碑顶右边（同样只留一卷）
func notice_beside() -> float:
	return _overlay_frame.notice_beside() if _overlay_frame != null else 0.0


## 告示卷顶离屏顶多远（0 = 照 [constant NoticeLayer.TOP]）。235：地图屏让开顶端栏的日晷下凸（叠层屏的窗盖着日晷，照旧）
func notice_top() -> float:
	return 0.0


## 236 第三项：这一屏（叠层）自己铺满整屏、把底下的地图完全挡住（铸炉、营地、宝箱）—— 导演等它完全显出来就把底屏藏起来、停掉。
## 透出地图的叠层（铜面板的战前 / 战斗 / 搜索、事件书、帐篷、石碑、石板窗……）保持 false
func covers_base() -> bool:
	return false


## 236 第三项：上面压着一层透出这一屏的叠层（导演设）。地图屏借它隔帧重绘
func set_overlaid(_on: bool) -> void:
	pass


## 第一次显示。[param payload] 是 flow 给的（战斗结果、会话……）
func open(_payload: Dictionary) -> void:
	pass


## 叠层撤掉、又回到这一屏时刷一下（只有地图会这样）
func refresh() -> void:
	pass


## 090（作者定）：Esc 的通用「返回」。导演按了 Esc 先问最上面的叠层、没叠层问底屏；返回接不接。
## 叠层：搜索 / 商店 / 战利品收起回地图（最小化），事件屏关背包、结果页继续；底屏：地图关对话框 / 背包，开局 / 基地 / 设置 / 读取存档回主菜单。
## 默认不接（战前准备与等着选的事件必须处理，主菜单没有可回的）
func escape() -> bool:
	if home_sheet() != null:     # RETURN-01
		close_home_tidy()
		return true
	return false


## 277 第 1 条：确认键（`confirm`，默认 Enter / 空格，可改键）按这一屏的主按钮。[param space] = 按的是空格（回放拿它当播 / 停）。
## 导演在 `_shortcut_input` 里只问最上面那一屏；返回接没接，默认不接（地图、开局屏各自的键照旧）
func confirm_key(_space: bool) -> bool:
	return false


## 134（作者定）：没有面板接的时候，地上的一件被双击了 —— 有背包按钮的屏「进包 + 打开背包」（放不下就只开背包）。
## 导演只在没有面板接地上（[method GroundLayer.top_drag] 为空）时转给最上面那一屏。返回接没接；默认不接（没有背包按钮的屏）
func ground_double_clicked(_uid: int) -> bool:
	return false


## 134：「进包 + 打开背包」的那一套，有背包浮窗的屏（地图、事件）共用：先试着进棋盘，**无论成败都打开背包**；
## 放不下就让面板提示一句
func _ground_to_bag(uid: int) -> bool:
	var run := flow.run if flow != null else null
	if run == null or run.storage == null or run.board == null:
		return false
	var inst := run.storage.get_item(uid)
	if inst == null:
		return false
	var moved := InventoryService.transfer_auto(run.storage, uid, run.board)
	if _bag == null:
		toggle_bag()
	var panel = bag_panel()
	if not moved and panel != null and panel.has_method("say_no_room"):
		panel.say_no_room(inst)
	return true


## ESCAPE-BAG-01：事件屏、战前屏共用的「抛包」确认框；扔成了 [method GameFlow.throw_bag] 自己换屏，[param on_close] 收框
func escape_bag_modal(on_close: Callable) -> ColorRect:
	var shade := _shade(0.7, true)
	shade.name = "EscapeBag"
	var panel := _modal_panel(EscapeBag.tx("title"), 20)
	shade.get_child(0).add_child(panel)
	var box := EscapeBagBox.new(flow)
	panel.content.add_child(box)
	box.closed.connect(on_close)
	box.thrown.connect(func(_line: String) -> void: on_close.call())
	return shade


## SCAV-MAKE-01：营地、地图共用的【拼装】台面；[param on_close] 收框
func assemble_modal(on_close: Callable) -> ColorRect:
	var shade := _shade(0.7, true)
	shade.name = "Assemble"
	var panel := _modal_panel(AssembleBox.Make.tx("title"), 20)
	shade.get_child(0).add_child(panel)
	var box := AssembleBox.new(flow)
	panel.content.add_child(box)
	box.closed.connect(on_close)
	return shade


## 背包整理面板叠在这一屏上，再按一次收起：有背包浮窗的屏各自写（开、收时各屏另有自己的事），开走 [method _open_bag]、收走 [method _close_bag]
func toggle_bag() -> void:
	pass


## 打开背包浮窗（084：能拖着走的浮窗，关掉再开还在上次放的位置）：遮罩上放一个 [BagWindow]；[param drag] / [param hint_sink] 照传给 [method BagWindow.setup_bag]
func _open_bag(run: RunState, drag: DragLayer = null, hint_sink: Callable = Callable()) -> void:
	_bag = _shade(0.7)
	var win := BagWindow.new()
	win.demo_flow = flow     # P04：「试试留空」重看要记账号
	_bag.add_child(win)
	_bag_panel = win.setup_bag(run, font, toggle_bag, drag, hint_sink)
	KeyWalk.home(win.panel.board_view, 1)
	win.maybe_coach(flow, _bag)     # 218 补充一：序章一第一次开背包窗放教程
	if not CoachOverlay.due(flow, BagWindow.coach_id(flow)):
		FirstMetNote.offer(_bag, flow, FirstMetNote.board_things(flow, run.board, win.panel.board_view))     # HINT-01


## 收起背包浮窗
func _close_bag() -> void:
	_bag.hide()     # 134：先藏起来 —— 这一帧里它的拖拽层就不再算「接地上的面板」
	_bag.queue_free()
	_bag = null
	var garden := GardenModule.of(flow.run)     # GARDENER-02：腾出了地方，熟了的种子再试一次
	if garden != null:
		garden.tidy()


## BOOK-01：摆法册翻开着就先合上它
func _close_book() -> bool:
	for win: Node in (_bag.get_children() if _bag != null else []):
		if win is BagWindow and win.book_sheet != null:
			win.book_sheet.close()
			return true
	return false


func bag_open() -> bool:
	return _bag != null


## 134：开着的背包浮窗里那块面板（没开 null）
func bag_panel() -> Control:
	return _bag_panel if _bag != null and is_instance_valid(_bag_panel) else null


## 节点屏（神坛 / 保险箱 / 容器 / 商店）右边的背包一次装好：面板（棋盘 + 地上）、盖住整屏的拖拽层、停在道具上的悬浮窗。
## [param other] 是左边对面的那块视图（祭品台 / 保险箱 / 容器 / 出售区）：登记到拖拽层、由悬浮窗盯着；
## [param quick_target] 是棋盘上双击的去处（商店没有）。
## 加进树的顺序就是 z 序：面板进 [param row] → 拖拽层 → 悬浮窗，拖拽层要在面板之后加才盖得住。
## 各屏自己的规矩（`drop_filter`、`can_show`……）回来之后接到 [member _drag] / [member _tip] 上。
## 227：棋盘套 [param frame] 外框（[method BoardFrame.wrap]，[param dark] 是铜面板 / 夜里那套深色框）；空串 = 屏自己摆框（搜刮屏）
func _mount_bag(row: Control, other: ContainerView, quick_target: ItemContainer = null, frame: String = "player", dark: bool = false) -> InventoryPanelScript:
	var inv := InventoryPanelScript.new()
	_drag = DragLayer.new()
	_drag.label_font = font
	inv.setup(flow.run, font, _drag)
	if frame != "":
		BoardFrame.wrap(inv.board_view, frame, dark)
		if not dark:
			BoardFrame.brown(inv.board_view)     # 作者 10-27：局内玩家棋盘统一棕底
		inv.hold_nine()     # 255 补充一：面板按九格定宽（搜刮屏自己摆框、自己留位）
	inv.quick_target = quick_target
	KeyWalk.home(inv.board_view, 1)
	row.add_child(inv)
	_drag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_drag)
	_drag.register_view(other)
	_tip = HoverTip.new()
	add_child(_tip)
	_tip.watch(other)
	return inv


## 230：这块视图上的悬浮窗按钮只有一颗「双击做的那件事」（取回、拾取……），点了走同一条双击的路
func _tip_double(view: ContainerView, label_key: String) -> void:
	view.actions_for = func(uid: int) -> Array:
		return [ItemActions.make(&"quick", UiText.t(label_key), func(): view.item_double_clicked.emit(view, uid))]


## BOARD-SAME-01：这一屏的几块棋盘配上光标和【撤回】，键放进 [param keys]（[param at] = 排第几，负数从后数）
func _board_hands(views: Array, rooms: Callable, keys: Container = null, at: int = -1) -> BoardHands:
	hands = BoardHands.on(self, _drag, views, rooms)
	if keys != null:
		var b := ScrollKey.make(UiText.t("board.undo"), func() -> void: hands.back())
		hands.bind_key(b)
		keys.add_child(b)
		keys.move_child(b, at)
	return hands


## 230：棋盘上「双击做的那件事」那颗按钮换个名字（放进保险箱、放上祭品台……）；[param ok] = `func(inst) -> String` 不让放的原因，空串 = 能放
func _tip_quick(inv: InventoryPanelScript, label_key: String, ok: Callable = Callable()) -> void:
	inv.quick_action = func(inst: ItemInstance) -> ItemActions.Action:
		var a := ItemActions.make(&"quick", UiText.t(label_key), func(): inv.quick_move(inv.board_view, inst.uid))
		var why: String = ok.call(inst) if ok.is_valid() else ""
		return ItemActions.disable(a, why) if why != "" else a


## 「先试棋盘、放不下再到地上」（神坛退回祭品、保险箱取出、容器里双击共用）：返回落点 "board" / "storage"，都放不下 ""。
## 提示语各屏按返回值自己写
func _take_to_player(from: ItemContainer, uid: int) -> String:
	if InventoryService.transfer_auto(from, uid, flow.run.board):
		return "board"
	if InventoryService.transfer_auto(from, uid, flow.run.storage):
		return "storage"
	return ""


## 对手叫什么（战前准备、战斗回放共用）：从这一场的敌人内容（点里的，或搜索遭遇现造的）查定义；查不到就「敌人」。档位是内部数，不写
func _enemy_name(content: Dictionary) -> String:
	if content.has("puzzle"):
		return UiText.t("puzzle.dummy")     # PUZZLE-01
	var def := flow.enemies.enemy(StringName(String(content.get("enemy", "")))) if not content.is_empty() else null
	if def == null:
		return UiText.t("screen.enemy")
	return EnemyKit.title_of(content, def, EnemyRank.prefix(def, _enemy_metal(content)))     # 360 A10 title, 365 age prefix


## 365: this fight's rank (difficulty level + node type; a guard flag in the content is always gold)
func _enemy_metal(content: Dictionary) -> int:
	var run := flow.run if flow != null else null
	var level := run.difficulty.level if run != null and run.difficulty != null else 0
	var node := run.current_node() if run != null else null
	var node_type: StringName = node.type if node != null else &"battle"
	return EnemyRank.metal(level, node_type, bool(content.get("guard", false)))


## 157：对手的名牌（战前准备、战斗回放共用）：名字、肖像（有图才画）
func _enemy_plate(content: Dictionary) -> Nameplate:
	var id := StringName(String(content.get("enemy", ""))) if not content.is_empty() else &""
	var def := flow.enemies.enemy(id) if id != &"" else null
	if def == null:
		var blank := Nameplate.new().setup(_enemy_name(content), "", null, Nameplate.COMPACT_PORTRAIT)
		blank.portrait_slot.set_mirrored(true)
		return blank
	var metal := _enemy_metal(content)
	var art := Nameplate.enemy_layers(id, metal)
	var plate := Nameplate.new().setup(EnemyKit.title_of(content, def, EnemyRank.prefix(def, metal)), "", art["face"], Nameplate.COMPACT_PORTRAIT, art["frame"], art["overlay"])
	plate.portrait_slot.set_mirrored(true)     # author 2026-11-21: the opponent stands on the right, so it faces left
	if def.element_body != &"":     # 426: the body icon (white, tinted by element) sits in the badge slot, hover explains the trait
		plate.set_badge(Nameplate.body_icon(def.element_body), StatsStrip.element_body_line(def.element_body, def.element_body_taken),
			UiPalette.damage_color(def.element_body))
	return plate


## 157：自己的名牌：角色名（没选角色写「我」）、肖像（有图才画）
func _player_plate() -> Nameplate:
	var ch := flow.run.character if flow.run != null else null
	if ch == null:
		return Nameplate.new().setup(UiText.t("battle.me"), "", null, Nameplate.COMPACT_PORTRAIT)
	return Nameplate.new().setup(Names.of(ch), UiText.t("battle.side_mine"), Nameplate.character_face(ch.id), Nameplate.COMPACT_PORTRAIT)


#region 控件（造控件的活在 [UiTheme] 里，这里只留给子类的短名字）
func _label(text: String, font_size: int, color: Color) -> Label:
	return UiTheme.make_label(text, font_size, color)


## 会折行的说明文字（[method UiTheme.make_wrapped]：必须给最小宽度）
func _wrapped(text: String, font_size: int, color: Color, width: float) -> Label:
	return UiTheme.make_wrapped(text, font_size, color, width)


## 090（作者定）：按钮按重要性分三档（[enum UiPalette.Tier]），字号是 [param font_size] 的 300% / 200% / 150%，颜色也各不同。
## 不写档就是次要（200%）；各屏自己说哪个是主动作、哪个是辅助
func _button(text: String, handler: Callable, font_size: int = 14, tier: int = UiPalette.Tier.SECONDARY) -> Button:
	return UiTheme.make_button(text, handler, tier, font_size)


## 整屏的底色（底屏用）。不传颜色 = 设置里挑的底色（[method UiPalette.bg]）。
## 157 补充三：只是纯色暗底，不再铺石砖墙；底屏的内容放进 [method _slab_screen] 那块石板
func _backdrop(color: Color = Color(0, 0, 0, 0)) -> ColorRect:
	var bg := ColorRect.new()
	var themed := color.a <= 0.0
	bg.color = UiPalette.bg() if themed else color
	if themed:
		_bg_rect = bg
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP     # 叠层要挡住底下的地图，不然点穿了就走了一步
	add_child(bg)
	return bg


## 091：设置里换了底色，这一屏立刻跟着变
func refresh_backdrop() -> void:
	if _bg_rect != null:
		_bg_rect.color = UiPalette.bg()


## 157 补充三（作者定：每个界面在一块完整的石板上显示）：底屏的一整块大石板 —— 屏幕九成宽高、居中，板外是纯色底（[method _backdrop]）。
## 返回板里的内容区（一块铺满板内边距的空控件）：各屏照旧往里放铺满的居中 / 边距容器。
## [param edge_art] = 板边换一张（224 补充二：结算屏用没有标题刻线的 `slab_edge_plain`），内容区边距照旧按主题的石板
## [param share] = 板占屏幕的宽高比例（作者 2026-12-03：结算屏的大理石板铺满整屏，传 1.0）
func _slab_screen(edge_art: String = "", share: float = SLAB_SHARE) -> Control:
	var slab := UiTheme.slab(PanelContainer.new(), edge_art)
	slab.name = "ScreenSlab"
	var side := (1.0 - share) * 0.5
	slab.anchor_left = side
	slab.anchor_top = side
	slab.anchor_right = 1.0 - side
	slab.anchor_bottom = 1.0 - side
	add_child(slab)
	_screen_slab = slab
	# 内容区和板同锚点、按板的内边距缩进；不放进板（容器）里 —— 那样要等下一帧排版才有大小，钉在角上的按钮第一帧会跑到屏外
	var area := Control.new()
	area.name = "SlabContent"
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.anchor_left = side
	area.anchor_top = side
	area.anchor_right = 1.0 - side
	area.anchor_bottom = 1.0 - side
	var box := UiTheme.current().get_stylebox("panel", UiTheme.PANEL_OVERLAY)
	area.offset_left = box.get_margin(SIDE_LEFT)
	area.offset_top = box.get_margin(SIDE_TOP)
	area.offset_right = -box.get_margin(SIDE_RIGHT)
	area.offset_bottom = -box.get_margin(SIDE_BOTTOM)
	UiTheme.apply_tone(area, UiTheme.PANEL_OVERLAY)     # 板上的字按石板的深浅（浅板墨字）
	add_child(area)
	return area


## 179：开局屏不用石板 —— 整屏一幅画（[param art_name]，没图就是纯色底），内容区铺满全屏；先调 [method _backdrop]
func _painted_screen(art_name: String) -> Control:
	_painted = Control.new()
	_painted.name = "PaintedContent"
	_painted.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painted.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_painted)
	_repaint(art_name)
	return _painted


## 换整屏那幅画（作者 2026-10-17：开局三页各一张）。图的深浅（图旁 json）记在内容区上、里面按底取色的字重算；
## 没图 = 纯色底、深。返回现在的深浅（直接写在画上的标题按它挂字色）
func _repaint(art_name: String) -> StringName:
	if _painted == null:
		return UiTheme.TONE_DARK
	var dressed := false
	if _bg_rect != null:
		var old := _bg_rect.get_node_or_null(^"PaintedBackdrop")
		if old != null:
			old.free()
		dressed = UiTheme.dress_backdrop(_bg_rect, art_name, "PaintedBackdrop") != null
	var tone := UiTheme.art_tone(art_name) if dressed else UiTheme.TONE_DARK
	_painted.set_meta(&"tone", tone)
	UiTheme.refresh_tones(_painted)
	return tone


## 157 补充三：底屏的大石板（测试看）；没有 null
func screen_slab() -> PanelContainer:
	return _screen_slab


## 一块带边框的面板。作者 2026-10-27：地上的道具在界面前面一层，和面板无关（不再给面板让地方）
func _panel(margin: int = 16) -> PanelContainer:
	return UiTheme.panel(PanelContainer.new(), margin)     # 121：主题的 PanelDark 变体




## 半透明遮罩（对话框 / 背包浮窗 / 暂停菜单的底）：压暗底下、挡住鼠标，关掉就 free 它。
## 透明度各处略有不同（0.7 / 0.72 / 0.82），原样传；[param centered] 为真时遮罩里再放一个铺满的 [CenterContainer]
## （`shade.get_child(0)`），对话框面板放进去就居中
func _shade(alpha: float = 0.7, centered: bool = false) -> ColorRect:
	var shade := _backdrop(Color(0.04, 0.05, 0.07, alpha))
	if centered:
		shade.add_child(_full_center())
		var layer := NoticeLayer.current() if NoticeLayer.current() != null else _own_notices
		if is_instance_valid(layer):
			layer.hold_while(shade)     # NOTICE-01：等你选的时候，别的先不说
	return shade


var _bar_shade: Control = null
var _bar_guard: Control = null


## 叠层压暗底下的地图：从顶端栏下沿开始压，栏里的读数照样亮着；栏那一条另铺一块透明的挡住鼠标（栏上的键在叠层开着时按不到）。
## 界面本身画在栏之上，日晷伸下来的部分会被面板挡住（作者 12-24）
func _shade_below_bar(alpha: float) -> void:
	_bar_shade = _shade(alpha)
	_bar_guard = Control.new()
	_bar_guard.name = "BarGuard"
	_bar_guard.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bar_guard.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bar_guard)
	_fit_shade()
	var host := get_tree().get_first_node_in_group(HudHost.GROUP) as HudHost if is_inside_tree() else null
	if host != null and not host.arranged.is_connected(_fit_shade):     # 同一屏重画（[method _reopen]）只连一次，跟着走的是新的那块遮罩
		host.arranged.connect(_fit_shade)     # 栏高跟着内容变；方法 Callable：屏先释放时自己作废


func _fit_shade() -> void:
	if not is_instance_valid(_bar_shade) or not is_instance_valid(_bar_guard):
		return
	var top := HudHost.strip_height_in(get_tree()) if is_inside_tree() else 0.0
	_bar_shade.offset_top = top
	_bar_guard.offset_bottom = top


## 作者 2026-10-13（地图上的规则卡、暂停、撤离确认没了底，透出地图）：底屏自己弹的小窗也是一块完整石板（[OverlayFrame]），
## 不再用凹槽（PanelDark 157 补充三起是板里的分区，自己没有不透明的底）。标题写进标题条；各屏往 [member OverlayFrame.content] 里加
func _modal_panel(title: String, margin: int = 16) -> OverlayFrame:
	var frame := OverlayFrame.new(margin)
	frame.set_title(title)
	return frame


#region 局内界面布局方案 §10：最近记录（暂停菜单和回放簿里翻；新的在前，要紧的朱红；钱照样画金币）
var _recent: Control = null
## 最近记录那张纸的宽
const RECENT_W := 560
const RECENT_H := 420
const RECENT_COIN_PX := 16
const RULES_PAPER_PAD := Vector2i(36, 22)


func show_recent() -> void:
	if _recent != null:
		return
	_recent = _shade(0.72, true)
	var panel := _modal_panel(UiText.t("map.recent_title"), 28)
	_recent.get_child(0).add_child(panel)
	var col := _vbox(12)
	panel.content.add_child(col)
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, RULES_PAPER_PAD.x, RULES_PAPER_PAD.y, RULES_PAPER_PAD.x, RULES_PAPER_PAD.y)
	paper.name = "RecentPaper"
	col.add_child(paper)
	var scroll := UiTheme.vscroll()
	scroll.custom_minimum_size = Vector2(RECENT_W, RECENT_H)
	paper.add_child(scroll)
	var lines := _vbox(8)
	scroll.add_child(lines)
	for h in NoticeLayer.history():
		var text := CoinLabel.inline_bbcode(CoinShort.strip(String(h["text"])) if CoinShort.has(String(h["text"])) else String(h["text"]), RECENT_COIN_PX)
		lines.add_child(UiTheme.rich_block(RECENT_W - 24, 15, ("[color=%sdanger]%s[/color]" % [TextTemplate.STYLE_PREFIX, text]) if bool(h["urgent"]) else text))
	var ok := ScrollKey.primary(UiText.t("map.rules_ok"), close_recent)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ok)


func close_recent() -> void:
	if _recent == null:
		return
	_recent.queue_free()
	_recent = null


func recent_open() -> bool:
	return _recent != null
#endregion


#region RETURN-01【收拾】（结算第二页、基地「仓库」页共用）
var _home_sheet: Control = null


func open_home_tidy(wh: Control) -> Control:
	if home_sheet() != null:
		return _home_sheet
	_home_sheet = _shade(0.72, true)
	_home_sheet.name = "HomeTidyPage"
	_home_sheet.z_index = 10
	var body = preload("res://ui/game/home_tidy_sheet.gd").new()
	var panel := _modal_panel(UiText.t("home.title"), 24)
	panel.add_slot(KeyWalk.aside(UiTheme.make_stone_button(UiText.t("meta.close"), close_home_tidy)))
	_home_sheet.get_child(0).add_child(panel)
	panel.content.add_child(body)
	body.setup(flow)
	body.changed.connect(func() -> void: wh.emit_signal("changed"))
	ModalFocus.open(_home_sheet)
	FirstMetNote.offer(_home_sheet, flow, [[CodexMet.HOME, FirstMetNote.rect_of.bind(body.find_child("HomeGo", true, false))]])     # HINT-01
	return _home_sheet


func home_sheet() -> Control:
	return _home_sheet if _home_sheet != null and is_instance_valid(_home_sheet) and not _home_sheet.is_queued_for_deletion() else null


func close_home_tidy() -> void:
	if home_sheet() != null:
		ModalFocus.close(_home_sheet)
		_home_sheet.queue_free()
	_home_sheet = null
#endregion


## 「获得」弹窗（作者 12-05）：直接给的东西一件一行，写明已经放在地上。返回整张遮罩（已经加进本屏）
func _gift_page(items: Array[ItemInstance], on_ok: Callable, title: String = "", said: String = "") -> Control:
	var page := _shade(0.6, true)
	page.name = "GiftPopup"
	var panel := _modal_panel(title if title != "" else UiText.t("card_gift.title"), 20)
	panel.custom_minimum_size.x = 360
	page.get_child(0).add_child(panel)
	var col := _vbox(10)
	panel.content.add_child(col)
	var many := {}     # 一样的几件并成一行，写 ×几
	for inst in items:
		many[Names.of_item(inst)] = int(many.get(Names.of_item(inst), 0)) + 1
	for inst in items:
		var n := int(many.get(Names.of_item(inst), 0))
		if n == 0:
			continue
		many.erase(Names.of_item(inst))
		var row := _hbox(12)
		row.name = "Gift"
		var icon := TextureRect.new()
		icon.texture = ItemPainter.seed_art(inst, 56.0) if GardenerSeeds.is_seed(inst) else ItemPainter.art_of(inst.def, 56.0, ItemPainter.variant_of(inst))
		icon.custom_minimum_size = Vector2(56, 56)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var name_l := _label(Names.of_item(inst) + (" ×%d" % n if n > 1 else ""), 18, UiPalette.rarity_color(inst.def.rarity))
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(name_l)
		col.add_child(row)
	var note := _label(said if said != "" else UiText.t("card_gift.on_ground"), 14, UiPalette.DIM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(note)
	var ok := _button(UiText.t("arrive.ok"), on_ok, 14)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ok)
	return page


## 几件里挑一件的那一排（[method StillLoftBox.drawer_row]）：停在哪件上，就看哪件的整张悬浮窗
func _drawer_tips(row: Container, ids: Array) -> void:
	if _tip == null:
		_tip = HoverTip.new()
		add_child(_tip)
	for i in ids.size():
		var b := row.find_child("Take%d" % i, true, false) as Button
		if b == null:
			continue
		var def := flow.items.get_def(StringName(String(ids[i])))
		b.tooltip_text = ""
		b.mouse_entered.connect(func() -> void: _tip.show_item(ItemTooltip.describe_full(ItemInstance.create(def, 0)), b.get_global_rect().end, b.get_global_rect()))
		b.mouse_exited.connect(_tip.hide_tip)


## 统一教程（方案 §8.2）：「跳过剩余教程」的确认页 —— 基地出征页和局内暂停菜单共用一张：说明、要补的金币和道具、【跳过】【接着学】。
## [param in_run]：在局里跳，多写一句「这一局身上的东西不带出来」。返回整张遮罩（已经加进本屏）
const SKIP_PAPER_PAD := Vector2i(36, 22)
const SKIP_REWARD_W := 440.0


func skip_tutorial_page(on_yes: Callable, on_no: Callable, in_run: bool = false) -> Control:
	var page := _shade(0.72, true)
	page.name = "SkipTutorial"
	page.z_index = 10     # 出征页木牌的挂牌 z = 1，确认页要压在它们上面
	var panel := _modal_panel(UiText.t("skip_tut.title"), 28)
	page.get_child(0).add_child(panel)
	var col := _vbox(16)
	panel.content.add_child(col)
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, SKIP_PAPER_PAD.x, SKIP_PAPER_PAD.y, SKIP_PAPER_PAD.x, SKIP_PAPER_PAD.y)
	col.add_child(paper)
	var body := UiText.t("skip_tut.body") + ("\n" + UiText.t("skip_tut.in_run") if in_run else "")
	paper.add_child(UiTheme.rich_block(520, 16, body))
	var pre := flow.skip_preview()
	var owed: Control = load("res://ui/game/result_screen.gd").tutorial_reward_panel({"funds": int(pre["funds"]),
		"items": (pre["items"] as Array).map(func(d: ItemDef) -> String: return String(d.id))}, flow.items)
	if owed != null:
		owed.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		owed.custom_minimum_size.x = SKIP_REWARD_W     # 道具图排成一两行，不竖成一长条
		col.add_child(owed)
	var keys := _hbox(24)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	keys.add_child(KeyWalk.risky(ScrollKey.primary(UiText.t("skip_tut.yes"), on_yes)))
	keys.add_child(ScrollKey.make(UiText.t("skip_tut.no"), on_no))
	return page


## 居中的一块面板（叠层用）：半透明压暗底下的地图，石板框放中间（157：[OverlayFrame]，标题写进 [method _frame_title]）。
## 返回框的内容区，各屏往里加东西
## [param skin]：[constant OverlayFrame.SKIN_SLAB] / 铜 / 书 / 帐篷（233）
func _centered_panel(min_size: Vector2, margin: int = 16, skin: StringName = OverlayFrame.SKIN_SLAB) -> Container:
	_shade_below_bar(OVERLAY_SHADE)     # 157 补充三：地图压暗透出来，石板浮在上面
	var center := _full_center()
	center.offset_top = HudHost.bar_height_in(get_tree()) if is_inside_tree() else 0.0     # 复测 v3.79：面板在顶端栏下面居中，不压住红心和金币
	add_child(center)
	_overlay_frame = OverlayFrame.new(margin, skin)
	_overlay_frame.custom_minimum_size = min_size
	center.add_child(_overlay_frame)
	center.offset_bottom = -_overlay_frame.outset_bottom()     # 神坛石碑：石基伸出窗底 56，居中时让出来
	if _overlay_frame.outset_top() > 0.0:     # 233：帐篷尖顶伸出窗顶 56 —— 窗离顶端栏不够就整块往下挪，尖顶不被盖住
		var fit := _make_room_above.bind(center)     # 方法 Callable：屏先被释放时，延后那一下自己作废（lambda 会留个悬空的 self）
		resized.connect(fit)
		_overlay_frame.minimum_size_changed.connect(fit)
		fit.call_deferred()
	return _overlay_frame.content


## 233：窗居中后离顶端栏的空隙不到皮要的上伸量就把居中区往下让（居中区下移 d，窗只下移 d / 2）；底下伸出去的那截（碑的石基）先扣掉
func _make_room_above(center: Control) -> void:
	if _overlay_frame == null or not is_instance_valid(center):
		return
	var bar := HudHost.bar_height_in(get_tree()) if is_inside_tree() else 0.0
	var gap := (size.y - bar - _overlay_frame.outset_bottom() - _overlay_frame.get_combined_minimum_size().y) * 0.5
	center.offset_top = bar + 2.0 * maxf(0.0, _overlay_frame.outset_top() - gap)


## 铜面板三屏（战前准备 / 战斗 / 战利品，UI替换美术 甲 铜战板）：同 [method _centered_panel]，框换铜面板、没有标题条
func _bronze_panel(min_size: Vector2, margin: int = -1) -> Container:
	return _centered_panel(min_size, margin, OverlayFrame.SKIN_BRONZE)


## 作者 2026-10-21：战前 / 战斗两块铜面板一样大 —— 两屏都撑到「见过的两边内容里大的那个」（窗口尺寸变了重新记）
static var _duel_min := Vector2.ZERO
## 两块铜面板离顶端栏、离屏底的空隙
const DUEL_GAP := 8.0
static var _duel_view := Vector2.ZERO


## 按上面那条定本屏铜框的最小尺寸；[param other] 是垫在底下的另一块（开战过场时传战前那块），一起撑齐
func _fit_duel_panel(other: Control = null) -> void:
	if _overlay_frame == null:
		return
	var view := get_viewport_rect().size if is_inside_tree() else Vector2.ZERO
	if view != _duel_view:
		_duel_view = view
		_duel_min = Vector2.ZERO
	_overlay_frame.custom_minimum_size = Vector2.ZERO
	_duel_min = _duel_min.max(_overlay_frame.get_combined_minimum_size())
	if other != null:
		_duel_min = _duel_min.max(other.get_combined_minimum_size())
		other.custom_minimum_size = _duel_min
	_overlay_frame.custom_minimum_size = _duel_min
	_pin_duel_top()


## 作者 11-07（战斗屏下缘出了屏幕）：两块铜面板不再在栏下面上下居中 —— 贴着顶端栏下沿往下排（左右照旧居中）；
## 栏下面放不下就再往上挪，压一点栏也要让下缘留在屏里
func _pin_duel_top() -> void:
	var center := _overlay_frame.get_parent() as Control
	if center == null:
		return
	var bar := HudHost.bar_height_in(get_tree()) if is_inside_tree() else 0.0
	var high := size.y if size.y > 0.0 else get_viewport_rect().size.y if is_inside_tree() else 0.0
	var top := bar + DUEL_GAP
	if high > 0.0:
		top = maxf(0.0, minf(top, high - DUEL_GAP - _duel_min.y))
	center.anchor_bottom = 0.0
	center.offset_top = top
	center.offset_bottom = top + _duel_min.y


## 157：叠层的标题写进石板框的标题条（原来各屏自己在内容里摆的那一行）；返回那个标签，之后改字直接改它
## 226 批二：只有叠层能写标题（没有石板框时造一个不挂树的孤儿标签那条退路删了）
func _frame_title(text: String) -> Label:
	assert(_overlay_frame != null, "_frame_title 要先 _centered_panel")
	return _overlay_frame.set_title(text)


## 作者 2026-12-05：局内叠层的关闭键一律放右上角 —— 一枚叉形键：墨色叉身 + 浅描边（作者 12-05 第二版，[method UiTheme.cross_key]），原来各屏底下的「离开 / 返回」删了
const CLOSE_SIDE := 40.0
## 关闭键离整屏右沿 / 顶端栏下沿多远（整屏画的屏：宝箱、铸炉）
const CLOSE_MARGIN := 16.0
## 右上角那颗关闭键（[method _close_corner] 造；测试看）
var close_key: Button = null


## 右上角关闭键：有石板框标题条就放进标题条右头的槽（帐篷的招牌居中：左头垫一块一样宽的空位），
## 没有框（整屏一幅画）就钉在屏右上角、顶端栏下面；[param pin] 假 = 只挂上，位置由屏自己摆（铸炉摆在挂板右上角）。Esc / 右键取消照旧各走各的
func _close_corner(tip: String, on_press: Callable, pin: bool = true) -> Button:
	var b := UiTheme.cross_key(CLOSE_SIDE, tip, func() -> void: on_press.call())
	b.size = b.custom_minimum_size
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_key = b
	if _overlay_frame != null and _overlay_frame.title_bar.visible:
		b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if _overlay_frame.tent else Control.SIZE_SHRINK_CENTER
		_overlay_frame.add_slot(b)
		if _overlay_frame.tent:
			var pad := Control.new()
			pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pad.custom_minimum_size.x = CLOSE_SIDE
			_overlay_frame.title_bar.add_child(pad)
			_overlay_frame.title_bar.move_child(pad, 0)
		return b
	add_child(b)
	if not pin:
		return b
	b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pin_close_corner()
	resized.connect(_pin_close_corner)     # 顶端栏的高跟着窗口变
	return b


func _pin_close_corner() -> void:
	if close_key == null or not is_instance_valid(close_key):
		return
	var top := (HudHost.bar_height_in(get_tree()) if is_inside_tree() else 0.0) + CLOSE_MARGIN
	close_key.offset_left = -CLOSE_MARGIN - CLOSE_SIDE
	close_key.offset_right = -CLOSE_MARGIN
	close_key.offset_top = top
	close_key.offset_bottom = top + CLOSE_SIDE


## 157：石板框（测试看）；底屏 null
func overlay_frame() -> OverlayFrame:
	return _overlay_frame


## 铺满宿主的居中容器
static func _full_center() -> CenterContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return center


func _vbox(separation: int = 8) -> VBoxContainer:
	return UiTheme.vbox(separation)


func _hbox(separation: int = 8) -> HBoxContainer:
	return UiTheme.hbox(separation)


func _log_box(font_size: int = 12) -> RichTextLabel:
	var log_ := RichTextLabel.new()
	log_.bbcode_enabled = true
	log_.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_.scroll_following = true
	return UiTheme.rich(log_, font_size)


## 原地重建这一屏：清空全部子节点，再按 [param payload] 重新 [method open]（切了语言、收起背包、删了存档之后重画）
func _reopen(payload: Dictionary = {}) -> void:
	var focus_guard := get_node_or_null("ModalFocus") as ModalFocus
	if focus_guard != null:
		remove_child(focus_guard)     # 设置换字号重建内容时保留模态环和原触发点
	UiTheme.clear_children(self)
	open(payload)
	if focus_guard != null:
		add_child(focus_guard)
		focus_guard.focus_first.call_deferred()
#endregion


#region 看看这一场（LOSS-01）
## 开着的那页（没开 null）
var recap: FightRecapSheet = null


## 打开回放簿里的一场（[param path]）；读不了返回 null
func open_recap(path: String) -> FightRecapSheet:
	var doc := RunReplays.read(path)
	var result := RunReplays.result_of(path, doc, _known_buffs()) if not doc.is_empty() else null
	if result == null:
		return null
	if is_instance_valid(recap):
		recap.close()
	recap = FightRecapSheet.open(self, doc, result, [_side_name(doc), _enemy_name(doc.get("enemy_content", {}))], flow.items if flow != null else null)
	recap.closed.connect(func() -> void: recap = null)
	return recap


## 我方名字：存的那一局的角色（没有角色写「我」）
func _side_name(doc: Dictionary) -> String:
	var ch := flow.character_of(StringName(String(doc.get("character", "")))) if flow != null else null
	return Names.of(ch) if ch != null else UiText.t("battle.me")


## 读档回来的场次只存了 buff id：定义从道具能施加的 + 数据目录里的 buff 查回来（查不到的不画图标）
func _known_buffs() -> Dictionary:
	var out := {}
	if flow != null:
		out.merge(flow.buff_defs)
	if flow != null and flow.items != null:
		for id in flow.items.ids():
			var found := Glossary.buffs_in_item(flow.items.get_def(id))
			for bid in found:
				out[StringName(String(bid))] = found[bid]
	for f in DirAccess.get_files_at("res://data/buffs"):
		var name_ := String(f).trim_suffix(".remap")
		if not name_.ends_with(".tres"):
			continue
		var def := load("res://data/buffs/" + name_) as BuffDef
		if def != null:
			out[def.id] = def
	var decay := OvertimeRules.or_default(null).decay_buff()
	if decay != null:
		out[decay.id] = decay
	return out
#endregion
