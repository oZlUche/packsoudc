## 结算（M6，架构文档 8 节 / 8.2；058 第 7 条）：撤离了棋盘原样带回来，在这里拖或一键置入仓库；战败什么都没有。
## 账（图鉴、价值、钱）在进这一屏之前就记好了（`GameFlow` 一局结束时 absorb）；「继续」去局外。
## 177（作者定）：撤离分两步 —— 第 1 步看账，「继续」屏内换到第 2 步置入仓库，第 2 步的「继续」才离开这一屏；战败一步到底
## 224（作者定）：第 1 步是一张逐行显出的账单（[LedgerView]，十行 + 合计，大理石碑板直接画在石板上），全显之前「继续」不可点；
## 两页的「继续」同一款石键图按钮（作者 16:06 定），第 2 步「一键置入」「整理」是同款石键小钮、和「继续」同一行
## 224 补充二（作者 17:22–17:23）：两页的石板换没有标题刻线的板边；第一页整体 ×1.2（图 2 倍分辨率缩着画）；撤离时保险箱在账单右边
## （皮带框 + 格缝，同背包棋盘），第二页只剩带回的棋盘（格子 72）和贴右上角的仓库；战败只有标题牌、账单、继续，没有第二页
extends GameScreen

const WarehousePanelScript := preload("res://ui/game/warehouse_panel.gd")

var _wh = null
var _safe_view: InventoryView = null
## 224 补充二：撤离第一页的保险箱 —— 框左上（账单右边），框最宽到石板内沿，格子最大 [constant SAFE_CELL]
const SAFE_ROOM := Vector2(420, 150)
const SAFE_CELL := 46.0
## 224 补充二：第二页带回来的棋盘格子（同背包窗）
const BOARD_CELL := 72.0
## 224 补充二：结算屏两页的板边（没有顶上那道标题刻线）
const SLAB_EDGE := "slab_edge_plain"
## 第 2 步内容离石板内沿的边距
const PAGE_MARGIN := 32
## 第 2 步的内容区（量仓库格子用；228 起是整屏那幅基地库间画）
var _area: Control = null
## 228：第 2 步的标题木牌
var _plank: Control = null
## 177（作者 2026-10-16「将撤离界面分为两部」）：撤离分两步 —— 1 看账，2 置入仓库；战败只有一步
var _step: int = 1
var _r: RunResult = null
## 224：第 1 步的账单与「继续」
var _ledger: LedgerView = null
var _continue: Button = null
## 224：设计稿（1600 × 1000）上的摆位 —— 账面左上。补充二按美术 v2 `layout.json`（×1.2）
## 第一页三栏（作者 12-25，草图 result.html）：左账单，中间带回来的棋盘，右边见识、委托和这一趟别的事；一样高
const LEDGER_AT := Vector2(64, 176)
const HAUL_AT := Vector2(502, 176)
const HAUL_SIZE := Vector2(644, 708)
const HAUL_ROOM := Vector2(600, 580)
const SIDE_AT := Vector2(1160, 176)
const SIDE_SIZE := Vector2(376, 708)
const STEPS_AT := Vector2(1160, 92)
const FOOT_AT := Vector2(64, 906)
## SETTLE-01：两页都贴着右下角同一处，一路点过去手不用挪（原来第一页在账单下居中 674, 834）
const CONTINUE_MARGIN := Vector2(29, 32)
const CONTINUE_SIZE := Vector2(252, 77)
## 224：「继续」的图（`assets/ui/result/<它>_*.png`）与字心。作者 16:06 定石键（罗马式箭头），两页同款；第 2 页的小钮也是石键。
## 补充二：英文小一号、字心左移（字尾离箭头的圆头留 25 px）
const CONTINUE_ART := "result/btn_stone"
const CONTINUE_LABEL_AT := Vector2(110, 38)
const CONTINUE_LABEL_AT_EN := Vector2(100, 38)
const CONTINUE_BLEED := 7.0
## 224（作者 16:32）：第一页的标题牌 —— 牌左上、大小；图比牌四周各大 7（2 倍分辨率，按图的 1x 大小缩着画）
const TITLE_PLATE_ART := "result/title_plate"
const TITLE_PLATE_AT := Vector2(608, 74)
const TITLE_PLATE_SIZE := Vector2(384, 72)
const TITLE_PLATE_ORIGIN := Vector2(-7, -7)
const TITLE_SIZE := 43
## NIGHT-01：日出的底边压在标题牌上沿
const DAWN_AT := Vector2(640, -12)
## 228（作者 17:33 选第三案）：第二页是回到基地的木头库间 —— 整屏一幅画（tone dark），标题刻在挂着的浅木牌上（墨字），「继续」换琥珀木牌
const STOREROOM_ART := "result/bg_storeroom"
const STORE_CONTINUE_ART := "result/btn_wood_continue"
## 228：标题木牌（`title_plank.json`）：图 396 × 114，牌在图内 (6, 36) 384 × 72，九宫格两头 60 不拉伸；字号 40
const PLANK_ART := "result/title_plank"
const PLANK_TITLE_SIZE := 40
## 228：第一页 → 第二页交叉淡出（从营门走回家里）
const PAGE_FADE_SEC := 0.35


func open(payload: Dictionary) -> void:
	_r = payload.get("result", flow.result)
	_step = 1
	_build()
	if _r != null and _r.pawn_lost > 0:
		tell(UiText.tn("pawn.lost", _r.pawn_lost) % _r.pawn_lost)     # PAWN-01
	show_map_notice()


## 177：撤离时第 1 步的「继续」—— 屏内重建成第 2 步（不加屏、不改 GameFlow）
func to_step(n: int) -> void:
	_step = n
	# 228：旧页挪进一层盖在新页上、淡出后丢掉；不动的时候（测试、关了动效）当场清
	var old: Control = null
	if UiMotion.enabled(flow.settings if flow != null else null) and is_inside_tree():
		old = Control.new()
		old.name = "PageFadeOut"
		old.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for c in get_children():
			if c != _own_notices:
				c.reparent(old, false)
	else:
		UiTheme.clear_children(self)
	_build()
	if old != null:
		add_child(old)
		UiMotion.fade(old, true, 1.0, 0.0, PAGE_FADE_SEC).finished.connect(old.queue_free)


