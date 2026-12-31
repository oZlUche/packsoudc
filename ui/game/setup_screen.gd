## 开局（M6，架构文档 8 节；058 第 2 条，报告 067）：挑一章、挑角色、往初始包里拖仓库的东西、定个种子，出发。
##
## 161（作者定）：拆成三页，一次只看一页、状态都在屏的字段里（换页不丢）：
## **一 选角色**（角色列表、角色卡 —— 名牌 + 生命 / 耐力方块 + 体力爱心 + 技能、这个角色的棋盘预览只看不拖）→
## **二 配道具**（预设装备、可拖的棋盘、地上、仓库 —— 仓库只在这一页）→ **三 选地图与难度**（模式、规模、难度、种子、出发摘要）。
## 180（作者 2026-10-17）：第三页改成 左 地图（一级）与规模（二级，选中的图下面展开）| 中 化开的地图预览（[MapPreview]）|
## 右 出发摘要 + 当前难度（〇级收成「开启挑战」铜牌；大字数字、加减两颗键、每升一级红字列出这一级的挑战）。序章不进列表（只出现一次），种子玩家看不见
## （进第三页随机取；调试台能指定下一局的，[member GameFlow.next_run_seed]）；上次挑的图、规模、难度记在局外旗标里，下次默认它们
## 每页右下角两颗大按钮：继续 / 出发（Enter）、返回（Esc；第一页的返回 = 回基地，264 §五）。[method page] / [method next_page] / [method prev_page]。
##
## 第二页：中间是这个角色的棋盘（初始包已经摆好），右边是仓库的格子：从仓库往包里拖，**放得进的就是带的** ——
## 带入的真正限制是初始包的空间；件数 / 稀有度上限是角色的字段（默认不限），出发时查。
## 包不能带入：仓库里本来没有包（局外只收非包，`MetaState.keeps`），仓库的格子也不收包（同一条规则接在 `accept_filter` 上）。
## 拖上棋盘那一刻东西就离开了仓库；出发时存 meta，返回基地就放回去。
## 所有动作都是公开方法（[method choose_chapter]、[method choose_character]、[method carry_in]、[method store]、[method depart]、[method cancel]），按钮只是调它们；测试直接调。
##
## **地上**（090，作者定）：上一局带回来、还没置入的东西（`MetaState.board`）进这一屏时挪进中间的地上（记住各自原位）。
## 往包里拖 = 带上、往仓库拖 = 置入、留着的**出发就没了**；返回基地则原样放回带回来的棋盘（视为没发生过移动）。
## 仓库的东西进不了地上（会丢）。
##
## 没有角色定义时和没有章节一样：一条红字，开不了（140：作者数据里有三个角色，「按第一套开局装备开」的老路只留在 core 给测试）。
##
## **预设装备**（096，作者定）：角色之下一栏「预设装备」—— 不带 / 强攻（伤害高）/ 坚守（防御高）……（`LoadoutDef.preset`，数据里加一份就多一套）。
## 挑一套就把它的道具免费放进初始包：不从仓库拿、不算带入预算与件数上限、拖不进仓库 / 地上（只能在棋盘上挪），出发时带着走。
## 预设是底线（094）：仓库空也有一套能打的
##
## **383（作者 2026-11-22 23:49 定）**：还是三屏、顺序照旧 —— 一 出征准备（选人、吃饭、选神三条折叠横条 [FoldCard]，进来都折叠、
## 沿用上一局的选择，同一时间只展开一条）→ 二 配道具（多了科技每局发的随身技能，原在基地军需牌上）→ 三 地图、难度、材料倾向
##（材料倾向从原第四页「本次准备」挪来，仍跟着选中的地图变）。原第四页取消；科技的局外加成并进角色卡的数字，悬停看来源
extends GameScreen

## 地上容器的 id（局外的 100 / 101 之外）
const STASH_ID := 110
## 225：包架空、棋盘上也没包时军需官发的那只（最差的包）
const FALLBACK_BAG := &"sack"

var chapter_index: int = 0
var character_index: int = 0
## 096：挑的预设套在 [method GameFlow.presets] 里的下标；-1 = 不带
var preset_index: int = -1
## 096：棋盘上预设套的实例 uid → true（不算带入、不能拖去仓库）
var _preset_uids: Dictionary = {}
## 切片 v6.14 U02：棋盘上的章节补给（[member ChapterDef.starting_items]）—— 也记在 [member _preset_uids] 里（只能在棋盘上挪），出发时按它少发
var _supply_uids: Dictionary = {}
var _preset_btns: Array[Button] = []
var _preset_box: BoxContainer = null
## 285：挑着的那套（[member preset_index] 是它在这一章能列的那几套里的下标；换章节时按它重新找）
var _preset_def: LoadoutDef = null
## 285：中栏那一列挂牌（行囊板与仓库框之间，一屏 [constant PRESET_ROWS] 块，多了竖着滚）
var _preset_scroll: ScrollContainer = null
var _preset_sig := ""
## 285：第三页摘要便条里「预设：名字」那一行（收费的后面跟价钱）
var _summary_preset: HBoxContainer = null
var _summary_preset_label: Label = null
var _summary_coin: CoinLabel = null
## 085：地图规模（随机一局可选）；空 = 章节默认
var scale_id: StringName = &""
var _scale_btns: Dictionary = {}
## 2026-10-22（作者定）：这一局带多少现金入局 —— 从仓库账上扣，死在局内就没了。默认 0（不带）
var carry_funds: int = 0
## 带入现金那张便条：右上「仓库 N」、步进件（读数 = 带多少）、三枚石签
var _cash_store: Label = null
## 作者 10-27：拖条按比例选（0 … 仓库余额）+ 能键盘输入的数字框（原来的 ±10 步进件换掉）
var _cash_slider: StoneSlider = null
var _cash_field: StoneField = null
var _cash_typing := false
var _cash_chips: Array[Button] = []
const CASH_ROW_W := 264.0
const CASH_CHIP_GAP := 8.0
## 作者 10-27：带入现金的输入框宽（七位数放得下）
const CASH_FIELD_W := 84.0
const CASH_PAD := 24
const CASH_PAD_TOP := 22
const CASH_PAD_BOTTOM := 18
var run_seed: int = 1
## 这个角色的棋盘，初始包摆好；从仓库拖进来的东西就在上面。出发时整块记成 layout 交给 RunState
var board: GridInventory = null
## 090：地上 —— 上一局带回来、还没置入的东西
var stash: ItemStash = null
## 090：地上那些东西的来处：uid → {"origin", "rot"}（返回基地按原位放回）
var _pending: Dictionary = {}
## 225：中栏顶上的包架（挂牌 + 一列）与它的视图
var _rack_box: Control = null
var _rack_view: BagRackView = null
## 225：状态行没别的话说时写这一句（「军需官发的」）；换角色、重摆棋盘时清掉
var _note := ""
var _stash_view: GroundLayer = null
## 255 补充二：仓库页签列里「地上」那一页的页签
var _stash_tab: Button = null

## 083：开局屏列的章节（按解锁过滤、按 order 排）与这一章能选的角色
var _chapters: Array[ChapterDef] = []
var _characters: Array[CharacterDef] = []
var _char_box: VBoxContainer = null
var _char_scroll: ScrollContainer = null
## 180 补二：第二页右边的仓库框（按自己的内容定大小）与框里的滚动区（格子多到放不下时滚，预留滚动条位）
var _warehouse_box: Control = null
## 切片 v6.14 §3.3：不许带入的章，仓库框的位置换一张小纸条
var _no_carry_note: PanelContainer = null
const NO_CARRY_W := 260.0
var _warehouse_scroll: ScrollContainer = null
var _character_btns: Array[Button] = []
## 180：第三页 —— 左列的地图 / 规模、中间的预览、右边的难度块
var _map_list: VBoxContainer = null
var _preview: MapPreview = null
## 466 契约难度（作者 12-23 定铆钉铜板）：收着是「开启挑战」铜牌，点开是九条选项各自加减的铜板（[PactPlate]）
var _pact_plate: PactPlate = null
## 铜板上现在的选择（`{选项 id: 级数}`，[method Pact.clean] 过的；0 点 = 空）与拼好的难度
var pact_selection: Dictionary = {}
var _pact_def: DifficultyDef = null
## 180：预览的图按「章 | 规模 | 种子」记，同一档不重复生成（182：整张图都留着，入口位置也从它算）
var _graph_cache: Dictionary = {}
## 182（作者 2026-10-17 15:26）：第三页纸上挑的出生点（-1 = 还没挑，「出发」灰着）；预览现在铺的是哪一张（换了就清选择）
var spawn_id: int = -1
var _preview_key: String = ""
## 182：点入口时屏幕正中弹的提示窗
## 出生点悬浮窗（作者 11-28）：停到旗上出的小纸签（[SpawnTip]）；「出发」上面那行原因
var _spawn_tip: SpawnTip = null
## 地图底下那行：挑的是哪个出生点
var _spawn_line: Label = null
var _why: Label = null
## 180：上次挑的图 / 规模记在局外旗标里（旗标只存整数：图记 order + 1、规模记下标 + 1）；466 起难度记 [member MetaState.last_pact]
const FLAG_LAST_MAP := &"last_map"
const FLAG_LAST_SCALE := &"last_scale"
## 切片 v6.14 §3.3：第一次翻到配道具页、这一章有预设 —— 说一句怎么挑（只说一次）
const FLAG_PRESET_HINT := &"preset_hint_seen"
var _board_host: VBoxContainer
var _board_view: InventoryView = null
## P06-2A：棋盘下牺牲匣那一行（[method box_note_text]）
var _box_note: RichTextLabel = null
var _warehouse_view: InventoryView = null
## 163：仓库分页（[member _warehouse_view] 是它当前页的视图）
var _warehouse_pages: WarehousePages = null
## 作者 10-31：仓库下面的【整理】
var _tidy_btn: Button = null
## 430：整理旁的三枚排法键
var _sort_bar: TidySortBar = null
## 277 第 2 条：仓库下面的【照上回带】
var _repeat_btn: Button = null
const TIDY_SIZE := Vector2(120, 52)
## 430：排法键的宽高（三枚一行，放在整理 / 照上回带下面靠右）
const SORT_W := 56.0
const SORT_H := 40.0
## 277 第 2 条：【照上回带】宽（四个字）
const REPEAT_W := 150.0
var _readout: RichTextLabel = null
## 作者 11-28 选 B：棋盘下的分段负重条（替掉读数里那行负重字）
var _load_bar: LoadBar = null
## 作者 11-11：棋盘下右头一张耐力签（和背包窗同一张火漆签、同一套预估）
var _stamina: StatsStrip = null
## 226 批一：「出发」上面那句常显的话（出发不了的原因、空手提示、军需官发的）—— 本地红字行删了：
## 变了才走一次告示卷轴，平时写在「出发」的悬浮窗里（[method status_text]）
var _status := ""
## 161：右下角「继续 / 出发」与「返回」
var _enter_btn: Button
var _back_btn: Button
## 161：三页（0 选角色、1 配道具、2 选地图与难度）与现在是哪页
## 三步导航上各步的名目（UiText 键，用时按当前语言取）；页标题三页都是「出征准备」
const STEP_TITLES: Array[String] = ["setup.step_1", "setup.step_2", "setup.step_3"]
const PAGE_MAP := 2
## 出生点悬浮窗 §2（作者 11-28）：「出发」上面那行原因的颜色（深黄铜）
const WHY_COLOR := Color("6d4a1c")
## 383：第一屏的三条折叠横条（id → [FoldCard]）与它们所在的那一列
const BAR_CHARACTER := &"character"
const BAR_MEAL := &"meal"
const BAR_FAITH := &"faith"
const BAR_SPECIALTY := &"specialty"     # FACTION-01
const BAR_GAP := 12
var _bars: Dictionary = {}
var _bar_col: HBoxContainer = null
## 角色那条展开后的三栏（原第一页）
var _char_row: HBoxContainer = null
var _faith_box: VBoxContainer = null
var _faith_panel = null
## 配道具页棋盘板里那一行随身技能
var _belt_row: HBoxContainer = null
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")
const HEAD_PORTRAIT := 88     # 收着的卡身正中那张头像 / 神徽
## 左栏小悬浮窗（规模章、预设等停上去时摆在右边那张；456 前也给材料倾向签用，变量名沿用）
var _bias_tip: PanelContainer = null
var _bias_tip_label: Label = null
const BIAS_TIP_INK := Color("8a5a1c")
## 355 第二批：第四页「这一锅」那一块与收藏菜单的按钮
var _meal_box: VBoxContainer = null
var _meal_btns: Array[Button] = []
## 383：食物横条现在这一锅（[method GameFlow.canteen_plan] / [method GameFlow.canteen_plan_menu]）
var _meal: Dictionary = {}
## 「食物尚未确认」那一锅在横条里确认了
var _meal_confirmed := false
## 食物横条展开后右边配方列的宽、每份【应用】的高
const MEAL_LIST_W := 520.0
const MEAL_APPLY_H := 34.0
## 食物横条头上那行小字
const MEAL_SUB_INK := Color("7a6650")
## 最近一次弹窗（「食材不足」「食物还没确认」；测试用）
var meal_notice: NoticeModal = null
## 180：规模那一列缩进多少
## 作者 11-29 选 B：地图名牌之间空多少、规模章之间空多少
const MAP_PLAQUE_GAP := 12
const SCALE_SEAL_GAP := 10
## 180 补二：仓库框给滚动条留多宽；底下「返回」的字号（按钮按档放大，仍比「出发」小）
const SCROLL_GUTTER := 16
## 整屏内容区的边距、底下留给两颗大按钮的高、标题与页之间的空
const PAGE_MARGIN := 36
## 底栏离屏边
const NAV_BOTTOM := 28.0
const NAV_ROOM := 166
const PAGE_SEP := 14
## 180 定稿：第二页两块框的内边距、页签挂牌高、地图条目 / 规模条目高、右下两颗按钮高（280 B：三页按钮组同一个位置，第三页不再跟纸沿左挪）
const FRAME_INSET := 30
const TAB_TAG_H := 60.0
const MAP_ENTRY_H := 60.0
## 285：中栏挂牌一屏放几块（不带 + 7 套）、块间距
const PRESET_ROWS := 8
const PRESET_TAG_GAP := 6
## 285：第二页一行三块（行囊板 | 预设挂牌 | 仓库框）的间距（两块时是 36；中间多了一列挂牌，收窄免得仓库框出屏）
const KIT_ROW_GAP := 20
const MAP_SUB_H := 44.0
## 右下两颗大键（作者 12-25：「三个界面要保持一致大小尺寸，不能有任何变化，且尽量显眼」）：三页同一位置、同一尺寸、同一字号
const NAV_BTN_H := 124.0
const GO_BTN_W := 330.0
## 作者 12-06（样图 R1）：「返回」= 同高的方框，框里只有一个左三角
const BACK_BTN_W := 124.0
const BACK_ARROW_R := 34
## 第三页的左右两列离屏边再让多少（地图纸的毛边）
const PAPER_INSET := 36
var _pages: Array[Control] = []
var _page: int = 0
var _title: TitlePlate = null
## 顶上三步导航，与去到过的最后一步
var _steps: StepBar = null
var _reached := 0
## 161：第一页的角色卡与棋盘预览；第三页右上只写角色名（180 补二）
var _card: VBoxContainer = null
## 214：角色卡顶上的大头像
var _portrait: PortraitSlot = null
const CARD_PORTRAIT := 104
var _preview_host: VBoxContainer = null
var _skill_box: VBoxContainer = null
var _preview_view: InventoryView = null
var _summary: Label = null
## 选中的图这一趟的天候（作者 12-26）；没有就不占地方
var _trip_weather: HBoxContainer = null
## 179：整屏的内容区（[method GameScreen._painted_screen]：场地背景上，不再是石板）
var _area: Control = null
## 179：第一页三栏的凹槽板（左、中、右）
var _grooves: Array[PanelContainer] = []
## 179：中栏的三块图标牌、技能名的标签（测试看）
var _cap_tiles: Array[CapTile] = []
var _skill_names: Array[Label] = []
## 258：卡里放不下时可以往回缩的字 —— [标签, 小档字号]
var _fit_labels: Array = []
## 选人页 B：头像右边的铭牌（名字 + 火漆属性）；255：技能 / 随身之物 / 短板那几行（[method _entry_row]）、右栏图例 / 首次赠包小签
var _stat_plate: StatSealPlate = null
var _entries: Array[HBoxContainer] = []
var _legend: Array[Control] = []
var _gift_tag: PanelContainer = null
## >0：正在一批改棋盘（换预设 / 换角色），[method _refresh] 先不刷，做完再刷一次
var _hold_refresh := 0
## 255：预览那块只画形状（缺格 + 随身之物），不画包
var _preview_board: GridInventory = null
## 255：这一回进开局屏时，哪几个角色是第一次选（首次赠包刚送进包架）—— 小签只在这时显示
var _gifted: Dictionary = {}
## P07-L1-19：这一页卸下的借包（只留在这一页，不进包架、仓库、地上；换角色、离开就没了）
var _loans_off: Array = []
var _loans_box: P07ExpeditionBagsBox = null
## 第一页角色卡展开后三栏：名单 | 属性和棋盘 | 技能。前两栏定宽，换角色不动；技能吃掉剩下的
const ROSTER_W := 216.0
const STATS_W := 424.0
const COL_GAP := 16
const BOARD_MAX_W := CharacterDef.BOARD_MAX_W
## 技能说明至少这么宽就能排（再宽自己撑开）
const SKILL_W := 324.0
## 255 补充二：第二页棋盘下的包架横排几格（九种以内一行）
const RACK_COLUMNS := 9
## 棋盘预览（连皮带框）最高占这么多，格子按它和栏宽取小
const PREVIEW_H := 270.0
## 383：棋盘预览缩格子最小到几
const PREVIEW_MIN_CELL := 24.0
## 255：角色卡里的几样尺寸 —— 小牌间 10；小牌 ≤ 180 宽；条目行间 8
const STAT_GAP := 10
const TILE_MAX_W := 180.0
const ENTRY_GAP := 6
## 255：角色卡几行之间（原 14；卡多了两行，收一点才装得进三样全有的角色）
const CARD_SEP := 6
const ENTRY_TAIL_SIZE := 12
## 选人页 B：名单木键高（字号在 [constant UiTheme.BUTTON_SETUP_CHAR]）
const CHAR_KEY_H := 56.0
## 选人页 B：生命 / 耐力 / 耐力回复 / 体力的火漆
## 报告 428 第 4 条：角色横条头上特性徽记的边长
const HEAD_BADGE := 24.0
const STAT_SEALS: Array[String] = ["seal_hp", "seal_vigor", "seal_stamina", "seal_vitality"]
## 255：没解锁的角色在左栏压到 60%
const LOCKED_ALPHA := 0.6
## 三页各自的整屏画（作者 2026-10-17）：选角色 = 选人场地，带装备 = 木板拼接 / 仓库，选地图 = 桌上的军用地图
const PAGE_ART: Array[String] = [UiTheme.ART_SETUP_BG, UiTheme.ART_SETUP_KIT_BG, UiTheme.ART_SETUP_MAP_BG]


var _quick_note := Label.new()
var _quick_start := false
var _starting := false


func open(_payload: Dictionary) -> void:
	_backdrop()
	_reroll_seed()
	carry_funds = 0     # 2026-10-22：每次进开局屏都是「不带钱」，由玩家自己加
	_meal = flow.canteen_plan()     # 383（作者 2026-11-23）：食物横条进来时是哪一种（七种，见 [method Canteen.plan]）
	_meal_confirmed = false
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top"]:
		margin.add_theme_constant_override("margin_" + side, PAGE_MARGIN)
	margin.add_theme_constant_override("margin_bottom", NAV_ROOM)     # 161：底下留给右下角那两颗大按钮
	_area = _painted_screen(PAGE_ART[0])     # 179：整屏一幅画（157 补充三的整块石板不要了），各块内容坐凹槽板；翻页换画（[constant PAGE_ART]）
	_plain.color = Color("292323")
	_plain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_area.add_child(_plain)
	_area.add_child(margin)
	var col := _vbox(PAGE_SEP)
	margin.add_child(col)
	_title = DepartureTitle.new(UiText.t("setup.page_1"))
	_title.wood = true     # 选人页 B（作者 11:56「左上角跟着更新」）：木框羊皮纸
	var title_row := _hbox(20)
	title_row.add_child(_title)
	var step_names: Array[String] = []
	for key in STEP_TITLES:
		step_names.append(UiText.t(key))
	_steps = StepBar.new().setup(step_names)
	_steps.asked.connect(go_step)
	title_row.add_child(_steps)
	col.add_child(title_row)
	_chapters = map_chapters()
	_pages.clear()
	for build in [_build_character_page, _build_kit_page, _build_map_page]:
		var page_: Control = build.call()
		page_.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if page_ is PanelContainer else Control.SIZE_EXPAND_FILL     # 179：凹槽板按内容高，不压到右下角的按钮
		col.add_child(page_)
		_pages.append(page_)
	_build_nav()
	_restore_extras()
	_restore_last()
	_pick_wanted()
	_restore_specialty()
	joint_service = JointServices.IMPRINT if ImprintSample.used(flow.meta) else JointServices.last(flow.meta.commissions)     # JOINT-02
	_sync_bars()
	_refresh()
	bar(BAR_CHARACTER).set_open(true)
	show_page(0)
	if _payload.get("quick_depart", false):
		_payload.erase("quick_depart")
		_prepare_quick()
		return
	if not (bar_shown(BAR_FAITH) and CoachOverlay.due(flow, GOD_COACH)):
		_role_hint()
	show_map_notice()
	if bar_shown(BAR_FAITH) and CoachOverlay.due(flow, GOD_COACH):
		open_bar(BAR_FAITH)     # 383 §5：万神院刚到来后的第一次出征，信仰横条自己展开一次


## 180 定稿：第三页的东西直接摆在地图纸上（没有板，左右让开纸的毛边 [constant PAPER_INSET]）
func _on_paper(left: int, right: int) -> PanelContainer:
	return UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_BARE, left, 0, right, 0)


## 432：[param cols] 列的棋盘放进九格宽的位子，每格多大（不超过九格的照旧 [constant InventoryView.CELL]）
static func fit_cell(cols: int) -> float:
	if cols <= BOARD_MAX_W:
		return InventoryView.CELL
	return floorf(BOARD_MAX_W * InventoryView.CELL / float(cols))


## 角色卡展开的三栏（草图第一页）：名单 | 头像、属性和棋盘形状 | 技能。都直接坐在卡纸上
func _build_char_row() -> HBoxContainer:
	var row := _hbox(COL_GAP)
	_grooves.clear()
	var boards: Array[PanelContainer] = []
	for w in [ROSTER_W, STATS_W, SKILL_W]:
		var b := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_BARE, 0, 0, 0, 0)
		b.custom_minimum_size.x = w
		row.add_child(b)
		boards.append(b)
	boards[2].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_char_scroll = ScrollContainer.new()     # 角色多到一栏放不下：名单自己滚
	_char_scroll.name = "RosterScroll"
	_char_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_char_scroll.follow_focus = true
	_char_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	boards[0].add_child(_char_scroll)
	_char_box = _vbox(8)     # 226 批二：段头「角色」与缺数据那句删了
	_char_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_char_scroll.add_child(_char_box)
	var stats := _vbox(12)
	boards[1].add_child(stats)
	_card = _vbox(CARD_SEP)
	stats.add_child(_card)
	_preview_host = _vbox(8)
	stats.add_child(_preview_host)
	_skill_box = _vbox(ENTRY_GAP)
	boards[2].add_child(_skill_box)
	_grooves.append_array(boards)
	return row


class DepartureTitle extends TitlePlate:
	func _font() -> Font:
		return preload("res://assets/fonts/display_heavy.otf")


var _departure
var _plain := ColorRect.new()


## 四项沿用原有的展开状态和解锁条件。选人、信仰共用竖排列表，食物页共用底栏，专精仍用折叠卡。
func _build_character_page() -> Control:
	_bar_col = _hbox(BAR_GAP)
	_bar_col.name = "Cards"
	_bars.clear()
	_char_row = _build_char_row()
	_add_bar(BAR_CHARACTER, UiText.t("setup.character"), _char_row)
	_meal_box = _vbox(6)     # 355 第二批：这一锅（原第四页）
	_meal_box.name = "MealBlock"
	_add_bar(BAR_MEAL, UiText.t("setup.card_meal"), _meal_box)
	_faith_box = _vbox(16)
	_faith_box.name = "FaithBlock"
	_add_bar(BAR_FAITH, UiText.t("setup.card_faith"), _faith_box)
	_spec_picker = SpecialtyPicker.new()     # FACTION-01：阵营专精
	_spec_picker.custom_minimum_size.x = SPEC_W
	_spec_picker.picked.connect(choose_specialty)
	_joint_picker = JointPicker.new()     # JOINT-02：同一张的第二页
	_joint_picker.custom_minimum_size.x = SPEC_W
	_joint_picker.picked.connect(choose_joint)
	_joint_tabs = _hbox(8)
	var spec_box := _vbox(14)
	for c: Control in [_joint_tabs, _spec_picker, _joint_picker]:
		spec_box.add_child(c)
	_add_bar(BAR_SPECIALTY, UiText.t("spec.title"), spec_box)
	var page := Control.new()
	_bar_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(_bar_col)
	_departure = preload("res://ui/game/departure_picker.gd").new()
	page.add_child(_departure)
	_departure.bind_screen(self)
	page.resized.connect(func(): _departure.scale = page.size / Vector2(1534, 640))
	return page


func _add_bar(id: StringName, title: String, inner: Control) -> FoldCard:
	var fb := FoldCard.new().setup(id, title, inner)
	fb.toggled.connect(func(on: bool): _on_bar_toggled(id, on))
	_bar_col.add_child(fb)
	_bars[id] = fb
	return fb


