## 容器屏（063；作者：搜索和战利品本质上是同一个界面，只是装载的生成规则不同）。
##
## 左边是渐进揭示的容器（[LootView]），右边是自己的棋盘与地上，同一层拖拽盖着三块 —— 亮出来的直接拖走。
## 装的是**尸体容器 / 待拾取**（payload 带 `container`）时只有「全部拾取」与最小化（原「收起」）—— 收起只是回地图，没拿的留在这个点上，
## 地图上「回到这个点」能再开，走了才没（084）；
## 装的是**搜索会话**（payload 带 `session`）时容器是会话的收获箱：这一屏就是**刚搜的那一次**（084 作者定的循环：事件屏选「搜索」
## 自动搜一次 → 这里亮出来拖走 → 「关闭」回事件屏再搜 / 走）；没亮的只对新来的走时间线；遭遇那一次不开这一屏。
## 在这一屏亮过的（`flow.seen_loot`）再开不重新揭示。
##
## 棋盘美术（UI替换美术，作者 2026-10-19 19:02 定稿）：左边容器按种类换外框（搜索 藤编 / 宝箱 铁角或金角 / 敌人战利品 生皮 /
## BOSS 黑铁金钉 + 纹章），右边背包细皮带框；外框是九宫格（中段平铺），浅灰内垫在图里，格缝由棋盘视图画。
## 两窗共享拖拽层和退出操作。左窗收获，右窗只显示棋盘与整理数据。
extends GameScreen

const BOARD_DIR := "res://assets/ui/board/"
## 铜面板第三轮（UI替换美术 bronze3，作者 2026-10-21 16:15–16:22）：外框换 `frame_<kind>_dark`（同几何，内垫深色半透明）、
## 格缝按 `boards_dark.cell_seams`、「全部拾取」与右上圆钮换铜面板那套；切图与 `layout.json` 在这里
const BRONZE_DIR := "res://assets/ui/bronze/"
## 外框切图四周多留的透明边（描边与抖动），外框看得见的边 = 节点往里缩这么多
const FRAME_BLEED := 8.0
## 267：材料节点那枚段头签离收获框左沿多远
const KIND_TAG_X := 24.0
const EDGE := 40.0
const SOURCE_EDGE := 56.0
const RIM := 24.0 - BoardFrame.RECESS_INSET
const TOP := 108.0
const GAP := 22.0
const FOOT := 166.0
const LEFT_MIN := 364.0
## 双窗按两个满宽棋盘预留格径，容器变化只改变窗口和滚动范围。
const SOURCE_COLS := CharacterDef.BOARD_MAX_W
## 给顶部拾取结果通知和下沿各留出空间。
const SCREEN_GAP := 88.0
var _source_panel: Control
var _pack_panel: Control
var _fitting := false
## 「全部拾取」切图里看得见的那块从切图上沿往下多少、多高（铜面板切图 307 × 104，放大 1.3；字由代码写）
const TAKE_INSET := 8.0
const TAKE_VISIBLE := 85.0
const CLOSE_AT := Vector2(-34.0, 34.0)
## 216：玩家棋盘下的数值栏，和「全部拾取」看得见的那块同一行（中线对齐）；上沿至少离棋盘格子下沿这么多
const STRIP_GAP := 22.0

var _container: GridInventory = null
var _session: SearchSession = null
var _loot: LootView
## 回话（拿不下放在地上、合成了……）：平时空着，不写状态
var _take_btn: IconButton
var _close_btn: IconButton = null
var _minimize_btn: IconButton = null
## 090：这是不是 BOSS 的战利品屏（Esc 不收）
var _boss: bool = false
var _inv: InventoryPanelScript = null
var _strip: StatsStrip = null
## 棋盘美术：左边容器的外框种类（`search` / `chest_iron` / `chest_gold` / `corpse` / `boss`）与摆位用的那几块
var _kind := ""
var _stage: Control
var _loot_box: ScrollContainer
var _loot_frame: NinePatchRect
var _player_frame: NinePatchRect
var _extras: Array[TextureRect] = []
## 267：材料节点的搜索屏，收获框左上角一枚段头签写节点种类（矿脉 / 林地 / 遗骸 / 符文堆）；普通搜索点没有
var kind_tag: HeaderTag = null