## 现在第几步（战败、没账都算 1）
func step() -> int:
	return _step


## 账单的行名 → 到位的数（第 2 步没有账单：空）
func numbers() -> Dictionary:
	return _ledger.numbers() if _ledger != null else {}


## 224：第 1 步的账单（第 2 步 null）
func ledger() -> LedgerView:
	return _ledger


## 277 第 1 条：确认键 = 这一步的「继续」
func confirm_key(_space: bool) -> bool:
	if home_sheet() != null:     # RETURN-01：单子开着，不替他点「继续」
		return false
	if _continue == null or _continue.disabled or not _continue.is_visible_in_tree():
		return false
	_continue.pressed.emit()
	return true


## 224：这一步离开 / 往下走的那颗「继续」
func continue_button() -> Button:
	return _continue


func _build() -> void:
	_wh = null
	_area = null
	_plank = null
	_safe_view = null
	_ledger = null
	_continue = null
	_backdrop()
	if _r != null and not (_has_store_step() and _step == 2):
		_slab_screen(SLAB_EDGE, 1.0)     # 157 补充三：内容在一整块石板上；作者 2026-12-03：板铺满整屏，四周不露底色
		if flow.road != null:
			_build_road()
		else:
			_build_summary()
		return
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiTheme.margins(margin, PAGE_MARGIN, PAGE_MARGIN, PAGE_MARGIN, PAGE_MARGIN)
	_area = _painted_screen(STOREROOM_ART) if _r != null else _slab_screen(SLAB_EDGE, 1.0)     # 228：第二页是基地的木头库间
	_area.add_child(margin)
	# 反馈：仓库面板按自己的最小高度占满，把底部的继续按钮挤出窗口。内容放进竖向滚动，按钮钉在底下
	var outer := _vbox(10)
	margin.add_child(outer)
	if _r != null:
		_plank = _title_plank(UiText.t("result.store_title"))
		outer.add_child(_plank)
	var scroll := UiTheme.vscroll()
	outer.add_child(scroll)
	var col := _vbox(10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	if _r == null:
		col.add_child(_label(UiText.t("result.none"), 18, UiPalette.FG))
		col.add_child(_button(UiText.t("setup.main_menu"), flow.to_main_menu, 14))
		return
	# 177 第 2 步：带回来的棋盘（靠左）与仓库（贴右上角）；不写说明字。224 补充二：保险箱挪到第一页，中间那道分隔线删了
	_add_warehouse(col)
	_add_proceed(outer)
	var stored := int(flow.last_absorbed.get("stored", 0))     # 这一页的棋盘上看不到的
	if stored > 0:
		_wh.say.call_deferred(UiText.t("result.to_store") % stored)
	_black_hole()


#region DAILY-01 今天的路、这周的路的结算
const ROAD_AT := Vector2(150, 190)
const ROAD_BOARD := Vector2(760, 620)
const ROAD_SIDE_AT := Vector2(970, 230)
const ROAD_KEYS_AT := Vector2(970, 170)


## 只有一页：左边最后的背包，右边分是怎么来的、能复制的那一行；头一次撤离的钱写在下面，那件稀有回营再弹
func _build_road() -> void:
	var row := flow.road.row
	var page := _titled_page(_r.is_extracted())
	var stand := CenterContainer.new()
	stand.add_child(RoadSheet.board_view(SameRoad.board_of(row, flow.items), ROAD_BOARD))
	page.add_child(_place(stand, ROAD_AT, ROAD_BOARD))
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 24, 20, 24, 20)
	paper.name = "RoadScore"
	page.add_child(_place(paper, ROAD_SIDE_AT, Vector2(RoadSheet.SIDE_W + 48.0, 0)))
	var col := _vbox(14)
	paper.add_child(col)
	col.add_child(UiTheme.make_wrapped(UiText.t("road.name_" + String(row["kind"])) + "　" + String(row["key"]), 22, LedgerView.INK_LABEL, RoadSheet.SIDE_W))
	col.add_child(RoadSheet.score_rows(row))
	if bool(row.get("best", false)):
		col.add_child(UiTheme.make_label(UiText.t("road.new_best"), 18, LedgerView.INK_TOTAL))
	if row.has("gold"):
		var prize := _hbox(10)
		prize.name = "RoadPrize"
		prize.add_child(UiTheme.make_label(UiText.t("road.prize"), 18, LedgerView.INK_LABEL))
		prize.add_child(CoinLabel.make(int(row["gold"]), 20, LedgerView.INK_LABEL))
		col.add_child(prize)
	_continue = _continue_button(proceed)
	KeyWalk.home(_continue)
	page.add_child(_corner(_continue))
	var keys := SettleRow.new()
	page.add_child(_place(keys, ROAD_KEYS_AT, Vector2(INSIGHT_W, 0)))
	if _r.is_extracted():
		keys.add_act(&"copy", UiText.t("settle.copy"), _copy_road.bind(row)).name = "RoadCopy"
	var path := flow.lost_fight() if not _r.is_extracted() else ""
	if path != "":
		recap_key = keys.add_act(&"loss", UiText.t("settle.loss"), open_recap.bind(path))


func _copy_road(row: Dictionary) -> void:
	DisplayServer.clipboard_set(SameRoad.share_text(row["kind"], row["key"], row, flow.items))
	say(UiText.t("road.copied"))
#endregion


## 有没有第 2 步（置入仓库）：撤离了才有。224 补充二（作者 17:23）：战败永远没有第二页 —— 保险箱带出的直接进了仓库
## （[method MetaState.absorb]），放不下的才留在待置入的棋盘上、基地「仓库」页清
func _has_store_step() -> bool:
	return _r != null and _r.is_extracted()


## 224：按设计稿（1600 × 1000，屏幕正中对齐）摆一块
func _place(c: Control, at: Vector2, sz: Vector2) -> Control:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 0.5
	c.anchor_bottom = 0.5
	c.offset_left = at.x - 800.0
	c.offset_top = at.y - 500.0
	c.offset_right = c.offset_left + sz.x
	c.offset_bottom = c.offset_top + sz.y
	return c