## 161 第二页：预设装备一行 + 棋盘（可拖）/ 地上 / 仓库，拖拽层盖在下面那一块上
## 180 补二（作者 10:09）：左 行囊板（预设、棋盘、两行读数）| 中 地上 | 右 仓库框。仓库框按自己的内容定大小、不和左边棋盘对齐，
## 包住页签、格子和右边预留的滚动条位（格子多到一屏放不下时竖着滚）；两块板各按内容高、顶边对齐
func _build_kit_page() -> Control:
	# 拖拽层盖在整行上（两块板；255 补充二起地上是仓库的一页）
	var play := MarginContainer.new()
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := _hbox(KIT_ROW_GAP)
	play.add_child(row)

	var board_panel := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PACK_LEATHER, FRAME_INSET, FRAME_INSET, FRAME_INSET, FRAME_INSET)     # 180 定稿：背包皮框
	board_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var left := _vbox(12)
	board_panel.add_child(left)
	# 285：预设从行囊板顶上那一排搬到中栏（行囊板与仓库框之间那块空木板），竖排一列挂牌，同仓库页签一副皮
	_preset_scroll = ScrollContainer.new()
	_preset_scroll.name = "PresetColumn"
	_preset_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_preset_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_preset_box = _vbox(PRESET_TAG_GAP)
	_preset_scroll.add_child(_preset_box)
	_rebuild_presets()
	_board_host = _vbox(6)
	left.add_child(_board_host)
	_loan_row = UiTheme.hflow(8)
	_loan_row.name = "LoanRow"
	_book_key = UiTheme.make_stone_button(UiText.t("book.title"), toggle_book, false, Vector2(112, 34), 15)     # BOOK-01
	_book_key.name = "BookKey"
	_book_key.toggle_mode = true
	_loan_row.add_child(_book_key)
	_rent_row = RackRentRow.new().setup(flow.items)     # RACK-01：驮具作坊
	_rent_row.picked.connect(rent_rack)
	_loan_row.add_child(_rent_row)
	# 255 补充二：两栏 —— 中栏拆了。包架（225）挪进棋盘板、棋盘正下方横一行（九种以内一行），拖包上棋盘只隔一道缝
	_rack_box = BagRackView.boxed(flow.meta.rack, font, RACK_COLUMNS)
	_rack_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_rack_view = BagRackView.view_in(_rack_box)
	left.add_child(_rack_box)
	_belt_row = _hbox(12)     # 383：科技每局发的随身技能（原在基地军需牌上），棋盘与包架下面一行；没有就不出
	_belt_row.name = "BeltGrants"
	_belt_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for pair in BeltGrantSlot.grants_of(flow.meta):
		_belt_row.add_child(BeltGrantSlot.new(BeltSkillDef.find(pair[0]), int(pair[1])))
	_belt_row.visible = _belt_row.get_child_count() > 0
	left.add_child(_belt_row)
	_board_panel = board_panel
	board_panel.minimum_size_changed.connect(_fit_board)
	_area.resized.connect(_fit_board)

	# 作者 10-31「仓库的界面背景不该是纯黑色的，应该和基地里的仓库一样」：不再垫铁角黑框，格子套基地那副木架（PANEL_SHELF）、棕底；
	# 「右边的仓库棋盘应该右对齐」：整块贴页面右边
	var ware_panel := UiTheme.panel(PanelContainer.new(), -1, UiTheme.PANEL_BARE)
	ware_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(ware_panel)
	_warehouse_box = ware_panel
	_no_carry_note = UiTheme.panel(PanelContainer.new(), 12, UiTheme.PANEL_PARCHMENT)
	UiTheme.set_tone(_no_carry_note, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	_no_carry_note.name = "NoCarryNote"
	_no_carry_note.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_no_carry_note.custom_minimum_size.x = NO_CARRY_W
	var note_l := Label.new()
	note_l.text = UiText.t("setup.no_carry_note")
	note_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_no_carry_note.add_child(note_l)
	_no_carry_note.visible = false
	row.add_child(_no_carry_note)
	# 草图第二页：左仓库、右随身棋盘，两块挨着；预设那一列在最右，点一下就换进旁边的棋盘
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(board_panel)
	row.add_child(_preset_scroll)
	var right := _vbox(6)
	ware_panel.add_child(right)
	right.add_child(_build_filters())
	var w := flow.meta.warehouse

	_drag = DragLayer.new()
	_drag.label_font = font
	_drag.plain_bag_turned.connect(flow.note_deed.bind(&"turn_bag"))     # TECH-FOLD-01
	_drag.grab_refused.connect(func(uid: int): warn(DragLayer.refused_notice(board, uid)))     # 255：随身之物拿不下来
	# 163：仓库分页 —— 左边竖排页签，拖着东西停在页签上切页
	_warehouse_scroll = ScrollContainer.new()
	_warehouse_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(_warehouse_scroll)
	_warehouse_pages = WarehousePages.new()
	_warehouse_pages.tab_variation = UiTheme.BUTTON_SETUP_TAB     # 180 定稿：挂牌页签
	_warehouse_pages.tab_height = TAB_TAG_H
	_warehouse_pages.frame_variation = UiTheme.PANEL_SHELF
	_warehouse_scroll.add_child(_warehouse_pages)
	_warehouse_pages.setup(w, font, _drag, TechWarehousePages.plan_of(flow.tech_defs))
	_warehouse_view = _warehouse_pages.view
	var tools := _hbox(12)
	right.add_child(tools)
	var keys := _vbox(6)     # 430：整理 / 照上回带一行，排法键另起一行靠右（横着挤不下现金便条，左边让给预设提示纸条）
	keys.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	tools.add_child(keys)
	var key_row := _hbox(12)
	keys.add_child(key_row)
	_tidy_btn = UiTheme.make_home_button(UiText.t("wh.tidy"), tidy_warehouse, false, TIDY_SIZE, 18)     # 作者 10-31「需要有整理按钮」：同基地仓库（302：整个仓库）
	_tidy_btn.name = "TidyButton"
	_tidy_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	key_row.add_child(_tidy_btn)
	_repeat_btn = UiTheme.make_home_button(UiText.t("setup.repeat_last"), repeat_last, false, Vector2(REPEAT_W, TIDY_SIZE.y), 18)     # 277 第 2 条
	_repeat_btn.name = "RepeatLastButton"
	_repeat_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_repeat_btn.disabled = flow.meta.last_carry.is_empty() and flow.meta.last_carry_funds <= 0
	key_row.add_child(_repeat_btn)
	if not flow.meta.bench_carry.is_empty():     # BENCH-01：试阵台存过才有
		var bench_btn := UiTheme.make_home_button(UiText.t("setup.bench_carry"), lay_bench, false, Vector2(REPEAT_W, TIDY_SIZE.y), 18)
		bench_btn.name = "BenchCarryButton"
		bench_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		key_row.add_child(bench_btn)
	_sort_bar = TidySortBar.build(func(text: String, handler: Callable) -> Button:
		return UiTheme.make_home_button(text, handler, false, Vector2(SORT_W, SORT_H), 16), flow.meta.tidy_sort)     # 430
	_sort_bar.size_flags_horizontal = Control.SIZE_SHRINK_END
	_sort_bar.chosen.connect(choose_sort)
	keys.add_child(_sort_bar)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(gap)
	_build_cash_box(tools)     # 2026-10-22：把仓库里的钱带进这一局；255 补充二：钱是仓库的，便条钉在仓库框底部靠右
	play.add_child(_drag)     # 容器把它铺到和整行一样大，盖在两块板上
	_drag.register_view(_warehouse_view)
	_warehouse_view.item_double_clicked.connect(quick_move)     # 109：双击 = 快速置入，和局内一样
	_drag.register_view(_rack_view)     # 225：包架 ⇄ 棋盘
	_rack_view.item_double_clicked.connect(quick_move)
	_warehouse_view.actions_for = item_actions.bind(_warehouse_view)     # 230
	_rack_view.actions_for = item_actions.bind(_rack_view)
	flow.meta.rack.changed.connect(_refresh)
	w.changed.connect(_refresh)
	_warehouse_pages.minimum_size_changed.connect(_fit_warehouse)
	if _warehouse_pages.frame != null:
		_warehouse_pages.frame.minimum_size_changed.connect(_fit_warehouse)     # 作者 10-31 木架：框的边距进了主题才算得出来
	_area.resized.connect(_fit_warehouse)
	_fit_warehouse()
	_build_stash()
	return play


#region 仓库上面那排分类（草图第二页）
## 全部 / 装备 / 消耗品 / 材料：不合的压灰、留在原位，翻页也还在。各类收 [method GridTidy.kind_of] 的哪几类
const FILTERS := [["meta.all", []], ["setup.filter_gear", [0, 1, 2]], ["setup.filter_use", [3, 4]], ["setup.filter_mat", [5]]]
var _filter_keys: Array[Button] = []


func _build_filters() -> HBoxContainer:
	var line := _hbox(8)
	line.name = "Filters"
	line.alignment = BoxContainer.ALIGNMENT_END
	_filter_keys.clear()
	for i in FILTERS.size():
		var chip := StoneChip.toggle(UiText.t(FILTERS[i][0]), func(_on = false): choose_filter(i))
		chip.set_pressed_no_signal(i == 0)
		line.add_child(chip)
		_filter_keys.append(chip)
	return line


func choose_filter(i: int) -> void:
	_mark_choice(_filter_keys, i)
	var kinds: Array = FILTERS[i][1]
	_warehouse_pages.filter_now = Callable() if kinds.is_empty() else func(def: ItemDef) -> bool: return kinds.has(GridTidy.kind_of(def))
	_warehouse_pages.set_filter(&"", -1, false)
#endregion


## 作者 10-31：整理仓库（[GridTidy]，同基地仓库；302 起整个仓库一起排）；排不开就原样不动、说一句
func tidy_warehouse() -> bool:
	var wh := flow.meta.warehouse if flow != null and flow.meta != null else null
	if wh == null:
		return false
	var ok := GridTidy.tidy_all(wh.pages, flow.meta.tidy_sort)     # 430：按记住的排法
	if wh.item_count() > 1:
		warn(UiText.t("wh.tidied") if ok else UiText.t("wh.tidy_failed"))
	return ok


## 430：换排法 —— 记下（存档里），马上按新排法整理一遍
func choose_sort(mode: int) -> void:
	if flow == null or flow.meta == null:
		return
	flow.meta.tidy_sort = clampi(mode, 0, GridTidy.SORT_COUNT - 1)
	if _sort_bar != null:
		_sort_bar.show_mode(flow.meta.tidy_sort)
	tidy_warehouse()


## 277 第 2 条：照上回带 —— 上回出发时从仓库带的道具，仓库里还有同名的就按原位摆回棋盘（原位放不下自动找位，再不行跳过），
## 现金填上回的数（不超过仓库余额）。返回摆上了几件；没摆全说一句
func repeat_last() -> int:
	if board == null:
		return 0
	_lift_loan()
	var used := {}
	var placed := 0
	var missed := 0
	for e in flow.meta.last_carry:
		var id := StringName(String(e["id"]))
		var inst: ItemInstance = null
		for it in flow.meta.warehouse.items():
			if (it as ItemInstance).def.id == id and not used.has((it as ItemInstance).uid):
				inst = it
				break
		if inst == null:
			missed += 1
			continue
		used[inst.uid] = true
		var at := Vector2i(int(e["origin"][0]), int(e["origin"][1]))
		var rot := int(e["rot"])
		if board.can_place_def(inst.def, at, rot):
			var page_at := flow.meta.warehouse.page_of(inst.uid)
			flow.meta.warehouse.remove(inst.uid)
			if board.place(inst, at, rot):
				placed += 1
				continue
			flow.meta.warehouse.place(inst, inst.origin, inst.rotation, maxi(0, page_at))
		if carry_in(inst.uid):
			placed += 1
		else:
			missed += 1
	set_carry_funds(mini(flow.meta.last_carry_funds, cash_cap()))
	_refresh()
	if missed > 0:
		warn(UiText.t("setup.repeat_missed") % missed)
	return placed


## BENCH-01：照试阵台存下的那一套摆 —— 换成那个角色（选不了就用现在这个），带着的先放回去，包和东西按原位摆。返回少了几件
func lay_bench() -> int:
	if board == null or flow.meta.bench_carry.is_empty():
		return 0
	var who := _characters.find(flow.character_of(StringName(String(flow.meta.bench_carry["character"]))))
	choose_character(who if who >= 0 else character_index)
	_hold_refresh += 1
	_return_bags()
	var from := [flow.meta.rack, flow.meta.warehouse]
	var bag_rows: Array = (flow.meta.bench_carry["rows"] as Array).filter(func(r: Dictionary) -> bool: return BagRack.holds(flow.items.get_def(StringName(r["id"]))))
	var missed := GameFlow.ArrayBench.lay_rows(bag_rows, from, board)
	if ensure_bag():
		missed = maxi(0, missed - 1)
	missed += GameFlow.ArrayBench.lay_rows((flow.meta.bench_carry["rows"] as Array).filter(func(r: Dictionary) -> bool: return not bag_rows.has(r)), from, board)
	_hold_refresh -= 1
	_refresh()
	if missed > 0:
		warn(UiText.t("setup.repeat_missed") % missed)
	return missed


#region 摆法册（BOOK-01）
const LayoutBook := preload("res://core/meta/layout_book.gd")
var _book_key: Button = null
var book_sheet: LayoutBookSheet = null


## 影子开着 = 收起；没开 = 翻开册子
func toggle_book() -> void:
	if book_sheet != null or board == null:
		return
	if not _board_view.ghost_rows.is_empty():
		_board_view.show_ghosts([], flow.items)
		_sync_book()
		return
	book_sheet = LayoutBookSheet.open(self, flow, board, character(), UiText.t("book.use"), _laid.size())
	FirstWindow.offer(self, flow, &"layout_book")
	book_sheet.chosen.connect(use_layout)
	book_sheet.undone.connect(undo_layout)
	book_sheet.closed.connect(func() -> void:
		book_sheet = null
		_sync_book())


func _sync_book() -> void:
	if _book_key != null:
		_book_key.visible = board != null and flow.book_open()
		_book_key.set_pressed_no_signal(_board_view != null and not _board_view.ghost_rows.is_empty())


## 照一页摆：包里原来的先放回仓库，仓库里有的摆上，缺的留影子并说明
func use_layout(rows: Array) -> void:
	_hold_refresh += 1
	_lift_loan()
	_clear_preset()
	_laid.append({"board": board, "at": BoardUndo.of_items(_book_rooms), "ghosts": _board_view.ghost_rows.duplicate()})
	if _laid.size() > BoardUndo.DEPTH:
		_laid.pop_front()
	var mine := {}
	for inst: ItemInstance in board.items():
		if LayoutBook.keeps(inst) and not _pending.has(inst.uid):
			mine[inst.uid] = true
	var got := LayoutBook.lay(flow.meta, board, rows, mine, character(), chapter() != null and chapter().allow_carry_in, tune_levels())
	_apply_preset()
	ensure_bag()
	_apply_supply()
	_hold_refresh -= 1
	_board_view.show_ghosts(got["missing"].map(func(m: Dictionary) -> Dictionary: return m["row"]), flow.items)
	_refresh()
	var lines: Array[String] = []
	var sep := UiText.t("setup.list_sep")
	if not got["missing"].is_empty():
		lines.append(UiText.t("book.missing") % sep.join(got["missing"].map(_missing_text)))
	if not got["stuck"].is_empty():
		lines.append(UiText.t("book.stuck") % sep.join(got["stuck"].map(func(i: ItemInstance) -> String: return Names.of_item(i))))
	if not lines.is_empty():
		warn("\n".join(lines))


## 每照一页摆以前记一份（角色的初始配置不算，它自己会重新摆上）
var _laid: Array[Dictionary] = []


func _book_rooms() -> Array:
	return [[board, flow.meta.rack] + flow.meta.warehouse.pages]


## 退回照那一页摆以前的样子。东西已经不全、换了角色就退不回去
func undo_layout() -> bool:
	if _laid.is_empty():
		return false
	var one: Dictionary = _laid.pop_back()
	if one["board"] != board:
		_laid.clear()
		return false
	_hold_refresh += 1
	_lift_loan()
	_clear_preset()
	var ok := (one["at"] as BoardUndo).rewind()
	_apply_preset()
	ensure_bag()
	_apply_supply()
	_hold_refresh -= 1
	_board_view.show_ghosts(one["ghosts"], flow.items)
	_refresh()
	if not ok:
		_laid.clear()
		warn(UiText.t("board.undo_gone"))
	return ok


func _missing_text(m: Dictionary) -> String:
	var def := flow.items.get_def(StringName(m["row"]["id"]))
	var why := UiText.t("book.barred" if m["why"] == LayoutBook.BARRED else "again.why_" + String(m["why"]))
	return UiText.t("book.missing_one") % [Names.of(def) if def != null else UiText.t("again.unknown"), why]
#endregion


## 277 第 2 条：出发时记下这回从仓库带的（照上回带读）
func _record_carry() -> void:
	var out: Array = []
	for inst in carried():
		if _pending.has(inst.uid):
			continue     # 上一局带回来、地上拖上去的不算「从仓库带的」
		out.append({"id": String(inst.def.id), "origin": [inst.origin.x, inst.origin.y], "rot": inst.rotation})
	flow.meta.last_carry = out
	flow.meta.last_carry_funds = carry_funds
	_record_trip()


## STEWARD-01：这一趟怎么出的门（【照上回再来】读）
func _record_trip() -> void:
	var ch := character()
	var c := chapter()
	var d := difficulty()
	var trip := {"character": String(ch.id) if ch != null else "", "chapter": String(c.id) if c != null else "", "scale": String(scale_id),
		"difficulty": String(d.id) if d != null else "", "carry": carried().map(RepeatTrip.row_of)}
	if bar_shown(BAR_FAITH):
		trip["faith"] = String(flow.faith_choice())
	if preset() != null:
		trip["preset"] = String(preset().id)
	if _loans_box == null and board != null:
		var own := board.items().filter(func(it: ItemInstance) -> bool: return RepeatTrip.own_bag(it) and not _preset_uids.has(it.uid))
		trip["bags"] = own.map(RepeatTrip.row_of)
	if _spec_effect() != null and Specialties.status(flow.meta.commissions, Commissions.faction(spec_faction)) != Specialties.OPEN:
		trip["trial"] = String(spec_faction)
	if second_map:
		trip["second"] = true     # DEPART-TIDY-01：下回接着用
	flow.meta.last_trip = trip


## 2026-10-22（作者定）：带入现金 —— 这一局带多少钱由玩家定，上限是仓库余额，不带就是 0。
## 带进去的钱从仓库账上扣，死在局内就没了；撤离时 [method MetaState.absorb] 会把局内余额 1:1 加回来
func _build_cash_box(parent: Container) -> void:
	var note := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_SUMMARY_NOTE, CASH_PAD, CASH_PAD_TOP, CASH_PAD, CASH_PAD_BOTTOM)
	note.name = "CashNote"
	note.size_flags_horizontal = Control.SIZE_SHRINK_END
	parent.add_child(note)
	var col := _vbox(10)
	col.custom_minimum_size.x = CASH_ROW_W
	note.add_child(col)
	var head := _hbox(8)
	col.add_child(head)
	var title := _label(UiText.t("setup.cash_title"), 17, UiTheme.INK)
	title.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_cash_store = _label("", 15, UiTheme.INK)
	_cash_store.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_cash_store)
	var slide_row := _hbox(6)
	col.add_child(slide_row)
	_cash_slider = StoneSlider.new()
	_cash_slider.name = "CashSlider"
	_cash_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cash_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cash_slider.value_changed.connect(func(v: float) -> void: set_carry_funds(roundi(v)))
	slide_row.add_child(_cash_slider)
	var coin := TextureRect.new()     # 作者 10-24：钱 = 金币 + 数字
	coin.texture = CoinLabel.coin_icon(20)
	coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slide_row.add_child(coin)
	_cash_field = StoneField.new("0", false)
	_cash_field.name = "CashField"
	_cash_field.custom_minimum_size.x = CASH_FIELD_W
	_cash_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cash_field.max_length = 7
	_cash_field.text_changed.connect(_on_cash_typed)
	_cash_field.text_submitted.connect(func(_t: String) -> void: _cash_field.release_focus())
	_cash_field.focus_exited.connect(_refresh_cash)
	slide_row.add_child(_cash_field)
	var row := _hbox(int(CASH_CHIP_GAP))
	col.add_child(row)
	_cash_chips.clear()
	for spec in [["setup.cash_none", func() -> void: set_carry_funds(0)],
			["setup.cash_half", func() -> void: set_carry_funds(int(floor(cash_cap() / 2.0)))],
			["setup.cash_all", func() -> void: set_carry_funds(cash_cap())]]:
		var chip := StoneChip.make(UiText.t(spec[0]), spec[1])
		chip.custom_minimum_size.x = (CASH_ROW_W - 2.0 * CASH_CHIP_GAP) / 3.0
		row.add_child(chip)
		_cash_chips.append(chip)
	_refresh_cash()


## 这一局最多能带多少：仓库账上的钱（没有局外就是 0）；285：挑着收费预设要先留出它的价钱
func cash_cap() -> int:
	if flow == null or flow.meta == null:
		return 0
	return maxi(0, flow.meta.funds - flow.preset_price(preset()) - rack_fee() - sluice_price())


## 改带入的现金：夹在 0 和仓库余额之间，改完刷读数
func set_carry_funds(n: int) -> void:
	carry_funds = clampi(n, 0, cash_cap())
	_refresh_cash()


## 键盘输入：只留数字，超过仓库余额收到余额；打字时不回写框里的字（光标不跳）
func _on_cash_typed(t: String) -> void:
	var digits := ""
	for ch in t:
		if ch >= "0" and ch <= "9":
			digits += ch
	var n := mini(int(digits) if digits != "" else 0, cash_cap())
	if digits != t or (digits != "" and n != int(digits)):
		_cash_field.text = str(n) if digits != "" else ""
		_cash_field.caret_column = _cash_field.text.length()
	_cash_typing = true
	set_carry_funds(n)
	_cash_typing = false


func _refresh_cash() -> void:
	if _cash_slider == null:
		return
	carry_funds = clampi(carry_funds, 0, cash_cap())     # 仓库钱变少了（卖 / 花）跟着收
	var cap := cash_cap()
	_cash_store.text = UiText.t("setup.cash_store") % flow.meta.funds     # 285：右上照写仓库账上的数，收费预设那笔只从可带的上限里留出来
	_cash_slider.max_value = cap
	_cash_slider.set_value_no_signal(carry_funds)
	_cash_slider.enabled = cap > 0
	_cash_slider.queue_redraw()
	_cash_field.editable = cap > 0
	if not _cash_typing:
		_cash_field.text = str(carry_funds)
	_cash_chips[0].disabled = carry_funds == 0
	_cash_chips[1].disabled = carry_funds == int(floor(cap / 2.0))
	_cash_chips[2].disabled = carry_funds == cap


## 180 补二：仓库框的大小 —— 宽 = 页签 + 格子 + 滚动条位；高 = 格子的高，但不超过这一页还剩的高（超出就滚）。
## 页还剩多高按整屏内容区算（不按页自己的尺寸：页的高又被框撑着）
func _fit_warehouse() -> void:
	var room := -1.0
	if _area != null and _area.size.y > 0.0 and _title != null:
		room = _area.size.y - PAGE_MARGIN - NAV_ROOM - _title.get_combined_minimum_size().y - PAGE_SEP
	fit_warehouse_to(room)


## 告示卷排在标题和三步导航下面，不压着字
func notice_top() -> float:
	return _title.get_global_rect().end.y + NoticeLayer.GAP if _title != null and _title.is_inside_tree() else 0.0


## 随身棋盘那块板（棋盘、负重、包架、随身技能）
var _board_panel: PanelContainer = null
const BOARD_MIN_CELL := 40.0
var _fitting := false


## 棋盘行数多、底下东西多的时候格子收小，板底不伸进底栏（最小 [constant BOARD_MIN_CELL]）
func _fit_board() -> void:
	if _fitting or _board_panel == null or _board_view == null or board == null or _area.size.y <= 0.0:
		return
	_fitting = true
	var room := _area.size.y - PAGE_MARGIN - NAV_ROOM - _title.get_combined_minimum_size().y - PAGE_SEP
	var rest := _board_panel.get_combined_minimum_size().y - _board_view.cell_px * board.size.y
	var px := clampf(floorf((room - rest) / board.size.y), BOARD_MIN_CELL, fit_cell(board.size.x))
	if not is_equal_approx(px, _board_view.cell_px):
		_board_view.cell_px = px
	_fitting = false


## [param page_h]：这一页能占多高（负 = 不知道，按格子全高）
func fit_warehouse_to(page_h: float) -> void:
	if _warehouse_scroll == null or _warehouse_pages == null:
		return
	if page_h > 0.0 and _warehouse_pages.view != null:     # 上面多了一排分类：格子收小一点整页摆得下，不滚
		var taken := _warehouse_box.get_combined_minimum_size().y - _warehouse_scroll.custom_minimum_size.y
		_warehouse_pages.fit(10000.0, minf(page_h - taken, InventoryView.CELL * _warehouse_pages.warehouse.size.y + _warehouse_pages.frame_pad().y))
	var want := _warehouse_pages.get_combined_minimum_size()
	var room := want.y
	if page_h > 0.0:
		var chrome := _warehouse_box.get_combined_minimum_size().y - _warehouse_scroll.custom_minimum_size.y     # 框的边距与标题
		room = minf(want.y, page_h - chrome)
	_warehouse_scroll.custom_minimum_size = Vector2(want.x + SCROLL_GUTTER, maxf(UiTheme.FONT_SIZE * 4.0, room))


## 仓库框里的滚动区（测试看）
func warehouse_scroll() -> ScrollContainer:
	return _warehouse_scroll


## 180 第三页：左 地图（一级）与规模（选中的图下面展开）| 中 化开的地图预览 | 右 出发摘要 + 当前难度
func _build_map_page() -> Control:
	var row := _hbox(36)
	var left_board := _on_paper(PAPER_INSET, 0)
	left_board.size_flags_vertical = Control.SIZE_FILL     # 作者 11-29：材料倾向那块钉在左栏底部
	row.add_child(left_board)
	var left := _vbox(8)
	left.custom_minimum_size.x = 300 - 32
	left_board.add_child(left)
	var maps := ScrollContainer.new()     # 地图越开越多：这一列自己滚
	maps.name = "MapScroll"
	maps.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	maps.follow_focus = true
	maps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(maps)
	_map_list = _vbox(MAP_PLAQUE_GAP)     # 226 批二：小标题「地图」与缺数据那句删了
	_map_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	maps.add_child(_map_list)
	_build_side_tip()
	_build_extras()

	_preview = MapPreview.new()
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var middle := _vbox(8)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(middle)
	_extras_slot = Control.new()     # 【这趟另外】折起时占的那一条；展开了往下盖住地图上头
	_extras_slot.name = "ExtrasSlot"
	_extras_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_extras_slot.hide()
	_extras_slot.item_rect_changed.connect(_place_extras)
	_extras_slot.visibility_changed.connect(func(): _place_extras.call_deferred())
	middle.add_child(_extras_slot)
	middle.add_child(_build_loose())
	middle.add_child(_preview)
	_spawn_line = _label("", 18, UiTheme.INK)
	_spawn_line.name = "SpawnLine"
	_spawn_line.set_meta(&"exempt_bare_text", "ink")     # 墨字直接写在地图纸上，同「出发」上面那行
	_spawn_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spawn_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART     # 英文长：折行，不把整页撑宽
	_spawn_line.custom_minimum_size.y = 30.0 if UiText.lang == "zh" else 64.0     # 没挑时也占着（英文两行）：挑上了地图不跳
	middle.add_child(_spawn_line)
	_preview.entry_pressed.connect(pick_spawn)
	_preview.entry_hovered.connect(_on_entry_hovered)
	_preview.end_hovered.connect(_on_end_hovered)
	_preview.place_pressed.connect(peek_place)
	_peek_line = _label("", 20, Color("4a3a28"))
	_peek_line.name = "PeekLine"
	_peek_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_peek_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.add_child(_peek_line)
	_peek_line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_spawn_tip = SpawnTip.new()
	add_child(_spawn_tip)

	var right_board := _on_paper(0, PAPER_INSET)
	right_board.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(right_board)
	var right := _vbox(18)
	right.custom_minimum_size.x = PactPlate.WIDTH
	right_board.add_child(right)
	# 180 补二（作者 10:09）：右上只写角色名，没有标题，负重 / 地图 / 难度各行都不要（左列与难度块自己在显示）。
	# 定稿：写在一张钉着的便条上（浅底墨字、居中）
	_summary = _label("", 22, UiPalette.FG)
	var note := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_SUMMARY_NOTE, 26, 20, 26, 20)
	note.custom_minimum_size.y = 88
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var lines := _vbox(2)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_child(_summary)
	_trip_weather = WeatherMark.trip_note(PactPlate.WIDTH - 52.0, UiPalette.FG)
	lines.add_child(_trip_weather)
	_quick_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quick_note.hide()
	_extra_note = _label("", 16, UiPalette.FG)
	_extra_note.name = "ExtraNote"
	_extra_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_extra_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_extra_note.hide()
	lines.add_child(_extra_note)
	lines.add_child(_quick_note)
	lines.add_child(_build_summary_preset())
	note.add_child(lines)
	right.add_child(note)
	# 466（作者 12-23）：收着是「开启挑战」铜牌（没解锁压灰）；点开是铆钉铜板，总点数计数器骑在上沿，九行各自加减
	_pact_plate = PactPlate.new()
	_pact_plate.animate = _animations_on()
	_pact_plate.describe = func(id: String, k: int) -> String: return Pact.describe(id, k)
	_pact_plate.counter_tip = pact_counter_tip
	_pact_plate.set_options(Pact.options())
	right.add_child(_pact_plate)
	_pact_plate.selection_changed.connect(_on_pact_changed)
	_pact_plate.open_pressed.connect(func(): _pact_plate.set_open(true, true))
	return row