func open(payload: Dictionary) -> void:
	_session = payload.get("session", null)
	if _session != null:
		_container = _session.haul_box
	else:
		_container = payload.get("container", null)
		if _container == null:
			_container = flow.run.pending_loot
	var panel := _bronze_panel(Vector2(0, 0))
	_stage = Control.new()
	_stage.name = "BoardStage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(_stage)
	_overlay_frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	_boss = _session == null and flow.run != null and flow.run.boss_cleared
	var chest := _session != null and not _session.detached and (NodeEvents.effective_type(_session.node) == &"chest" or ChestPlacer.is_elite(_session.node))     # 154：宝箱开锁后的那一次搜索（404：精英宝箱也是）
	_kind = frame_kind_of(_session != null, chest, ChestPlacer.rarity_of(_session.node) if chest else 0, _boss)
	var title := "node.label.chest" if chest else ("loot.search_title" if _session != null else "trial.loot")
	_source_panel = _window(title, false)
	_pack_panel = _window("loot.pack_title", true)
	_loot_frame = _nine(_kind)
	_stage.add_child(_loot_frame)
	_player_frame = BoardFrame.player_frame()
	_stage.add_child(_player_frame)

	_loot = LootView.new()
	_loot.label_font = font
	_loot.inventory = _container
	# 每档稀有度搜几秒是节点规则里的数（058 第 5 条）：会话有自己的规则，尸体容器用这一局的
	var search_rules: SearchRules = _session.rules if _session != null else (flow.run.node_rules.search if flow.run != null and flow.run.node_rules != null else null)
	if search_rules != null and not search_rules.reveal_seconds.is_empty():
		_loot.rules = search_rules
	_loot.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_loot_box = ScrollBox.wrap(_loot, flow.run.board.size.y)     # 反馈：容器太高时竖向滚动，不撑出窗口
	_stage.add_child(_loot_box)
	# 090：长说明在悬浮提示里，按钮上只写动作（棋盘美术：字画在火漆签上）
	_take_btn = IconButton.make_art(BRONZE_DIR, "take_all", UiText.t("loot.take_all"), UiText.t("loot.take_all_tip"), take_all)
	var take_label: Dictionary = ((BoardFrame.layout().get("loot_screen", {}) as Dictionary).get("take_all", {}) as Dictionary).get("label", {})
	_take_btn.art_label = UiText.t("loot.take_all")     # 铜面板那张图上不带字（英文界面也就不用另出图）
	_take_btn.art_label_center = _v2(take_label.get("center_in_image", [185, 51]))
	_take_btn.art_label_size = int(take_label.get("size", 29))
	_take_btn.art_label_color = Color(String(take_label.get("color", "#f3e6c8")))
	_take_btn.set_meta(AudioHub.META_KEY, &"")     # 206：响 loot.take_all（搬走了才响），不叠按钮声
	_stage.add_child(_take_btn)
	if _session != null:
		# 作者 12-10（反复搜索修复）：搜索屏右上角只有【关闭】—— 揭示中、揭示完都回「再搜 / 走」。
		# v10.57 揭示完换成【收起】（回地图）后，鼠标再也点不到「再搜一次」
		_close_btn = _corner("btn_close", "×", UiText.t("loot.close_tip"), close_search)
	else:
		_minimize_btn = _corner("btn_minimize", "－", UiText.t("camp.fold") + "\n" + (UiText.t("loot.extract_results") if _boss else UiText.t("loot.leave_rest")), to_map)

	BoardFrame.mark(_loot, _loot_frame, BoardFrame.dark_seams())     # 227：外框是上面那张铜面板深色框
	_inv = _mount_bag(_stage, _loot, _container, "")     # 084：棋盘上双击 → 放回容器；回话不显示（作者 21:16 删了那一行）
	_strip = _inv.detach_strip()     # 216：数值栏摆到「全部拾取」那一行
	_strip.use_player_row()
	_stage.add_child(_strip)
	BoardFrame.dress_player(_inv.board_view, _player_frame)
	_stage.move_child(_inv, _player_frame.get_index() + 1)
	# 084：容器里双击 → 试着放进背包（没空间就到地上）；没亮的不动。
	# 玩家自己的东西放回容器不会变成「未知」：LootView 把绑定之后才出现的都当亮过
	_loot.item_double_clicked.connect(func(_v: ContainerView, uid: int): quick_take(uid))
	_loot.actions_for = _loot_actions
	_tip.can_show = func(_v: ContainerView, uid: int) -> bool: return not _loot.is_locked(uid)     # 没亮的不说是什么
	# 没亮的只能在容器里挪位（换「下一个」是谁），拖出去要等亮了 —— 作者定的。
	# 只锁容器里没亮的那几件：自己棋盘上的包与道具随便挪（084 修：原来按 is_revealed 判，把玩家自己的东西也卡住了）
	_drag.drop_filter = func(inst: ItemInstance, target: ItemContainer) -> bool:
		return not _loot.is_locked(inst.uid) or target == _container

	_loot.item_revealed.connect(func(uid: int):
		flow.seen_loot[uid] = true     # 084：收起再开不重新揭示
		_refresh())
	_loot.reveal_finished.connect(_refresh)
	if _session != null:
		_session.searched.connect(_on_searched)
		_session.haul_changed.connect(func(box: GridInventory):
			if _container != box:
				_container.changed.disconnect(_refresh)
				_container = box
				box.changed.connect(_refresh)
			_refresh()
			if _inv != null:
				_inv.quick_target = box
			_layout())
		_container.changed.connect(_refresh)
		# 084：这一屏打开时那一次已经搜完了：亮新来的，见过的不重放
		_loot.mark_revealed(flow.seen_loot.keys())
		_loot.start_reveal()
	elif _container != null:
		_loot.mark_revealed(flow.seen_loot.keys())
		_container.changed.connect(_on_container_changed)
		# 084：最后一件拿在手上时容器已经空了，放下（或取消）之后再判一次要不要关
		_drag.drag_finished.connect(func(_uid: int, _dropped: bool): _on_container_changed())
		_loot.start_reveal()
	if flow.run != null and flow.run.board != null:
		flow.run.board.changed.connect(_refresh)     # 报告 428 第 3 条：背包里换了东西，容器里的淡色小锤跟着变
	resized.connect(_layout)
	_stage.item_rect_changed.connect(_layout)
	_loot.resized.connect(_layout)
	_inv.board_view.resized.connect(_layout)
	_layout()
	_refresh()
	if _boss:
		show_map_notice()