## SETTLE-01：贴屏幕右下角
func _corner(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	c.offset_right = -CONTINUE_MARGIN.x
	c.offset_bottom = -CONTINUE_MARGIN.y
	c.offset_left = c.offset_right - CONTINUE_SIZE.x
	c.offset_top = c.offset_bottom - CONTINUE_SIZE.y
	return c


## 224：「继续」图按钮（字由代码写）；228：第一页石键、第二页琥珀木牌（同尺寸、同字心）
func _continue_button(handler: Callable, art: String = CONTINUE_ART) -> Button:
	var en := UiText.lang == "en"
	return UiTheme.make_art_text_button(UiText.t("menu.continue"), handler, art, CONTINUE_SIZE,
		CONTINUE_LABEL_AT_EN if en else CONTINUE_LABEL_AT, 28 if en else 34, CONTINUE_BLEED)


## 228：第二页顶上挂着的标题木牌 —— 九宫格（两头不拉伸），字写在牌面正中；牌是浅木（tone light）、墨字。
## 牌宽按字撑（至少图上那块 384），图上方 36 是两根麻绳
func _title_plank(text: String) -> Control:
	var meta := UiTheme.art_meta(PLANK_ART)
	var rect: Array = meta.get("plank_rect_in_image", [6, 36, 384, 72])
	var m: Array = meta.get("margin", [60, 54, 60, 20])
	var box := Control.new()
	box.name = "TitlePlank"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiTheme.set_tone(box, StringName(String(meta.get("tone", "light"))))
	var title := UiTheme.make_title_label(text, PLANK_TITLE_SIZE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	TextFit.shrink_label_height(title, float(rect[3]), PLANK_TITLE_SIZE)     # 258：牌面高是图定的，字高过它就缩回小档
	var tex := UiTheme.art_cached(PLANK_ART)
	var n: NinePatchRect = null
	if tex != null:
		n = UiTheme.nine_rect(tex, m)
		box.add_child(n)
	title.position = Vector2(float(rect[0]), float(rect[1]))
	box.add_child(title)
	_fit_plank(box, title, n, rect, m)
	# 测试报告 G03（英文大字号）：没进树时量的是默认字体，进树换上主题字后字变宽 —— 主题一换（进树当场）、字宽一变都按新宽重排牌面
	title.theme_changed.connect(_fit_plank.bind(box, title, n, rect, m))
	title.minimum_size_changed.connect(_fit_plank.bind(box, title, n, rect, m))
	return box


## 标题一行字的宽（按字体量；标签的最小宽不是字宽）
static func title_width(title: Label) -> float:
	var f := title.get_theme_font("font")
	return f.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x if f != null else title.get_minimum_size().x


## 牌面宽 = max(图的牌宽, 字宽 + 左右边距)，九宫图与字框跟着
static func _fit_plank(box: Control, title: Label, n: NinePatchRect, rect: Array, m: Array) -> void:
	var text_w := title_width(title)
	var plank := Vector2(maxf(float(rect[2]), text_w + float(m[0]) + float(m[2])), float(rect[3]))
	var img := Vector2(plank.x + 2.0 * float(rect[0]), plank.y + float(rect[1]) + 6.0)
	box.custom_minimum_size = img
	if n != null:
		n.size = Vector2(img.x, n.texture.get_size().y)
	title.size = plank


## 177 第 1 步（撤离）/ 唯一一步（战败）：账单全显了才露右边一栏、「继续」才可点
func _build_summary() -> void:
	var r := _r
	var extracted := r.is_extracted()
	var page := _titled_page(extracted)
	# 104：信力节奏的量尺（数值都是占位，作者打几局对着这一行调表）
	# 作者 10-26：单独的「导出信力 CSV」删了 —— 每局的信力记录随对局记录写进 calibration/runs_faith/，跟「导出平衡数据」一起打包
	if r.faith_pace != "" and faith_pace_shown(flow.settings):     # 301：开发包里、设置开了才摆
		var pace_row := _hbox(12)
		pace_row.set_meta(&"exempt_bare_text", "dev")     # 226 守门：开发量尺
		pace_row.add_child(_label(r.faith_pace, 13, LedgerView.INK_DIM))
		page.add_child(_place(pace_row, Vector2(300, 906), Vector2(900, 40)))
	if _has_store_step():
		page.add_child(_place(_steps(), STEPS_AT, Vector2(SIDE_SIZE.x, 40)))
	_ledger = LedgerView.new()
	_ledger.setup(r, int(flow.last_absorbed.get("lit", 0)))
	page.add_child(_place(_ledger, LEDGER_AT, LedgerView.LEDGER_SIZE))
	_add_haul(page)
	_add_notes(page)
	_add_replays(page)
	_continue = _continue_button(to_step.bind(2) if _has_store_step() else proceed)
	KeyWalk.home(_continue)
	page.add_child(_corner(_continue))
	if _ledger.is_revealed():
		_on_revealed()
	else:
		_continue.disabled = true
		_side.visible = false
		_ledger.revealed.connect(_on_revealed)


func _on_revealed() -> void:
	if is_instance_valid(_side):
		_side.visible = true
	if is_instance_valid(_continue):
		_continue.disabled = false
		KeyWalk.turn_to(_continue)     # 数账时它灰着，框停在了别处
	if is_instance_valid(_loss):
		_fill_loss(flow.lost_fight())


## 第几步：1 结算 — 2 置入仓库
func _steps() -> Control:
	var row := UiTheme.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 2:
		var well := PanelContainer.new()
		UiTheme.art_panel(well, SIDE_INSET, 12)
		well.mouse_filter = Control.MOUSE_FILTER_IGNORE
		well.add_child(UiTheme.make_label(UiText.t("settle.step%d" % (i + 1)), 18, LedgerView.INK_LABEL if i == 0 else LedgerView.INK_DIM))
		row.add_child(well)
	return row


#region 中间：带回来的棋盘；战败是输在哪，丢掉的变灰、保住的留颜色
func _add_haul(page: Control) -> void:
	recap_key = null
	_loss = null
	var box := side_box(PanelContainer.new())
	box.name = "Haul"
	page.add_child(_place(box, HAUL_AT, HAUL_SIZE))
	var col := UiTheme.vbox(10)
	box.add_child(col)
	var lost := not _r.is_extracted()
	var path := flow.lost_fight() if lost else ""
	if path != "":
		col.add_child(_loss_head(path))
	else:
		col.add_child(_section_head(UiText.t("loss_ledger.lost" if lost else "settle.haul"), 22))
	col.add_child(_rule_line())
	var middle := CenterContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(middle)
	var board := _haul_board()
	if board != null:
		var room := HAUL_ROOM - Vector2(0, (170.0 if not _r.safe_items.is_empty() else 0.0) + (40.0 if _loss != null else 0.0))     # 给底下的托付、上面的输在哪让出来
		var frame := RoadSheet.board_view(board, room)
		frame.name = "HaulFrame"
		if lost:
			(frame.get_child(0) as InventoryView).dim_filter = _kept
		middle.add_child(frame)
	_add_safe(col)


## 撤离的是第 2 步要置入的那块；战败的是倒下时背着的那块
func _haul_board() -> GridInventory:
	if _r.is_extracted():
		return flow.meta.board
	return flow.run.board if flow.run != null and flow.run.run_id == _r.run_id else null


## 战败时这一件保住了没有
func _kept(item: ItemInstance) -> bool:
	return not String((_r.destinations.get(item.uid, {}) as Dictionary).get("target", "")) in ["lost", RunResult.TARGET_RECLAIMED]


## LOSS-01：倒在谁手里、最重的一下（账单全显了再读回放），右边【看看这一场】
func _loss_head(path: String) -> Control:
	var row := UiTheme.hbox(14)
	row.name = "Loss"
	_loss = UiTheme.vbox(2)
	_loss.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loss.add_child(_section_head(UiText.t("settle.loss"), 22))
	row.add_child(_loss)
	recap_key = UiTheme.make_stone_button(UiText.t("recap.title"), open_recap.bind(path), true, Vector2(170, 48), 20)
	recap_key.name = "RecapKey"
	recap_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(recap_key)
	row.custom_minimum_size.y = 72.0
	return row
#endregion


## 石板上的一页：标题牌（撤离 / 战败），夜里打赢了首领的上面升起太阳
func _titled_page(extracted: bool) -> Control:
	var page := Control.new()
	page.name = "Page1"
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	UiTheme.set_tone(page, UiTheme.TONE_LIGHT)     # 石板是浅底：标题墨字
	# 作者 16:32「去掉所有界面里的裸露文字」：标题刻进标题牌（半透明，直接画在石板上），副标题（章节 · 结局）删掉
	if _r.dawn:
		page.add_child(_place(DawnSun.new(), DAWN_AT, DawnSun.SIZE))     # NIGHT-01：夜里打赢了首领，标题牌后面升起太阳
	var plate := UiTheme.picture(UiTheme.art_cached(TITLE_PLATE_ART), TextureRect.STRETCH_SCALE)     # 补充二：图是 2 倍分辨率，按牌的 1x 大小缩着画
	plate.name = "TitlePlate"
	page.add_child(_place(plate, TITLE_PLATE_AT + TITLE_PLATE_ORIGIN, TITLE_PLATE_SIZE - TITLE_PLATE_ORIGIN * 2.0))
	var title := UiTheme.make_title_label(UiText.t("result.extracted") if extracted else UiText.t("result.defeat"), TITLE_SIZE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.set_meta(&"exempt_bare_text", "TitlePlate")     # 226 守门：字摆在同位置那块标题牌图上
	page.add_child(_place(title, TITLE_PLATE_AT, TITLE_PLATE_SIZE))
	return page


var recap_key: Button = null
var _loss: VBoxContainer = null


## 对手的头像、名字，最重的一下是哪件、多少
func _fill_loss(path: String) -> void:
	var doc := RunReplays.read(path)
	var result := RunReplays.result_of(path, doc, _known_buffs()) if not doc.is_empty() else null
	if result == null:
		return
	var foe: Dictionary = doc.get("enemy_content", {})
	var face := Nameplate.enemy_face(StringName(String(foe.get("enemy", ""))))
	if face != null:
		var pic := UiTheme.picture(face, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		pic.custom_minimum_size = Vector2.ONE * 68.0
		_loss.get_parent().add_child(pic)
		_loss.get_parent().move_child(pic, 0)
	var line := UiTheme.hflow(14)     # 英文大字号一行放不下就折行，不把这一栏撑宽
	line.add_child(UiTheme.make_label(_enemy_name(foe), 19, LedgerView.INK_LABEL))
	var top := FightRecap.of(result).heaviest(result.duration)
	if not top.is_empty():
		line.add_child(UiTheme.make_label(UiText.t("settle.heaviest"), 17, LedgerView.INK_DIM))
		line.add_child(UiTheme.make_label(DamageMeter.label(DamageMeter.ITEM, int(top[1]), RunReplays.names_in(doc, 1), result.buffs), 19, LedgerView.INK_LABEL))
		line.add_child(UiTheme.make_label(str(StatMath.to_int(int(top[2]))), 21, LedgerView.INK_TOTAL))
	_loss.add_child(line)


## 去回放簿看输掉的那一场，先看谁出了力、挨在哪里
func open_recap(path: String) -> void:
	if not ReplayBookScreen.opener.is_valid():
		return
	ReplayBookScreen.opener.call(path)
	ReplayBookScreen.current.show_view(FightRecap.POWER)


## P06-3 r2：战败页「逐件去向」，右边一栏最下面一段（[P06ParcelLedger] 分组）。只读；没有可列的（空手倒下）不摆
var _detail: VBoxContainer = null
var _detail_groups: Array = []


func _add_detail() -> void:
	_detail = null
	_detail_groups = P06ParcelLedger.groups(_r, flow.items)
	if _detail_groups.is_empty():
		return
	_detail = _note("LossDetail", UiText.t("loss_ledger.show"))
	for g: Dictionary in _detail_groups:
		var head := _section_head(UiText.t("loss_ledger." + String(g["key"])), 18)
		head.set_meta(&"group", String(g["key"]))
		_detail.add_child(head)
		for row: Dictionary in g["rows"]:
			var line := UiTheme.make_wrapped(P06ParcelLedger.row_text(row), NOTE_PX, LedgerView.INK_LABEL, NOTE_W)
			line.set_meta(&"group", String(g["key"]))
			_detail.add_child(line)


func detail() -> VBoxContainer:
	return _detail


func detail_groups() -> Array:
	return _detail_groups


## 明细里显示的字，按行（组头 + 各行）
func detail_texts() -> PackedStringArray:
	var out := PackedStringArray()
	if _detail != null:
		for c in _detail.get_children():
			if c is Label and c.has_meta(&"group"):
				out.append((c as Label).text)
	return out


## 319：右边一栏。最上面见识和这一局的委托合成一张（作者 2026-12-03 选 C：见识画成一根分数尺，档位刻在尺上；
## 委托一单一行，阵营图钉 + 名字 + 右边的状态），下面这一趟有什么写什么；一栏放不下时整栏滚
const INSIGHT_W := 364.0
const NOTE_W := INSIGHT_W - 2.0 * SIDE_PAD
const NOTE_PX := 17
var _insight: Control = null
var _side: ScrollContainer = null
var _notes: VBoxContainer = null
## 作者 2026-12-04 选 D：纸签换成刻进石板的浅凹槽（`inset`），字换成账单同款宋体（作者 12-04「和结算面板字体统一」）
const SIDE_INSET := "inset"
const SIDE_PAD := 18


func _add_notes(page: Control) -> void:
	_insight = null
	_side = UiTheme.vscroll()
	_side.name = "Side"
	page.add_child(_place(_side, SIDE_AT, SIDE_SIZE))
	_notes = UiTheme.vbox(14)
	_notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_child(_notes)
	var rules := ScoreRules.load_rules()
	var sheet := side_sheet(_r if not rules.insight_ladder.is_empty() else null, rules, flow.meta.insight, flow.tech_target_line(),
		flow.last_commissions.merged({"cargo": flow.last_cargo}), flow.meta)     # 统一教程 D2：切片也发见识
	if sheet != null:
		_insight = sheet.find_child("Insight", true, false) as Control
		_notes.add_child(sheet)
	_add_statue()
	_add_closing()
	var reward := tutorial_reward_panel(flow.last_tutorial_reward, flow.items)
	if reward != null:
		_notes.add_child(reward)
	_add_feats()
	_add_later()
	_add_mark()
	_add_trophy()
	_add_detail()


## 右边一栏加一段，返回往里写字的那一列
func _note(id: String, title: String) -> VBoxContainer:
	var box := side_box(PanelContainer.new())
	box.name = id
	var col := UiTheme.vbox(6)
	box.add_child(col)
	if title != "":
		col.add_child(_section_head(title, 20))
	_notes.add_child(box)
	return col


## 左下角：回放这一局打过的仗
func _add_replays(page: Control) -> void:
	if not ReplayBookScreen.opener.is_valid() or RunReplays.count(flow.replays_dir()) == 0:
		return
	var b := UiTheme.make_stone_button(UiText.t("replays.open"), func() -> void: ReplayBookScreen.opener.call(""), true, Vector2(130, 50), 20)
	b.name = "Replays"
	page.add_child(_place(b, FOOT_AT, Vector2(130, 50)))


## 这一趟头一回得到的成就
func _add_feats() -> void:
	if _r == null or _r != flow.result or flow.last_feats.is_empty():
		return
	var col := _note("Feats", UiText.t("meta.sub_achievements"))
	for def in flow.last_feats:
		col.add_child(UiTheme.make_wrapped(Names.of(def), 19, LedgerView.INK_LABEL, NOTE_W))
		col.add_child(UiTheme.make_wrapped(Names.description_of(def), 16, LedgerView.INK_DIM, NOTE_W))


## RULE-RUN-01：守住了规矩，写一句
func _add_mark() -> void:
	if _r == null or _r != flow.result or flow.last_mark == &"":
		return
	_note("RuleMark", UiText.t("settle.mark")).add_child(UiTheme.make_wrapped(UiText.t("rule.kept") % BoardVow.name_of(flow.last_mark), NOTE_PX, LedgerView.INK_LABEL, NOTE_W))


## LATER-01：撤离时才知道结果的那件事
func _add_later() -> void:
	if _r == null or _r.later == "":
		return
	_note("LaterLine", UiText.t("settle.later")).add_child(UiTheme.make_wrapped(_r.later, NOTE_PX, LedgerView.INK_LABEL, NOTE_W))


## TROPHY-01：搬回来的大件
func _add_trophy() -> void:
	if _r == null or _r != flow.result:
		return
	var rows: Array[String] = []
	if _r.first.has("trophy"):     # 接着走之前先送回营的
		rows.append(_trophy_text(String(_r.first["trophy"]), int(_r.first.get("trophy_gold", 0))))
	if not flow.last_trophy.is_empty():
		rows.append(_trophy_text(String(flow.last_trophy["id"]), int(flow.last_trophy["gold"])))
	if rows.is_empty():
		return
	_note("TrophyHome", UiText.t("settle.trophy")).add_child(UiTheme.make_wrapped("\n".join(rows), NOTE_PX, LedgerView.INK_LABEL, NOTE_W))


func _trophy_text(id: String, gold: int) -> String:
	return UiText.t("trophy.home") % [Names.of(flow.items.get_def(StringName(id))), gold] + ("\n" + UiText.t("trophy.placed") if gold == Trophies.FIRST else "")


const StatuePick := preload("res://ui/game/statue_pick.gd")
const GallerySheet := preload("res://ui/game/gallery_sheet.gd")
var _statue: PanelContainer = null
var _statue_sheet: Control = null


## GALLERY-01「做成雕像」：一局最多一座，不点就是跳过
func _add_statue() -> void:
	_statue = null
	if _r == null or _r != flow.result or not flow.statue_open():
		return
	_statue = side_box(PanelContainer.new())
	_statue.name = "Statue"
	var col := UiTheme.vbox(6)
	_statue.add_child(col)
	var w := NOTE_W
	var price: int = flow.meta.gallery.cost()
	var b := UiTheme.make_stone_button(UiText.t("gallery.make"), open_statue_pick, true, Vector2(w, 44), 20)
	b.name = "Make"
	b.disabled = flow.meta.funds < price
	col.add_child(b)
	if price == 0:
		var free := UiTheme.make_wrapped(UiText.t("gallery.free"), 17, LedgerView.INK_LABEL, w)
		free.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(free)
	else:
		var coin := CoinLabel.make(price, 17, LedgerView.INK_LABEL)
		coin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(coin)
	_notes.add_child(_statue)


func open_statue_pick() -> void:
	var pick := StatuePick.new()
	pick.setup(flow.statue_options, flow.items)
	pick.chosen.connect(choose_statue)
	_statue_sheet = GallerySheet.open(self, UiText.t("gallery.make"), pick)


func choose_statue(from: Dictionary) -> void:
	var why := flow.make_statue(from)
	if is_instance_valid(_statue_sheet):
		_statue_sheet.close()
	var text := why
	if why == "":
		var made: Dictionary = flow.meta.gallery.statues[-1]
		text = UiText.t("gallery.made" if MetaState.Gallery.placed(made) else "gallery.made_shelf")
	var w := NOTE_W
	if why == "":
		UiTheme.clear_children(_statue)
	var done := UiTheme.make_wrapped(text, 18 if why == "" else 15, LedgerView.INK_TOTAL, w)
	done.name = "StatueDone"
	var into: Node = _statue if why == "" else _statue.get_child(0)
	into.add_child(done)


const VaultPanelScript := preload("res://ui/game/vault_panel.gd")
var _closing: PanelContainer = null


## VAULT-01：闭展的二选一（[code]CollectorVault[/code]）。不选也能走，营地的宝库页里接着选
func _add_closing() -> void:
	_closing = null
	if _r == null or _r.exhibit_total <= 0 or flow.meta.vault.closings.is_empty():
		return
	_closing = side_box(PanelContainer.new())
	_closing.name = "Closing"
	_closing.add_child(VaultPanelScript.closing_box(flow.meta.vault, choose_closing, LedgerView.INK_LABEL, NOTE_W))
	_notes.add_child(_closing)


func choose_closing(path: String) -> void:
	var auction := int(flow.meta.vault.closings[0]["auction"]) if not flow.meta.vault.closings.is_empty() else 0
	var why := flow.settle_closing(path)
	var text := why
	if why == "":
		text = UiText.t("vault.kept") if path == MetaState.CollectorVault.PATH_VAULT else UiText.t("vault.sold") % auction
	UiTheme.clear_children(_closing)
	if why != "":
		_closing.add_child(VaultPanelScript.closing_box(flow.meta.vault, choose_closing, LedgerView.INK_LABEL, NOTE_W))
		(_closing.get_child(0) as Control).add_child(UiTheme.make_wrapped(why, 15, LedgerView.INK_DIM, NOTE_W))
		return
	var done := UiTheme.make_wrapped(text, 18, LedgerView.INK_TOTAL, NOTE_W)
	done.name = "ClosingDone"
	_closing.add_child(done)


## 见识段 + 刻线 + 委托段放在一张纸上；[param r] 为 null（不发见识）只摆委托；两段都没有返回 null
static func side_sheet(r: RunResult, rules: ScoreRules, balance: int, target: String, got: Dictionary, meta: MetaState) -> PanelContainer:
	var ins: Control = insight_panel(r, rules, balance, target) if r != null else null
	var cm: Control = commission_panel(got, meta)
	if ins == null and cm == null:
		return null
	var box := side_box(PanelContainer.new())
	box.name = "SideSheet"
	var col := UiTheme.vbox(6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(col)
	if ins != null:
		col.add_child(ins)
	if ins != null and cm != null:
		col.add_child(_rule_line())
	if cm != null:
		col.add_child(cm)
	return box


## 左栏的底：刻进石板的一块浅凹槽（`inset`，九宫格边 10）。字跟主题走，和账单同款宋体（段头用粗体变体）
static func side_box(p: PanelContainer) -> PanelContainer:
	UiTheme.art_panel(p, SIDE_INSET, SIDE_PAD)
	UiTheme.set_tone(p, UiTheme.TONE_LIGHT)
	return p


static func _ink(text: String, px: int, color: Color) -> Label:
	return UiTheme.make_label(text, px, color)


## 两段之间一道刻线（2 像素的墨色细条）
static func _rule_line() -> Control:
	var line := ColorRect.new()
	line.color = Color(LedgerView.INK_LABEL, 0.35)
	line.custom_minimum_size = Vector2(0, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := MarginContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(0, 14)
	line.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	holder.add_child(line)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return holder


## 段头（见识 / 委托）
static func _section_head(text: String, px: int) -> Label:
	var head := UiTheme.make_label(text, px, LedgerView.INK_TOTAL)
	head.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	return head


## 336：这一局带着的委托各一行（阵营图钉、名字、状态）。没带委托返回 null
static func commission_panel(got: Dictionary, meta: MetaState) -> VBoxContainer:
	var rows := commission_rows(got, meta)
	if rows.is_empty():
		return null
	var col := UiTheme.vbox(6)
	col.name = "Commissions"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_section_head(UiText.t("meta.tab_commissions"), 20))
	for row: Dictionary in rows:
		col.add_child(_commission_row(row))
	return col


## 委托名字格至少这么宽（折行时按它排）
const NAME_MIN_W := 96.0


static func _commission_row(row: Dictionary) -> HBoxContainer:
	var h := UiTheme.hbox(6)
	h.name = "Row_" + String(row["id"])
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pin_name := "commission/pin_" + String(row["faction"])
	if String(row["faction"]) == "" or not ResourceLoader.exists(UiTheme.asset_root + pin_name + ".png"):
		pin_name = "commission/pin_empty"
	var pin := UiTheme.picture(UiTheme.art_cached(pin_name), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	pin.custom_minimum_size = Vector2(12, 16)
	pin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(pin)
	var nm := _ink(String(row["name"]), 16, LedgerView.INK_LABEL)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART     # 测试 v10.72：英文大字号长名字折行写全，不截省略号、不靠悬停
	nm.custom_minimum_size.x = NAME_MIN_W
	h.add_child(nm)
	if String(row["state"]) == "ready":
		h.add_child(_stamp(UiText.t("result.com_ready")))
	elif String(row["state"]) == "void":
		h.add_child(_stamp(UiText.t("result.com_void")))     # NOTE-02
	elif String(row["state"]).begins_with("cargo."):
		h.add_child(_stamp(UiText.t(String(row["state"]))))     # CARGO-01
	else:
		h.add_child(_ink(UiText.t("commission.progress") % [int(row["done"]), int(row["need"])], 15, LedgerView.INK_DIM))
	return h


## 「已完成」朱印小章：字在一圈红框里
static func _stamp(text: String) -> ReferenceRect:
	var r := ReferenceRect.new()
	r.name = "Stamp"
	r.editor_only = false
	r.border_color = LedgerView.INK_TOTAL
	r.border_width = 2.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := _ink(text, 15, LedgerView.INK_TOTAL)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.add_child(l)
	r.custom_minimum_size = l.get_minimum_size() + Vector2(12, 2)
	return r


## 这一局有进展的委托各一条：{id, name, faction, state, done, need}；state = ready 办完了（等回委托页点【完成】）/ progress 有进展没办完。
## 作者 12-04：只列这一局有进展的；办完盖「已完成」章，没办完写 N/M；每份委托只有一件事（没有多步）
static func commission_rows(got: Dictionary, meta: MetaState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if meta == null:
		return out
	var rows: Array = got.get("rows", [])
	for t in got.get("tracked", []):
		var cid := StringName(String((t as Dictionary).get("id", "")))
		var d := Commissions.def(cid)
		if d == null or d.stages.is_empty():
			continue
		if not rows.any(func(r: Dictionary) -> bool: return String(r.get("id", "")) == String(cid)):
			continue     # 这一局没进展：不列
		var need := maxi(1, d.stages[0].count)
		var row := {"id": cid, "name": Names.of(d), "faction": String(d.faction) if d.partner == &"" else "gold", "state": "progress", "done": 0, "need": need}
		if Commissions.is_ready(meta.commissions, cid):
			row["state"] = "ready"
			row["done"] = need
		elif meta.commissions.state_of(cid) == CommissionBook.TAKEN:
			row["done"] = mini(need, int(meta.commissions.entry(cid).get("progress", 0)))
		else:
			continue     # 已结案（营地交货当场结案，出征里碰不到）
		out.append(row)
	for v: Dictionary in got.get("void", []):     # NOTE-02：借的货捆没带回来
		out.append(v.merged({"state": "void", "done": 0, "need": 1}))
	var goods: Dictionary = got.get("cargo", {})     # CARGO-01：捎的货怎么了
	if not goods.is_empty():
		var id := StringName(String(goods["id"]))
		out.append({"id": id, "name": String(goods["name"]), "faction": String(Cargo.faction_of(id)), "state": "cargo.end_" + String(goods["end"]), "done": 0, "need": 1})
	return out


## 统一教程 B（方案 §9.1）：这一段教程的固定奖励 —— 和账单里的战利品分开摆。金币是一枚金币 + 数，道具只摆图。
## [param got] = [member GameFlow.last_tutorial_reward]；什么也没发返回 null
const REWARD_PIC := 40.0


static func tutorial_reward_panel(got: Dictionary, items: ItemDatabase) -> PanelContainer:
	var ids: Array = got.get("items", [])
	var funds := int(got.get("funds", 0))
	if funds <= 0 and ids.is_empty():
		return null
	var box := side_box(PanelContainer.new())
	box.name = "TutorialReward"
	var col := UiTheme.vbox(6)
	box.add_child(col)
	col.add_child(_section_head(UiText.t("result.tutorial_reward"), 20))
	if funds > 0:
		col.add_child(CoinLabel.make(funds, 20, LedgerView.INK_TOTAL))
	var row := HFlowContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(row)
	for id in ids:
		var def := items.get_def(StringName(String(id))) if items != null else null
		if def == null:
			continue
		var pic := UiTheme.picture(ItemPainter.art_of(def), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		pic.custom_minimum_size = Vector2(REWARD_PIC, REWARD_PIC)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
	if int(got.get("pending", 0)) > 0:
		col.add_child(UiTheme.make_wrapped(UiText.t("result.tutorial_pending") % int(got["pending"]), 15, LedgerView.INK_DIM, NOTE_W))
	return box


## 见识段：「见识 +N」右边是余额，下面一根分数尺（[ResultScoreRule]：到了的档菱形填红），追踪的科技另起一行。
## [param target] = 追踪的科技还差什么（[method GameFlow.tech_target_line]；空 = 不写）
static func insight_panel(r: RunResult, rules: ScoreRules, balance: int, target: String = "") -> VBoxContainer:
	var col := UiTheme.vbox(6)
	col.name = "Insight"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 测试 v10.68：英文大字号「Insight +0 Bank 0」一行放不下时余额折到下一行，凹槽不再撑宽贴到账单
	var top := HFlowContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head := _section_head(UiText.t("result.insight_gain") % r.insight, 22)
	head.name = "Gain"
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	var bal := _ink(UiText.t("result.insight_left") % balance, 17, LedgerView.INK_LABEL)
	bal.name = "Balance"
	top.add_child(bal)
	col.add_child(top)
	var bar := ResultScoreRule.new()
	bar.name = "ScoreRule"
	bar.setup(r.score, rules.insight_ladder)
	col.add_child(bar)
	if target != "":     # 319 D：追踪的科技
		var t := UiTheme.make_wrapped(target, 15, LedgerView.INK_LABEL, NOTE_W)
		t.name = "Target"
		col.add_child(t)
	return col


## 281 寂灭的路（三）：献祭回来的这一局，带回来的寂灭上放一次黑洞（B 劈开，[JimieBlackHole]）
func _black_hole() -> void:
	if _r == null or _r.reason != JimiePath.REASON or _wh == null or flow.meta.board == null:
		return
	if not UiMotion.enabled(flow.settings):
		return
	for v in flow.meta.board.items():
		var inst := v as ItemInstance
		if inst != null and inst.def.id == JimiePath.RED:
			JimieBlackHole.cover(_wh.board_view(), inst.uid)
			return


## 224：第 2 步的仓库面板 —— 石键小钮，「继续」放进同一行的右端（右沿对齐仓库区右沿）。
## 补充二：带回来的棋盘格子 72，仓库格子按剩下的宽高放大（[method WarehousePages.fit]）
func _add_warehouse(col: VBoxContainer) -> void:
	_wh = WarehousePanelScript.new()
	_wh.art_buttons = true
	_wh.board_cell = BOARD_CELL
	_wh.setup(flow, font)
	_wh.home_asked.connect(open_home_tidy.bind(_wh))     # RETURN-01
	_wh.same_asked.connect(tidy_as_before)
	_wh.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_wh)
	if _area != null:     # 量石板内容区（锚在屏上，不随内容变）；量滚动区会被仓库撑宽、越放越大
		_area.resized.connect(_fit_shelf.bind(_area))
		_fit_shelf(_area)


## SETTLE-01【照这样收拾】：按上回记下的做法一次做完，摊开的是做完的小结，那里能【全部退回】；放不下就停在单子上说差几格
func tidy_as_before() -> void:
	var page := open_home_tidy(_wh)
	page.find_child("HomeTidySheet", true, false).go()


## 补充二：仓库格子吃满带回来的棋盘右边剩下的宽、按钮行上面剩下的高（[param area] = 石板内容区，扣掉四边 [constant PAGE_MARGIN]）
func _fit_shelf(area: Control) -> void:
	if _wh == null or not is_instance_valid(area) or area.size.x <= 0.0:
		return
	var used: float = _wh.rack_room()
	if flow.meta.board != null:
		used += BOARD_CELL * maxi(CharacterDef.BOARD_MAX_W, flow.meta.board.size.x) + 2.0 * WarehousePanelScript.BOARD_FRAME_PAD + WarehousePanelScript.ROW_GAP     # 255 补充一：带回来的棋盘占九格宽的位子
	used += WarehousePanelScript.ROW_GAP + 4.0     # 228：仓库右对齐那块空位两边各一道行距（原来少算一道，第二页铺满整屏后仓库顶出右沿）
	used += WarehousePanelScript.RESULT_SHELF_RIGHT + WarehousePanelScript.ROW_GAP     # 木架框离右沿那块空，和它前面那道行距
	var w := area.size.x - 2.0 * PAGE_MARGIN - used
	var top := _plank.custom_minimum_size.y + 10.0 if is_instance_valid(_plank) else 0.0     # 228：标题木牌那一行
	var h := area.size.y - 2.0 * PAGE_MARGIN - top - CONTINUE_SIZE.y - 2.0 * CONTINUE_BLEED - 10.0 - 12.0 - WarehousePanelScript.RESULT_SHELF_TOP     # 按钮行、行距、分页签顶上那点空、离挂钉板那点空
	_wh.shelf().fit(w, h)


## 092：托付（保险箱）里的单独一格，摆在棋盘下面，战败也在。皮带框 + 格缝同背包棋盘（227）
func _add_safe(col: VBoxContainer) -> void:
	if _r.safe_items.is_empty():
		return
	col.add_child(_rule_line())
	var row := UiTheme.hbox(26)
	col.add_child(row)
	row.add_child(_section_head(UiText.t("loss_ledger.entrusted"), 20))
	_safe_view = InventoryView.make(_safe_display(_r), font)
	var pad := Vector2.ONE * 2.0 * WarehousePanelScript.BOARD_FRAME_PAD
	var fit := (SAFE_ROOM - pad) / Vector2(_r.safe_size.max(Vector2i.ONE))
	_safe_view.cell_px = minf(SAFE_CELL, floorf(minf(fit.x, fit.y)))
	var frame := WarehousePanelScript.framed(_safe_view, "SafeFrame")
	BoardFrame.mark(_safe_view, frame)     # 227：皮带框 + 浅色格缝
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(frame)


## 「继续」（[method proceed]）：224 起放进仓库面板按钮行的右端（作者 16:32：序章之间那句「下面直接进…」也删了）
func _add_proceed(outer: VBoxContainer) -> void:
	_continue = _continue_button(proceed, STORE_CONTINUE_ART)     # 228：琥珀木牌
	KeyWalk.home(_continue)
	if _wh != null:
		_wh.store_key().pressed.connect(func() -> void:
			if _wh.store_key().disabled:
				KeyWalk.turn_to(_continue))     # 都收好了：下一下是继续
	var row: HBoxContainer = _wh.button_row() if _wh != null else null
	if row == null:
		outer.add_child(_continue)
		return
	# 按钮行挪到滚动区外、钉在底下（反馈：仓库别把它挤出窗口），宽度跟着仓库面板 —— 「继续」右沿对齐仓库区右沿
	row.get_parent().remove_child(row)
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	outer.add_child(row)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(_continue)
	var wh: Control = _wh
	var follow := func():
		if is_instance_valid(row) and is_instance_valid(wh):
			row.custom_minimum_size.x = wh.size.x
	wh.resized.connect(follow)
	follow.call()


## 092：结算屏上画的保险箱：按 RunResult 记下的布局重摆一份只看的（实例已经进了局外，这里另造）
static func _safe_display(r: RunResult) -> GridInventory:
	var grid := GridInventory.new(r.safe_size, 0, false)
	for entry in r.safe_layout:
		var inst := ItemInstance.create(entry["def"], int(entry["rotation"]))
		if not grid.place(inst, entry["origin"], int(entry["rotation"])):
			grid.try_add(inst, true)
	return grid


## 结算屏上的保险箱格子（测试直接读）
func safe_view() -> InventoryView:
	return _safe_view


## 一键置入（测试直接调）
func store_all() -> Dictionary:
	return _wh.store_all() if _wh != null else {"moved": 0, "left": 0, "stuck": ""}


## 「继续」：去局外
func proceed() -> void:
	flow.finish_result()     # 统一教程（方案 2026-11-18 §2）：教程段打完也回基地，下一段由玩家出战


## 301：结算页摆不摆信力那一行 —— 开发包、且开发设置「信力记录」开着（默认关）
static func faith_pace_shown(settings: GameSettings) -> bool:
	return GameSettings.dev_build() and settings != null and settings.faith_pace_shown