#region ENDS-01：手头的事
var loose: LoosePaper = null
var loose_sheet: LooseSheet = null


func _build_loose() -> LoosePaper:
	loose = LoosePaper.new()
	loose.items = flow.items
	loose.hide()
	loose.picked.connect(_go_loose)
	loose.hovered.connect(_point_loose)
	loose.put_away.connect(func(id: String, off: bool) -> void:
		LooseEnds.set_off(flow, id, off, _loose_hand())
		flow.save_meta()
		_sync_loose())
	loose.asked_all.connect(func() -> void:
		loose_sheet = LooseSheet.open(self, loose)
		loose_sheet.closed.connect(func() -> void: loose_sheet = null)
		_sync_loose())
	return loose


## 从仓库拿出来、摆在棋盘上的也算还在手里
func _loose_hand() -> Array:
	return board.items().map(func(i: ItemInstance) -> StringName: return i.def.id) if board != null else []


func _sync_loose() -> void:
	if loose == null:
		return
	var all := LooseEnds.all_rows(flow, _loose_hand())
	loose.fill(LooseEnds.paper(flow, _loose_hand()), all.size())
	if loose_sheet != null:
		loose_sheet.fill(all, flow.meta.ends_off)


## 点一行：有去处的挑好那张图，别的跳到营地管它的那一页（出征页先照【返回】收好）
func _go_loose(row: Dictionary) -> void:
	if loose_sheet != null:
		loose_sheet.close()
	for i in _chapters.size():
		if _chapters[i].id == row["map"]:
			if i != chapter_index:
				choose_chapter(i)
			return
	if row["tab"] != "":
		_restore_pending()
		flow.show_meta(row["tab"])


func _point_loose(row: Dictionary) -> void:
	var plaques := _map_list.get_children().filter(func(c: Node) -> bool: return c is MapPlaque)
	for i in mini(plaques.size(), _chapters.size()):
		(plaques[i] as MapPlaque).pointed = not row.is_empty() and _chapters[i].id == row["map"]
#endregion


#region 383：第一屏三条折叠横条；第三屏的材料倾向
## 最后一页（383 起固定三页：第三页）
func last_page() -> int:
	return PAGE_MAP


## 第一屏有哪几条：角色总有；食堂开了有食物；万神院到了有信仰
func bar_shown(id: StringName) -> bool:
	match id:
		BAR_MEAL:
			return flow.canteen_open()
		BAR_FAITH:
			return flow.pantheon_listed()
		BAR_SPECIALTY:
			return flow.specialty_open(chapter())
	return true


func bar(id: StringName) -> FoldCard:
	return _bars.get(id, null) as FoldCard


## 点开 / 收起一条（测试与教练层用；同点木牌头）
func open_bar(id: StringName, on: bool = true) -> bool:
	var b := bar(id)
	if b == null or not b.visible:
		return false
	b.set_open(on)
	return true


## 同一时间只展开一条（初值）：点开一条，别的收起
func _on_bar_toggled(id: StringName, on: bool) -> void:
	if on:
		for k in _bars:
			if k != id:
				(_bars[k] as FoldCard).set_open(false)
	match id:
		BAR_MEAL:
			if on:
				_sync_meal()
		BAR_FAITH:
			if on:
				_sync_faith()
				if CoachOverlay.due(flow, GOD_COACH):
					_open_god_book()     # 377 / 383：第一次展开信仰横条 —— 先翻开「万神院与选神」那页，合上再用教练层指一遍
		BAR_SPECIALTY:
			if on:
				_fill_specialty()
				FirstMetNote.offer(self, flow, [[&"faction_specialties", FirstMetNote.rect_of.bind(_spec_picker)]])
	if on:
		close_guide()
	_sync_departure()


func _sync_departure() -> void:
	if _departure == null:
		return
	var choosing := bar(BAR_CHARACTER).open or bar(BAR_FAITH).open or bar(BAR_MEAL).open
	_bar_col.visible = not choosing
	_departure.visible = choosing
	if choosing:
		_departure.refresh(bar(BAR_FAITH).open)


## 各条的显隐与头上的大致信息
func _sync_bars() -> void:
	for id in _bars:
		var b := _bars[id] as FoldCard
		b.visible = bar_shown(id)
		if not b.visible:
			b.set_open(false)
	_sync_bar_heads()


func _sync_bar_heads() -> void:
	if _bars.is_empty():
		return
	_fill_character_head()
	if bar(BAR_MEAL).visible:
		_fill_meal_head()
		if bar(BAR_MEAL).open:
			_sync_meal()
	if bar(BAR_FAITH).visible:
		_fill_faith_head()
	if bar(BAR_SPECIALTY).visible:
		_fill_specialty()
	_sync_departure()


func _clear_head(id: StringName) -> VBoxContainer:
	var s := bar(id).summary
	UiTheme.clear_children(s)
	return s


## 角色那条：头像 + 角色名
func _fill_character_head() -> void:
	var s := _clear_head(BAR_CHARACTER)
	var ch := character()
	if ch == null:
		return
	var face := PortraitSlot.new(HEAD_PORTRAIT, Nameplate.character_face(ch.id))
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(face)
	var who := _head_line(Names.of(ch), 22, UiTheme.INK, "HeadText")
	who.autowrap_mode = TextServer.AUTOWRAP_OFF     # 名字不折行，长了缩字号
	TextFit.shrink_label(who, FoldCard.INNER_W, UiTheme.sz(22), 12)
	s.add_child(who)
	# 报告 428 第 4 条（作者 12-03 选 A）：名字下面一排特性徽记（技能图标），停上去出效果；不写句子
	var badges := _hbox(6)
	badges.name = "HeadBadges"
	badges.alignment = BoxContainer.ALIGNMENT_CENTER
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for e in ch.skill_entries():
		var sk := e.get("skill", null) as RunSkill
		var icon := TextureRect.new()
		icon.texture = EntryIcon.texture_for(sk) if sk != null else LevelPickPanel.role_icon(ch.id)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2.ONE * HEAD_BADGE
		icon.mouse_filter = Control.MOUSE_FILTER_PASS     # 点一下照样传给木牌头（展开）
		icon.tooltip_text = "%s\n%s" % [String(e["name"]), String(e["text"])]
		badges.add_child(icon)
	s.add_child(badges)


## 收着的卡身里的一行字：居中、按卡宽折行
func _head_line(text: String, px: int, ink: Color, node_name: String) -> Label:
	var l := UiTheme.make_label(text, px, ink)
	l.name = node_name
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.custom_minimum_size.x = FoldCard.INNER_W
	TextFit.shrink_words(l, FoldCard.INNER_W, UiTheme.sz(px), 12)
	return l


## 383（作者 2026-11-23）：食物横条现在是哪一种 —— [constant Canteen.PLAN_EATEN] 等七种；在横条里确认了没开饭的那一锅算 &"confirmed"
func meal_state() -> StringName:
	var st: StringName = _meal.get("state", Canteen.PLAN_EMPTY)
	if st == Canteen.PLAN_UNCONFIRMED and _meal_confirmed:
		return &"confirmed"
	return st


## 这一局会吃到的效果（[method Canteen.meal_of] 的格式；吃不到 = 空）
func meal_effect() -> Dictionary:
	match meal_state():
		Canteen.PLAN_MENU_SHORT, Canteen.PLAN_EMPTY:
			return {}
	return flow.plate_meal(_meal.get("meal", {}))     # RELIC-01


## 离开第一屏前要不要弹「食物还没确认」
func meal_unconfirmed() -> bool:
	return bar_shown(BAR_MEAL) and meal_state() == Canteen.PLAN_UNCONFIRMED


## 食物那条头上：名字 + 一行小字（配方 · 饱腹 / 已开饭 · 饱腹 / 缺料的提醒）+ 效果小牌 + 状态牌（样张 s383-departure/v2-1）
func _fill_meal_head() -> void:
	var s := _clear_head(BAR_MEAL)
	var st := meal_state()
	var meal := meal_effect()
	bar(BAR_MEAL).set_locked(st == Canteen.PLAN_EATEN)
	if st == Canteen.PLAN_EMPTY:
		_add_chip(s, UiText.t("canteen.empty_chip"), MealChip.EMPTY)
		return
	s.add_child(_head_line(meal_title(), 20, UiTheme.INK, "HeadText"))
	var sub := meal_sub_text()
	if sub != "":
		s.add_child(_head_line(sub, 14, Color("b8432f") if st == Canteen.PLAN_FREE_SHORT else MEAL_SUB_INK, "HeadSub"))
	if st == Canteen.PLAN_MENU_SHORT:
		_add_chip(s, UiText.t("canteen.short_mark"), MealChip.SHORT)
		s.add_child(_head_line(UiText.t("canteen.short_note"), 14, MEAL_SUB_INK, "ShortNote"))
		return
	for stat in Canteen.STATS:
		var t := Canteen.line_of(meal, stat)
		if t != "":
			_add_chip(s, t)
	var no_ware := Cookware.missing_text(_meal.get("wares", []))     # POT-01：缺的锅具，出发前写明
	if no_ware != "":
		s.add_child(_head_line(no_ware, 14, MEAL_SUB_INK, "NoWareHead"))
	if st == Canteen.PLAN_UNCONFIRMED:
		_add_chip(s, UiText.t("canteen.unconfirmed"), MealChip.PENDING)


func _add_chip(box: Control, text: String, kind: StringName = &"") -> void:
	var chip: MealChip = MealChip.make(text) if kind == &"" else MealChip.make(text, kind)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	TextFit.shrink_label(chip.label, FoldCard.INNER_W - chip.get_theme_stylebox("panel").get_minimum_size().x, UiTheme.sz(15), 10)
	box.add_child(chip)


## 横条头上的大名：配方名，没照配方就是【自由组合】
func meal_title() -> String:
	var n := String(_meal.get("name", ""))
	return n if n != "" else UiText.t("canteen.unnamed")


## 名字下面那一行小字
func meal_sub_text() -> String:
	var st := meal_state()
	var sat := UiText.t("canteen.satiety") % int(meal_effect().get("satiety", 0))
	match st:
		Canteen.PLAN_EATEN:
			return UiText.t("canteen.sub_join") % [UiText.t("canteen.eaten_mark"), sat]
		Canteen.PLAN_MENU_SHORT:
			return UiText.t("canteen.recipe_sub")
		Canteen.PLAN_FREE_SHORT:
			return UiText.t("canteen.free_short_note")
		Canteen.PLAN_EMPTY:
			return ""
	if String(_meal.get("name", "")) != "":
		return UiText.t("canteen.sub_join") % [UiText.t("canteen.recipe_sub"), sat]
	return sat


## 食物那条头上写的那一行（测试看）：名字、小字、各条效果、状态，空格隔开
func meal_head_text() -> String:
	var st := meal_state()
	if st == Canteen.PLAN_EMPTY:
		return UiText.t("canteen.empty_chip")
	var parts: Array[String] = [meal_title(), meal_sub_text()]
	if st == Canteen.PLAN_MENU_SHORT:
		parts.append(UiText.t("canteen.short_mark"))
	else:
		for stat in Canteen.STATS:
			var t := Canteen.line_of(meal_effect(), stat)
			if t != "":
				parts.append(t)
	if st == Canteen.PLAN_UNCONFIRMED:
		parts.append(UiText.t("canteen.unconfirmed"))
	return "  ".join(parts.filter(func(x: String) -> bool: return x != ""))


## 信仰那条：所奉的神的徽记和名字，或【无信者】
func _fill_faith_head() -> void:
	var s := _clear_head(BAR_FAITH)
	var fid := flow.faith_choice()
	var pic := TextureRect.new()
	pic.texture = UiTheme.art_cached("faith/%s" % fid) if fid != &"" else null
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2.ONE * HEAD_PORTRAIT
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic.visible = pic.texture != null
	s.add_child(pic)
	s.add_child(_head_line(faith_head_text(), 22, UiTheme.INK, "HeadText"))


func faith_head_text() -> String:
	var fid := flow.faith_choice()
	if fid == &"":
		return UiText.t("pantheon.humanist")
	var def := flow.faith_defs.get(fid, null) as FaithDef
	return Names.of(def) if def != null else String(fid)


## 信仰那条展开：万神院的神龛一排（无信者在前，没解锁的「？？？？」），点一位就是这一局奉祂
func _sync_faith() -> void:
	if _faith_box == null:
		return
	if _faith_panel == null:
		_faith_panel = PantheonPanelScript.new()
		_faith_panel.setup(flow, PantheonPanelScript.PICK)
		_faith_panel.picked.connect(func(_fid: StringName):
			_sync_bar_heads()
			_sync_faith_note())
		_faith_box.add_child(_faith_panel)
		_faith_note = _head_line("", 18, UiTheme.INK, "FaithNote")
		_faith_box.add_child(_faith_note)
	else:
		_faith_panel.refresh()
	_sync_faith_note()


## 神龛下面那段：奉着的这位是什么样的神
var _faith_note: Label = null


func _sync_faith_note() -> void:
	if _faith_note == null:
		return
	var fid := flow.faith_choice()
	var def := flow.faith_defs.get(fid, null) as FaithDef
	_faith_note.text = "" if def == null else (Pantheon.blurb(fid) if Pantheon.blurb(fid) != "" else Names.description_of(def))


#region FACTION-01 阵营专精
const SPEC_W := SpecialtyPicker.WIDTH
var _spec_picker: SpecialtyPicker = null
## 这一趟选的（空 = 不带）与它再挑的那一种
var spec_faction: StringName = &""
var spec_pick: StringName = &""
## 封存哪一份口粮（棋盘上的 uid；没点过就取第一份能封的）
var _reserve_uid := -1


func _spec_effect() -> SpecialtyEffect:
	return Specialties.effect_of(spec_faction) if spec_faction != &"" and flow.specialty_open(chapter()) else null


## 沿用上一局带的（只认永久开放的：试用要自己点）
func _restore_specialty() -> void:
	var last := flow.meta.commissions.last_specialty
	var f := Commissions.faction(StringName(String(last.get("faction", ""))))
	if f != null and Specialties.status(flow.meta.commissions, f) == Specialties.OPEN:
		spec_faction = f.id
		spec_pick = StringName(String(last.get("pick", "")))


## 选这一趟带哪一项（空 = 不带）。回营随时换，不花钱；试用要确认出征才算用掉
func choose_specialty(faction: StringName, pick: StringName = &"") -> bool:
	if faction != &"":
		var f := Commissions.faction(faction)
		if f == null or not flow.specialty_open(chapter()) or not Specialties.usable(flow.meta.commissions, f) or specialty_why(faction, pick) != "":
			return false
	spec_faction = faction
	spec_pick = pick
	_sync_rubbing()
	_refresh()
	_sync_bar_heads()
	return true


## 这一项现在做不成的原因（空串 = 行）
func specialty_why(faction: StringName, pick: StringName) -> String:
	var eff := Specialties.effect_of(faction)
	var c := chapter()
	if eff == null or c == null:
		return ""
	if faction == MapRubbing.FACTION and rub_now():
		return UiText.t("rub.surveyor")     # RUBBING-01
	return eff.why(_spec_ctx(c), pick)


## 这一项在这张图上根本用不着（FACTION-02：没有神坛的图不列巡礼）
func specialty_hidden(faction: StringName) -> bool:
	var eff := Specialties.effect_of(faction)
	var c := chapter()
	return eff != null and c != null and eff.hidden(_spec_ctx(c))


## 问专精的那几样（[SpecialtyEffect] 的 `ctx`）
func _spec_ctx(c: ChapterDef) -> Dictionary:
	return {"graph": preview_graph(c, scale_id), "rules": ContentPaths.load_asset("node_rules", String(c.node_rules)) if c.node_rules != &"" else null,
		"board": board, "from": spawn_id, "faith": Pantheon.choice(flow.meta), "meta": flow.meta,
		"chapter": c, "enemies": flow.enemies, "scale": scale_id}


func specialty_picks(faction: StringName) -> Array[StringName]:
	var eff := Specialties.effect_of(faction)
	return eff.picks_in(_spec_ctx(chapter())) if eff != null and chapter() != null else [] as Array[StringName]


## 出发前再问一遍：选完以后又换了图、把口粮拿走了、箱子放不下
func _spec_block() -> String:
	var eff := _spec_effect()
	if eff == null or board == null:
		return ""
	if eff.loan() != &"" and _loan_box() == null:
		return UiText.t("spec.no_room")
	if eff.reserves() and reserved() == null:
		return UiText.t("spec.no_ration")
	return specialty_why(spec_faction, spec_pick)


func _loan_box() -> ItemInstance:
	if board != null:
		for inst: ItemInstance in board.items():
			if LoanCase.is_loan(inst) and not LoanCase.is_exhibit(inst) and not SecondNotes.is_parcel(inst) and not Cargo.is_cargo(inst) and not Regulars.is_loan(inst):
				return inst
	return null


## ENVOY-02：棋盘上那件展品（没借、摆不下 = null）
func _exhibit() -> ItemInstance:
	if board != null:
		for inst: ItemInstance in board.items():
			if LoanCase.is_exhibit(inst):
				return inst
	return null


func _parcel() -> ItemInstance:
	if board != null:
		for inst: ItemInstance in board.items():
			if SecondNotes.is_parcel(inst):
				return inst
	return null


## 借了展品又能自带东西的图：摆上棋盘；退掉了、换到不能带的图就收走
func _sync_exhibit() -> void:
	if board == null:
		return
	var on := _exhibit()
	var want := _exhibit_wanted()
	if (on.def.id if on != null else &"") == want:
		return
	_hold_refresh += 1
	if on != null:
		board.remove(on.uid)
	if want != &"":
		board.try_add(ExhibitHall.make(flow.meta, flow.items), true)
	_hold_refresh -= 1


func _exhibit_wanted() -> StringName:
	return ExhibitHall.borrowed(flow.meta) if chapter() != null and chapter().allow_carry_in and not ExhibitHall.is_out(flow.meta) else &""


## NOTE-02「原封送达」：接着这张、去的图又算委托，就把借来的货捆摆上棋盘；放不下就这一趟先不带，腾出位子再摆
func _sync_parcel() -> void:
	if board == null:
		return
	var c := chapter()
	var want := c != null and c.allow_carry_in and not SecondNotes.in_hand(flow.meta.commissions, &"carry_parcel").is_empty() \
		and not flow.commission_snapshot(c).is_empty()
	var it := _parcel()
	if want == (it != null):
		return
	_hold_refresh += 1
	if it != null:
		board.remove(it.uid)
	else:
		board.try_add(LoanCase.make(flow.items.get_def(SecondNotes.PARCEL), flow.meta.allocate_uid()), true)
	_hold_refresh -= 1


## CARGO-01：接了的货送去这张图就摆上棋盘；摆不下说一句要腾多大，腾出来再摆上
func _sync_cargo() -> void:
	if board == null:
		return
	var on: ItemInstance = null
	for inst: ItemInstance in board.items():
		if Cargo.is_cargo(inst):
			on = inst
	var want := flow.cargo_for(chapter())
	if want == &"":
		_cargo_short = false
	if (on.def.id if on != null else &"") == want:
		return
	var def := flow.items.get_def(want)
	_hold_refresh += 1
	if on != null:
		board.remove(on.uid)
	var short := def != null and not board.try_add(Cargo.make(def, flow.meta.allocate_uid()), true)
	_hold_refresh -= 1
	if short and not _cargo_short:
		var box := def.shape.size_rotated(0)
		warn(UiText.t("cargo.no_room") % [Names.of(def), box.x, box.y])
	_cargo_short = short


## 这件货摆不下，已经说过了
var _cargo_short := false


## NPC-01：这一趟不带的借件（双击拿下来的）；换张图、重新进出征页又摆上
var _left_behind: Dictionary = {}
var _left_for: StringName = &""


## NPC-01：铁匠借的剑、店主托的钱袋，去的图合适就摆上棋盘；放不下就先不带，腾出位子再摆
func _sync_regulars() -> void:
	var c := chapter()
	if board == null or c == null:
		return
	if _left_for != c.id:
		_left_for = c.id
		_left_behind.clear()
	var want: Array[StringName] = []
	if c.allow_carry_in and flow.regulars_on() and not flow.tutorial_chapters().has(c):
		want = Regulars.loans(flow.meta, c.id)
	_hold_refresh += 1
	for raw in board.items().duplicate():
		var inst := raw as ItemInstance
		if Regulars.is_loan(inst):
			if want.has(inst.def.id):
				want.erase(inst.def.id)
			else:
				board.remove(inst.uid)
	for id in want:
		if not _left_behind.has(id):
			board.try_add(LoanCase.make(flow.items.get_def(id), flow.meta.allocate_uid()), true)
	_hold_refresh -= 1


## 这一趟先不带
func leave_loan(uid: int) -> bool:
	var inst := board.get_item(uid) if board != null else null
	if not Regulars.is_loan(inst):
		return false
	_left_behind[inst.def.id] = true
	board.remove(uid)
	_refresh()
	return true


## 要封存的那一份（没有 = null）
func reserved() -> ItemInstance:
	var eff := _spec_effect()
	if eff == null or not eff.reserves():
		return null
	var first: ItemInstance = null
	for inst in carried():
		if eff.can_reserve(inst):
			if inst.uid == _reserve_uid:
				return inst
			if first == null:
				first = inst
	return first


#region RACK-01 驮具作坊
var _rent_row: RackRentRow = null
## 想租哪一只（空 = 不租）。棋盘重摆后照它再摆一次
var rented: StringName = &""


## 点一颗键：没租 / 租的别的 → 换成这一只；点着的那只 → 不租了。放不下、钱不够时说一句，棋盘不动
func rent_rack(id: StringName) -> bool:
	var want := &"" if id == rented else id
	var why := ""
	if board == null or not flow.rack_rental_open(chapter()):
		return false
	if want != &"" and rented == &"" and flow.meta.funds < flow.preset_price(preset()) + RackRental.FEE:
		why = UiText.t("setup.preset_poor")
	elif not _swap_rack(want):
		why = UiText.t("rent.no_room")
	if why != "":
		warn(why)
	_refresh()
	return why == ""


## 棋盘上的背架换成 [param want]；架子里放不下的回仓库（上一局带回来的回地上）
func _swap_rack(want: StringName) -> bool:
	var next := RackRental.make(flow.items.get_def(want), flow.meta.allocate_uid()) if want != &"" else null
	var mine := carried().map(func(i: ItemInstance) -> int: return i.uid)
	_hold_refresh += 1
	var got := RackRental.swap(board, next, func(uid: int) -> bool: return mine.has(uid))
	for inst: ItemInstance in got["left"]:
		_send_back(inst)
	_hold_refresh -= 1
	if got["ok"]:
		rented = want
	return got["ok"]


## 背架跟着选择走：棋盘重摆了就再摆上，换到租不了的图就收走
func _sync_rack() -> void:
	if board == null:
		return
	var rentable := flow.rack_rental_open(chapter())
	if _rent_row != null:
		_rent_row.visible = rentable
	var now := RackRental.on_board(board)
	var want := rented if rentable else &""
	if (now.def.id if now != null else &"") != want and not _swap_rack(want):
		rented = now.def.id if now != null else &""
	if _rent_row != null:
		_rent_row.show_choice(rented)


## 出发时要付的租金
func rack_fee() -> int:
	return RackRental.FEE if RackRental.on_board(board) != null else 0
#endregion


## 照上回带之前先让开位子，摆完 [method _refresh] 再放回来
func _lift_loan() -> void:
	for inst: ItemInstance in [_loan_box(), _exhibit(), _parcel()]:
		if inst != null:
			_hold_refresh += 1
			board.remove(inst.uid)
			_hold_refresh -= 1


## 借来的箱子跟着选择走：选了就摆上棋盘，换掉就收走
func _sync_loan() -> void:
	if board == null:
		return
	var eff := _spec_effect()
	var want := eff.loan() if eff != null else &""
	var box := _loan_box()
	if (box.def.id if box != null else &"") == want:
		return
	_hold_refresh += 1
	if box != null:
		board.remove(box.uid)
	var def := flow.items.get_def(want) if want != &"" else null
	if def != null:
		board.try_add(LoanCase.make(def, flow.meta.allocate_uid()), true)
	_hold_refresh -= 1


func _fill_specialty() -> void:
	var s := _clear_head(BAR_SPECIALTY)
	var f := Commissions.faction(spec_faction) if _spec_effect() != null else null
	var text := UiText.t("spec.none")
	if f != null:
		var parts: PackedStringArray = [Specialties.name_of(f)]
		if spec_pick != &"":
			parts.append(_spec_effect().pick_label(spec_pick))
		if reserved() != null:
			parts.append(Names.of(reserved().def))
		text = " · ".join(parts)
	var joints := flow.joint_open(chapter())     # JOINT-02
	s.add_child(_head_line(text, 20, UiTheme.INK, "HeadText"))
	if joints:
		s.add_child(_head_line("%s%s%s" % [UiText.t("joint.title"), UiText.t("tip.colon"), JointServices.name_of(joint_now()) if joint_now() != &"" else UiText.t("joint.none")], 15, MEAL_SUB_INK, "JointText"))
	if bar(BAR_SPECIALTY).open:
		_spec_picker.show_choice(flow.meta.commissions, f.id if f != null else &"", spec_pick, specialty_why, specialty_hidden, specialty_picks)
		_fill_joint(joints)
#endregion