#region 棋盘美术
static func _v2(a) -> Vector2:
	return Vector2(float(a[0]), float(a[1])) if a is Array and (a as Array).size() >= 2 else Vector2.ZERO


## 左边容器用哪种外框：搜索 藤编；宝箱开锁后那一次 稀有及以上金角、以下铁角；战利品 BOSS 黑铁，其余 生皮
static func frame_kind_of(p_is_search: bool, chest: bool, chest_rarity: int, boss: bool) -> String:
	if p_is_search:
		if chest:
			return "chest_gold" if chest_rarity >= 2 else "chest_iron"
		return "search"
	return "boss" if boss else "corpse"


## 这种外框的看得见的边比格子宽多少（切图的 cells_offset 减去四周的透明边）
func frame_pad(kind: String) -> float:
	var piece: Dictionary = (BoardFrame.layout().get("frames_dark", {}) as Dictionary).get(kind, {})
	return float(piece.get("cells_offset", FRAME_BLEED + 32.0)) - FRAME_BLEED


func frame_kind() -> String:
	return _kind


func _nine(kind: String) -> NinePatchRect:
	var piece: Dictionary = (BoardFrame.layout().get("frames_dark", {}) as Dictionary).get(kind, {})
	var n := UiTheme.nine_rect(EventImage.load_texture(BRONZE_DIR + String(piece.get("file", "frame_%s_dark.png" % kind))), int(piece.get("margin", 70)), NinePatchRect.AXIS_STRETCH_MODE_TILE)
	n.name = "Frame_" + kind
	return n


## 右上角圆钮（铜面板 52 × 52，原大）；缺图写字
func _corner(art: String, fallback: String, tip: String, on_press: Callable) -> IconButton:
	var b := IconButton.make_art(BRONZE_DIR, art, fallback, tip, on_press)
	var side := _v2(((BoardFrame.layout().get("loot_screen", {}) as Dictionary).get("corner_buttons", {}) as Dictionary).get("size", [52, 52])).x
	b.custom_minimum_size = Vector2(side, side)
	b.size = b.custom_minimum_size
	_stage.add_child(b)
	return b


func _window(key: String, with_paper: bool) -> Control:
	# 左侧沿用容器自带框底，右侧底板承载玩家棋盘与统计栏。
	var back := Panel.new() if with_paper else Control.new()
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if with_paper:
		var paper := StyleBoxFlat.new()
		paper.bg_color = Color("efdbb6")
		paper.set_corner_radius_all(8)
		back.add_theme_stylebox_override("panel", paper)
	_stage.add_child(back)
	var heading := _label(UiText.t(key), 26, Color("432e21") if with_paper else Color("fff1d2"))
	if not with_paper:
		heading.add_theme_color_override("font_outline_color", Color("352417"))
		heading.add_theme_constant_override("outline_size", 5)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(heading)
	heading.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	heading.position.y = 16.0
	return back


func _fit_cells() -> void:
	var area := size if size.x > 0 and size.y > 0 else Vector2(1778, 1000)
	var board := _inv.board_view.inventory.size
	var cols := maxi(CharacterDef.BOARD_MAX_W, board.x)
	var rows := maxi(1, board.y)
	var room := area.x - 64.0 - GAP - (EDGE + SOURCE_EDGE) * 2
	var width_fit := minf(room / (cols + SOURCE_COLS), (room + 2 * SOURCE_EDGE - LEFT_MIN) / cols)
	var height_fit := (area.y - HudHost.bar_height_in(get_tree()) - TOP - FOOT - SCREEN_GAP) / rows
	var cell := clampf(floorf(minf(width_fit, height_fit)), 36, 96)
	if _loot.cell_px != cell or _inv.board_view.cell_px != cell:
		_loot.cell_px = cell
		_inv.cell_px = cell
		_inv.board_view.cell_px = cell
		_inv.reset_size()
	ScrollBox.set_rows(_loot_box, _loot, rows)
	var wide := _container != null and _container.size.x > SOURCE_COLS
	_loot_box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if wide else ScrollContainer.SCROLL_MODE_DISABLED
	if wide:
		_loot_box.custom_minimum_size = _loot_cells_size() + Vector2(14, _loot_box.get_h_scroll_bar().get_combined_minimum_size().y)
	elif _container != null and _container.size.y > rows:
		# 竖向滚动条单独放在边框外，不占棋盘格，也不压在藤编纹样上。
		var bar := _loot_box.get_v_scroll_bar()
		bar.custom_minimum_size.x = 14
		_loot_box.custom_minimum_size.x = _loot_cells_size().x + RIM + 12 + bar.get_combined_minimum_size().x
	_loot_box.reset_size()


func _source_width() -> float:
	return maxf(LEFT_MIN, _loot_cells_size().x + SOURCE_EDGE * 2)


func panel_size() -> Vector2:
	var slot := _player_slot()
	var right := maxf(slot.x, _strip.span_for(slot.x)) + EDGE * 2
	return Vector2(_source_width() + GAP + right, TOP + maxf(slot.y, _loot_cells_size().y) + FOOT)


## 255 补充一（作者 10:51）：背包那块位子的格子区 —— 宽永远九格（窄的棋盘在里面居中），高照棋盘
func _player_slot() -> Vector2:
	var inv := _inv.board_view.inventory
	return Vector2(maxi(CharacterDef.BOARD_MAX_W, inv.size.x), inv.size.y) * _inv.board_view.cell_px


## 「全部拾取」看得见那块的中线离面板下沿多高
static func take_mid() -> float:
	return 68.0


## 容器那块看得见的格子区（太高时是滚动窗口那么高）
func _loot_cells_size() -> Vector2:
	if _loot == null or _loot.inventory == null:
		return Vector2.ZERO
	var rows := mini(_loot.inventory.size.y, int(_loot_box.get_meta("max_rows", 10)) if _loot_box != null else 10)
	return Vector2(mini(SOURCE_COLS, _loot.inventory.size.x), rows) * _loot.cell_px