#region RULE-RUN-01 立个规矩
## 选了哪一条（空 = 不立）；每次出发重新选
var rule_pick: StringName = &""


## 真会立的那一条：这张图没有这一项就不算
func rule_now() -> StringName:
	return rule_pick if flow.rule_open(chapter()) else &""


func rule_why(rule: StringName) -> String:
	return BoardVow.start_why(rule, board.items()) if board != null else ""


func choose_rule(rule: StringName) -> void:
	rule_pick = rule
	_refresh()


func _rule_row() -> Dictionary:
	var choices: Array = []
	for r: StringName in [&""] + BoardVow.ALL:
		var tip := func() -> String: return "\n".join([BoardVow.text_of(r), rule_why(r)]).strip_edges() if r != &"" else ""
		choices.append({"id": "Rule_none" if r == &"" else String(r), "text": UiText.t("rule.none") if r == &"" else BoardVow.name_of(r), "on": r == rule_pick,
			"tip": tip, "pick": choose_rule.bind(r)})
	return {"id": &"rule", "title": UiText.t("rule.title"), "price": 0, "lit": rule_now() != &"", "choices": choices}
#endregion


#region JOINT-02 联合服务
var _joint_picker: JointPicker = null
var _joint_tabs: HBoxContainer = null
## 现在翻在第二页（联合服务）
var joint_page := false
var joint_service: StringName = &""


## 真正会带的那一种：选过、这一章能选、图上用得着
func joint_now() -> StringName:
	return joint_service if joint_service != &"" and joint_why(joint_service) == "" else &""


func joint_why(service: StringName) -> String:
	var c := chapter()
	if c == null or not flow.joint_open(c) or JointServices.tier(flow.meta.commissions, service) == 0:
		return UiText.t("joint.no_use")
	if service == JointServices.IMPRINT:     # JOINT-05：在试阵台上打过一场才算选了它
		return "" if ImprintSample.used(flow.meta) else UiText.t("joint.in_bench" if flow.bench_listed() else "joint.need_bench")
	if ImprintSample.used(flow.meta):
		return UiText.t("joint.spent_bench")
	var g := preview_graph(c, scale_id)
	return UiText.t("joint.no_use") if JointServices.hidden(service, g, _spec_ctx(c)) else JointServices.why(service, g, flow.faith_defs.get(Pantheon.choice(flow.meta)), bool(Pantheon.access(flow.meta)["bless"]))


func choose_joint(service: StringName) -> bool:
	if service != &"" and joint_why(service) != "":
		return false
	joint_service = service
	_refresh()
	_sync_bar_heads()
	return true


func show_joint_page(on: bool) -> void:
	joint_page = on
	_fill_specialty()
	if on:
		FirstWindow.offer(self, flow, &"joint_services")


func _fill_joint(joints: bool) -> void:
	UiTheme.clear_children(_joint_tabs)
	_joint_tabs.visible = joints
	_joint_picker.visible = joints and joint_page
	_spec_picker.visible = not _joint_picker.visible
	if not joints:
		return
	for second: bool in [false, true]:
		var tab := StoneChip.make(UiText.t("joint.title" if second else "spec.title"), func(): show_joint_page(second))
		tab.name = "Tab_joint" if second else "Tab_spec"
		tab.set_pressed_no_signal(second == joint_page)
		_joint_tabs.add_child(tab)
	_joint_picker.show_choice(flow.meta.commissions, joint_now(), preview_graph(chapter(), scale_id), joint_why, _spec_ctx(chapter()))
#endregion


## 选这一局奉谁（空 = 无信者）；万神院没到不认
func choose_god(fid: StringName) -> bool:
	if _faith_panel == null:
		_sync_faith()
	return _faith_panel.choose(fid)


func faith_panel():
	return _faith_panel


## 377：第一次选神的讲解（看完记进 coach_seen）与它先翻开的百科页（383：从出征时跳出的选神弹窗挪到信仰横条）
const GOD_COACH := &"god_pick"
const GOD_PAGE := "pantheon_choose"
const EncyclopediaScreenScript := preload("res://ui/game/encyclopedia_screen.gd")
var _god_book: GameScreen = null
var _god_coach: CoachOverlay = null


func _open_god_book() -> void:
	if _god_book != null or not flow.encyclopedia().has_page(GOD_PAGE):
		_show_god_coach.call_deferred()
		return
	var book = EncyclopediaScreenScript.new()
	book.screen = GameFlow.Screen.ENCYCLOPEDIA
	book.flow = flow
	book.font = font
	book.back = close_god_book
	book.z_index = 10
	_god_book = book
	add_child(book)
	book.open({"page": GOD_PAGE})
	ModalFocus.open(book, false)


## 合上翻开的那页，接着放教练层
func close_god_book() -> void:
	if _god_book == null:
		return
	_god_book.queue_free()
	_god_book = null
	_show_god_coach.call_deferred()


func god_book() -> GameScreen:
	return _god_book


func god_coach() -> CoachOverlay:
	return _god_coach


func _show_god_coach() -> void:
	if not is_inside_tree() or _god_coach != null or _faith_panel == null or not CoachOverlay.due(flow, GOD_COACH):
		return
	var shrines: Node = _departure
	_god_coach = CoachOverlay.run_on(self, GOD_COACH, flow, font, func(id: StringName) -> Rect2: return god_target(shrines, id))
	if _god_coach != null:
		_god_coach.closed.connect(func(): _god_coach = null)


## 教练层指的地方：`shrines` 一排神龛、`none` 无信者那座、`choose` 第一个点得动的【奉祂】
static func god_target(shrines: Node, id: StringName) -> Rect2:
	if shrines == null or not is_instance_valid(shrines):
		return Rect2()
	var n: Control = null
	match id:
		&"shrines":
			n = shrines.find_child("Shrines", true, false) as Control
		&"none":
			n = shrines.find_child("Shrine_none", true, false) as Control
		&"choose":
			for b in shrines.find_children("Choose_*", "Button", true, false):
				if not (b as Button).disabled and b.name != "Choose_none":
					n = b as Control
					break
	return n.get_global_rect() if n != null else Rect2()


## 383（作者 2026-11-23）：食物横条展开 —— 左边「这一锅」（效果按选着的角色算终值、饱腹；没确认的那一锅有【确认这一锅】），
## 右边一列配方，每份【应用】（缺料标「缺 N 样」）。开过饭只能看。样张 s383-departure/v2-2、v2-4
func _sync_meal() -> void:
	if _departure != null and bar(BAR_MEAL).open:
		_departure.meals.refresh()
	if _meal_box == null:
		return
	for c in _meal_box.get_children():
		_meal_box.remove_child(c)
		c.queue_free()
	_meal_btns.clear()
	if not flow.canteen_open():
		return
	var cn := flow.meta.canteen
	var st := meal_state()
	var meal := meal_effect()
	var row := _hbox(20)
	_meal_box.add_child(row)
	var pot := _vbox(6)
	pot.name = "ThisPot"
	pot.custom_minimum_size.x = 320
	row.add_child(pot)
	var head := _label(UiText.t("canteen.this_pot") % meal_title(), 18, UiPalette.FG)
	head.name = "PotName"
	pot.add_child(head)
	if int(meal.get("count", 0)) == 0:
		pot.add_child(_label(UiText.t("canteen.short_note") if st == Canteen.PLAN_MENU_SHORT else UiText.t("canteen.menu_empty_pot"), 16, UiPalette.DIM))
	else:
		for t in Canteen.final_lines(character(), meal):
			pot.add_child(_label(t, 16, UiPalette.FG))
		var sat := _label(UiText.t("canteen.satiety") % int(meal.get("satiety", 0)), 16, UiPalette.FG)
		sat.tooltip_text = UiText.t("canteen.satiety_tip")
		sat.mouse_filter = Control.MOUSE_FILTER_PASS
		pot.add_child(sat)
	var no_ware := Cookware.missing_text(_meal.get("wares", []))     # POT-01
	if no_ware != "":
		var wl := _label(no_ware, 15, UiPalette.DIM)
		wl.name = "NoWare"
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pot.add_child(wl)
	if st == Canteen.PLAN_FREE_SHORT:
		pot.add_child(_label(UiText.t("canteen.free_short_note"), 15, Color("e07a5f")))
	if st == Canteen.PLAN_EATEN:     # 在食堂开过饭：只能看、不能换
		var note := _label(UiText.t("canteen.eaten_note"), 15, UiPalette.DIM)
		note.name = "EatenNote"
		pot.add_child(note)
		return
	if st == Canteen.PLAN_UNCONFIRMED:
		var ok := _button(UiText.t("canteen.confirm"), func(): confirm_meal(), 16)
		_skin_entry(ok, UiTheme.BUTTON_MAP_ENTRY, MAP_SUB_H)
		ok.name = "ConfirmMeal"
		pot.add_child(ok)
	var list := _vbox(6)
	list.name = "Menus"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.custom_minimum_size.x = MEAL_LIST_W
	row.add_child(list)
	list.add_child(_label(UiText.t("canteen.recipes"), 15, UiPalette.DIM))
	for k in cn.menus.size():
		var idx := k
		var line := _hbox(10)
		list.add_child(line)
		var nm := _label(String(cn.menus[k].get("name", "")), 16, UiPalette.FG)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(nm)
		var miss := (cn.coverage(cn.menus[k].get("cells", []))["gaps"] as Array).size()
		if miss > 0:
			line.add_child(MealChip.make(UiText.t("canteen.gaps") % miss, MealChip.SHORT, 13))
		var b := _button(UiText.t("canteen.apply"), func(): choose_menu(idx), 14)
		_skin_entry(b, UiTheme.BUTTON_MAP_ENTRY, MEAL_APPLY_H)
		b.name = "Apply%d" % k
		b.tooltip_text = UiText.t("canteen.menu_load_tip")
		_meal_btns.append(b)
		line.add_child(b)


## 应用第 [param i] 份配方（不动锅：出发那一刻才从食材仓库摆、才吃）。缺料照摆够的那部分，弹「食材不足」。
## 返回缺几格；开过饭不能换（返回 -1）
func choose_menu(i: int) -> int:
	if meal_state() == Canteen.PLAN_EATEN:
		return -1
	var p := flow.canteen_plan_menu(i)
	if p.is_empty():
		return -1
	_meal = p
	_meal_confirmed = false
	_sync_meal()
	_fill_meal_head()
	var miss := int(p.get("gaps", 0))
	if miss > 0:
		meal_notice = NoticeModal.open(self, UiText.t("canteen.short_title"), UiText.t("canteen.short_body"), [[UiText.t("coach.ok"), Callable(), true]])
	return miss


## 【确认这一锅】：食堂里摆了没开饭的那一锅，开局照常吃
func confirm_meal() -> void:
	_meal_confirmed = true
	_sync_meal()
	_fill_meal_head()


## 自由搭配只写本次出征计划，沿用出发时才取料的流程。
func plan_ingredients(cells: Array) -> bool:
	if not flow.canteen_open() or meal_state() == Canteen.PLAN_EATEN:
		return false
	var cn := flow.meta.canteen
	var stock := {}
	for it in cn.store.items():
		if Canteen.is_ingredient(it.def) and not it.is_locked_by_player():
			stock[it.def.id] = stock.get(it.def.id, 0) + 1
	for cell in cells:
		var id := StringName(cell.id)
		if stock.get(id, 0) <= 0:
			return false
		stock[id] -= 1
	var trial := Canteen.from_dict(cn.to_dict(), flow.items)
	if not cells.is_empty() and (not trial.load_cells(cells).is_empty() or trial.food_count() != cells.size()):
		return false
	_meal = {"state": Canteen.PLAN_EMPTY if cells.is_empty() else Canteen.PLAN_FREE,
		"name": "", "cells": cells.duplicate(true), "meal": {} if cells.is_empty() else trial.current_meal(), "gaps": 0}
	_meal_confirmed = false
	_fill_meal_head()
	_sync_meal()
	return true


func meal_buttons() -> Array[Button]:
	return _meal_btns


## 出发前告诉 [GameFlow] 这一局吃什么（[constant GameFlow.MEAL_POT] 等）
func _hand_meal() -> void:
	flow.meal_cells = []
	flow.meal_menu = ""
	match meal_state():
		Canteen.PLAN_EATEN, &"confirmed":
			flow.meal_mode = GameFlow.MEAL_POT
		Canteen.PLAN_MENU, Canteen.PLAN_FREE, Canteen.PLAN_FREE_SHORT:
			flow.meal_mode = GameFlow.MEAL_CELLS
			flow.meal_cells = (_meal.get("cells", []) as Array).duplicate(true)
			flow.meal_menu = String(_meal.get("name", ""))
		_:
			flow.meal_mode = GameFlow.MEAL_NONE if flow.canteen_open() else GameFlow.MEAL_POT


## 左栏小悬浮窗（[method _show_side_tip]）：建一次，挂在屏上（top_level）
func _build_side_tip() -> void:
	_bias_tip = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_NODE_HINT, 20, 14, 20, 14)
	_bias_tip.name = "BiasTip"
	_bias_tip.top_level = true
	_bias_tip.z_index = 20
	_bias_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bias_tip.visible = false
	_bias_tip_label = UiTheme.make_label("", 15, BIAS_TIP_INK)
	_bias_tip_label.theme_type_variation = UiTheme.LABEL_BOLD
	_bias_tip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bias_tip.add_child(_bias_tip_label)
	add_child(_bias_tip)


## 左栏小悬浮窗（规模章等共用）：摆在 [param ctrl] 右边、竖着居中
func _show_side_tip(ctrl: Control, text: String) -> void:
	if _bias_tip == null or ctrl == null or text == "" or not ctrl.is_visible_in_tree():
		hide_bias_tip()
		return
	var tag := ctrl
	if tag is PresetTag:
		_bias_tip_label.custom_minimum_size.x = minf(340.0, get_viewport_rect().size.x * 0.4)
		_bias_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		_bias_tip_label.custom_minimum_size.x = 0.0
		_bias_tip_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_bias_tip_label.text = text
	_bias_tip.visible = true
	_bias_tip_label.size = Vector2(_bias_tip_label.custom_minimum_size.x, 0.0)     # 先按这个宽折好行再量高，不然头一次按一字一行算，纸条顶天立地（清单 179）
	_bias_tip_label.get_line_count()
	_bias_tip_label.update_minimum_size()
	_bias_tip.reset_size()
	var r := tag.get_global_rect()
	var limit := get_viewport_rect().size - _bias_tip.size
	var pos := Vector2(r.end.x + 12.0, r.get_center().y - _bias_tip.size.y * 0.5)
	if pos.x > limit.x:
		pos.x = r.position.x - 12.0 - _bias_tip.size.x
	_bias_tip.global_position = pos.clamp(Vector2.ZERO, limit.max(Vector2.ZERO)).round()


func hide_bias_tip() -> void:
	if _bias_tip != null:
		_bias_tip.visible = false


## 倾向小签的悬浮窗（测试看）
func bias_tip() -> PanelContainer:
	return _bias_tip


func bias_tip_text() -> String:
	return _bias_tip_label.text if _bias_tip != null and _bias_tip.visible else ""


## 配道具页的随身技能圆槽（测试看）
func belt_slots() -> Array[BeltGrantSlot]:
	var out: Array[BeltGrantSlot] = []
	if _belt_row != null:
		for c in _belt_row.get_children():
			out.append(c as BeltGrantSlot)
	return out
#endregion


#region 161：翻页
func page() -> int:
	return _page


## 切片 v6.14 §3.3：第一次翻到配道具页、这一章有预设 —— 说一句「任选一套，点一下就换上」（只说一次，记在局外）
func _preset_hint() -> void:
	if flow.meta == null or flow.meta.flag(FLAG_PRESET_HINT) > 0 or _preset_list().is_empty():
		return
	flow.meta.set_flag(FLAG_PRESET_HINT, 1)
	show_preset_hint()


## 报告 428 第 5 条（作者 12-03 选 A）：首次提示不再是屏顶的告示卷（英文大字号会压住页面标题），
## 改成挂在预设牌那一列正下方的小纸条，箭头朝上指着预设牌；选了预设、翻页或 [constant PRESET_HINT_SECONDS] 秒后收
const PRESET_HINT_SECONDS := 10.0
const PRESET_HINT_ARROW := 12.0
var _preset_hint_box: Control = null
var _preset_hint_x := 0.0


func show_preset_hint() -> void:
	if _preset_scroll == null:
		return
	if _preset_hint_box == null:
		_preset_hint_box = Control.new()
		_preset_hint_box.name = "PresetHint"
		_preset_hint_box.top_level = true
		_preset_hint_box.z_index = 20
		_preset_hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_NODE_HINT, 20, 14, 20, 14)
		paper.name = "Paper"
		paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paper.position = Vector2(0, PRESET_HINT_ARROW)
		var line := UiTheme.make_label(UiText.t("setup.preset_hint"), 15, BIAS_TIP_INK)
		line.theme_type_variation = UiTheme.LABEL_BOLD
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = 260.0
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paper.add_child(line)
		_preset_hint_box.add_child(paper)
		_preset_hint_box.draw.connect(func():     # 指向上面预设牌的小三角
			var x := _preset_hint_x
			_preset_hint_box.draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x - PRESET_HINT_ARROW * 0.8, PRESET_HINT_ARROW + 1.0),
				Vector2(x + PRESET_HINT_ARROW * 0.8, PRESET_HINT_ARROW + 1.0)]), BIAS_TIP_INK))
		add_child(_preset_hint_box)
	_preset_hint_box.visible = true
	_place_preset_hint.call_deferred()
	if is_inside_tree():
		get_tree().create_timer(PRESET_HINT_SECONDS).timeout.connect(hide_preset_hint)


func _place_preset_hint() -> void:
	if _preset_hint_box == null or not _preset_hint_box.visible or _preset_scroll == null:
		return
	var paper := _preset_hint_box.get_node("Paper") as Control
	paper.reset_size()
	_preset_hint_box.size = paper.size + Vector2(0, PRESET_HINT_ARROW)
	var col := _preset_scroll.get_global_rect()
	var tip := col.get_center().x     # 箭头指着预设那一列的正中；那一列在最右边，纸条往左收，不出屏
	var left := minf(tip - PRESET_HINT_ARROW - 14.0, get_global_rect().end.x - PAGE_MARGIN - paper.size.x)
	_preset_hint_x = tip - left
	_preset_hint_box.global_position = Vector2(left, col.end.y + 4.0).round()
	_preset_hint_box.queue_redraw()


func hide_preset_hint() -> void:
	if _preset_hint_box != null:
		_preset_hint_box.visible = false


## 首次预设提示那张纸条（测试看；没出过 null）
func preset_hint_box() -> Control:
	return _preset_hint_box


## 换到第 [param i] 页（0..2）：只显示那一页，标题与右下角按钮跟着变
func show_page(i: int) -> void:
	if i != PAGE_MAP:
		_quick_note.hide()
	var was := _page
	_page = clampi(i, 0, last_page())
	_reached = maxi(_reached, _page)
	if was != _page:
		close_guide()
		KeyWalk.anew()
	if _page == PAGE_MAP:
		_sync_loose()     # ENDS-01
	if _page == PAGE_MAP and flow.next_run_seed >= 0 and flow.next_run_seed != run_seed:
		_reroll_seed()     # 种子进开局屏时取一次，几步之间来回都是同一张图、挑的出生点也留着；调试台中途指定了才换
	if _page != PAGE_MAP:
		close_hint()
		hide_bias_tip()
	if _page != 1:
		hide_preset_hint()
	if _preview != null:
		_preview.focus_mode = Control.FOCUS_ALL if _page == PAGE_MAP else Control.FOCUS_NONE
	for k in _pages.size():
		_pages[k].visible = k == _page
	if _page == 0:
		_sync_bar_heads()     # 383：换过角色，这一锅的终值、头上的名字跟着变
	_warn_few_bags()
	if _page == PAGE_MAP and not guide_showing() and flow.pact_open() and Pace.open(flow.meta, "challenge_note"):
		say_once(&"guide_challenge_seen", UiText.t("guide.challenge"), "challenge_tiers")
	if _page == PAGE_MAP and loose != null and loose.visible:
		FirstMetNote.offer(self, flow, [[&"loose_ends", FirstMetNote.rect_of.bind(loose)]])
	if _page == 1:
		if chapter() != null and chapter().allow_carry_in and flow.meta.warehouse.item_count() > 0:
			say_once(&"guide_stash_seen", UiText.t("guide.stash"), "warehouse")
		var things := FirstMetNote.board_things(flow, board, _board_view)     # HINT-01
		if flow.book_open():
			things.append([CodexMet.BOOK, FirstMetNote.rect_of.bind(_book_key)])
		FirstMetNote.offer(self, flow, things)
		_fit_board()
		_fit_warehouse()     # 作者 10-31 木架：框的边距要等进了树、主题生效才算得出来，翻到这页再量一次
		_preset_hint()
	_repaint(PAGE_ART[_page])
	_plain.visible = _page == 0
	if _enter_btn != null:
		_enter_btn.text = UiText.t("setup.depart") if _page == last_page() else UiText.t("menu.continue")
	if _back_btn != null:
		_back_btn.tooltip_text = UiText.t("setup.back")     # 264 §五（作者 10-29 16:20）：三页都是「返回」，第一页回基地；作者 12-06 R1：键上只画左三角，字进悬浮窗
	TextFit.shrink_button_same(_enter_btn, [UiText.t("menu.continue"), UiText.t("setup.depart")])     # 255 补充一：右下定宽（英文缩字）；三页字号一样
	_sync_preview()
	_refresh()
	if _page == PAGE_MAP and _extras.row_ids().has(&"rule"):
		var note := FirstMetNote.offer(self, flow, [[CodexMet.RULE, FirstMetNote.rect_of.bind(_extras.head)]])     # HINT-01
		if note != null:
			note.max_width = RULE_NOTE_W


var _few_bags_note: PanelContainer = null


## 头一次选到包少的地图：提醒自己多带包（一张图说一次）。换到不缺包的图就收起来
func _warn_few_bags() -> void:
	if chapter() == null or not chapter().few_bags or not chapter().allow_carry_in:
		if _guide != null and _guide == _few_bags_note:
			close_guide()
		_few_bags_note = null
	elif _page == PAGE_MAP:
		var before := _guide
		say_once(StringName("guide_few_bags_" + String(chapter().id)), UiText.t("guide.few_bags"), "bags")
		if _guide != before:
			_few_bags_note = _guide


## 继续（最后一页 = 出发）。第一页没角色走不了
func next_page() -> bool:
	if _page >= last_page():
		return depart()
	if _page == PAGE_MAP and needs_spawn():
		return false
	if _page == 0 and character() == null:
		return false
	if _page == 0 and meal_unconfirmed() and not _notice_up():     # 383：食物还没确认 —— 继续离开 / 留下确认
		meal_notice = NoticeModal.open(self, UiText.t("canteen.leave_title"), UiText.t("canteen.leave_body"), [
			[UiText.t("canteen.leave_go"), func(): _leave_unconfirmed()], [UiText.t("canteen.leave_stay"), func(): _stay_confirm(), true]])
		return false
	show_page(_page + 1)
	return true


## 点顶上的第 [param i] 步：往回直接走；往前和一下下按【继续】一样，拦得住就停在拦下的那一页
func go_step(i: int) -> void:
	if i > _reached:
		return
	if i < _page:
		show_page(i)
	while _page < i and next_page():
		pass


func _sync_steps() -> void:
	if _steps == null:
		return
	var c := chapter()
	var texts: Array[String] = [summary_text(), UiText.t("setup.step_items") % carried().size(), Names.of(c) if c != null else ""]
	_steps.show_step(_page, _reached, texts)


func _notice_up() -> bool:
	return meal_notice != null and is_instance_valid(meal_notice) and meal_notice.is_inside_tree()


## 弹窗选「继续离开」：这一局没有食物效果，锅原样留着
func _leave_unconfirmed() -> void:
	meal_notice = null
	if _page == 0:
		show_page(1)


## 弹窗选「留下确认」：展开食物横条
func _stay_confirm() -> void:
	meal_notice = null
	open_bar(BAR_MEAL)


## 返回（第一页 = 回基地）
func prev_page() -> void:
	if _page == 0:
		cancel()
	else:
		show_page(_page - 1)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if _god_book != null or _god_coach != null or _notice_up() or _fold_box != null or repeat_sheet != null or book_sheet != null or loose_sheet != null or ModalFocus.top_in(get_viewport()) != null:
		return     # 383：翻着书、讲着教练层、弹着窗时回车不翻页
	var focused := get_viewport().gui_get_focus_owner()
	if _page == 1 and focused is PresetTag and key.is_action_pressed(InputKeys.CONFIRM):
		var slot := _preset_btns.find(focused)
		if slot >= 0 and not (focused as PresetTag).disabled:
			choose_preset(slot - 1)
			get_viewport().set_input_as_handled()
			return
	if ModalFocus.on_key(self):
		return     # 键盘停在一颗键上：只按那颗键（清单 77）
	if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		next_page()
		get_viewport().set_input_as_handled()
#endregion


## 090：地上。上一局带回来、还没置入的东西从带回来的棋盘挪进来，记住各自原位（返回基地原样放回）。
## 255 补充二：不再占一栏 —— 是仓库页签列末尾的一页「地上」，只在有东西时出现，大小 = 仓库格子那块；
## 刚进来地上有东西就先翻到这页（不然玩家看不见）；拖着东西停在页签上切页（163）照样能拖回地上
func _build_stash() -> void:
	stash = ItemStash.new(STASH_ID, 0)
	_pending = flow.meta.take_board_to_stash(stash)     # 101 第 4 刀：挪与记原位的账在 MetaState 里
	_stash_view = GroundLayer.new()     # 128：一块地，放手在哪就落在哪
	_stash_view.label_font = font
	_stash_view.stash = stash
	_stash_tab = _warehouse_pages.add_extra(_stash_view)
	_drag.register_view(_stash_view)
	_stash_view.item_double_clicked.connect(quick_move)
	_stash_view.actions_for = item_actions.bind(_stash_view)     # 230
	_drag.drop_filter = _allow_drop
	stash.changed.connect(_refresh)
	_sync_stash_tab()
	_warehouse_pages.show_extra()     # 225：只有包（进了包架）时地上那页不出来，这一下就是空操作


## 「地上」页签：有东西才出，第二行写几件
func _sync_stash_tab() -> void:
	if _warehouse_pages == null or stash == null:
		return
	var n := stash.item_count()
	_warehouse_pages.set_extra_tab(n > 0, "%s\n%s" % [UiText.t("wh.ground_tab"), UiText.t("wh.tab_count") % n], UiText.tn("setup.ground_count", n) % n)
	if _stash_tab != null:
		TextFit.shrink_button(_stash_tab, 9)     # 英文「Ground」在 52 宽的挂牌里


## 正看着仓库页签列里的「地上」那页（测试看）
func on_ground_page() -> bool:
	return _warehouse_pages != null and _warehouse_pages.on_extra()


## 090：落点规则。仓库的东西进不了地上（进去就等于出发时丢掉）；地上的东西上棋盘要这一章允许带入
func _allow_drop(inst: ItemInstance, target: ItemContainer) -> bool:
	if inst == null:
		return false
	if (inst.is_pinned() or LoanCase.is_loan(inst)) and target != board:
		return false
	if target == stash:
		return _pending.has(inst.uid)
	if P07ExpeditionBags.is_loan(inst):
		return target == board     # P07-L1-19：借包只在棋盘上挪，进不了包架、仓库、地上
	if target == flow.meta.rack:
		return BagRack.holds(inst.def) and not _preset_uids.has(inst.uid)     # 225：包架只收包，预设套的包留在棋盘上
	if target == board and AffixRefresh.held(inst):
		return false     # P05-4：刷新待选的目标不能带出
	if target == board and _pending.has(inst.uid):
		var c := chapter()
		return c == null or c.allow_carry_in
	if _preset_uids.has(inst.uid) and target != board:
		return false     # 096：预设套的东西只能在棋盘上挪，进不了仓库 / 地上
	return true


## 一列单选按钮（章节 / 难度 / 角色 / 预设 / 规模各一列）：每个名字一个左对齐的按钮，按下调 `on_pick(序号)`；
## 选中的是哪个由 [method _mark_choice] 标。返回这一列的按钮，顺序同 [param names]
func _choice_column(box: Control, names: Array[String], on_pick: Callable, p_size: int = 14, entry_h: float = MAP_ENTRY_H) -> Array[Button]:
	var btns: Array[Button] = []
	for i in names.size():
		var idx := i
		var b := _button(names[i], func(): on_pick.call(idx), p_size)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_skin_entry(b, UiTheme.BUTTON_MAP_ENTRY, entry_h)     # 乙 石刻：同第三页选地图的纸条，选中压蜡封
		btns.append(b)
		box.add_child(b)
	return btns


## 121：一列里第 [param index] 个是选中的（按下态）
func _mark_choice(btns: Array, index: int) -> void:
	for k in btns.size():
		(btns[k] as Button).set_pressed_no_signal(k == index)


#region 公开动作
## COMM-01：从委托卡【前往】来的，那张图先挑好（读一次就清）
func _pick_wanted() -> void:
	var want := flow.wanted_chapter
	flow.wanted_chapter = &""
	for i in _chapters.size():
		if want != &"" and _chapters[i].id == want and i != chapter_index:
			choose_chapter(i)


func choose_chapter(i: int) -> void:
	if _chapters.is_empty():
		return
	if chapter_index != i:
		_quick_note.hide()
	chapter_index = clampi(i, 0, _chapters.size() - 1)
	_sync_stack()
	_warn_few_bags()
	GameDirector.warm_backdrop(chapter())     # 203：挑了这张图，底图先在后台读着
	# 083：这一章能选的角色、能不能从仓库带东西，都跟着章节变。
	# 161：章节在第三页才挑 —— 已经挑好的角色这一章也能用就留着（棋盘上带的东西不动），不能用才换回第一个
	var keep := character()
	_rebuild_characters()
	_rebuild_scales()
	_sync_presets()     # 285：序章只列免费的
	_hold_refresh += 1
	_apply_supply()     # 切片 v6.14 U02：换了章节，补给跟着换
	_hold_refresh -= 1
	if _warehouse_box != null:
		_warehouse_box.visible = chapter().allow_carry_in
	if _no_carry_note != null:
		_no_carry_note.visible = not chapter().allow_carry_in     # 切片 v6.14 §3.3：仓库藏起来的地方说一句为什么
	var at := _characters.find(keep) if keep != null else -1
	if at < 0 or board == null:
		choose_character(0)
		return
	if loans_on(keep) != (_loans_box != null):
		choose_character(at)     # P07-L1-19：换到 / 换出教程章时借包跟着有无
		return
	character_index = at
	_mark_choice(_character_btns, character_index)
	if not chapter().allow_carry_in:
		_return_carried()
	_refresh()


## 180：这一章能选的规模（环形生成器的 `scales`）；预设图没有 = 空。默认挑上次那档（同一张图时），否则第一档
func _rebuild_scales() -> void:
	_scale_btns.clear()
	scale_id = &""
	var ch := chapter()
	var options := scale_options_of(ch)
	if not options.is_empty():
		var last := flow.meta.flag(FLAG_LAST_SCALE) - 1
		var same_map := flow.meta.flag(FLAG_LAST_MAP) == ch.order + 1
		scale_id = options[last]["id"] if same_map and last >= 0 and last < options.size() else options[0]["id"]
	if _pact_plate != null:
		_pact_plate.visible = SideAreas.advances(ch)     # AREA-01：小型区域没有难度可选
	_rebuild_map_list()
	_sync_preview()


## 一章的规模选项（[method MapSource.scale_options]，没有 map_source = 空）
static func scale_options_of(c: ChapterDef) -> Array[Dictionary]:
	return c.map_source.scale_options() if c != null and c.map_source != null else [] as Array[Dictionary]


## 180：规模那一行右边的小字：「4~5 环　倒计时 36」（193 补充一）
static func scale_note(o: Dictionary) -> String:
	var parts: Array[String] = []
	var r: Vector2i = o.get("rings", Vector2i.ZERO)
	if r.x > 0:
		parts.append((UiText.t("setup.rings") % r.x) if r.y <= r.x else (UiText.t("setup.rings_range") % [r.x, r.y]))
	var limit := int(o.get("step_limit", 0))
	if limit > 0:
		parts.append(UiText.t("setup.scale_countdown") % limit)
	return UiText.t("setup.sep").join(parts)


## 报告 428 第 1 条（作者 12-03 选 A）：不许带入的章那块名牌的悬浮 ——「这一章只带固定补给：匕首、纱布、口粮」（按章节配置列）；能带入的章空
func fixed_supply_tip(c: ChapterDef) -> String:
	if c == null or c.allow_carry_in:
		return ""
	var names: Array[String] = []
	for id in c.starting_items:
		var def := flow.items.get_def(id) if flow != null and flow.items != null else null
		var n := Names.of(def) if def != null else String(id)
		if not names.has(n):
			names.append(n)
	return UiText.t("setup.fixed_supply_tip") % UiText.t("setup.sep_list").join(names) if not names.is_empty() else UiText.t("setup.fixed_supply_none")


## 180：左列重排。作者 11-29 选 B（规格 art/ui/s-map-list）：每张图一块深木名牌 [MapPlaque]（选中压红蜡封）；
## 选中的那块正下方并排几块规模章 [ScaleSeal]（同心圆按规模 1 / 2 / 3 圈、规模名、沙漏 + 倒计时），停在章上出悬浮窗写环数与倒计时
func _rebuild_map_list() -> void:
	if _map_list == null:
		return
	UiTheme.clear_children(_map_list)
	hide_bias_tip()
	for i in _chapters.size():
		var c := _chapters[i]
		var idx := i
		var b := MapPlaque.new(Names.of(c) if c.display_name != "" else String(c.id))
		b.cleared = flow.meta.core_clears.has(c.id)
		if b.cleared:
			b.tooltip_text = UiText.t("setup.core_clear")
		b.set_pressed_no_signal(i == chapter_index)
		b.pressed.connect(func(): choose_chapter(idx))
		var supply := fixed_supply_tip(c)
		if supply != "":     # 报告 428 第 1 条：不许带入的章，名牌上锁，悬浮列固定补给
			b.locked = true
			b.mouse_entered.connect(func(): _show_side_tip(b, supply))
			b.focus_entered.connect(func(): _show_side_tip(b, supply))
			b.mouse_exited.connect(hide_bias_tip)
			b.focus_exited.connect(hide_bias_tip)
		var sky := Weather.of(flow.meta, c)
		if sky != &"":     # WEATHER-01
			var mark := b.hang_weather(sky)
			mark.asked.connect(func(): _show_side_tip(b, Weather.tip(sky)))
			mark.mouse_exited.connect(hide_bias_tip)
			mark.focus_exited.connect(hide_bias_tip)
		_map_list.add_child(b)
		if i != chapter_index:
			continue
		var opts := scale_options_of(c)
		if opts.is_empty():
			continue
		var line := _hbox(SCALE_SEAL_GAP)
		line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		for k in opts.size():
			var o: Dictionary = opts[k].duplicate()
			var sid: StringName = o["id"]
			o["step_limit"] = Night.clock(Weather.stretch(int(o.get("step_limit", 0)), sky), night and Night.fits(sid))     # WEATHER-02：钟走慢了；NIGHT-01：夜里少一点。出发前就算上
			if int(o["step_limit"]) > 0:
				o["step_limit"] = int(o["step_limit"]) + mended_clock(c)     # TRACE-01
			var seal := ScaleSeal.new(String(o["display_name"]), k + 1, int(o.get("step_limit", 0)))
			seal.name = "ScaleSeal_" + String(sid)
			seal.set_pressed_no_signal(sid == scale_id)
			seal.pressed.connect(func(): choose_scale(sid))
			var note := scale_note(o)
			seal.mouse_entered.connect(func(): _show_side_tip(seal, note))
			seal.focus_entered.connect(func(): _show_side_tip(seal, note))
			seal.mouse_exited.connect(hide_bias_tip)
			seal.focus_exited.connect(hide_bias_tip)
			line.add_child(seal)
			_scale_btns[sid] = seal
		_map_list.add_child(line)


## 180 定稿：地图条目 / 规模换成图（钉位、连线红勾在图上，选中是 on 图 = 按下态）
func _skin_entry(b: Button, variation: StringName, height: float) -> void:
	b.theme_type_variation = variation
	b.toggle_mode = true
	b.custom_minimum_size.y = height


## 挑一档规模。空 = 章节自己的默认配置（界面上不列；测试按章节默认配置找的种子用它）
func choose_scale(id: StringName) -> void:
	if id != &"" and not _scale_btns.has(id):
		return
	scale_id = id
	for k in _scale_btns:
		(_scale_btns[k] as Button).set_pressed_no_signal(k == scale_id)
		(_scale_btns[k] as Button).queue_redraw()
	_sync_rubbing()
	_sync_preview()
	_refresh()


func scale_options() -> Array:
	return _scale_btns.keys()


#region DEPART-TIDY-01 这趟另外
## 头一次说规矩的那句最宽多少：夹在地图清单和挑战铜板中间，放得下才不压着【开启挑战】
const RULE_NOTE_W := 230.0
var _extras: TripExtras = null
var _extras_slot: Control = null
## 出发摘要里这几样各一行
var _extra_note: Label = null


## 现在选得了的，一样一行；选不了的不列。以后多一样出发前的选项，在这里多接一行
func extra_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var c := chapter()
	if c == null:
		return out
	if not MapRubbing.of(flow.meta, c).is_empty() and rub_why() == "":     # RUBBING-01
		out.append(_rub_row())
	if AtlasPerks.can_choose(flow.meta, c) and not rub_now():     # FACTION-04
		out.append(_atlas_row())
	if Night.open(flow.meta, c) and Night.fits(scale_id):     # NIGHT-01
		out.append(_night_row())
	var sluice := _sluice_row()
	if (sluice["choices"] as Array).size() > 1:     # SLUICE-01
		out.append(sluice)
	if flow.rule_open(c):     # RULE-RUN-01
		out.append(_rule_row())
	return out


## 选上的各写一行：叫什么、代价多少
func extra_lines() -> PackedStringArray:
	var out: PackedStringArray = []
	if rub_now():
		out.append(UiText.t("extra.rub"))
	elif second_map and AtlasPerks.can_choose(flow.meta, chapter()):
		out.append(UiText.t("atlas.second"))
	if night_now():
		out.append(UiText.t("extra.night") % [roundi((Night.FOE_HP - 1.0) * 100.0), Night.CLOCK_CUT])
	if sluice_price() > 0:
		out.append(UiText.t("extra.sluice") % [_sluice + 1, Sluice.PRICE])
	if rule_now() != &"":
		out.append(UiText.t("rule.title") + UiText.t("tip.colon") + BoardVow.name_of(rule_now()))
	return out


## 展开 / 折起
func open_extras(on: bool) -> void:
	if _extras != null and _extras.visible:
		_extras.set_open(on)


## 上回选的底图接着用。更难的（夜里、规矩）、要花掉东西的（开闸、拓本）不替玩家选
func _restore_extras() -> void:
	second_map = flow.meta.last_trip.get("second") == true and AtlasPerks.has(flow.meta, AtlasPerks.SECOND)


func _build_extras() -> void:
	_extras = TripExtras.new()
	_extras.hinted.connect(_show_extra_tip)
	_extras.opened.connect(close_guide)     # 头一次的说明也摆在这一带，展开就让开
	_area.add_child(_extras)


func _sync_extras() -> void:
	if _extras == null:
		return
	if _page != PAGE_MAP:
		_extras.hide()
		return
	_extras.show_rows(extra_rows())
	_extras_slot.visible = _extras.visible
	_extras_slot.custom_minimum_size.y = _extras.head.get_combined_minimum_size().y
	var text := "\n".join(extra_lines())
	_extra_note.text = text
	_extra_note.visible = text != ""
	_place_extras.call_deferred()


## 摆在地图那一栏最上面，展开时往下盖住地图上头
func _place_extras() -> void:
	if _extras != null and _extras_slot != null and _extras_slot.is_visible_in_tree():
		_extras.position = _extras_slot.global_position - _area.global_position


## 说明写在展开的那张纸下面，不挡着别的选择
func _show_extra_tip(key: Control, text: String) -> void:
	if key == null or text == "":
		hide_bias_tip()
		return
	_show_side_tip(key, text)
	_bias_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bias_tip_label.custom_minimum_size.x = 480.0
	_bias_tip.reset_size()
	var paper := _extras.paper.get_global_rect()
	_bias_tip.global_position = Vector2(paper.position.x, paper.end.y + 6.0).round()
#endregion


#region FACTION-04 第二份底图
var second_map := false


## 几类点各几个，写成一行
static func kinds_line(kinds: Dictionary) -> String:
	var bits: Array[String] = []
	for k in kinds:
		bits.append(UiText.t("legend.count") % [NodeText.label_of(StringName(String(k))), int(kinds[k])])
	return UiText.t("tip.list_sep").join(bits)


func choose_atlas(second: bool) -> void:
	second_map = second and AtlasPerks.can_choose(flow.meta, chapter())
	rubbing_on = false     # RUBBING-01：改用底图 = 不用拓本
	_sync_preview()
	_rebuild_map_list()
	_refresh()


## 这份底图一共有哪些点（随机点只写未知）
func atlas_note(second: bool) -> String:
	var was := second_map
	second_map = second
	var g := preview_graph(chapter(), scale_id)
	second_map = was
	var kinds := {}
	for id in g.node_ids() if g != null else []:
		var node := g.get_node(id)
		if node.type == &"junction" or g.entry_ids.has(id):
			continue
		var kind := &"resource" if ResourceNodes.is_resource(node) else node.type
		kinds[kind] = int(kinds.get(kind, 0)) + 1
	return kinds_line(kinds)


func _atlas_row() -> Dictionary:
	var choices: Array = []
	for second: bool in [false, true]:
		var tip := func() -> String: return atlas_note(second) + ("\n" + UiText.t("atlas.no_sluice") if second and Sluice.has(flow.meta) and Sluice.fits(chapter()) else "")
		choices.append({"id": "Atlas_2" if second else "Atlas_1", "text": UiText.t("atlas.second" if second else "atlas.first"), "on": second == second_map,
			"tip": tip, "pick": choose_atlas.bind(second)})
	return {"id": &"atlas", "title": UiText.t("extra.atlas"), "price": 0, "lit": second_map, "choices": choices}
#endregion


#region NIGHT-01 夜里走
## 挑了夜里走；换到没打赢过首领的图、小型规模就不算（[method night_now]）
var night := false


func night_now() -> bool:
	return night and Night.open(flow.meta, chapter()) and Night.fits(scale_id)


func choose_night(on: bool) -> void:
	night = on and Night.fits(scale_id)
	_rebuild_map_list()
	_refresh()


func _night_row() -> Dictionary:
	var choices: Array = []
	for on: bool in [false, true]:
		var tip := func() -> String: return Night.tip() if on else ""
		choices.append({"id": "Night_2" if on else "Night_1", "text": UiText.t("night.title" if on else "night.day"), "on": on == night_now(), "tip": tip, "pick": choose_night.bind(on)})
	return {"id": &"night", "title": UiText.t("extra.time"), "price": 0, "lit": night_now(), "choices": choices}
#endregion


#region SLUICE-01 水闸所
## 挑的是哪道闸（-1 = 不开），以及是给哪张图挑的：换图、换规模、换底图就作废
var _sluice := -1
var _sluice_key := ""
var _sluice_cache := {}


## 现在这张图的两道闸
func sluice_gates() -> Array[Dictionary]:
	var c := chapter()
	if not Sluice.has(flow.meta) or not Sluice.fits(c) or second_map or rub_now():
		return [] as Array[Dictionary]
	var key := _graph_key(c, scale_id)
	if not _sluice_cache.has(key):
		_sluice_cache[key] = Sluice.gates(base_graph(c, scale_id))
	return _sluice_cache[key]


## 挑中的那道；没挑 = 空
func sluice_gate() -> Dictionary:
	if _sluice < 0 or _sluice_key != _graph_key(chapter(), scale_id):
		return {}
	var all := sluice_gates()
	return all[_sluice] if _sluice < all.size() else {}


func sluice_price() -> int:
	return Sluice.PRICE if not sluice_gate().is_empty() else 0


## 挑了闸，之后钱不够付了（换了收费预设）
func sluice_poor() -> bool:
	return sluice_price() > 0 and flow.meta.funds < flow.preset_price(preset()) + rack_fee() + Sluice.PRICE


## 开第 [param i] 道（-1 = 不开）。只是选上，出发才付钱
func choose_sluice(i: int) -> void:
	_sluice = i if sluice_why(i) == "" else -1
	_sluice_key = _graph_key(chapter(), scale_id)
	_sync_preview()
	_refresh_cash()
	_refresh()


## 第 [param i] 道现在开不了的原因（空 = 能开）
func sluice_why(i: int) -> String:
	if i < 0:
		return ""
	if not Sluice.fits(chapter()):
		return UiText.t("sluice.no_map")
	if second_map:
		return UiText.t("sluice.no_second")
	if rub_now():
		return UiText.t("sluice.no_rub")
	if i >= sluice_gates().size():
		return UiText.t("sluice.no_gate")
	if flow.meta.funds < flow.preset_price(preset()) + Sluice.PRICE:
		return UiText.t("sluice.poor") % Sluice.PRICE
	return ""


func sluice_note(i: int) -> String:
	if i < 0:
		return UiText.t("sluice.tip_none")
	var why := sluice_why(i)
	return why if why != "" else UiText.t("sluice.tip")


## 只列开得了的；挑好以后钱不够了，那一道留着，好让人退回去
func _sluice_row() -> Dictionary:
	var on := _sluice if not sluice_gate().is_empty() else -1
	var choices: Array = []
	for i in range(-1, Sluice.COUNT):
		if sluice_why(i) != "" and i != on:
			continue
		choices.append({"id": "Sluice_%d" % (i + 1), "text": UiText.t("sluice.none") if i < 0 else UiText.t("sluice.gate") % (i + 1), "on": i == on,
			"tip": sluice_note.bind(i), "pick": choose_sluice.bind(i)})
	return {"id": &"sluice", "title": UiText.t("sluice.title"), "price": Sluice.PRICE, "lit": on >= 0, "choices": choices}
#endregion


#region RUBBING-01 旧地图册
var rubbing_on := false


## 真用得上：点了，规模、难度、专精都对得上
func rub_now() -> bool:
	return rubbing_on and rub_why() == ""


func rub_why() -> String:
	return MapRubbing.why(MapRubbing.of(flow.meta, chapter()), scale_id, difficulty(), spec_faction if _spec_effect() != null else &"")


func choose_rubbing(on: bool) -> void:
	rubbing_on = on and rub_why() == ""
	if rubbing_on:
		second_map = false
	_sync_preview()
	_rebuild_map_list()
	_refresh()


func _rub_row() -> Dictionary:
	var tip := func() -> String: return UiText.t("rub.use_tip")
	return {"id": &"rub", "title": UiText.t("rub.title"), "price": 0, "lit": rub_now(), "choices": [{"id": "Rubbing", "text": UiText.t("rub.use"), "on": rub_now(),
		"tip": tip, "pick": func() -> void: choose_rubbing(not rubbing_on)}]}


## 换了规模、难度、专精：能不能用跟着变，图也跟着换
func _sync_rubbing() -> void:
	if _map_list == null or MapRubbing.of(flow.meta, chapter()).is_empty():
		return
	rubbing_on = rub_now()
	_sync_preview()
	_rebuild_map_list.call_deferred()
#endregion


## 180：第三页的图：开局屏能列的章里去掉教程章（序章只出现一次，不进列表）
func map_chapters() -> Array[ChapterDef]:
	var out: Array[ChapterDef] = []
	for c in flow.available_chapters():
		if c.hidden_by_unlock == &"":
			out.append(c)
	return out


## 180：这一章这一档按现在的种子真生成一次、数环（入局时 flow.begin 用同一个种子再生成，确定性生成两次一样）。
## 213：格阵数行；别的布局 0
func ring_levels(c: ChapterDef, sid: StringName) -> int:
	var g := preview_graph(c, sid)
	var lay := MapLayout.for_graph(g) if g != null else null
	if lay is RingLayoutBase:
		return (lay as RingLayoutBase).level_count(g)
	return LatticeMapLayout.rows_of(g) if lay is LatticeMapLayout else 0


## 182：这一章这一档按现在的种子生成的那张图。入口印记、环数都从它来。挑了闸就是改过路的那一份
func preview_graph(c: ChapterDef, sid: StringName) -> MapGraph:
	var g := base_graph(c, sid)
	var gate := sluice_gate() if c == chapter() and sid == scale_id else {}
	if g == null or gate.is_empty():
		return g
	var key := "%s|s%d" % [_graph_key(c, sid), _sluice]
	if not _graph_cache.has(key):
		_graph_cache[key] = Sluice.opened(g, gate)
	return _graph_cache[key]


## 没开闸的原图（缓存；生成不出 null）
func base_graph(c: ChapterDef, sid: StringName) -> MapGraph:
	if c == null or c.map_source == null:
		return null
	var key := _graph_key(c, sid)
	if not _graph_cache.has(key):
		_graph_cache[key] = MapRubbing.build(MapRubbing.of(flow.meta, c), c.map_source, run_seed) if rub_now() and c == chapter() and sid == scale_id else c.map_source.resolve(AtlasPerks.seed_of(run_seed, second_map and AtlasPerks.can_choose(flow.meta, c)), sid)
	return _graph_cache[key]


func _graph_key(c: ChapterDef, sid: StringName) -> String:
	return "%s|%s|%d%s" % [c.id, sid, run_seed, "|2" if second_map else ("|r" if rub_now() and c == chapter() and sid == scale_id else "")]


## 180：预览跟着现在挑的图与规模（只在第三页算：别的页不生成）
func _sync_preview() -> void:
	if _preview == null or _page != PAGE_MAP:
		return
	var c := chapter()
	if c == null:
		_preview.clear()
		_forget_spawn()
		return
	var animate := _animations_on()
	var key := _graph_key(c, scale_id)
	_sync_peek.call_deferred()
	if key == _preview_key and _preview.levels > 0:
		_preview.reroute(preview_graph(c, scale_id), sluice_gate())
		return     # 同一张图（换难度、回到这一页）：不重新化开，挑好的出生点留着
	_preview_key = key
	_preview.show_graph(c.map_skin, preview_graph(c, scale_id), scale_id, animate)     # 213：同心环、格阵都按图本身
	# 182：换了图（换图、换规模、重取种子）—— 入口换成新图的、挑的清掉（「出发」重新灰）；自己会站上出生点的章不画入口
	_forget_spawn()
	var g := preview_graph(c, scale_id)
	_preview.set_entries(g if not c.auto_spawn else null)
	_preview.reroute(g, sluice_gate())


## RELIC-01【画错的地图】：这张图还能看一个点，还是已经看过了
var _peek_line: Label = null


func _sync_peek() -> void:
	var c := chapter()
	if _preview == null or c == null:
		return
	var on := Relics.has(flow.meta, Relics.MAP) and not _preview.places.is_empty()
	_preview.peeked = Relics.peeked(flow.meta, _graph_key(c, scale_id)) if on else -1
	_preview.peeking = on and _preview.peeked < 0
	_peek_line.visible = on
	if on:
		_peek_line.text = UiText.t("relic.peek") if _preview.peeking else UiText.t("relic.peeked") % NodeText.label_of(preview_graph(c, scale_id).get_node(_preview.peeked).type)


func peek_place(id: int) -> void:
	if _preview.places.has(id) and flow.relic_peek(_graph_key(chapter(), scale_id), id):
		_sync_peek()


func preview() -> MapPreview:
	return _preview


## 180：种子进第三页随机取；调试台指定了下一局的种子就用它
func _reroll_seed() -> void:
	run_seed = flow.next_run_seed if flow != null and flow.next_run_seed >= 0 else randi() % 1000000
	if flow != null and flow.next_run_seed < 0 and (AtlasPerks.has(flow.meta, AtlasPerks.SECOND) or Sluice.has(flow.meta) or Relics.has(flow.meta, Relics.MAP)):
		if AtlasPerks.pin_seed(flow.meta, run_seed):     # FACTION-04、SLUICE-01：底图和闸定下来就不再换，回来一次才有新的
			flow.save_meta()
		run_seed = AtlasPerks.pinned_seed(flow.meta)
	_sync_preview()


## 180：进开局屏时默认上次的图、规模、难度（找不到回第一个 / 0 档）
func _restore_last() -> void:
	var at := 0
	var want := flow.meta.flag(FLAG_LAST_MAP) - 1
	for i in _chapters.size():
		if _chapters[i].order == want:
			at = i
	choose_chapter(at)
	var last_ch := _characters.map(func(c: CharacterDef) -> StringName: return c.id).find(flow.meta.last_character)     # 383：沿用上回的角色
	if last_ch > 0 and lock_reason(_characters[last_ch]) == "":
		choose_character(last_ch)
	set_pact(flow.meta.last_pact)     # 466：上回出发时的铜板；空 = 收着


func _rebuild_characters() -> void:
	_characters = flow.characters_for(chapter())
	_character_btns.clear()
	if _char_box == null:
		return
	UiTheme.clear_children(_char_box)
	var names: Array[String] = []
	for ch in _characters:
		var n := Names.of(ch) if ch.display_name != "" else String(ch.id)
		var why := lock_reason(ch)
		names.append(n + ("\n" + UiText.t("setup.locked_character") % why if why != "" else ""))
	_character_btns = _choice_column(_char_box, names, switch_character, 16)
	var ch_def := chapter()
	if ch_def != null and ch_def.profile != &"" and _characters.size() < flow.characters_for(null).size():     # 未解锁的角色不算章节限选
		var roster := Label.new()     # 切片 v6.14 D：试玩档案的章节只开放点了名的角色，说一句（羊皮纸栏里，不是裸字）
		roster.name = "RosterNote"
		roster.text = UiText.t("setup.roster_one" if _characters.size() == 1 else "setup.roster_some")
		roster.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		roster.custom_minimum_size.x = ROSTER_W - 16.0
		_char_box.add_child(roster)
	for b in _character_btns:     # 选人页 B：平头木键、字居中，选中 = 按下态（深色木），不压蜡封
		b.theme_type_variation = UiTheme.BUTTON_SETUP_CHAR
		b.remove_theme_font_size_override("font_size")     # 字号交给变体（20）
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size.y = CHAR_KEY_H
	for i in _characters.size():     # 255：没解锁的压灰、点不了（解锁条件写在名字下面一行）
		if lock_reason(_characters[i]) != "" and i < _character_btns.size():
			_character_btns[i].modulate.a = LOCKED_ALPHA
			_character_btns[i].disabled = true