## 按面板左上角的设计像素摆：内容区在面板里的偏移是排版之后才知道的，摆的时候减掉
func _layout() -> void:
	if _stage == null or _overlay_frame == null or _inv == null or _fitting:
		return
	_fitting = true
	_fit_cells()
	var want := panel_size()
	if _overlay_frame.custom_minimum_size != want:
		_overlay_frame.custom_minimum_size = want
	var off := _stage.global_position - _overlay_frame.global_position
	var lp := RIM
	var pp := frame_pad("player")
	var split := _source_width()
	var loot_size := _loot_cells_size()
	var slot := _player_slot()
	var trim := slot.y - loot_size.y if loot_size.y <= slot.y * 0.5 else 0.0
	_source_panel.position = -off
	_source_panel.size = Vector2(split, want.y - trim)
	_pack_panel.position = Vector2(split + GAP, 0) - off
	_pack_panel.size = Vector2(want.x - split - GAP, want.y)
	var player_size := Vector2(_inv.board_view.inventory.size) * _inv.board_view.cell_px
	var loot_cells := Vector2((split - loot_size.x) * 0.5, TOP).floor() - off
	_loot_box.position = loot_cells
	_place_frame(_loot_frame, loot_cells, loot_size, lp)
	var slot_cells := Vector2(want.x - (_pack_panel.size.x + slot.x) * 0.5, TOP).floor() - off
	var player_cells := slot_cells + Vector2(BoardNine.offset_for(_inv.board_view.inventory.size.x, _inv.board_view.cell_px), 0.0)
	_inv.position = player_cells - _inv.board_view.position
	_place_frame(_player_frame, player_cells, player_size, pp)
	_place_extras(loot_cells - Vector2(lp, lp), loot_size + Vector2(lp, lp) * 2.0)
	_take_btn.position = Vector2((split - _take_btn.get_combined_minimum_size().x) * 0.5, want.y - trim - take_mid() - TAKE_INSET - TAKE_VISIBLE * 0.5).floor() - off
	if _strip != null:     # 255 补充一：数值栏按九格的位子摆，不跟棋盘宽窄
		_strip.set_width(slot.x)
		var x := _pack_panel.position.x + (_pack_panel.size.x - _strip.span_for(slot.x)) * 0.5
		_strip.position = Vector2(x, want.y - take_mid() - _strip.strip_height() * 0.5 - off.y).floor()
	# 最右那个位置：搜索屏是【关闭】，战利品屏是【收起】（一屏只有一颗）
	var right := _close_btn if _close_btn != null else _minimize_btn
	var side := right.custom_minimum_size
	right.position = Vector2(want.x, 0.0) + CLOSE_AT - side * 0.5 - off
	_fitting = false


func _place_frame(n: NinePatchRect, cells: Vector2, cells_size: Vector2, pad: float) -> void:
	var factor := RIM / frame_pad(_kind) if n == _loot_frame else 1.0
	var bleed := pad + FRAME_BLEED * factor
	n.scale = Vector2.ONE * factor
	n.position = cells - Vector2.ONE * bleed
	n.size = (cells_size + Vector2.ONE * bleed * 2.0) / factor


## 宝箱上下边各两条铁条（中心在外框宽的 1/3、2/3，贴上沿 / 下沿）；BOSS 上沿正中一枚纹章（底边 = 上沿往下 28）
func _place_extras(outer: Vector2, outer_size: Vector2) -> void:
	for e in _extras:
		e.queue_free()
	_extras.clear()
	if _kind.begins_with("chest_"):
		var band := EventImage.load_texture(BOARD_DIR + "chest_band_%s.png" % _kind.trim_prefix("chest_"))
		if band != null:
			var k := _loot_frame.scale.x
			for fx in [1.0 / 3.0, 2.0 / 3.0]:
				var cx: float = outer.x + outer_size.x * fx
				_extra(band, Vector2(cx - band.get_width() * 0.5 * k, outer.y - 4.0 * k))
				_extra(band, Vector2(cx - band.get_width() * 0.5 * k, outer.y + outer_size.y - (band.get_height() - 4.0) * k))
	elif _kind == "search" and _session != null and not _session.detached and MapNodeStyle.kind_key(_session.node) != &"":     # 发掘那一次不挂这个点的种类
		if kind_tag == null:
			kind_tag = HeaderTag.new(NodeText.label_of(MapNodeStyle.kind_key(_session.node)))
			_stage.add_child(kind_tag)
		kind_tag.position = outer + Vector2(KIND_TAG_X, -HeaderTag.HEIGHT * 0.5)
	elif _kind == "boss":
		var crest := EventImage.load_texture(BOARD_DIR + "boss_crest.png")
		if crest != null:
			_extra(crest, Vector2(outer.x + (outer_size.x - crest.get_width()) * 0.5, outer.y + RIM - crest.get_height()))