## 255：这个角色没解锁的原因（解锁条件那一行）；空 = 能选。角色解锁（254 成就解锁）来之前一律能选，这里只是留好的口子
func lock_reason(_ch: CharacterDef) -> String:
	return ""


## P07-L1-19：这名角色这一页给不给借包（候选开关开着、不是教程章、三名基础角色之一）
func loans_on(ch: CharacterDef) -> bool:
	return flow != null and flow.settings != null and P07ExpeditionBags.on(flow.settings.expedition_bags, ch, flow.tutorial_chapters().has(chapter()))


## P07-L1-19：棋盘下面那一块（没开 = null）
func loans_box() -> P07ExpeditionBagsBox:
	return _loans_box


## P07-L1-19：这一页卸下的借包
func loans_off() -> Array:
	return _loans_off


## 096：预设套那一栏：「不带」+ 每套一块。285：中栏一列挂牌 —— 收费的写价钱，高级的写券（没券灰着加小锁）；悬停 = 清单（高级的多一行要哪张券）
func _rebuild_presets() -> void:
	_preset_btns.clear()
	if _preset_box == null:
		return
	UiTheme.clear_children(_preset_box)
	var sets := _preset_list()
	_preset_sig = _presets_signature(sets)
	_preset_scroll.visible = not sets.is_empty()
	var none := PresetTag.make(UiText.t("setup.no_preset"))
	var c := chapter()
	none.tooltip_text = UiText.t("setup.no_preset_tip" if c == null or c.allow_carry_in else "setup.no_preset_tip_fixed")
	_preset_btns.append(none)
	for def in sets:
		var lines: Array[String] = []
		if Names.description_of(def) != "":
			lines.append(Names.description_of(def))     # 切片 v6.14 §3.3：先一句打法，再列东西
		for id in def.items:
			var idef := flow.items.get_def(id)
			lines.append(Names.of(idef) if idef != null else String(id))
		var ticket := flow.items.get_def(def.ticket) if def.is_advanced() else null
		if ticket != null:
			lines.append(UiText.t("setup.preset_ticket_tip") % Names.of(ticket))
		var tag := PresetTag.make(Names.of(def), flow.preset_price(def), ItemPainter.art_of(ticket), flow.preset_ticket_ok(def), def.is_advanced())
		tag.tooltip_text = "\n".join(lines)
		_preset_btns.append(tag)
	for k in _preset_btns.size():
		_preset_btns[k].pressed.connect(choose_preset.bind(k - 1))     # 第 0 个是「不带」
		var tag := _preset_btns[k] as PresetTag
		tag.focus_entered.connect(func():     # 作者 12-24：鼠标点选只有悬浮窗；纸条只给键盘切过来的（它们没有悬停）
			if tag.has_focus(true):
				_show_side_tip(tag, tag.tooltip_text))
		tag.mouse_entered.connect(hide_bias_tip)
		tag.focus_exited.connect(hide_bias_tip)
		_preset_box.add_child(tag)
	var rows := mini(_preset_btns.size(), PRESET_ROWS)
	var scroll_w := 12.0 if _preset_btns.size() > PRESET_ROWS else 0.0     # 多了竖着滚：给滚动条留位，不缩牌
	_preset_scroll.custom_minimum_size = Vector2(PresetTag.W + scroll_w, rows * PresetTag.H + (rows - 1) * PRESET_TAG_GAP)
	_color_presets()


func _color_presets() -> void:
	for k in _preset_btns.size():
		_preset_btns[k].set_pressed_no_signal(k == preset_index + 1)     # 第 0 个是「不带」


## 285：这一章能列的预设（序章只有免费的）
func _preset_list() -> Array[LoadoutDef]:
	return flow.presets(chapter())


## 285：挂牌列要不要重做（这一章列哪几套、高级的有没有券）
func _presets_signature(sets: Array[LoadoutDef]) -> String:
	var parts: Array[String] = []
	for def in sets:
		parts.append("%s:%d" % [def.id, int(flow.preset_ticket_ok(def))])
	return ",".join(parts)


## 096：挑一套预设（-1 = 不带）：棋盘上原来那套拿掉，新的免费放进初始包（放不下的在状态栏说）。从仓库带上的不动。
## 285：收费的照样新造（出发时才付钱）；高级的没券选不了（返回 false），有券和免费的一样新造（出发时才扣券）
func choose_preset(i: int) -> bool:
	hide_preset_hint()
	var sets := _preset_list()
	var j := clampi(i, -1, sets.size() - 1)
	var def: LoadoutDef = sets[j] if j >= 0 else null
	if def != null and not flow.preset_ticket_ok(def):
		_color_presets()
		return false
	_hold_refresh += 1     # 作者 11-07：换预设时先拿掉旧的一套 —— 棋盘每变一下都 _refresh
	_clear_preset()
	preset_index = j
	_preset_def = def
	_apply_preset()
	ensure_bag()     # 225：换回「不带」时棋盘上可能一只包都没了
	_apply_supply()
	_hold_refresh -= 1
	carry_funds = clampi(carry_funds, 0, cash_cap())     # 285：收费的那笔要留在账上
	_color_presets()
	_refresh()
	return true


func preset() -> LoadoutDef:
	return _preset_def


## 285：换章节 —— 这一章不列挑着的那套了（序章只有免费的）就换回「不带」；挂牌列跟着重做
func _sync_presets() -> void:
	var sets := _preset_list()
	if _preset_def != null and not sets.has(_preset_def):
		choose_preset(-1)
	preset_index = sets.find(_preset_def) if _preset_def != null else -1
	_rebuild_presets()


## 285：挑着收费预设、仓库的钱不够付
func preset_poor() -> bool:
	var price := flow.preset_price(preset()) + rack_fee()     # RACK-01：租金同一刻付
	return price > 0 and flow.meta.funds < price


## 285：第三页摘要便条的第二行「预设：名字」（收费 / 高级才有；收费的价钱另用金币显示）
func preset_summary() -> String:
	var def := preset()
	if def == null or def.tier == LoadoutDef.TIER_FREE:
		return ""
	return UiText.t("setup.summary_preset") % Names.of(def)


func _clear_preset() -> void:
	if board != null:
		for uid in _preset_uids:
			if board.get_item(int(uid)) != null:
				board.remove(int(uid))
	_preset_uids.clear()
	_supply_uids.clear()


## 切片 v6.14 U02：章节补给也摆上棋盘（预设套之后、和开局一样自动找位），出发时 [method RunState.supply_left] 就不再另发 ——
## 看到的就是带出去的。先拿掉上一章摆的；放不下的在状态栏说（出发时落在地上）
func _apply_supply() -> void:
	if board == null:
		return
	for uid in _supply_uids:
		if board.get_item(int(uid)) != null:
			board.remove(int(uid))
		_preset_uids.erase(uid)
	_supply_uids.clear()
	var c := chapter()
	if c == null:
		return
	var missed: Array[String] = []
	for id in c.starting_items:
		var idef := flow.items.get_def(id)
		if idef == null:
			continue
		var inst := ItemInstance.create(idef, 0)
		inst.uid = flow.meta.allocate_uid()
		if board.try_add(inst, true):
			_preset_uids[inst.uid] = true
			_supply_uids[inst.uid] = true
		else:
			missed.append(Names.of(idef))
	if not missed.is_empty():
		say(UiText.t("setup.supply_missed") % UiText.t("setup.list_sep").join(missed))


## 棋盘上的章节补给
func supply_items() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if board == null:
		return out
	for inst in board.items():
		if _supply_uids.has((inst as ItemInstance).uid):
			out.append(inst)
	return out


## 把预设套的道具放上棋盘（和拖进包里一样自动找位置）。放不下的记在状态栏。三档都新造（285）
func _apply_preset() -> void:
	var def := preset()
	if def == null or board == null:
		return
	var kit: Array[ItemInstance] = []
	for id in def.items:
		var idef := flow.items.get_def(id)
		if idef != null:
			var inst := ItemInstance.create(idef, 0)
			inst.uid = flow.meta.allocate_uid()
			kit.append(inst)
	var left := KitLayout.lay(board, kit)     # START-01
	while not left.is_empty() and _lay_rack_bag():     # 包不够就从包架再拿一只，整套重摆
		for inst in kit:
			if board.has_item(inst.uid):
				board.remove(inst.uid)
		left = KitLayout.lay(board, kit)
	var missed: Array[String] = []
	for inst in kit:
		if left.has(inst):
			missed.append(Names.of(inst.def))
		else:
			_preset_uids[inst.uid] = true
	if not missed.is_empty():
		warn(UiText.t("setup.preset_missed") % UiText.t("setup.list_sep").join(missed))


## START-01：包架里格子最多的那只普通包摆上棋盘；没有、摆不下返回 false
func _lay_rack_bag() -> bool:
	if not _loans_off.is_empty() or loans_on(character()):
		return false
	var rack := flow.meta.rack
	var ids := rack.kinds().filter(func(id: StringName) -> bool: return flow.items.get_def(id) != null and flow.items.get_def(id).bag_accept_tags.is_empty())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return flow.items.get_def(a).cell_count() > flow.items.get_def(b).cell_count())
	for id: StringName in ids:
		var bag := rack.first_of(id)
		if bag == null or not board.find_first_fit(bag.def)["found"]:
			continue
		rack.remove(bag.uid)
		if board.try_add(bag, true):
			return true
		flow.meta.put_bag(bag)
	return false


## 096：棋盘上预设套的实例
func preset_items() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if board == null:
		return out
	for inst in board.items():
		if _preset_uids.has((inst as ItemInstance).uid):
			out.append(inst)
	return out


#region 玩家点名单换角色：带上的留在身上
## 重摆棋盘时先摆这几只包（[method RepeatTrip.row_of]），再摆新角色自己的初始包；平时是空的
var _keep_bags: Array = []


## 名单上点了第 [param i] 位：原来带上的、连同垫在底下的自己的包，照原位搬到新角色的棋盘上；
## 摆不下、新角色带不了的留在它来的地方，一句话列出来。脚本换人走 [method choose_character]（照旧清空重摆）
func switch_character(i: int) -> void:
	if i == character_index:
		_mark_choice(_character_btns, character_index)
		return
	var c := chapter()
	var kept := {}     # uid → 原来那一行
	if board != null and (c == null or c.allow_carry_in):
		for inst in carried():
			kept[inst.uid] = RepeatTrip.row_of(inst)
			for bag_uid in board.bags_touching(inst.uid):
				var bag := board.get_item(bag_uid)
				var row := RepeatTrip.row_of(bag)
				if RepeatTrip.own_bag(bag) and not _preset_uids.has(bag_uid) and not _keep_bags.has(row):
					_keep_bags.append(row)
	_hold_refresh += 1
	choose_character(i)
	_keep_bags.clear()
	var lost := _lay_kept(kept)
	_hold_refresh -= 1
	_refresh()
	if not lost.is_empty():
		warn(UiText.t("setup.not_kept") % UiText.t("setup.list_sep").join(lost))


## 把 [param kept] 里的一件件从仓库 / 地上搬回棋盘；返回没搬成的名字
func _lay_kept(kept: Dictionary) -> Array[String]:
	var lost: Array[String] = []
	var uids := kept.keys().filter(func(u: int) -> bool: return kept[u].get("top") != true)     # 叠在上面的最后摆
	uids.append_array(kept.keys().filter(func(u: int) -> bool: return kept[u].get("top") == true))
	for uid: int in uids:
		var from: Variant = flow.meta.warehouse
		var inst := flow.meta.warehouse.get_item(uid)
		if inst == null and stash != null:
			from = stash
			inst = stash.get_item(uid)
		if inst == null:
			continue
		var defs := carried().map(func(it: ItemInstance) -> ItemDef: return it.def)
		var ok := board != null and character().carry_problem(defs + [inst.def]) == ""
		if ok and from == stash:
			stash.remove(uid)
			ok = RepeatTrip.put(board, inst, kept[uid])
			if not ok:
				stash.insert(inst)
		elif ok:
			ok = RepeatTrip.move_in(flow.meta, board, inst, kept[uid])
		if not ok:
			lost.append(Names.of(inst.def))
	return lost
#endregion


## 换角色：带上的先放回仓库，按新角色的棋盘尺寸与初始包重摆
func _role_hint() -> void:
	if character() == null:
		return
	var key := "guide.role_" + String(character().id)
	if UiText.TEXT.has(key):
		say_once(StringName(key), Names.of(character()) + " · " + UiText.t(key), "characters")
		_place_role_hint.call_deferred(_guide)


func _place_role_hint(paper: PanelContainer) -> void:
	if is_instance_valid(paper) and paper == _guide:
		paper.position.y = _departure.get_global_rect().position.y - global_position.y + 8.0


func choose_character(i: int) -> void:
	var previous := character()
	_hold_refresh += 1     # 同上：收包、重摆的中途不算
	_return_bags()
	if not _characters.is_empty():
		character_index = clampi(i, 0, _characters.size() - 1)
	_mark_choice(_character_btns, character_index)
	_rebuild_board()
	_hold_refresh -= 1
	_rebuild_card()
	if character() != previous and bar(BAR_CHARACTER) != null and bar(BAR_CHARACTER).open:
		close_guide()
		_role_hint()
	Canteen.viewer = character()     # 355：食材提示窗按选着的这位算
	_sync_bar_heads()     # 383：角色那条头上的名字、这一锅的终值
	_refresh()


## 旧进阶 N（0～12）对应的铜板选择（[method Pact.legacy]）；测试与旧入口用
func choose_difficulty(level: int) -> void:
	set_pact(Pact.legacy(level))


## 466：摆成这份选择（没解锁 = 只有 0 点）。有点数就展开铜板，0 点保持原样
func set_pact(sel: Variant) -> void:
	pact_selection = Pact.clean(sel) if flow.pact_open() else {}
	_pact_def = null
	if _pact_plate != null:
		_pact_plate.set_locked(not flow.pact_open())
		_pact_plate.set_selection(pact_selection)
		if not pact_selection.is_empty():
			_pact_plate.set_open(true)
	_sync_rubbing()
	_refresh()


func _on_pact_changed(sel: Dictionary) -> void:
	pact_selection = Pact.clean(sel)
	_pact_def = null
	_sync_rubbing()
	_refresh()


## 铜板展开着（测试看）
func difficulty_open() -> bool:
	return _pact_plate != null and _pact_plate.is_open()


## 计数器悬停：总点数与计分倍率
func pact_counter_tip(points: int) -> String:
	return UiText.t("pact.score") % [points, String.num(Pact.score_mult(points), 2)]


## 翻页、淡入淡出这些小动画开不开（跟设置里的「换屏淡入」走）
func _animations_on() -> bool:
	return flow.settings == null or flow.settings.ui_fades


## 这一局的难度：铜板选择拼成的一份（0 点 = normal）
func difficulty() -> DifficultyDef:
	if _pact_def == null:
		_pact_def = Pact.compose(pact_selection)
	return _pact_def


func chapter() -> ChapterDef:
	return _chapters[chapter_index] if chapter_index < _chapters.size() else null


## 129：出发前就看见负重（带太多直接显示级数，不拦）。这一章不算负重 / 角色没配上限 → 空
func encumbrance_text() -> String:
	var st := encumbrance_state()
	if st.is_empty():
		return ""
	var rules: EncumbranceRules = st["rules"]
	var lv: int = st["level"]
	return UiText.t("setup.load") % [st["weight"], st["cap"], rules.name_of(lv), UiText.t("setup.sep") + rules.effect_text(lv) if lv > 0 else ""]


## 负重的数：{weight, cap, level, rules}；不算负重 → 空（负重条与 [method encumbrance_text] 共用）
func encumbrance_state() -> Dictionary:
	var c := chapter()
	var ch := character()
	if c == null or ch == null or c.encumbrance_rules == &"" or ch.weight_capacity <= 0 or board == null:
		return {}
	var path := ContentPaths.asset_file("encumbrance_rules", String(c.encumbrance_rules))
	var rules := load(path) as EncumbranceRules if ResourceLoader.exists(path) else null
	if rules == null:
		return {}
	var defs: Array = []
	for id in flow.meta_buffs():
		if flow.buff_defs.has(id):
			defs.append(flow.buff_defs[id])
	var ctx := RunBuffs.context(defs)
	for e in ch.run_effects():     # 256：角色被动也算（马库斯「操练」武器减重）
		e.modify(ctx)
	if Weather.of(flow.meta, c) == Weather.RAIN:
		ctx.carry_capacity_mult += Weather.RAIN_CAPACITY     # WEATHER-01：下雨带得少，出发前就算上
	var cap := ctx.carry_capacity_of(ch.weight_capacity)     # 149：科技按百分比
	var frame := HaulFrame.plan(board, floori(ch.weight_capacity * ctx.haul_frame_cap / 100.0), ctx.weight_pct)     # TECH-TREE-03【驮架】
	var w := maxi(0, ItemWeight.total_scaled(board, ctx.weight_pct) - HaulRelief.total(board) - int(frame["total"]))     # TECH-TUNE-01：配重扣、运输架、肩带，和局里同一个数
	return {"weight": w, "cap": cap, "level": rules.level_of(w, cap), "rules": rules}


func character() -> CharacterDef:
	return _characters[character_index] if character_index < _characters.size() else null


## 把仓库（或 090 地上）里的一件带上（自动找位置，和拖进包里一样）。放不进返回 false
func carry_in(uid: int) -> bool:
	if board == null:
		return false
	var from: ItemContainer = stash
	if flow.meta.warehouse.get_item(uid) != null:
		from = flow.meta.warehouse
	if from == null or from.get_item(uid) == null or AffixRefresh.held(from.get_item(uid)):     # ENVOY-02：刷新待选的、押在借展厅的都带不了
		return false
	var ok := InventoryService.transfer_auto(from, uid, board)
	_refresh()
	return ok


## 109（作者定）：开局屏的双击快速置入，和局内（084 [method InventoryPanel.quick_move]）同一个形状：
## 仓库 / 地上 → 初始包的棋盘；棋盘 → 仓库（初始包自己、预设套的不行）。放不下原地不动，状态行说一句。拖拽那套不动
func quick_move(view: ContainerView, uid: int) -> bool:
	var from := view.container() if view != null else null
	var inst := from.get_item(uid) if from != null else null
	if inst == null:
		return false
	var why := ""
	var ok := false
	if from == flow.meta.rack:     # 225：包架 → 棋盘
		ok = board != null and InventoryService.transfer_auto(from, uid, board)
		why = "" if ok else UiText.t("setup.no_room_bag") % Names.of(inst.def)
	elif flow.meta.warehouse.owns(from) or from == stash:
		if board == null:
			return false
		if not _allow_drop(inst, board):
			why = UiText.t("setup.no_brought_back")
		else:
			ok = carry_in(uid)
			why = "" if ok else UiText.t("setup.no_room_bag") % Names.of(inst.def)
	elif from == board:
		if inst.state.has("role_loan"):
			return return_loan(uid)
		if RackRental.is_rack(inst):     # RACK-01：双击 = 不租了
			return rent_rack(inst.def.id)
		if Regulars.is_loan(inst):     # NPC-01
			return leave_loan(uid)
		if LoanCase.is_loan(inst):     # FACTION-01：不带了就在「阵营专精」里换
			why = UiText.t("act.on_loan")
		elif _preset_uids.has(uid):
			why = UiText.t("setup.supply_stays" if _supply_uids.has(uid) else "setup.preset_stays")
		elif BagRack.holds(inst.def):     # 225：包 → 包架（空包才行）
			ok = rack_bag(uid)
			why = "" if ok else UiText.t("rack.has_contents") % Names.of(inst.def)
		else:
			ok = carry_out(uid)
			why = "" if ok else UiText.t("setup.no_room_warehouse") % Names.of(inst.def)
	if why != "":
		warn(why)
	return ok


## 230：悬浮窗按钮。第一颗 = 双击做的那件事（带上 / 摆上棋盘 / 放回仓库 / 收回包架），然后锁定、出售（仓库里的）、置入（地上的）、奉为主信仰（信物）
func item_actions(uid: int, view: ContainerView) -> Array:
	var from := view.container() if view != null else null
	var inst := from.get_item(uid) if from != null else null
	if inst == null:
		return []
	var save := func():
		flow.save_meta()
		view.queue_redraw()
	var quick := ItemActions.make(&"quick", "", func(): quick_move(view, uid))
	var out: Array = [quick]
	if from == flow.meta.rack:
		quick.label = UiText.t("act.to_board")
	elif flow.meta.warehouse.owns(from):
		quick.label = UiText.t("act.carry")
		if board != null and not _allow_drop(inst, board):
			ItemActions.disable(quick, UiText.t("setup.no_brought_back"))
		out.append(ItemActions.lock(inst, from, save))
		out.append(ItemActions.lock_same(inst, flow.meta.warehouse, save))
		out.append(ItemActions.sell(inst, MetaState.sell_price_of(inst, flow.sell_ratio()), _sell_one))
		out.append(ItemActions.sell_same(inst, flow.meta.warehouse, func(i: ItemInstance) -> int: return MetaState.sell_price_of(i, flow.sell_ratio()), _sell_one))
		_add_fold(out, from as GridInventory, inst)
	elif from == stash:
		quick.label = UiText.t("act.to_board")
		if board != null and not _allow_drop(inst, board):
			ItemActions.disable(quick, UiText.t("setup.no_brought_back"))
		out.append(ItemActions.make(&"store", UiText.t("act.store"), func(): store(uid)))
		out.append(ItemActions.lock(inst, from, save))
	elif from == board:
		if inst.state.has("role_loan"):
			quick.label = UiText.pick({"zh":"归还借件", "en":"Return loan"})
			if inst.def.id == &"gear_case" or board.is_bag_with_contents(uid):
				ItemActions.disable(quick, UiText.pick({"zh":"机关匣不可卸，其他包须先清空", "en":"Keep the gear case. Empty other bags first."}))
			return out
		quick.label = UiText.t("act.to_rack" if BagRack.holds(inst.def) else "act.to_warehouse")
		if _preset_uids.has(uid):
			ItemActions.disable(quick, UiText.t("setup.supply_stays" if _supply_uids.has(uid) else "setup.preset_stays"))
		if Regulars.is_loan(inst):     # NPC-01
			quick.label = UiText.t("regular.leave")
			return out
		if LoanCase.is_loan(inst):
			ItemActions.disable(quick, UiText.t("act.on_loan"))
			return out
		out.append(ItemActions.lock(inst, from, save))
		var swap := ItemActions.swap_layers(board, uid, _refresh)
		if swap != null:
			out.append(swap)
		var eff := _spec_effect()
		if eff != null and eff.reserves() and carried().has(inst) and eff.can_reserve(inst):     # FACTION-01：随行救护封存哪一份
			var keep := ItemActions.make(&"reserve", UiText.t("act.reserve"), func():
				_reserve_uid = uid
				_sync_bar_heads())
			out.append(ItemActions.disable(keep, UiText.t("act.reserved")) if reserved() == inst else keep)
		if BagFoldBox.offers(inst.def, tune_levels()):     # TECH-FOLD-01 / TECH-TUNE-01：一项都没研究就没有这颗
			var fold := ItemActions.make(&"fold", UiText.t("act.fold"), func(): open_fold(uid))
			if _preset_uids.has(uid):
				ItemActions.disable(fold, UiText.t("fold.why_loan"))
			elif BagFoldBox.pages(inst, tune_levels()).is_empty():
				ItemActions.disable(fold, UiText.t("fold.why_" + (BagFold.bag_why(inst) if BagFold.bag_why(inst) != "" else BagFold.X_BAG)))
			out.append(fold)
		_add_fold(out, board, inst)
		var late := Stagger.action(board, inst, TechService.level(flow.meta, Stagger.TECH))     # STAGGER-01
		if late != null:
			out.append(late)
	if board == null and from != board:
		ItemActions.disable(quick, "")
	return out


## 长武器的【折起来】/【展开】
func _add_fold(out: Array, box: GridInventory, inst: ItemInstance) -> void:
	var act := _drag.fold_action(box, inst, func():
		flow.save_meta()
		_refresh())
	if act != null:
		out.append(act)


## STACK-01：这块棋盘能共用几格、挑的这张图让不让新叠
func _sync_stack() -> void:
	if board == null:
		return
	board.stack_quota = BoardStack.quota_for(flow.meta.stack_level)
	board.stack_shut = chapter() != null and chapter().hull_rule != null


## 改包的三项各研究到几级
func tune_levels() -> Dictionary:
	return {BagTune.FOLD: flow.meta.fold_level, BagTune.BALLAST: flow.meta.ballast_level, BagTune.LINING: flow.meta.lining_level}


## TECH-FOLD-01：开改包那一块（没研究、不是能折的包 = 开不了）
func open_fold(uid: int) -> BagFoldBox:
	if _fold_box != null or board == null or _preset_uids.has(uid):
		return null
	_fold_box = BagFoldBox.open(self, board, uid, tune_levels(), font, _refresh)
	if _fold_box != null:
		_fold_box.closed.connect(func(): _fold_box = null)
		FirstWindow.offer(self, flow, &"bag_work")
	return _fold_box


## 230：仓库里卖一件（悬浮窗「出售」）
func _sell_one(uid: int) -> int:
	var got := flow.sell_item(uid)
	_refresh()
	return got


## 090：把地上的一件收进仓库（= 置入）。放不下返回 false
func store(uid: int) -> bool:
	if stash == null or stash.get_item(uid) == null:
		return false
	var ok := InventoryService.transfer_auto(stash, uid, flow.meta.warehouse)
	if ok and _warehouse_pages != null:
		_warehouse_pages.show_item(uid)
	_refresh()
	return ok


## 归还本趟借件不增加库存或包架。
func return_loan(uid: int) -> bool:
	var it := board.get_item(uid) if board != null else null
	if it == null or not it.state.has("role_loan") or it.def.id == &"gear_case" or board.is_bag_with_contents(uid):
		return false
	if board.remove(uid) == null:
		return false
	_refresh()
	return true


## 只在本次出发的角色副本上裁掉已退借件，原定义下次出发仍完整。
func _departure_character() -> CharacterDef:
	var ch := character()
	if ch == null or ch.loan_kit.is_empty():
		return ch
	var chosen := ch.duplicate() as CharacterDef
	var kept: Array[Dictionary] = []
	for row in ch.loan_kit:
		for it: ItemInstance in board.items():
			if it.state.has("role_loan") and it.def.id == StringName(row.id) and it.origin == Vector2i(row.x, row.y):
				kept.append(row)
				break
	chosen.loan_kit = kept
	return chosen


func rack_bag(uid: int) -> bool:
	if board == null or _preset_uids.has(uid):
		return false
	var inst := board.get_item(uid)
	if inst == null or inst.is_pinned() or P07ExpeditionBags.is_loan(inst) or not BagRack.holds(inst.def) or board.is_bag_with_contents(uid):
		return false
	board.remove(uid)
	var ok := flow.meta.put_bag(inst)
	if not ok:
		board.try_add(inst, true)
	_refresh()
	return ok


## 把棋盘上的一件放回仓库。包不行（225：包回包架，见 [method rack_bag]）
func carry_out(uid: int) -> bool:
	if board == null:
		return false
	var inst := board.get_item(uid)
	if inst == null or inst.is_pinned() or not MetaState.keeps(inst.def) or _preset_uids.has(uid) or LoanCase.is_loan(inst):
		return false     # 096：预设套的不进仓库
	var ok := InventoryService.transfer_auto(board, uid, flow.meta.warehouse)
	if ok and _warehouse_pages != null:
		_warehouse_pages.show_item(uid)     # 163：放回落到哪页就翻到哪页
	_refresh()
	return ok


## 094：现在带上的东西的总价值（预算按它算）
func carry_value() -> int:
	var v := flow.preset_value(preset())     # 285：收费预设也是带进去的东西（免费的照旧不算）
	for inst in carried():
		v += ItemValue.of(inst.def)
	if board != null:
		for it: ItemInstance in board.items():
			if it.state.has("role_loan") and not it.def.is_bag:
				v += ItemValue.of(it.def)
	return v


## TRACE-01：报时钟修好以后，这张图的倒计时多几点
func mended_clock(c: ChapterDef) -> int:
	return MendedPlaces.CLOCK_EXTRA if c != null and c.id == &"clockwork_hourglass" and flow.mended_here(c) else 0


## 094：预算那一行。180：「带入预算 420 / 600」/「带入预算 750 / 600　超出 150 → 倒计时 −3（36 → 33）」（不写「已带」）
static func carry_text(c: ChapterDef, sid: StringName, value: int, sky: StringName = &"", extra: int = 0, dark: bool = false) -> String:
	var budget := CountdownModule.budget_for(c, sid)
	if budget <= 0:
		return ""
	var over := CountdownModule.over_for(c, sid, value)
	if over <= 0:
		return "[color=#5cb85c]%s[/color]" % (UiText.t("setup.budget") % [value, budget])
	var penalty := CountdownModule.penalty_for(c, sid, value)
	var base := Night.clock(Weather.stretch(CountdownModule.base_limit_for(c, sid), sky), dark)
	if base > 0:
		base += extra     # TRACE-01：报时钟修好了
	if base > 0 and penalty > 0:
		return "[color=#f0ad4e]%s[/color]" % (UiText.t("setup.budget_over_countdown") % [value, budget, over, penalty, base, CountdownModule.limit_for(c, sid, value, sky, extra, dark)])
	return "[color=#f0ad4e]%s[/color]" % (UiText.t("setup.budget_over") % [value, budget, over])


## 现在带上的（非包；096：预设套的不算 —— 它不占预算、不受件数上限）
func carried() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if board == null:
		return out
	for inst in board.items():
		if MetaState.keeps((inst as ItemInstance).def) and not _preset_uids.has((inst as ItemInstance).uid) and not (inst as ItemInstance).is_pinned() and not LoanCase.is_loan(inst):
			out.append(inst)
	return out


func set_run_seed(v: int) -> void:
	run_seed = v
	_sync_preview()


## 能不能出发；空串 = 能，否则是原因
func can_depart() -> String:
	if chapter() == null:
		return UiText.t("setup.no_chapter")
	if needs_spawn():
		return UiText.t("setup.pick_spawn_flag")
	var ch := character()
	if ch == null:
		return UiText.t("setup.no_character")
	if preset_poor():
		return UiText.t("setup.preset_poor")     # 285：收费预设出发这一刻付钱
	if not flow.preset_ticket_ok(preset()):     # 285：高级预设出发这一刻扣券（选的时候有，之后没了也拦）
		return UiText.t("setup.preset_no_ticket") % Names.of(flow.items.get_def(preset().ticket))
	if sluice_poor():
		return UiText.t("sluice.poor") % Sluice.PRICE
	if _spec_block() != "":
		return _spec_block()     # FACTION-01
	if rule_now() != &"" and rule_why(rule_now()) != "":
		return BoardVow.name_of(rule_pick) + UiText.t("tip.colon") + rule_why(rule_pick)     # RULE-RUN-01
	if _exhibit_wanted() != &"" and _exhibit() == null:
		return UiText.t("exhibit.no_room")     # ENVOY-02
	var defs: Array = []
	for inst in carried():
		defs.append(inst.def)
	return ch.carry_problem(defs)


## 反馈（紧急）：左边那一列比窗口还高，原来放在列尾的「出发」按钮被挤出了屏幕，开局没有入口。
## 按钮钉在屏幕右下角（不跟着列走），又大又醒目；开不了的原因（超上限、生成不出图）也写在它上面，窗口再矮都看得见。
## 161：两颗并排 —— 「返回」（次档）与「继续 / 出发」（主档），一样大
func _build_nav() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_right = -36
	box.offset_bottom = -NAV_BOTTOM
	var row := _hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_END
	_back_btn = UiTheme.make_button(UiText.t("setup.back"), prev_page, UiTheme.TIER_PLAIN)     # 选人页 B：字号在变体里（30，仍比「出发」小）
	_back_btn.custom_minimum_size = Vector2(BACK_BTN_W, 76)
	_back_btn.text = ""
	_back_btn.add_child(_back_arrow())
	row.add_child(_back_btn)
	_enter_btn = UiTheme.make_button(UiText.t("menu.continue"), func(): next_page(), UiTheme.TIER_PLAIN)
	_enter_btn.custom_minimum_size = Vector2(GO_BTN_W, 76)
	row.add_child(_enter_btn)
	# 选人页 B（作者 11:56「右下角跟着更新」）：三页都用基地木键 ——「返回」浅木、「继续 / 出发」橙色主键（同基地【开始探索】）
	_back_btn.theme_type_variation = UiTheme.BUTTON_SETUP_BACK
	_enter_btn.theme_type_variation = UiTheme.BUTTON_SETUP_GO
	_back_btn.custom_minimum_size.y = NAV_BTN_H
	_enter_btn.custom_minimum_size.y = NAV_BTN_H
	# 出生点悬浮窗 §2（作者 11-28）：「出发」灰着时，键正上方写第一条原因（选中出生点等就去掉）
	_why = UiTheme.make_label("", 16, WHY_COLOR)
	_why.theme_type_variation = UiTheme.LABEL_BOLD
	_why.set_meta(&"exempt_bare_text", "ink")     # 226 守门：规格就是墨字直接写在纸上、键的正上方（作者 11-28）
	_why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_why.custom_minimum_size.x = _enter_btn.custom_minimum_size.x     # 对准「出发」那颗键居中（右边是纸边，贴右会被压）
	_why.visible = false
	box.add_child(row)
	_area.add_child(box)
	_area.add_child(_why)     # 不和键装在一起：这句出没，两颗键一个像素不动
	_why.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_why.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_why.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_why.offset_right = -36
	_why.offset_bottom = -NAV_BOTTOM - NAV_BTN_H - 6.0
	_build_trip_line()


## 第三页左下角一行：这趟带了几件、多少钱（草图的出发摘要；角色和地图顶上写着）
var _trip_line: PanelContainer = null
var _trip_items: Label = null
var _trip_coin: CoinLabel = null


func _build_trip_line() -> void:
	_trip_line = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_HOME_PLAQUE_SMALL, 22, 10, 22, 10)
	_trip_line.name = "TripLine"
	var line := _hbox(20)
	_trip_line.add_child(line)
	_trip_items = UiTheme.make_label("", 18, UiTheme.INK)
	line.add_child(_trip_items)
	_trip_coin = CoinLabel.new()
	_trip_coin.font_size = 18
	_trip_coin.ink = UiTheme.INK
	_trip_coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_trip_coin)
	_area.add_child(_trip_line)
	_trip_line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_trip_line.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_trip_line.offset_left = PAGE_MARGIN + PAPER_INSET
	_trip_line.offset_bottom = -NAV_BOTTOM - 14.0


func _sync_trip_line() -> void:
	if _trip_line == null:
		return
	_trip_line.visible = _page == PAGE_MAP
	_trip_items.text = UiText.t("setup.trip_items") % carried().size()
	_trip_coin.amount = carry_funds


## 作者 12-06 R1：「返回」框里的左三角（墨色，按键大小居中）
func _back_arrow() -> Control:
	var tri := Control.new()
	tri.name = "BackArrow"
	tri.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tri.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tri.draw.connect(func() -> void:
		var c := tri.size * 0.5
		var r := float(UiTheme.sz(BACK_ARROW_R))
		tri.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.9, 0.0), c + Vector2(r * 0.6, -r), c + Vector2(r * 0.6, r)]), UiTheme.INK))
	return tri


## 226 批一：「出发」上面那句（测试看）；空串 = 没话
func status_text() -> String:
	return _status


## 那句变了：新的不空就走一次告示卷轴（出发不了的原因是要紧的），并写进「出发」的悬浮窗
func _set_status(text: String) -> void:
	if text == _status:
		return
	_status = text
	if text != "":
		if can_depart() != "":
			warn(text)
		else:
			say(text)
	if _enter_btn != null:
		_enter_btn.tooltip_text = text


func _review(at_page: int, why: String) -> void:
	show_page(at_page)
	warn(why)


#region STEWARD-01 照上回再来
const Repeat := preload("res://ui/game/repeat_departure.gd")
var _repeat: Repeat = null
var repeat_sheet: RepeatSheet = null


## 照上回挑好、摆好，停在出发前；有出入先弹差额单
func _prepare_quick() -> void:
	if not _pending.is_empty() or (stash != null and stash.item_count() > 0) or not flow.meta.reward_pending.is_empty():
		_review(1, UiText.t("again.clear_first"))
		return
	_repeat = Repeat.new(self)
	_hold_refresh += 1
	_repeat.choose_where()
	if character() == null:
		_hold_refresh -= 1
		_review(0, UiText.t("setup.no_character"))
		return
	_repeat.lay()
	if meal_unconfirmed():
		_hold_refresh -= 1
		_refresh()
		_review(0, UiText.pick({"zh":"请先确认本次餐食", "en":"Confirm this meal first"}))
	else:
		_quick_start = true
		show_page(PAGE_MAP)
		_pick_any_spawn()
		_hold_refresh -= 1
		_refresh()     # 出生点挑好了才刷新，不弹「先点一面旗」。FACTION-01：借来的箱子排在带的东西后面
		_sync_quick_note()
	if not _repeat.same():
		repeat_sheet = RepeatSheet.open(self, _repeat)
		repeat_sheet.tidy_asked.connect(_tidy_first)
		repeat_sheet.closed.connect(_on_sheet_closed)


## 出生点先替玩家挑一个（跟着种子走，不总是同一面旗），照样能换
func _pick_any_spawn() -> void:
	if needs_spawn():
		var ids := _preview.entry_ids()
		pick_spawn(ids[run_seed % ids.size()])


func _sync_quick_note() -> void:
	var text := _repeat.summary(meal_head_text() if not meal_effect().is_empty() else "")
	var late := CountdownModule.penalty_for(chapter(), scale_id, carry_value())
	if late > 0:
		text = (text + "\n" + UiText.t("again.over") % late).strip_edges()
	_quick_note.text = text
	_quick_note.visible = text != ""


func _on_sheet_closed() -> void:
	repeat_sheet = null
	if _page == PAGE_MAP:
		_sync_quick_note()


## 差额单【回去整理】：带上的都放回去，回营地的仓库页
func _tidy_first() -> void:
	repeat_sheet.close()
	_restore_pending()
	flow.show_meta("warehouse")
#endregion


## 出发。开不了（生成不出图、超上限）返回 false，留在这一屏说明原因。
## 218 补充一（作者定）：这一章配了出发前的交代、这个存档没看过 —— 先叠一层事件屏弹它，「知道了」之后才真出发（返回 true：交代弹出来了）
func depart() -> bool:
	if _quick_start and (_starting or flow.screen != GameFlow.Screen.SETUP):
		return false
	var why := can_depart()
	if why != "":
		warn(why)
		return false
	_starting = true
	var brief := flow.departure_briefing(chapter())
	if brief != null:
		flow.show_briefing(brief, func(): _go_now())
		return true
	return _go_now()


## 真出发：按这一页的选择开局，交给地图屏的入局转场
func _go_now() -> bool:
	if not is_inside_tree():
		return false
	var c := chapter()
	var ch := _departure_character()
	flow.map_reveal = reveal_payload()
	flow.second_map = second_map
	var last_trip := flow.meta.last_trip
	flow.sluice = sluice_gate()
	flow.use_rubbing = rub_now()
	flow.night = night_now()     # NIGHT-01
	var before := [flow.meta.last_carry, flow.meta.last_carry_funds, flow.meal_cells, flow.meal_mode, flow.meal_menu]
	_record_carry()
	_hand_meal()     # 383
	var sources := {}
	for item: ItemInstance in board.items():
		if LoanCase.is_loan(item) or RackRental.is_rack(item):
			sources[item.uid] = "loan"     # FACTION-01、RACK-01
		elif _preset_uids.has(item.uid):
			sources[item.uid] = "preset"
		elif _pending.has(item.uid):
			sources[item.uid] = "return"
		else:
			sources[item.uid] = "warehouse" if MetaState.keeps(item.def) else "character"
	var keep := reserved()     # FACTION-01：封存只写进带出去的那一份，仓库里的不动
	if keep != null:
		keep.state[ItemInstance.RESERVED_KEY] = true
	var layout := RunState.layout_of(board, _supply_uids, sources)
	if keep != null:
		keep.state.erase(ItemInstance.RESERVED_KEY)
	flow.joint = joint_now()     # JOINT-02
	flow.vow = rule_now()     # RULE-RUN-01
	flow.specialty = {"faction": String(spec_faction), "pick": String(spec_pick)} if _spec_effect() != null else {}
	var run := flow.begin(c, null, run_seed, [] as Array[int], ch, layout, difficulty(), scale_id, carry_value(), spawn_id, carry_funds,
			flow.preset_price(preset()), preset().ticket if preset() != null and preset().is_advanced() else &"", preset(), chosen_faith())
	flow.map_reveal = {}
	flow.second_map = false
	flow.use_rubbing = false
	flow.night = false
	if run == null:
		_starting = false
		flow.meta.last_trip = last_trip
		if _quick_start:
			flow.meta.last_carry = before[0]
			flow.meta.last_carry_funds = before[1]
			flow.meal_cells = before[2]
			flow.meal_mode = before[3]
			flow.meal_menu = before[4]
			show_page(1)
		if flow.specialty_why != "":
			warn(flow.specialty_why)
			return false
		warn(UiText.t("setup.no_map") % (c.map_source.last_error if c.map_source != null else UiText.t("setup.no_map_source")))
		return false
	flow.next_run_seed = -1     # 180：调试台指定的种子只管一局
	_remember_last(c)
	# 090：进了游戏，留在地上的就没了（带回来的棋盘 begin 里已经清掉）
	if stash != null:
		stash.clear()
	_pending.clear()
	if c.side_area != null:
		flow.show_intro()     # AREA-01
	return true


## 180 §4：交给地图屏的入局转场 —— 预览此刻的圆心（全局像素）、化开半径、圈距、环数；第三页没开着 / 没圈 = 空（不转场）。
## 182：起点是第三页此刻的样子 —— 微放大了，圈的圆心（`center`）与圈距跟着放大；墨化那片没动（`mask_center`）；另带挑的出生点与它的印记在屏上哪
func reveal_payload() -> Dictionary:
	if _preview == null or not _preview.is_visible_in_tree() or _preview.levels <= 0 or _preview.ring_gap() <= 0.0:
		return {}
	var to_global := _preview.get_global_transform()
	var out := {"center": to_global * _preview.to_view(_preview.center()), "mask_center": to_global * _preview.center(),
		"radius": _preview.radius_frac * _preview.half_extent(), "ring_gap": _preview.ring_gap() * _preview.view_zoom, "levels": _preview.levels,
		"view_zoom": _preview.view_zoom, "view_center": to_global * (_preview.center() + _preview.view_shift), "spawn_id": spawn_id}
	if _preview.rect_frame:     # 作者 12-05 (3)：矩形框的图，转场的纸上开的是同一块矩形洞
		out["rect_half"] = _preview.frame_half_now() * to_global.get_scale()
	if spawn_id >= 0:
		out["spawn_at"] = to_global * _preview.entry_point(spawn_id)
	return out


#region 182：在纸上挑出生点
## 还得先挑出生点才能出发：预览上画着入口（第三页铺开过这张图）而还没挑
func needs_spawn() -> bool:
	return _preview != null and not _preview.entries.is_empty() and spawn_id < 0


## 挑入口 [param id]（点旗 = 调它）。作者 11-28：只是选中（红圈）—— 地图不放大不移动、不弹正中大窗；点另一面换过去。
## 不是纸上的入口返回 false
func pick_spawn(id: int) -> bool:
	if _preview == null or not _preview.entry_ids().has(id):
		return false
	spawn_id = id
	_preview.selected = id
	_sync_spawn_line()
	_refresh()
	if not _enter_btn.disabled:
		KeyWalk.turn_to(_enter_btn)
	return true


## 停到的旗变了（鼠标 / 手柄焦点）：出 / 收悬浮窗。停着只是看，不选中
func _on_entry_hovered(id: int) -> void:
	if id < 0 or _page != PAGE_MAP:
		close_hint()
		return
	_show_hint(id)


## 停到首领图标上：说这是地图首领、击败后可以撤离（这张图的规则真是这样才写后一句）
func _on_end_hovered(index: int) -> void:
	if index < 0 or _page != PAGE_MAP or _spawn_tip == null:
		close_hint()
		return
	var c := chapter()
	var rules := ContentPaths.load_asset("node_rules", String(c.node_rules)) as NodeRules if c != null and c.node_rules != &"" else null
	var leaves := rules == null or rules.boss_extracts
	var at := _preview.get_global_transform() * _preview.end_points()[index]
	_spawn_tip.show_for(index, UiText.t("setup.boss_tip"), "", UiText.t("setup.boss_tip_leave") if leaves else "", at, MapPreview.end_mark_size * 0.5 + 10.0, get_global_rect())


func close_hint() -> void:
	if _spawn_tip != null:
		_spawn_tip.close()


func hint_card() -> SpawnTip:
	return _spawn_tip


## 悬浮窗写什么：{title, bias, route}（标题「出生点·战斗」/「出生点 · 偏矿物」；偏向那句；路线特点）
func spawn_tip_text(id: int) -> Dictionary:
	var g := preview_graph(chapter(), scale_id)
	var type: StringName = g.get_node(id).type if g != null and g.has_node(id) else &"spawn"
	var route := _route_text(g, id)
	var near := AtlasPerks.near(g, id) if AtlasPerks.has(flow.meta, AtlasPerks.LEGEND) else {}     # FACTION-04 地貌图例
	if not near.is_empty():
		route["text"] = (String(route.get("text", "")) + "\n" + UiText.t("legend.near") % kinds_line(near)).strip_edges()
	var title := "%s·%s" % [NodeText.label_of(type), route["name"]] if route.has("name") else NodeText.label_of(type)
	return {"title": title, "bias": "", "route": String(route.get("text", ""))}     # 作者 11-28：出生点不再带偏向（倾向在地图列表下面挑）


func _show_hint(id: int) -> void:
	if _spawn_tip == null or _preview == null:
		return
	var parts := spawn_tip_text(id)
	var flag := _preview.get_global_transform() * _preview.entry_point(id)
	var bounds := get_global_rect()
	_spawn_tip.show_for(id, parts["title"], parts["bias"], parts["route"], flag, MapPreview.MARK_SIZE * 0.5 + 10.0, bounds)


## 提示窗第三行：这个入口的路线。作者 2026-10-17 已把路线卡（风险 / 收益）对玩家藏起来（地图屏的 `SHOW_ROUTES`），跟着它藏
## 作者 10-19：这个出生点那条路线给玩家看的名字与特点（{name, text}）；风险 / 收益的数照旧不给玩家看
func _route_text(g: MapGraph, id: int) -> Dictionary:
	if g == null:
		return {}
	for route in g.routes:
		if int(route.get("entry_id", -1)) == id:
			return RouteStyle.player_text(StringName(String(route.get("style", ""))))
	return {}


func _forget_spawn() -> void:
	spawn_id = -1
	if _preview != null:
		_preview.selected = -1
	_sync_spawn_line()
	close_hint()


## 挑好的出生点写在地图底下：名字和路线特点（悬浮窗里那两句）
func _sync_spawn_line() -> void:
	if _spawn_line == null:
		return
	if spawn_id < 0:
		_spawn_line.text = ""
		return
	var parts := spawn_tip_text(spawn_id)
	_spawn_line.text = "　".join([parts["title"], String(parts["route"]).replace("\n", "　")]).strip_edges()
#endregion


## 180：记下这一局挑的图、规模、难度（下次进开局屏默认它们）
func _remember_last(c: ChapterDef) -> void:
	flow.meta.set_flag(FLAG_LAST_MAP, c.order + 1)
	var ch := character()
	flow.meta.last_character = ch.id if ch != null else &""     # 264：出征页「上回出征」写这一位
	var opts := scale_options_of(c)
	var at := -1
	for i in opts.size():
		if opts[i]["id"] == scale_id:
			at = i
	flow.meta.set_flag(FLAG_LAST_SCALE, at + 1)
	flow.meta.last_pact = pact_selection.duplicate()     # 466


## 不开了：带上的放回仓库，回基地（264 §五，作者 10-29 16:20「【返回】用于回到基地页面，而不是主菜单」；从主菜单进来的也回基地）。
## 090：上一局带回来的原样放回带回来的棋盘（视为没发生过移动）
func cancel() -> void:
	_restore_pending()
	flow.show_meta()


## 090：Esc = 第一页回基地（同「返回」按钮）。161：第二、三页的 Esc = 回上一页
func escape() -> bool:
	if book_sheet != null:
		book_sheet.close()
		return true
	if loose_sheet != null:     # ENDS-01
		loose_sheet.close()
		return true
	if repeat_sheet != null:     # STEWARD-01：关掉差额单，留在出发页
		repeat_sheet.close()
		return true
	if _notice_up():     # 383：弹着的窗先关（「食物还没确认」= 留下）
		meal_notice.close()
		meal_notice = null
		return true
	if _fold_box != null:     # TECH-FOLD-01
		_fold_box.close()
		return true
	if _god_book != null:     # 377：选神前翻开的那页先合上
		close_god_book()
		return true
	if _god_coach != null:
		return true     # 教练层自己认 Esc
	if _page == PAGE_MAP and _extras != null and _extras.open:     # DEPART-TIDY-01
		_extras.set_open(false)
		return true
	prev_page()
	return true
#endregion


## 棋盘上带着的都下来：仓库来的回仓库；090 地上来的回地上
func _return_carried() -> void:
	if board == null:
		return
	for inst in carried():
		board.remove(inst.uid)
		_send_back(inst)


## 从棋盘上拿下来的一件回它来的地方
func _send_back(inst: ItemInstance) -> void:
	if _pending.has(inst.uid) and stash != null:
		stash.insert(inst)
	elif not flow.meta.take_back(inst):
		push_warning("setup: %s 放不回仓库，丢弃" % inst.def.id)


## 225：这块棋盘不要了（换角色、返回基地）—— 带上的先下来（[method _return_carried]），预设套与发的袋子拿掉（重摆时再发），
## 借来的东西收走，剩下的包都回包架（包里这时已经空了）
func _return_bags() -> void:
	if board == null:
		return
	_hold_refresh += 1     # 收到一半别刷新：一刷新借来的又摆进空出来的包里
	_return_carried()
	_clear_preset()
	for inst: ItemInstance in board.items():     # 借来的、捎的货先收走，还挪进包里的随身之物也拿出来：包空了才收得回
		if LoanCase.is_loan(inst) or (inst.is_pinned() and not inst.def.is_bag and board.bag_of(inst.uid) != GridInventory.EMPTY_UID):
			board.remove(inst.uid)
	for inst in board.items():
		var it := inst as ItemInstance
		if P07ExpeditionBags.is_loan(it):
			board.remove(it.uid)     # P07-L1-19：借包不回包架，这一页不要了就没了
		elif not it.is_pinned() and BagRack.holds(it.def) and not board.is_bag_with_contents(it.uid):
			board.remove(it.uid)
			flow.meta.put_bag(it)
	_hold_refresh -= 1


## 090：返回基地 —— 上一局带回来的（不管还在地上还是已经拖上了棋盘）按原位放回带回来的棋盘；
## 原位放不下（不该发生）就找位置，再不行进仓库。玩家已经拖进仓库的留在仓库（那是他自己置入的）
func _restore_pending() -> void:
	_return_bags()
	if stash == null:
		return
	for id in flow.meta.return_stash(stash, _pending):     # 101 第 4 刀：放回的账在 MetaState 里
		push_warning("setup: %s 放不回带回来的棋盘也放不进仓库，丢弃" % id)
	_pending.clear()