func _extra(tex: Texture2D, at: Vector2) -> void:
	var r := TextureRect.new()
	r.texture = tex
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = at
	r.size = tex.get_size()
	if _kind.begins_with("chest_"):
		r.scale = _loot_frame.scale
	_stage.add_child(r)
	_stage.move_child(r, _loot_frame.get_index() + 1)
	_extras.append(r)
#endregion


#region 公开动作
## 084：关闭搜索屏回到事件屏（再搜一次 / 走由事件的选项定）
func close_search() -> bool:
	return flow.close_search()


## 084：容器里双击一件：亮了的才动；先试背包（自动找位），放不下到地上。返回去了哪（"board" / "storage" / ""）
func quick_take(uid: int) -> String:
	if _container == null or _loot.is_locked(uid):
		return ""
	if _container.get_item(uid) == null:
		return ""
	return _take_to_player(_container, uid)


func skip_reveal() -> void:
	_loot.skip()


## 全拿走（先全亮）：123 先进背包棋盘，放不下的到地上（162：先包后件，落地从原格起飞）。屏不自动关（084 作者定），设置「拿走最后一件后自动关闭」开了才关（_on_container_changed 管）
func take_all() -> void:
	_loot.reveal_all()
	# 162：放不下落地的那几件从它在这块棋盘上的格子起飞（进了背包的起点搬完清掉，不留给下一次落地）
	var ground: ItemStash = flow.run.storage
	var starts := {}
	for inst in _container.items():
		var it := inst as ItemInstance
		starts[it.uid] = _loot.global_position + _loot.cell_origin_px(it.origin)
	ground.landing_from.merge(starts, true)
	var before := _container.item_count()
	var got := InventoryService.transfer_all_prefer(_container, flow.run.board, ground)
	if _container.item_count() < before:
		AudioHub.play(&"loot.take_all")     # 206：搬走了至少一件才响
	_last_take = got
	if int(got.get("storage", 0)) > 0:     # 局内界面布局方案 §9.1：只拿进去一部分时说清楚多少进了背包、多少放不下落在地上
		NoticeLayer.post(self, UiText.t("loot.took_partial") % [int(got.get("board", 0)), int(got.get("storage", 0))])
	for uid in starts:
		if not ground.has_item(uid):
			ground.landing_from.erase(uid)
	_refresh()


## §9.1：上一次「全部拾取」的结果 `{"board": 进了背包几件, "storage": 放不下落在地上几件}`（测试读）
var _last_take: Dictionary = {}


func last_take() -> Dictionary:
	return _last_take


## 搜索会话：离开这个点的搜索（收获交到待拾取）。待拾取：同「收起」—— 剩下的留在这个点上，走了才没（084）
func leave() -> void:
	if _session != null:
		_session.leave()
	else:
		to_map()


## 084：收起回地图，什么都不结束：会话还开着 / 没拿的还在这个点上，地图上「回到这个点」能再开。
## 待拾取已经空了就不必留：直接丢掉（回地图）
func to_map() -> bool:
	if _session == null and _container != null and _container.item_count() == 0 and flow.run != null and flow.run.pending_loot == _container:
		flow.discard_loot()
		return true
	return flow.hide_overlay()


func loot_view() -> LootView:
	return _loot


## 090：Esc = 收起回地图（最小化）。BOSS 的战利品屏不接：那儿「收起」= 不要剩下的直接撤离，不能一个 Esc 误触。
## 作者 10-22：搜索屏的 Esc = 关闭（同右上角关闭，回到「再搜 / 走」），不收起
func escape() -> bool:
	if _boss:
		return false
	if _session != null:
		return close_search()
	return to_map()


## 277 第 1 条：确认键 = 「全部拾取」；拿空了再按 = 关（搜索屏回「再搜 / 走」，战利品收起回地图）。BOSS 的拿空不接（那儿收起 = 撤离）
func confirm_key(_space: bool) -> bool:
	if _container != null and _container.item_count() > 0:
		if _take_btn == null or not _take_btn.is_visible_in_tree() or _take_btn.disabled:
			return false
		take_all()
		return true
	if _boss:
		return false
	return escape()


func is_search() -> bool:
	return _session != null
#endregion


func _on_searched(_found: Array[StringName], met: Dictionary) -> void:
	if met.is_empty():
		_loot.start_reveal()
	_refresh()


## 待拾取空了才关：拿在手上的那一件不算空（拖拽层先记「正在拖」再从容器拿走），放下之后 drag_finished 再来判一次
func _on_container_changed() -> void:
	if _container == null or _session != null:
		return
	_refresh()
	# 084（作者定）：拿完了默认**不**自动关，手动关；设置里「拿走最后一件后自动关闭」开了才关
	if flow.settings != null and flow.settings.loot_auto_close and _container.item_count() == 0 and not _drag.is_dragging() \
			and flow.run != null and flow.run.pending_loot == _container:
		flow.discard_loot()


## 棋盘美术：状态行去掉了，揭示与拿走都画在棋盘上；容器长大了（搜索收获箱换大的）外框跟着摆
func _refresh() -> void:
	if _take_btn != null:
		_take_btn.visible = _container != null and _container.item_count() > 0
	if _loot != null and _container != null and _loot.inventory != _container:
		_loot.inventory = _container
	_sync_pickup_fuse()


func _loot_actions(uid: int) -> Array:
	var actions := [ItemActions.make(&"quick", UiText.t("act.take"), func(): _loot.item_double_clicked.emit(_loot, uid))]
	if _loot.pickup_fuse.has(uid) and HoverTip.open_codex.is_valid():
		actions.append(ItemActions.make(&"crafting_help", UiText.t("guide.crafting_page"), HoverTip.open_codex.bind("crafting")))
	return actions


## 报告 428 第 3 条（作者 12-03 选 A）：容器里已经亮出来的、拾取后能和背包棋盘上某件合成的 —— 右上角淡色小锤，悬浮窗写「拾取后可与 X 合成」。
## 没亮的不扫（不泄露）；首次合成教学（[InventoryPanel]）照旧等真拾取了才说
func _sync_pickup_fuse() -> void:
	if _loot == null or _container == null or flow.run == null:
		return
	var crafting := CraftingModule.of(flow.run)
	var out := {}
	if crafting != null and flow.run.board != null:
		for raw in _container.items():
			var it := raw as ItemInstance
			if it == null or _loot.is_locked(it.uid) or not _loot.is_revealed(it.uid):
				continue
			for other in flow.run.board.items():
				var b := other as ItemInstance
				if b == null or b.is_pinned() or b.def == null or b.def.is_bag:
					continue
				if crafting.partner_ok(it, b):
					out[it.uid] = UiText.t("fuse.pickup_hint") % Names.of_item(b)
					break
	_loot.pickup_fuse = out
	if out.is_empty():
		close_guide()
		return
	if _inv != null and _inv._fuse_hint_due() and not _drag.is_dragging():
		var uid := int(out.keys()[0])
		say_once(&"guide_pickup_fuse", UiText.t("guide.material") % [Names.of_item(_container.get_item(uid)), out[uid]], "crafting")


## 拾取后能合的那几件（uid → 悬浮那一行；测试看）
func pickup_fuse() -> Dictionary:
	return _loot.pickup_fuse if _loot != null else {}


## 搜索屏这一轮揭示完了（没有在搜的、也没有没亮的）
func search_done() -> bool:
	return _loot != null and not _loot.is_revealing() and _loot.unrevealed_count() == 0


## 右上角现在看得见的那颗（测试看）："close" / "minimize"
func corner_button() -> String:
	if _close_btn != null and _close_btn.visible:
		return "close"
	return "minimize" if _minimize_btn != null and _minimize_btn.visible else ""