## 按角色造棋盘：初始包摆好。包的 uid 走局外的号段，免得和从仓库拖来的撞号。
## 225（补充二 §11.2）：第一次选这个角色先把初始包发进包架；再从包架把初始包摆上来（包架里有几只摆几只，拖回包架即收起）；
## 棋盘上一只包都没有、包架也空、又没挑预设 → 军需官发一只粗麻袋（[method ensure_bag]）
func _rebuild_board() -> void:
	if _loan_row != null and _loan_row.get_parent() != null:
		_loan_row.get_parent().remove_child(_loan_row)     # 这一排跟着整页，不随棋盘重建
	UiTheme.clear_children(_board_host)
	if _board_view != null and _drag != null:
		_drag.unregister_view(_board_view)
	_board_view = null
	_readout = null
	_box_note = null
	_load_bar = null
	_stamina = null
	board = null
	_preset_uids.clear()
	var ch := character()
	if ch == null:     # 140：没有角色就没有棋盘（左栏那条红字说明了）
		return
	_loans_off.clear()
	_loans_box = null
	var loans := loans_on(ch)     # P07-L1-19：借包这一趟不发首次赠包、不从包架自动摆（不叠发）
	if not loans and flow.meta.grant_starting_bags(ch, flow.items) > 0:
		_gifted[ch.id] = true     # 255：这一回是第一次选他 —— 右栏的「首次赠包」小签亮着
	board = GridInventory.new(flow.character_board_size(ch), RunState.BOARD_ID, true)     # 432：科技加宽 / 加高背架
	_sync_stack()
	board.select_faith(&"")     # 信仰重构 A：开局默认不奉神；记上空选择，界面读的是选择而不是组装结果
	ch.shape_board(board, flow.items, flow.meta.allocate_uid, false)     # 255：缺格挖掉、随身之物先钉上（包绕开它们）
	if loans:
		P07ExpeditionBags.lay(board, ch, flow.items, flow.meta.allocate_uid, P07ExpeditionBags.next_trip(flow.meta, ch), _loans_off)
	board.begin_batch()
	var rack := flow.meta.rack
	var held: Array[StringName] = []     # 跟着道具一起搬过来的包（[method switch_character]）：同名的初始包不再多摆一只
	for row: Dictionary in ([] if loans else _keep_bags):
		var bag: ItemInstance = RepeatTrip.pick(rack.items(), row)["item"]
		if bag == null:
			continue
		rack.remove(bag.uid)
		if RepeatTrip.put(board, bag, row):
			held.append(bag.def.id)
		else:
			flow.meta.put_bag(bag)
	for id in ([] if loans else ch.starting_bags):
		if held.has(id):
			held.erase(id)
			continue
		var inst := rack.first_of(id)
		if inst == null:
			continue
		rack.remove(inst.uid)
		if not board.try_add(inst, true):
			flow.meta.put_bag(inst)
	board.end_batch()
	_note = ""
	_board_view = InventoryView.make(board, font, true)
	_board_view.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_board_host.add_child(_board_view)
	var frame := BoardFrame.wrap(_board_view)     # 227：皮带框 + 格缝（同背包窗），外面那块皮面板照旧
	BoardFrame.brown(_board_view)     # 作者 10-31：开局的棋盘底统一成局内背包那块棕
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER     # 255（作者 10:51）：板按九格定宽，窄的棋盘居中
	_board_view.cell_px = fit_cell(board.size.x)     # 432：科技加宽后超过九格的，格子缩到九格的位子里
	var room := BOARD_MAX_W * InventoryView.CELL + 2.0 * frame.inset()
	_board_host.custom_minimum_size.x = room
	var under := _hbox(8)
	under.custom_minimum_size.x = room
	_board_host.add_child(under)
	var reads := _vbox(6)
	reads.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reads.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	under.add_child(reads)
	_load_bar = LoadBar.new()     # 作者 11-28 选 B：负重改成分段条，带入预算那一行（有的话）照旧排在下面
	reads.add_child(_load_bar)
	_readout = _log_box(13)
	_readout.custom_minimum_size = Vector2(0, 24)
	_readout.fit_content = true
	_readout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_readout.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	reads.add_child(_readout)
	_box_note = _log_box(13)     # P06-2A：牺牲匣出发前预告（棋盘上没有生效的匣不露）
	_box_note.name = "BoxNote"
	_box_note.fit_content = true
	_box_note.scroll_active = false
	_box_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box_note.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_box_note.visible = false
	reads.add_child(_box_note)
	if _loan_row != null:
		reads.add_child(_loan_row)     # 摆在负重条底下、耐力签左边那块空里：省下一行高给棋盘
	_stamina = StatsStrip.new()     # 作者 11-11：配装备时就看得到耐力预估
	_stamina.name = "StaminaEstimate"
	_stamina.set_kinds([StatsStrip.STAMINA] as Array[StringName])
	_stamina.set_width(0.0)
	_stamina.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	under.add_child(_stamina)
	if loans:
		_loans_box = P07ExpeditionBagsBox.new(flow, board, ch, _loans_off)
		_loans_box.stepped.connect(_refresh)
		_board_host.add_child(_loans_box)
	_drag.register_view(_board_view)
	_board_view.actions_for = item_actions.bind(_board_view)     # 230：右键 = 钉住悬浮窗，信物奉为主信仰改成按钮
	_board_view.follow_drag(_drag)     # BOOK-01
	_board_view.item_double_clicked.connect(quick_move)     # 109：每次重建棋盘视图都要重新接
	board.changed.connect(_refresh)
	_apply_preset()     # 096：挑着的预设套跟着角色换过来
	ensure_bag()
	_apply_supply()


## 225（§9.4 第 2 条兜底）：棋盘上一只包都没有、包架也空、又没挑预设 → 发一只粗麻袋（最差那只），状态行说「军需官发的」。
## 发了返回 true。这只袋子和预设套一样算「发的」：只在棋盘上挪、进不了包架（免得返回基地再进来白拿一只去卖），出发了就跟着走
func ensure_bag() -> bool:
	if board == null or not board.bags().is_empty() or preset() != null or flow.meta.rack.item_count() > 0 or not _loans_off.is_empty():
		return false
	var def := flow.items.get_def(FALLBACK_BAG)
	if def == null:
		return false
	var inst := ItemInstance.create(def, 0)
	inst.uid = flow.meta.allocate_uid()
	if not board.try_add(inst, true):
		return false
	_preset_uids[inst.uid] = true
	_note = UiText.t("rack.granted") % Names.of(def)
	_refresh()
	return true


## 161：第一页的角色卡与棋盘预览（只看不拖）。
## 255（作者 2026-10-26 定）：卡自上而下 —— 头像 160 + 名牌（名 24、「角色」、一句角色说明）→ 面板方块一行（生命 / 耐力 / 耐力回复 / 体力必有，
## 别的面板项角色改过才出）→ 小牌一行（负重 / 棋盘（缺几格）/ 带入上限）→ 同一种条目行：技能两条 → 随身之物（有才出）→ 短板（有才出、最后；补充三起选填）。
## 右栏：只画形状的棋盘（缺格 + 随身之物，不画包）居中 → 题字「棋盘 N × M 格　可用 K 格」→ 图例（有才出）→ 首次赠包小签（第一次选他才出）
func _rebuild_card() -> void:
	if _card == null:
		return
	UiTheme.clear_children(_card)
	UiTheme.clear_children(_skill_box)
	UiTheme.clear_children(_preview_host)
	_preview_view = null
	_preview_board = null
	_legend.clear()
	_gift_tag = null
	_stat_plate = null
	_entries.clear()
	_cap_tiles.clear()
	_skill_names.clear()
	_fit_labels.clear()
	var ch := character()
	if ch == null:
		return
	var inner := STATS_W
	# 214：开局是玩家唯一盯着角色看的地方 —— 一张大头像，放在名牌左边同一行；255：名牌里不再放小头像，放回角色说明那一句
	var head := _hbox(16)
	_card.add_child(head)
	_portrait = PortraitSlot.new(CARD_PORTRAIT, Nameplate.character_face(ch.id), true)
	head.add_child(_portrait)
	# 选人页 B（作者 11:29）：铭牌只写名字 + 火漆属性（「角色」与角色说明删了，那排蜡板也并进来）
	_stat_plate = StatSealPlate.new().setup(Names.of(ch), stat_plaques(ch, meta_context()))
	_stat_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stat_plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_stat_plate)
	# 179：图标牌；255：带入上限也并成牌，每块 ≤ 180
	var tiles := _hbox(STAT_GAP)
	_card.add_child(tiles)
	var caps := cap_tiles(ch, meta_context(), flow.board_bonus())
	var tw := minf(TILE_MAX_W, floorf((inner - STAT_GAP * (caps.size() - 1)) / maxf(1.0, caps.size())))
	for cap in caps:
		var tile := CapTile.new().setup(cap[0], cap[1], cap[2])
		UiTheme.panel_margins(tile, UiTheme.PANEL_HOME_PLAQUE_SMALL, 16, 10, 16, 14)     # 选人页 B：小木牌底；补充一：说明行不显示，放整块悬停
		tile.caption_label.visible = false
		tile.tooltip_text = String(cap[2])
		tile.mouse_filter = Control.MOUSE_FILTER_STOP
		tile.size_flags_horizontal = Control.SIZE_FILL
		tile.custom_minimum_size.x = tw
		tiles.add_child(tile)
		_cap_tiles.append(tile)
	# 255（作者 11:07 选甲）：技能 / 随身之物 / 短板同一种行；随身之物先写功效，「拿不下、丢不掉」只作末尾灰小字；短板永远最后
	var rows := _skill_box
	for e in ch.skill_entries():
		var icon := EntryIcon.skill(e.get("skill", null) as RunSkill)
		if not e.has("skill"):
			icon.texture = LevelPickPanel.role_icon(ch.id)
		var row := _entry_row(icon, String(e["name"]), String(e["text"]), "", false)
		rows.add_child(row)
		_skill_names.append(row.get_meta(&"name_label"))
		if not e.has("skill"):
			var strip := _kit_strip(ch)     # START-01
			if strip != null:
				(row.get_child(1) as Control).add_child(strip)
	for f in ch.fixed_items:
		var def := flow.items.get_def(f.id) if f != null else null
		if def != null:
			rows.add_child(_entry_row(EntryIcon.pinned(def), Names.of(def), Names.description_of(def), UiText.t("setup.pin_moves_tail" if f.movable else "setup.pinned_tail"), false))
	var flaw := ch.flaw_entry()
	if not flaw.is_empty():
		rows.add_child(_entry_row(EntryIcon.flaw(), String(flaw["name"]), String(flaw["text"]), "", true))
	_fit_card()
	_build_preview(ch)


## 第一页的卡展开后里面能有多高：设计高减页边、标题、底栏和卡自己的头
func body_room() -> float:
	var design_h := float(ProjectSettings.get_setting("display/window/size/viewport_height", 1000))
	var title_h: float = _title.get_parent().get_combined_minimum_size().y if _title != null and _title.get_parent() != null else 0.0
	return design_h - PAGE_MARGIN - NAV_ROOM - title_h - PAGE_SEP - FoldCard.HEAD_H - FoldCard.GAP - 2.0 * FoldCard.PAD


## 258：技能写得长的角色（英文更长）—— 说明句、末尾小字一起一号一号缩，最小缩回小档；还放不下就在卡里竖着滚
func _fit_card() -> void:
	var shrunk := true
	while shrunk and _skill_box.get_combined_minimum_size().y > body_room():
		shrunk = false
		for pair in _fit_labels:
			shrunk = TextFit.step_down(pair[0], pair[1]) or shrunk


## 255：条目行 —— 左端 52 图标槽，右边名字（22，技能 / 随身之物亮黄铜、短板 [param iron] 铁灰）+ 一句功能句（17）+ 末尾灰小字 [param tail]（有才出）
func _entry_row(icon: EntryIcon, title: String, text: String, tail: String, iron: bool) -> HBoxContainer:
	var row := _hbox(12)
	row.add_child(icon)
	var col := _vbox(-4)     # 字行自带上下留白：收紧，横条头正好 HEAD_H
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var name_ := UiTheme.make_variant_label(title, UiTheme.LABEL_FLAW_NAME if iron else UiTheme.LABEL_SKILL_NAME)
	col.add_child(name_)
	row.set_meta(&"name_label", name_)
	if text != "":
		var body := _wrapped(text, UiTheme.SKILL_TEXT_SIZE, UiPalette.FG, SKILL_W - EntryIcon.SIDE - 12)
		body.theme_type_variation = UiTheme.LABEL_SKILL_TEXT
		_fit_labels.append([body, UiTheme.SKILL_TEXT_SIZE])
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(body)
	if tail != "":
		var tail_label := _label(tail, ENTRY_TAIL_SIZE, UiPalette.DIM)
		col.add_child(tail_label)
		_fit_labels.append([tail_label, ENTRY_TAIL_SIZE])
	_entries.append(row)
	return row


## START-01：手法下面画出开局就用得上它的那几件 —— 借来的头一只包和放在它里面的东西；一件都没有就不画
func _kit_strip(ch: CharacterDef) -> Control:
	if ch.loan_kit.is_empty():
		return null
	var row := _hbox(6)
	row.name = "KitStrip"
	var home: Dictionary = ch.loan_kit[0]
	var bag := flow.items.get_def(StringName(home["id"]))
	for entry in ch.loan_kit:
		var def := flow.items.get_def(StringName(entry["id"]))
		if def == null or bag == null or (def != bag and (def.is_bag or not bag.cells_rotated(0).has(Vector2i(entry["x"] - home["x"], entry["y"] - home["y"])))):
			continue
		var icon := EntryIcon.pinned(def)
		icon.tooltip_text = Names.of(def)
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		row.add_child(icon)
	return row


## 255：右栏 —— 只画形状的棋盘（缺格 + 随身之物，不画包），居中；下面题字、图例、首次赠包小签
func _build_preview(ch: CharacterDef) -> void:
	_preview_board = GridInventory.new(flow.character_board_size(ch), RunState.BOARD_ID, true)     # 432：含科技加的行列
	ch.shape_board(_preview_board, flow.items, Callable(), false)
	var loans := loans_on(ch)
	if loans:     # P07-L1-19：选人页直接画推荐摆法（三只借包），只看
		var n := [0]
		P07ExpeditionBags.lay(_preview_board, ch, flow.items, func() -> int:
			n[0] += 1
			return int(n[0]), 1, [])
	_preview_view = InventoryView.make(_preview_board, font)
	_preview_host.add_child(_preview_view)     # 179：底下不再列有哪些背包
	var frame := BoardFrame.wrap(_preview_view)     # 227：皮带框 + 格缝；255：有缺格时框沿轮廓走
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER     # 255：不足九格居中，差额是左右内距
	var edge := 2.0 * frame.inset()
	_preview_view.cell_px = clampf(floorf(minf((STATS_W - edge) / _preview_board.size.x, (PREVIEW_H - edge) / _preview_board.size.y)), PREVIEW_MIN_CELL, InventoryView.CELL)
	var counts := ch.board_counts(flow.items, flow.board_bonus())
	# 作者 10-31（能画出来的就不写字）：棋盘画出来了，「棋盘 N × M 格」那行字删了
	var legend := _hbox(10)
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	if int(counts["missing"]) > 0:
		legend.add_child(_legend_tag(UiText.t("setup.legend_missing"), Color(0, 0, 0, 0)))
	if int(counts["pinned"]) > 0:
		legend.add_child(_legend_tag(UiText.t("setup.legend_pinned"), Color("c9a24e")))
	if legend.get_child_count() > 0:
		_preview_host.add_child(legend)
	else:
		legend.free()
	if loans:
		var plan := P07ExpeditionBags.plan_rows(ch)
		var lines: Array[String] = [P07ExpeditionBags.tx("plan") + " · " + P07ExpeditionBags.tx("room") % int(plan["cap"]), P07ExpeditionBags.tx("no_stack")]
		lines.append_array(P07ExpeditionBags.advanced_lines(ch))
		var plan_tag := GiftTag.make("\n".join(lines), STATS_W)
		plan_tag.name = "LoanPlan"
		plan_tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_preview_host.add_child(plan_tag)
	var gift := first_gift_text(ch)
	if not loans and gift != "" and _gifted.has(ch.id):
		_gift_tag = GiftTag.make(gift, STATS_W)
		_gift_tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_preview_host.add_child(_gift_tag)
	# 图例、赠包签都在时：棋盘的格子收小，整栏不出卡
	var over := (_card.get_parent() as Control).get_combined_minimum_size().y - body_room()
	if over > 0.0:
		_preview_view.cell_px = maxf(PREVIEW_MIN_CELL, _preview_view.cell_px - ceilf(over / _preview_board.size.y))


## 255：图例一枚小签（色块 + 字），坐在小牌底上
func _legend_tag(text: String, swatch: Color) -> PanelContainer:
	var tag := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_HOME_CHIP, 10, 4, 10, 4)
	var row := _hbox(6)
	tag.add_child(row)
	var box := ColorRect.new()
	box.color = swatch
	box.custom_minimum_size = Vector2(14, 14)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.draw.connect(func(): box.draw_rect(Rect2(Vector2.ZERO, box.size).grow(-0.5), UiPalette.DIM, false, 1.0))
	row.add_child(box)
	row.add_child(_label(text, 13, UiPalette.FG))
	_legend.append(tag)
	return tag


## 255：首次赠包那一句（「首次选他：皮革包 ×1、小包 ×1 进包架」）；没有初始包空串
func first_gift_text(ch: CharacterDef) -> String:
	var counts := {}
	var order: Array[StringName] = []
	for id in ch.starting_bags:
		if not counts.has(id):
			order.append(id)
		counts[id] = int(counts.get(id, 0)) + 1
	var parts: Array[String] = []
	for id in order:
		var def := flow.items.get_def(id)
		if def != null:
			parts.append(UiText.t("setup.gift_item") % [Names.of(def), int(counts[id])])
	return UiText.t("setup.first_gift") % UiText.t("setup.list_sep").join(parts) if not parts.is_empty() else ""


## 255：面板项 [名, 数, 火漆图名, 来源]：生命 / 耐力 / 耐力回复 / 体力必有（各有火漆，[constant STAT_SEALS]）；别的面板项角色在 base_stats 里改过才出，没有专属火漆。
## 383（作者定 A）：科技给的局外加成并进数字（[param ctx] = [method meta_context]），第四项是悬停里的来源（「基础 N · 局外加成 +M」，没加成空）
static func stat_plaques(ch: CharacterDef, ctx: RunContext = null) -> Array:
	var base := ch.baseline()
	var out: Array = []
	var rows := [[UiText.t("setup.stat_hp"), &"max_hp", STAT_SEALS[0]], [UiText.t("setup.stat_stamina"), &"max_stamina", STAT_SEALS[1]],
		[UiText.t("setup.stat_regen"), &"regen_stamina", STAT_SEALS[2]]]
	for key in ch.base_stats:
		var k := StringName(String(key))
		if not k in [&"max_hp", &"max_stamina", &"regen_stamina"]:
			rows.append([Glossary.stat_name(k), k, ""])
	for r in rows:
		var k: StringName = r[1]
		var v0 := base.value_of(k)
		var v := boosted(v0, k, ctx)
		var shown := _num(v)
		if k == &"regen_stamina":
			shown = UiText.t("setup.per_sec") % shown
		out.append([r[0], shown, r[2], _source(v0, v)])
	var vit := ctx.vitality_max_of(ch.vitality_max) if ctx != null else ch.vitality_max
	out.insert(3, [UiText.t("setup.stat_vitality"), str(vit), STAT_SEALS[3], _source(ch.vitality_max, vit)])
	return out


## 383：面板项 [param key] 加上局外加成以后（同 [method RunState.effective_baseline]：先乘 Σ%、再加固定值）
static func boosted(v: float, key: StringName, ctx: RunContext) -> float:
	if ctx == null:
		return v
	var out := v * (1.0 + float(ctx.stat_mult.get(key, 0.0)) / 100.0) + float(ctx.stat_bonus.get(key, 0.0))
	return roundf(out * 10.0) / 10.0


## 悬停里的来源一行；没加成空
static func _source(base_v: float, v: float) -> String:
	if is_equal_approx(base_v, v):
		return ""
	return UiText.t("setup.stat_source") % [_num(base_v), ("+" if v > base_v else "") + _num(v - base_v)]


## 383：开局带的局外加成（开发开关 + 科技，[method GameFlow.meta_buffs]）算成的上下文 —— 角色卡、负重读数按它算
func meta_context() -> RunContext:
	var defs: Array = []
	for id in flow.meta_buffs():
		if flow.buff_defs.has(id):
			defs.append(flow.buff_defs[id])
	return RunBuffs.context(defs)


## 179：图标牌 [id, 数字, 说明]：负重上限（有才有）、棋盘；255：缺格写进棋盘那块的说明，带入件数 / 稀有度上限有才有
## 2026-10-22（作者定）：**开局金币那块不再显示** —— 钱改成玩家自己从仓库带了，角色身上这个数不再有任何作用。
## 383：负重上限并进局外加成（科技「扛重」），说明后面接来源
static func cap_tiles(ch: CharacterDef, ctx: RunContext = null, bonus: Vector2i = Vector2i.ZERO) -> Array:
	var out: Array = []
	if ch.weight_capacity > 0:
		var cap := ctx.carry_capacity_of(ch.weight_capacity) if ctx != null else ch.weight_capacity
		var src := _source(ch.weight_capacity, cap)
		out.append([&"weight", str(cap), UiText.t("setup.cap_load") + ("\n" + src if src != "" else "")])
	var dims := ch.board_size + bonus     # 432：含科技加的行列
	out.append([&"board", "%d × %d" % [dims.x, dims.y],
		UiText.t("setup.cap_board_missing") % ch.board_mask.size() if not ch.board_mask.is_empty() else UiText.t("setup.cap_board")])
	if ch.carry_max_items >= 0:
		out.append([&"carry", str(ch.carry_max_items), UiText.t("setup.cap_carry")])
	if ch.carry_rarity_cap >= 0:
		out.append([&"rarity", str(ch.carry_rarity_cap), UiText.t("setup.cap_rarity")])
	return out


static func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v


## 285：摘要便条第二行 —— 「预设：名字」+ 收费的价钱（金币图标 + 数，[CoinLabel]）
func _build_summary_preset() -> HBoxContainer:
	_summary_preset = _hbox(8)
	_summary_preset.alignment = BoxContainer.ALIGNMENT_CENTER
	_summary_preset.visible = false
	_summary_preset_label = _label("", 16, UiPalette.FG)
	_summary_preset.add_child(_summary_preset_label)
	_summary_coin = CoinLabel.new()
	_summary_coin.font_size = 16
	_summary_coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_summary_preset.add_child(_summary_coin)
	return _summary_preset


func _sync_summary_preset() -> void:
	if _summary_preset == null:
		return
	var text := preset_summary()
	_summary_preset.visible = text != ""
	_summary_preset_label.text = text
	_summary_coin.ink = _summary_preset_label.get_theme_color("font_color")
	var price := flow.preset_price(preset())
	_summary_coin.visible = price > 0
	_summary_coin.amount = price


## 161：第三页右上那一块。180 补二（作者 10:09）：只写角色名
func summary_text() -> String:
	var ch := character()
	return Names.of(ch) if ch != null else ""


## 信仰重构 A：开局屏显式选这一局奉谁（空 = 不奉神）；出发时交给 [method GameFlow.begin]。作者 2026-11-30 删了信物：选了就算
func select_faith(faith_id: StringName) -> bool:
	if board == null:
		return false
	board.select_faith(FaithTags.tag_of(faith_id))
	return true


## 出发时奉的神 = 选的那位
func chosen_faith() -> StringName:
	return FaithState.active_id(board) if board != null else &""


## 作者 11-11：配装备页的耐力预估 —— 这块棋盘按角色基线与角色技能编译（局内的 buff、负重、信仰效果出发后才有，不算）
func stamina_spec() -> CombatantSpec:
	var ch := character()
	if board == null or ch == null:
		return null
	var inp := CompileInput.of(ch.baseline(), [] as Array[StatModifier], ch.combat_rules())
	inp.faith = FaithState.board_tag(board)
	return BattleCompiler.compile(board, inp)


## 耐力签（测试看）
func stamina_strip() -> StatsStrip:
	return _stamina


func _refresh() -> void:
	_sync_book()
	if _hold_refresh > 0:
		return     # 一批改动的中途（换预设 / 换角色），做完统一刷一次
	_sync_rack()
	_sync_loan()
	_sync_exhibit()
	_sync_parcel()
	_sync_cargo()
	_sync_regulars()
	var c := chapter()
	var ch := character()
	if _loans_box != null and is_instance_valid(_loans_box):
		_loans_box.rebuild()     # P07-L1-19：可用格数跟着棋盘变
	if _readout != null and board != null:
		# 180（作者定）：棋盘下只留负重与带入预算；作者 11-28 选 B：负重是一根分段条，预算那一行照旧
		var st := encumbrance_state()
		if _load_bar != null:
			_load_bar.visible = not st.is_empty()
			if not st.is_empty():
				_load_bar.show_load(st["weight"], st["cap"], st["rules"])
		_readout.clear()
		var lines: Array[String] = []
		if c != null and CountdownModule.budget_for(c, scale_id) > 0:
			lines.append(carry_text(c, scale_id, carry_value(), Weather.of(flow.meta, c), mended_clock(c), night_now()))
		_readout.append_text("\n".join(lines))
		_readout.visible = not lines.is_empty()
	_sync_box_note()
	if _stamina != null and board != null and ch != null:
		if _stamina.tip == null:
			_stamina.tip = HoverTip.host_for(_stamina)
		var spec := stamina_spec()
		_stamina.refresh(spec, null)
		_board_view.first_marks = Stagger.marks(spec)     # STAGGER-01
	_sync_stash_tab()
	if _summary != null:
		_summary.text = summary_text()
		WeatherMark.show_trip(_trip_weather, Weather.of(flow.meta, c))
	_sync_steps()
	_sync_trip_line()
	_sync_summary_preset()
	_sync_extras()
	if _preset_box != null and _presets_signature(_preset_list()) != _preset_sig:
		_rebuild_presets.call_deferred()     # 285：仓库变了，高级预设缺几件跟着变（挂牌可能正在发信号，晚一拍重做）
	if _enter_btn != null:
		_enter_btn.disabled = (_page == 0 and ch == null) or (_page == PAGE_MAP and (needs_spawn() or preset_poor() or sluice_poor()))     # 182：没挑出生点「出发」灰着；285：收费预设付不起
	var why := can_depart()
	if _preview != null:
		_preview.beckon = _page == PAGE_MAP and needs_spawn()     # 还没挑：旗都描淡金光
	if _why != null:
		_why.text = why if _page == PAGE_MAP else ""     # 同一时间只写第一条
		_why.visible = _why.text != ""
		TextFit.shrink_label(_why, _why.custom_minimum_size.x - 36.0, UiTheme.sz(16), 14)     # LANG-HOUR-01：键的右沿在纸外，字居中也要让开纸边
	_set_status(why if why != "" and (not carried().is_empty() or preset_poor()) else _note)     # 225：「军需官发的」在前
	_refresh_cash()     # 2026-10-22：仓库的钱可能刚变过（卖了东西 / 换了角色）


## 摆法册、驮具作坊那几颗键
var _loan_row: HFlowContainer = null
var _fold_box: BagFoldBox = null


#region P06-2A 牺牲匣出发前预告
## 棋盘上的牺牲匣写一行：哪只生效（多只时生效那只标 1）、现在能保几件、战败消耗；没有匣空串。
## 件数按结算的认法（[method P06BagAccess.box_preview]），不挡出发
func box_note_text() -> String:
	if board == null:
		return ""
	var pre := P06BagAccess.box_preview(board)
	var box := pre["box"] as ItemInstance
	if box == null:
		return ""
	var name_ := Names.of(box.def)
	var many := int(pre["boxes"]) > 1
	var head := UiText.t("setup.box_many") % [int(pre["boxes"]), name_] if many else ""
	if int(pre["protect"]) <= 0:
		return head + UiText.t("setup.box_empty") % name_
	if many:
		return head + UiText.t("setup.box_count") % int(pre["protect"])
	return UiText.t("setup.box_note") % [name_, int(pre["protect"])]


func box_note() -> RichTextLabel:
	return _box_note


func _sync_box_note() -> void:
	if _box_note == null or _board_view == null:
		return
	var text := box_note_text()
	_box_note.text = text
	_box_note.visible = text != ""
	var badges := {}
	var pre := P06BagAccess.box_preview(board) if board != null else {}
	if int(pre.get("boxes", 0)) > 1:
		badges[(pre["box"] as ItemInstance).uid] = UiText.t("setup.box_badge")
	if badges != _board_view.badges:
		_board_view.badges = badges
		_board_view.queue_redraw()
#endregion
