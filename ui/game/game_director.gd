## 场景流的导演（架构文档 8 节，M6）：`ui/game/game.tscn` 的根，正式游戏的入口。
##
## 它持有 [GameFlow]（纯逻辑的状态机）与内容库，听 [signal GameFlow.screen_changed] 换屏。
## **屏的切换用 add_child / queue_free 手动管，不用 change_scene_to_file**：战斗回放、战利品、搜索、商店、事件、休息
## 都是叠在地图上的一层，地图和镜头都留着；底屏（主菜单、开局、地图、结算、局外）才互相替换。
##
## 不是 autoload：核心逻辑层没有全局状态（1 节），一局的状态在 flow.run 里，导演只是一个场景的根。
## 开发期的启动选择器（launcher）与 F1 返回（DevNav）照旧可用。
class_name GameDirector
extends Control

const SCREEN_SCRIPTS := {
	GameFlow.Screen.MAIN_MENU: "res://ui/game/main_menu.gd",
	GameFlow.Screen.SETUP: "res://ui/game/setup_screen.gd",
	GameFlow.Screen.MAP: "res://ui/game/map_screen.gd",
	GameFlow.Screen.BATTLE: "res://ui/game/battle_screen.gd",
	GameFlow.Screen.LOOT: "res://ui/game/container_screen.gd",
	GameFlow.Screen.SEARCH: "res://ui/game/container_screen.gd",
	GameFlow.Screen.SHOP: "res://ui/game/shop_screen.gd",
	GameFlow.Screen.EVENT: "res://ui/game/event_screen.gd",     # 196：营地事件换 [constant CAMP_SCRIPT]（[method script_for]）
	GameFlow.Screen.RESULT: "res://ui/game/result_screen.gd",
	GameFlow.Screen.META: "res://ui/game/meta_screen.gd",
	GameFlow.Screen.SETTINGS: "res://ui/game/settings_screen.gd",
	GameFlow.Screen.PREBATTLE: "res://ui/game/prebattle_screen.gd",
	GameFlow.Screen.SLOTS: "res://ui/game/slots_screen.gd",
	GameFlow.Screen.SAFE: "res://ui/game/safe_screen.gd",
	GameFlow.Screen.ALTAR: "res://ui/game/altar_screen.gd",
	GameFlow.Screen.ENCYCLOPEDIA: "res://ui/game/encyclopedia_screen.gd",
	GameFlow.Screen.CHEST: "res://ui/game/chest_screen.gd",     # 154：宝箱（叠层；不画地上 —— 开锁时只看箱子）
	GameFlow.Screen.FORGE: "res://ui/game/forge_screen.gd",     # 175：铸炉（叠层）
	GameFlow.Screen.RANSOM: "res://ui/game/ransom_screen.gd",     # 256：求饶的天平（叠层）
	GameFlow.Screen.MESSENGER: "res://ui/game/messenger_screen.gd",     # P06-1：信使托付（叠层）
	GameFlow.Screen.FIRE: "res://ui/game/fire_screen.gd",     # MAP05-B：火堆（叠层）
	GameFlow.Screen.CART: "res://ui/game/cart_screen.gd",     # HIDDEN-04：矿车的车斗（叠层）
	GameFlow.Screen.SPOT: "res://ui/game/spot_screen.gd",     # SEARCH-01：架子、枯井、兽窝（叠层）
	GameFlow.Screen.LINE: "res://ui/game/line_screen.gd",     # LINE-01：流水线（叠层）
	GameFlow.Screen.BUCKETS: "res://ui/game/buckets_screen.gd",     # NIGHT-EVENT-01：摆桶接雨（叠层）
	GameFlow.Screen.HANDS: "res://ui/game/hands_screen.gd",     # HANDS-01：事件里动手摆的小板子（叠层）
	GameFlow.Screen.LINK: "res://ui/game/link_screen.gd",     # LINK-01：回营还是接着走（叠层）
	GameFlow.Screen.TROPHY: "res://ui/game/trophy_screen.gd",     # TROPHY-01：首领留下的大件，搬不搬（叠层）
	GameFlow.Screen.BOSS_LEAVE: "res://ui/game/boss_leave_screen.gd",     # BOSS-STAY-01：打赢首领，撤离还是暂不撤离（叠层）
	GameFlow.Screen.MOVING: "res://ui/game/moving_screen.gd",     # AREA-02：板车（叠层）
	GameFlow.Screen.SIDE_PICK: "res://ui/game/side_pick_screen.gd",     # AREA-EVEN-01：离开前挑一件（叠层）
	GameFlow.Screen.TENDER: "res://ui/game/tender_screen.gd",     # HUNTER-04：收拾的人的板车（叠层）
	GameFlow.Screen.WELL: "res://ui/game/well_screen.gd",     # AREA-03：井（叠层）
	GameFlow.Screen.BEES: "res://ui/game/bee_screen.gd",     # AREA-04：蜂箱（叠层）
}
## 196：`scene = rest_camp` 的事件（休息点）演成夜晚营地
const CAMP_SCRIPT := "res://ui/game/rest_camp_screen.gd"
const LAUNCHER := "res://ui/launcher.tscn"
## 157：换屏淡入 —— 叠层、底屏各多久（设置里 [member GameSettings.ui_fades] 能关）
const OVERLAY_FADE := 0.15
## 作者 2026-10-13（点开节点后地图的悬浮窗浮在打开的界面上面）：层高跟着屏走 —— 叠层整屏比底屏高这么多，
## 屏里的悬浮窗（[HoverTip] 60）、拖拽残影（50）都是相对自己那一屏的；地上画在最上面那一屏 + [constant GROUND_Z] 。
## 于是地图的悬浮窗高于地图和地上、低于叠层；叠层里的悬浮窗高于叠层本身
const OVERLAY_Z := 100
## 劈心盖在一切之上（告示、地上都在它下面）
const HEART_BREAK_Z := 300
const GROUND_Z := 40
const BASE_FADE := 0.2
## 157：测试与截图工具关掉淡入（几百个屏幕用例的时序不变、截图不截到半透明）；正式游戏看设置
static var fades_allowed := true
## 203：后台预读（[method preload_scripts]、[method warm_backdrop]）。测试与截图工具关掉：用例里不留后台线程
static var preloads_allowed := true

## 存档路径。测试在加进树之前改它，别碰玩家真正的存档
var save_path: String = RunSave.DEFAULT_PATH
var meta_path: String = MetaSave.DEFAULT_PATH
var settings_path: String = GameSettings.DEFAULT_PATH

var flow: GameFlow = null
var _font: Font
var _base: GameScreen = null
var _overlay: GameScreen = null
## 084：最小化的叠层（作者定：收起不是关掉，是藏起来 —— 揭示进度、日志、拖到一半的状态都留着，「回到这个点」原样放回）
var _minimized: GameScreen = null
## 220 E：从词条小窗「百科 >」开的那本百科（盖在整个屏栈和地上之上；关了回原处，底下哪一屏都不动）
var _codex: GameScreen = null
## 472：开着的本局回放簿（没开 null）
var _replays: ReplayBookScreen = null
const CODEX_Z := 200
## 226 批一：告示层盖在所有屏、地上之上，百科之下
const NOTICE_Z := 150
## 128：地上 —— 一个节点一层，导演持有唯一一份，盖在整个屏栈上面（只有道具本身接鼠标，各屏的面板登记了地方、东西会让开）
var ground: GroundLayer = null
## 226 批一：全游戏的告示层（[method GameScreen.say] / [method GameScreen.warn] 都写到这里）
var notices: NoticeLayer = null
## 地上在这些屏里画（一局里、在某个点上的界面）；战前（作者 12-25：不显示地上有什么）、战斗回放、结算、局外都不画
const GROUND_SCREENS := [
	GameFlow.Screen.MAP, GameFlow.Screen.LOOT, GameFlow.Screen.SEARCH, GameFlow.Screen.EVENT,
	GameFlow.Screen.SAFE, GameFlow.Screen.ALTAR, GameFlow.Screen.FORGE,
	GameFlow.Screen.RANSOM, GameFlow.Screen.FIRE, GameFlow.Screen.CART, GameFlow.Screen.SPOT, GameFlow.Screen.TENDER, GameFlow.Screen.LINK, GameFlow.Screen.HANDS, GameFlow.Screen.LINE, GameFlow.Screen.BUCKETS, GameFlow.Screen.TROPHY, GameFlow.Screen.SIDE_PICK,
]


func _ready() -> void:
	_font = UiPalette.cjk_font()
	var trial := MapPlaytest.take()     # 476：从地图制作器试玩 —— 用试玩自己的存档，每次从新档开始
	if trial != "":
		save_path = MapPlaytest.RUN_PATH
		meta_path = MapPlaytest.META_PATH
		RunSave.remove(save_path)
		MetaSave.remove(meta_path)
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var rules := GameFlow.load_meta_rules()
	var techs := SliceBase.techs(GameFlow.load_techs(), SliceProfile.current())     # 120：读档先按科技算仓库容量，再装仓库；统一教程 D2：切片只开清单里的几项
	var meta := MetaSave.read(items, meta_path, rules, techs)
	if meta == null:
		meta = GameFlow.new_meta(rules)
	if trial != "":
		meta.event_seen = MapPlaytest.seen     # 同一份字典：选过哪一项，回试用台再进还记得
	flow = GameFlow.new(items, enemies, sets, meta)
	flow.meta_rules = rules
	flow.buff_defs = RunBuffs.load_all()
	flow.event_defs = EventPlacer.load_all()
	flow.profile = SliceProfile.current()     # 313：试玩切片只列切片章节，存档、设置、校准记录都另放
	flow.chapters = GameFlow.load_chapters(flow.profile)
	flow.loadouts = GameFlow.load_loadouts()
	flow.characters = GameFlow.load_characters()
	flow.difficulties = GameFlow.load_difficulties()
	flow.hunter_defs = HunterSystem.load_all()
	flow.faith_defs = FaithDef.load_all()
	flow.recipes = RecipeDef.load_all()
	flow.smith_recipes = SliceBase.recipes(SmithRecipeDef.load_all(), flow.profile)     # 251；统一教程 D2：切片只列清单里的配方
	flow.achievement_defs = GameFlow.load_achievements()     # 091
	flow.tech_defs = techs     # 110
	flow.help_pages = GameFlow.load_help_pages()     # 114：百科
	# 校准记录（073）：正式游戏每走一步记一份玩家配置到 user://calibration/，木桩工具吃它
	flow.recorder = CalibrationRecorder.new() if flow.profile == &"" else CalibrationRecorder.new(SliceProfile.CALIBRATION + "/snapshots.jsonl", SliceProfile.CALIBRATION + "/runs.jsonl")
	if trial != "":
		flow.recorder = CalibrationRecorder.new(MapPlaytest.LOG_DIR + "/snapshots.jsonl", MapPlaytest.LOG_DIR + "/runs.jsonl")
	flow.save_path = save_path
	flow.meta_path = meta_path
	flow.settings_path = SliceProfile.settings_path(flow.profile, settings_path)
	if flow.settings_path != settings_path:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(flow.settings_path.get_base_dir()))
	flow.settings = GameSettings.load_from(flow.settings_path)
	UiText.apply(flow.settings)
	AudioHub.apply(flow.settings)     # 204：音效 / 音乐音量
	UiPalette.apply(flow.settings)     # 091：背景底色
	InputKeys.apply(flow.settings)     # 154 补充一：改过的键盖到默认上
	UiTheme.install()     # 121：界面主题挂在窗口上
	KeyWalk.install(get_tree())
	TipAnchor.install(get_tree())     # 悬停小提示 B（10-31）：小牌摆到被悬停那块正上方
	UiCursor.apply(flow.settings.cursor_skin)     # 157：美术给的光标（设置里选的那套材质；没图用系统的）
	if WindowSetup.apply(flow.settings, get_window()):     # 172：窗口模式与分辨率；第一次启动按屏幕挑了档就存下
		flow.save_settings()
	ground = GroundLayer.new()
	ground.fills_screen = true
	ground.label_font = _font
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ground.visible = false
	add_child(ground)
	GroundLayer.set_current(ground)
	notices = NoticeLayer.new()
	notices.z_index = NOTICE_Z
	notices.motion = UiMotion.enabled(flow.settings)
	add_child(notices)
	NoticeLayer.set_current(notices)
	ground.item_double_clicked.connect(_on_ground_double)     # 134
	ground.actions_for = ground_actions     # 230
	HoverTip.codex_page = func(name_: String) -> String: return flow.encyclopedia().page_for(name_)     # 220 E
	HoverTip.open_codex = open_codex
	UseRows.source = flow.item_uses     # USE-01
	ReplayBookScreen.opener = open_replays     # 472：战斗屏的「回放」键、顶端栏入口
	# 089：存档位 —— 用默认路径（正式游戏）时按位存：老的单文件存档先搬进第 1 位，再切到设置里记的那一位。
	# 测试 / 演示改了路径的走单文件模式
	if save_path == RunSave.DEFAULT_PATH and meta_path == MetaSave.DEFAULT_PATH:
		flow.slots = SaveSlots.new(SliceProfile.slots_root(flow.profile))
		if flow.profile == &"":
			flow.slots.migrate_legacy()     # 老的单文件存档只搬进正式版
		flow.use_slot(flow.settings.save_slot)
	# 没有角色定义时的兜底基线（角色路上基线来自 CharacterDef，067）
	flow.player_baseline = CombatantBaseline.with_hp(60.0)
	flow.screen_changed.connect(_on_screen_changed)
	ItemTooltip.recipe_probe = flow.knows_recipe     # 305：悬浮窗只列玩家知道的配方
	ItemTooltip.item_probe = flow.has_met
	ItemTooltip.hand_probe = _tooltip_hand_over     # 委托道具交给谁；营地里也要
	flow.run_changed.connect(_on_run_changed)     # 101 第 5 刀：只属于一局的 UI 接线（信仰探针）
	ItemTooltip.new_place_probe = _tooltip_new_place     # PAGES-02：挎包变好后悬浮窗跟着写；营地里也要
	flow.derive_techs()     # 110 / 120：新档也按进度表推算科技派生值
	flow.check_achievements()     # 091：读档后补算（老存档、新加的成就）
	flow.apply_item_locks()
	flow.to_main_menu()
	warm_up()
	if trial != "":
		_begin_trial(trial)


## 476：试玩制作器手上的那张图。规则、敌人、事件借 [param chapter_id] 那一章，教程当作已通，带一套标准行装
func _begin_trial(chapter_id: String) -> void:
	if not MapPlaytest.spec.is_empty():
		var why := NodeTrial.enter(flow, MapPlaytest.spec)     # 477：试用台挑的一个环节
		if why != "":
			push_error("试用开不了：%s" % why)
		return
	var chapter := ContentPaths.load_asset("chapters", chapter_id) as ChapterDef
	if chapter == null:
		return
	chapter = chapter.on_fixed_map(MapPlaytest.MAP_PATH)
	flow.skip_prologue()
	var kit: LoadoutDef = null
	for l in flow.loadouts:
		if l.id == &"standard":
			kit = l
	var who := flow.characters_for(chapter)
	if flow.begin(chapter, kit, randi_range(1, 1_000_000), [] as Array[int], who[0] if not who.is_empty() else null) == null:
		push_error("试玩开不了局：%s" % chapter_id)


#region 启动预热（236 第七项）
## 作者本机：头一两次走到【迎战】卡几秒，之后都顺 —— 那是第一次要付的冷启动账：系统字体第一次建（Windows 读整份系统中文字体）
## 并把字形画进缓存、战旗裁切着色器第一次编译、斗技场底图第一次解码。这几样挪到主菜单亮起来的那几帧里付掉，一帧一类
const WARM_TEXT := "永战撤 Pack 0123"
const WARM_SIZES := [16, 22, 24]
## 预热用的那一小块（垫在所有屏下面，被盖住；画完字、编完着色器就放掉）
var _warm: Control = null


func warm_up() -> void:
	for step in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		_warm_step(step)
	if preloads_allowed:
		preload_scripts()


## 一口气做完（测试看，不等帧）
func warm_now() -> void:
	for step in 3:
		_warm_step(step)


func _warm_step(step: int) -> void:
	match step:
		0:
			var fonts: Array[Font] = [UiPalette.cjk_font(), UiPalette.cjk_font_bold(), UiPalette.title_font(), UiPalette.display_font(),
				UiPalette.numeral_font(), UiPalette.system_font(), UiPalette.system_font(true)]
			for f in fonts:
				f.get_string_size(WARM_TEXT)     # 字体文件这一刻读进来（系统字体是缺字时的后备，也要直接摸一下）
			var w := Control.new()
			w.name = "Warm"
			w.size = Vector2(2, 2)
			w.mouse_filter = Control.MOUSE_FILTER_IGNORE
			w.modulate.a = 0.01     # 看不见（主菜单淡入的那几帧也透不出来），但照样画
			w.draw.connect(func() -> void:     # 画一遍：字形这一刻画进缓存
				for f in fonts:
					for px in WARM_SIZES:
						w.draw_string(f, Vector2(0, px), WARM_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, px))
			if _warm != null:
				_warm.queue_free()
			_warm = w
			add_child(_warm)
			move_child(_warm, 0)
		1:
			if _warm != null:
				UiMotion.warm(_warm)     # 下一次画它时编译
		2:
			UiTheme.art_cached(UiTheme.ART_BATTLE_BG)     # 进战斗屏时 load() 拿到同一份；打完由战斗屏放掉
			if _warm != null:
				_warm.queue_free()
				_warm = null
#endregion


#region 后台预读（确认处 203，作者选 A）
## 测速分段（v10.59）：开新局停的 1.4 秒里一秒是地图屏、状态板、事件屏的脚本头一次编译，三四百毫秒是读地图底图；
## 结算回基地停的 0.8 秒里六七百毫秒是基地屏的脚本。主菜单亮起来之后在后台线程把各屏的脚本挨个编译掉，
## 知道下一张图是哪张时把它的底图也在后台读起来 —— 都不占画面这条线程。
## 玩家点得比后台快也没事：`load()` 遇到正读着的那一份就等它读完，没排到的自己读，和以前一样
var _preload_queue: PackedStringArray = []
## 正在后台读的那一份（一次一份：编译脚本本来就排队，多开线程不会更快）；空 = 没有
var _preloading := ""
## 读好的留在手里（没人拿着的脚本会被放掉，下次又得重编）
var _preloaded: Array[Resource] = []


## 要预读的脚本：先是开新局、继续那一下要的（地图屏、顶栏和状态板的各件、布局、事件屏、基地屏），再是其余各屏
static func preload_paths() -> PackedStringArray:
	var first := [SCREEN_SCRIPTS[GameFlow.Screen.MAP]] + HudWidgets.KINDS.values() + MapLayout.LAYOUTS.values() \
		+ [SCREEN_SCRIPTS[GameFlow.Screen.EVENT], SCREEN_SCRIPTS[GameFlow.Screen.META]]
	var out: PackedStringArray = []
	for p in first + SCREEN_SCRIPTS.values() + [CAMP_SCRIPT]:
		if not out.has(String(p)):
			out.append(String(p))
	return out


## 开始后台预读各屏的脚本（[method warm_up] 做完那几帧后调；[method _process] 每帧看一眼、读完一份起下一份）
func preload_scripts() -> void:
	_preload_queue = preload_paths()


## 后台预读还没做完（脚本，或 [method warm_backdrop] 起的底图）。测速工具等它变假再点
func preloading() -> bool:
	return _preloading != "" or not _preload_queue.is_empty() or MapSkin.warming()


func _preload_step() -> void:
	if _preloading != "":
		if ResourceLoader.load_threaded_get_status(_preloading) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		_preloaded.append(ResourceLoader.load_threaded_get(_preloading))
		_preloading = ""
	if not _preload_queue.is_empty():
		var path := _preload_queue[0]
		_preload_queue.remove_at(0)
		if ResourceLoader.load_threaded_request(path) == OK:
			_preloading = path


## 「选定了地图」：把 [param chapter] 的底图在后台读起来（[method MapSkin.warm]）；null = 不知道下一张，先前读着没用上的放掉。
## 主菜单（新玩家点「新的游戏」直接进第一张教程图）、基地（教程没通完时出战的那一张）由导演调，开局屏挑章节时由开局屏调
static func warm_backdrop(chapter: ChapterDef) -> void:
	if preloads_allowed:
		MapSkin.warm(chapter.map_skin if chapter != null else &"")
#endregion


## 236 第二项：关窗前等战斗日志写完（写盘在工作线程上，最后一场别只写一半）；quit() 的路子在 [method _exit_tree] 里等
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		BattleTraceWriter.flush()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_MOUSE_EXIT:
		UiCursor.press(false)     # 271：按着拖出窗 / 切走了，回来别还是按下那帧


## 271：鼠标任一键按下 / 松开 → 光标换「手指下压」那帧（这里比控件先看到，被按钮吃掉的也看得到；不吃事件）
func _input(event: InputEvent) -> void:
	var top := _overlay if _overlay != null else _base
	if event is InputEventKey and top != null and is_instance_valid(top.map_notice) and top.map_notice.is_visible_in_tree():
		if event.is_action_pressed(InputKeys.CONFIRM):
			top.map_notice.keys[0].pressed.emit()
		get_viewport().set_input_as_handled()
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		UiCursor.press(Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) or mb.pressed)
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_left_on = get_viewport().gui_get_hovered_control() if is_inside_tree() else null     # 409 第 1 条：记下这一下按在谁身上
	elif mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if right_cancel_press() and is_inside_tree():
			get_viewport().set_input_as_handled()


## 409 第 1 条：左键按下时鼠标下的控件（右键取消按钮时从它往上找按钮）
var _left_on: Control = null


## 409 第 1 条：左键按着一颗按钮还没松时右键 = 这一下不算。返回作没作废（测试直接调）
func right_cancel_press() -> bool:
	if not is_instance_valid(_left_on):
		_left_on = null
		return false
	var b := RightCancel.button_of(_left_on)
	_left_on = null
	return RightCancel.cancel_press(b)


## 现在显示的底屏 / 叠层（测试看）
func base() -> GameScreen:
	return _base


func overlay() -> GameScreen:
	return _overlay


## 096：道具悬浮窗按局里的信仰状态给信仰加成上色（生效白 / 没生效灰）；回了主菜单（`null`）摘掉探针。
##
## 101 第 5 刀：接线在这边 —— [GameFlow] 只发 [signal GameFlow.run_changed] 并提供 [method GameFlow.faith_status]，不认识 ui
func _on_run_changed(state: RunState) -> void:
	HeartBreak.owed = 0
	if is_instance_valid(_heart_break):     # 换局 / 回主菜单：还在演的劈心一起摘掉（落点体力条也要没了）
		_heart_break.skip()
	_heart_break = null
	if state != null and not state.vitality.changed.is_connected(_on_vitality_changed):
		state.vitality.changed.connect(_on_vitality_changed)
	ItemTooltip.faith_probe = Callable() if state == null else flow.faith_status
	ItemTooltip.player_spec_probe = Callable() if state == null else _tooltip_player_spec
	ItemTooltip.frame_probe = Callable() if state == null else state.haul_frame
	ItemTooltip.back_probe = Callable() if state == null else state.return_backs_left
	var stars := StarHint.watching(state) if state != null else null     # STAR-READ-01
	if state != null and not state.board.changed.is_connected(_on_star_board_changed):
		state.board.changed.connect(_on_star_board_changed)
	InventoryView.star_probe = Callable() if state == null else func() -> StarHint: return stars
	ItemTooltip.star_probe = Callable() if state == null else func() -> GridInventory: return state.board if StarHint.learned(state) else null
	ItemTooltip.star_page_probe = Callable() if state == null else _tooltip_star_page.bind(state)
	ItemTooltip.boots_probe = Callable() if state == null else func(inst: ItemInstance) -> Dictionary: return BootsRun.left(state, inst)     # GLOVE-01
	ItemTooltip.weight_probe = Callable() if state == null else func() -> Array: return state.buff_context().weight_pct
	ItemTooltip.kit_probe = Callable() if state == null else func(inst: ItemInstance) -> String:
		var kits := KitModule.of(state)
		var field := FieldBagModule.of(state)
		var line := field.tip_line(inst) if field != null else ""
		var packs := PackBagModule.of(state)
		if line == "" and packs != null:
			line = packs.tip_line(inst)
		if GardenerSeeds.is_seed(inst):     # GARDENER-02
			line = GardenerSeeds.tip_line(state, inst)
		if FungusBag.is_fungus(inst):     # GARDENER-04
			line = GardenerFungus.tip(state, inst)
		if line == "" and kits != null:
			line = kits.tip_line(inst)
		var trade := TradeKitModule.of(state)     # KIT-03
		if line == "" and trade != null:
			line = trade.tip_line(inst)
		if line == "":
			line = Night.lamp_line(state, inst)     # NIGHT-01
		var spec := SpecialtyModule.of(state)     # FACTION-01：借来的箱子里封着什么
		var more := spec.tip(inst) if spec != null else ""
		return "\n".join([line, more]).strip_edges() if more != "" else line
	ItemTooltip.hundred_probe = Callable() if state == null else func(inst: ItemInstance) -> String: return SkillHundredPerk.tip_line(state, inst)
	ItemTooltip.flesh_probe = Callable() if state == null else _tooltip_flesh     # 408：绑在本节点上，节点没了探针就失效（lambda 会留着已释放的引用）


## 背包动过，地上和打开的箱子里哪几件补得上也跟着变
func _on_star_board_changed() -> void:
	if GroundLayer.current() != null:
		GroundLayer.current().queue_redraw()
	get_tree().call_group(InventoryView.GROUP, "queue_redraw")


func _tooltip_star_page(run: RunState) -> Array:
	if not StarHint.learned(run):
		return []
	var page := StarHint.page(run)
	page[0] = (page[0] as Array).map(func(hit: Dictionary) -> Dictionary:
		var id := String(hit["id"])
		var god := StarGods.has(run) and StarGods.ORDERS.has(id)
		return {"id": id, "name": StarGods.god_name(run, id) if god else StarLines.name_of(id), "text": "" if god else StarLines.describe(id, hit["extra"])})
	return page


func _tooltip_hand_over(inst: ItemInstance) -> Array:
	return HandOver.rows(inst, flow)


func _tooltip_new_place(def: ItemDef) -> int:
	return LogPages.every_of(def, flow.meta) if flow != null else def.bag_new_place_every


func _tooltip_flesh(inst: ItemInstance) -> Dictionary:
	return BruteRagePerk.tip_row(flow.run, inst, flow.sell_ratio()) if flow != null and flow.run != null else {}


func _tooltip_player_spec(board: GridInventory) -> CombatantSpec:
	return flow.run.compile_player() if flow.run != null and flow.run.board == board else null


## 作者 11-28：走进一个点，先看棋子走过去、落地了再开那个点的界面 —— 等着开的那一屏 [screen, payload]；空 = 没在等
## 作者 11-30：顺序是 移动动画播完（以棋子真落到点上为准，不按固定时长）→ 欠着的升级选牌 → 这个点的界面
var _held_screen: Array = []
var _held_token := 0


func _on_screen_changed(screen: int, payload: Dictionary) -> void:
	_held_screen = []
	_held_token += 1
	if screen == GameFlow.Screen.EVENT and QuickSteps.pass_brief(flow, payload):
		return     # CLICKS-01：只有【离开】可选的那两屏，说一句就过
	if GameFlow.is_overlay(screen) and _overlay == null and _base != null and _base.has_method("arrival_busy") and bool(_base.call("arrival_busy")):
		_hold_screen(screen, payload)
		return
	_show_screen(screen, payload)


func _hold_screen(screen: int, payload: Dictionary) -> void:
	_held_screen = [screen, payload]
	var sig: Signal = _base.call("hop_signal")
	if not sig.is_null() and not sig.is_connected(_try_release):
		sig.connect(_try_release, CONNECT_ONE_SHOT)     # 落地那一帧先看一眼（还在弹落地 / 要选牌就接着等，[method _process] 每帧再看）


## 等着开的那一屏：底屏不忙了（棋子落定、选牌选完或收起）就开。返回开没开
func _try_release() -> bool:
	if _held_screen.is_empty():
		return false
	if is_instance_valid(_base) and _base.has_method("arrival_busy") and bool(_base.call("arrival_busy")):
		return false
	var held := _held_screen
	_held_screen = []
	_show_screen(int(held[0]), held[1])
	return true


func _process(_delta: float) -> void:
	if not _held_screen.is_empty():
		_try_release()
	if _preloading != "" or not _preload_queue.is_empty():
		_preload_step()


## 走进点时等着开的那一屏（测试看）
func held_screen() -> Array:
	return _held_screen


const MAP_MUSIC: Array[StringName] = [
	&"free_mode", &"clockwork_hourglass", &"thunder_ridge", &"sunken_mine",
	&"frozen_ford", &"tangled_wood", &"stranded_hulk",
]


static func exploration_music(cd: CountdownModule, chapter: ChapterDef = null) -> StringName:
	if cd != null and not cd.paused and cd.has_countdown() and cd.left() <= 5:
		return &"urgent"
	if chapter != null and chapter.id in MAP_MUSIC:
		return chapter.id
	return &"road"


static func screen_music(screen: int, run: RunState, payload: Dictionary) -> StringName:
	match screen:
		GameFlow.Screen.MAIN_MENU, GameFlow.Screen.SLOTS, GameFlow.Screen.SETTINGS:
			return &"menu"
		GameFlow.Screen.META, GameFlow.Screen.SETUP, GameFlow.Screen.RESULT:
			return &"camp"
		GameFlow.Screen.BATTLE:
			var node := payload.get("node") as MapNode
			return &"boss" if node != null and node.type == &"core" else &"battle"
		GameFlow.Screen.ENCYCLOPEDIA:
			return &"camp" if run == null else exploration_music(CountdownModule.of(run), run.chapter)
	return exploration_music(CountdownModule.of(run), run.chapter if run != null else null)


func _show_screen(screen: int, payload: Dictionary) -> void:
	AudioHub.music(screen_music(screen, flow.run, payload))
	if screen != GameFlow.Screen.BATTLE:
		HudHost.release_in(get_tree(), false)     # 231 补充二：离开战斗屏还按着的（秒杀直接回地图之类）兜底放开
	# 128：先把地接到这一局的 storage 上（各屏开面板时要找它），换完屏再决定画不画、挪到最上面
	ground.stash = flow.run.storage if flow.run != null else null
	_switch_screen(screen, payload)
	if screen == GameFlow.Screen.MAIN_MENU or screen == GameFlow.Screen.META:     # 203：下一张图定得下来就先读它的底图
		var known := screen == GameFlow.Screen.META or not flow.profile_exists()
		warm_backdrop(flow.new_run_target() if known else null)
	if notices != null:
		notices.motion = UiMotion.enabled(flow.settings)     # 设置里关了动效：告示直接开合
		move_child(notices, -1)     # 新屏加在后面：告示层挪回去（画的先后按 z，地上随后照旧挪到最后）
	_sync_ground()
	_maybe_break_hearts()


## 作者 11-12：打输 / 逃跑失败扣的体力记下来，回到地图时放劈心（[HeartBreak]）；动效关着就不记（直接变黑）
func _on_vitality_changed(_current: int, _maximum: int, delta: int, reason: StringName) -> void:
	if delta < 0 and HeartBreak.REASONS.has(reason) and UiMotion.enabled(flow.settings):
		HeartBreak.owed += -delta


## 欠着劈心、又回到了地图（上面没有叠层）：放。一局结束了（战败、撤离）就不放了
var _heart_break: HeartBreak = null


func _maybe_break_hearts() -> void:
	if HeartBreak.owed <= 0 or is_instance_valid(_heart_break):
		return
	if flow.run == null or flow.run.is_over():
		HeartBreak.owed = 0
		return
	if _overlay != null or _base == null or _base.screen != GameFlow.Screen.MAP:
		return
	var vitality: Control = null
	for host in HudHost.hosts_in(get_tree()):
		vitality = host.widgets.get(&"vitality", null)
		if vitality != null:
			break
	if vitality == null or not vitality.is_visible_in_tree():
		HeartBreak.owed = 0
		return
	_heart_break = HeartBreak.play_on(self, vitality)
	if _heart_break != null:
		_heart_break.z_index = HEART_BREAK_Z


## 128：地上画不画（最上面那一屏是一局里某个点上的界面才画），并保持在屏栈之上
func _sync_ground() -> void:
	var top := _overlay if _overlay != null else _base
	ground.visible = flow.run != null and top != null and GROUND_SCREENS.has(top.screen)
	move_child(ground, -1)
	ground.z_index = (top.z_index if top != null else 0) + GROUND_Z
	if _overlay != null and _base != null:
		for tip in _base.find_children("*", "HoverTip", true, false):
			(tip as HoverTip).hide_tip()     # 底屏被盖住了：它的悬浮窗收起来


## 134（作者定）：地上的一件被双击了。有面板接地上（容器屏、战前、开着的背包浮窗……）就是它的事；
## 没有就转给最上面那一屏：地图 / 事件屏「进包 + 打开背包」（放不下只开背包），没有背包按钮的屏不接
func _on_ground_double(_view: ContainerView, uid: int) -> void:
	if ground.top_drag() != null:
		return
	if FirstWindow.showing():
		FirstWindow.shut()
		get_viewport().set_input_as_handled()
		return
	var top := _overlay if _overlay != null else _base
	if top != null:
		top.ground_double_clicked(uid)


## 230：地上一件的按钮 —— 放进背包（和双击同一条路：最上面那块面板或那一屏接）→ 锁定
func ground_actions(uid: int) -> Array:
	var inst := ground.stash.get_item(uid) if ground.stash != null else null
	if inst == null:
		return []
	var out := [ItemActions.make(&"to_pack", UiText.t("act.to_pack"), func(): ground.item_double_clicked.emit(ground, uid))]
	var loose := ground.stash.items().filter(func(i: ItemInstance) -> bool: return not i.def.is_bag).size()
	if loose > 1 and flow.run != null and flow.run.storage == ground.stash:     # 277 第 6 条：地上不止一件时多一颗「全部拾取」
		out.append(ItemActions.make(&"take_all", UiText.t("act.take_all") % loose, func(): pick_up_all(uid)))
	out.append(ItemActions.lock(inst, ground.stash))
	return out


## 277 第 6 条：地上的道具按值从高到低能进棋盘的都进；点的那件没进去就照双击那条路走（提示放不下、地图上打开背包）
func pick_up_all(uid: int) -> int:
	if flow.run == null:
		return 0
	var moved := InventoryService.pick_up_all(flow.run.storage, flow.run.board)
	if flow.run.storage.has_item(uid):
		ground.item_double_clicked.emit(ground, uid)
	return moved


func _exit_tree() -> void:
	AudioHub.music(&"", 0.25)
	KeyWalk.drop_join()     # 下面等后台读完时，延后的那一步会跑起来
	_preload_queue.clear()     # 203：后台正读着的那一份等它读完再走（留到引擎收尾的任务和 236 的写盘任务一样会出事）
	if _preloading != "":
		ResourceLoader.load_threaded_get(_preloading)
		_preloading = ""
	MapSkin.drop_warm()
	BattleTraceWriter.flush()     # 236 补：退出（主菜单「退出」走 quit()，不发关窗通知）前收掉工作线程上的任务，没等过的任务留到引擎收尾才放会崩
	if flow != null and flow.run != null:
		flow.run.dispose()     # 一局还开着就退出（关窗、局内暂停菜单退出）：这一局不解环就一直留到引擎收尾，进程在那里崩（退出码 134）
	if flow != null and ItemTooltip.recipe_probe == Callable(flow, &"knows_recipe"):     # 305：别的导演接上的不摘
		ItemTooltip.recipe_probe = Callable()
		ItemTooltip.item_probe = Callable()
	if GroundLayer.current() == ground:
		GroundLayer.set_current(null)
	if NoticeLayer.current() == notices:
		NoticeLayer.set_current(null)
	if ReplayBookScreen.opener == Callable(self, &"open_replays"):
		ReplayBookScreen.opener = Callable()
	if HoverTip.open_codex == open_codex:
		HoverTip.codex_page = Callable()
		HoverTip.open_codex = Callable()
		UseRows.source = Callable()


## 220 E：开百科翻到 [param page]（词条小窗底部那一行）。局内局外一个样：一层盖在最上面，「返回」/ Esc 关掉回原处 ——
## 不走暂停菜单（战斗回放、叠层里没有暂停菜单）也不换屏（开局屏、基地换走就丢了正在挑的东西）
func open_codex(page: String) -> void:
	close_codex()
	_codex = _make(GameFlow.Screen.ENCYCLOPEDIA)
	_codex.set("back", close_codex)
	_codex.z_index = CODEX_Z
	add_child(_codex)
	_codex.open({"page": page})
	ModalFocus.open(_codex, false)


func close_codex() -> void:
	if _codex != null:
		_codex.queue_free()
		_codex = null


## 472：本局回放簿（同百科：一层盖在最上面，叉 / Esc 关）；[param path] = 选中哪一场（空 = 最近一场）
func open_replays(path: String = "", dir: String = "") -> void:
	close_replays()
	_replays = ReplayBookScreen.new()
	_replays.screen = -1
	_replays.flow = flow
	_replays.font = _font
	_replays.back = close_replays
	_replays.z_index = CODEX_Z - 1     # 词条小窗里点开的百科压在它上面
	add_child(_replays)
	_replays.open({"path": path, "dir": dir})
	ModalFocus.open(_replays, false)


func close_replays() -> void:
	if _replays != null:
		_replays.queue_free()
		_replays = null


func replays() -> ReplayBookScreen:
	return _replays


## 开着的那本（测试看）
func codex() -> GameScreen:
	return _codex


func _switch_screen(screen: int, payload: Dictionary) -> void:
	if GameFlow.is_overlay(screen):
		_ensure_map_base()
		# 231：战前 → 战斗是一镜到底 —— 战前屏先不撤，垫在底下由战斗屏演完过场再放掉
		var prev: GameScreen = _overlay if _intro_pair(screen) else null
		if prev != null:
			_overlay = null
		var turn := _page_turn_snapshot(screen, payload)     # 433（作者 12-09）：事件换事件 = 翻页
		_drop_overlay(true)     # 204：叠层换叠层只响「开」
		AudioHub.play(&"ui.open")
		if bool(payload.get("restore", false)) and _minimized != null and _minimized.screen == screen:
			# 084：恢复最小化的那一屏，不重造
			_overlay = _minimized
			_minimized = null
			_overlay.visible = true
			_overlay.process_mode = Node.PROCESS_MODE_INHERIT
			_sync_base()
			return
		_drop_minimized()
		_overlay = _make(screen, payload)
		_overlay.z_index = OVERLAY_Z
		add_child(_overlay)
		_overlay.open(payload)
		_overlay.hint_first()     # HINT-01
		var tw: Tween = null
		if prev != null:
			_overlay.call("intro_from", prev)
		elif bool(turn.get("quick", false)):
			pass     # SEEN-01：见过的，直接就是新的一页
		elif not turn.is_empty() and _overlay.has_method("book_rect"):
			_turn_page(turn)
		else:
			tw = _fade_in(_overlay, OVERLAY_FADE)     # 157：撤叠层直接撤，不等
		if tw != null:
			tw.finished.connect(_sync_base)     # 236 第三项：淡入完了才藏底屏（淡入时还透着地图）
		_sync_base()
		return
	if bool(payload.get("minimized", false)) and _overlay != null:
		# 084：收起 = 最小化：藏起来、停掉它的计时（揭示动画不在背后偷跑），流程与会话都还在
		_drop_minimized()
		_minimized = _overlay
		_overlay = null
		AudioHub.play(&"ui.close")
		_minimized.visible = false
		_minimized.process_mode = Node.PROCESS_MODE_DISABLED
		_sync_base()
	else:
		_drop_overlay()
		_drop_minimized()     # 换了屏（走了一步、结算……）：藏着的那一屏也过期了
	if _base != null and _base.screen == screen and not bool(payload.get("rebuild", false)):
		_base.refresh()
		return
	if _base != null:     # QA-Action-Ledger ten-write：payload 带 rebuild = 这一局整个换过（写档没成功退回），同一屏也得重造
		_base.queue_free()
		_base = null
	_base = _make(screen, payload)
	add_child(_base)
	_base.open(payload)
	if not payload.has("reveal"):
		_fade_in(_base, BASE_FADE)     # 180：入局转场自己从第三页接过来，不再叠一层淡入
	if _base.has_signal("dev_tools_requested"):
		_base.connect("dev_tools_requested", _to_launcher)


## 作者 10-20：一局里的叠层底下得是地图。读档回来直接落在点上（搜索、事件……）时，底屏还是主菜单 / 读取存档屏 ——
## 先把底屏换成地图，再叠上去（不淡入：叠层自己会淡入）。
## 只换这两种读档入口的底屏：开局屏上也会叠事件（军团的交代），那时 flow.run 可能还是上一局，不能把开局屏换掉（测试报告 10-21 第 1 条）
const _READ_ENTRY_SCREENS := [GameFlow.Screen.MAIN_MENU, GameFlow.Screen.SLOTS]


func _ensure_map_base() -> void:
	if flow.run == null or _base == null or not _READ_ENTRY_SCREENS.has(_base.screen):
		return
	if _base != null:
		_base.queue_free()
		_base = null
	_base = _make(GameFlow.Screen.MAP, {})
	add_child(_base)
	_base.open({})


## 231：这一次换屏走不走开战过场（战前 → 战斗、动效开着）
func _intro_pair(screen: int) -> bool:
	return screen == GameFlow.Screen.BATTLE and _overlay != null and _overlay.screen == GameFlow.Screen.PREBATTLE \
		and UiMotion.enabled(flow.settings)


## 433（作者 12-09）：事件书翻到下一页 —— 旧的一页是事件书、新的一页也是事件、动效开着：换屏前先截下最后一帧与书的位置。
## 不翻（别的屏、营地、恢复最小化、截不到图）返回空
func _page_turn_snapshot(screen: int, payload: Dictionary) -> Dictionary:
	if screen != GameFlow.Screen.EVENT or _overlay == null or _overlay.screen != GameFlow.Screen.EVENT \
			or not _overlay.has_method("book_rect") or bool(payload.get("restore", false)) \
			or not UiMotion.enabled(flow.settings):
		return {}
	var def := payload.get("def") as EventDef
	var result := def == null     # 结果页跟着刚选完的那则走
	if result:
		def = _overlay.get("_def") as EventDef
	if def != null and SeenEvents.quick(flow.meta, def.id, flow.settings.seen_slow, result):
		return {"quick": true}
	if DisplayServer.get_name() == "headless":
		return {}
	var book: Rect2 = _overlay.call("book_rect")
	var img := get_viewport().get_texture().get_image() if book.has_area() else null
	if img == null or img.is_empty():
		return {}
	return {"img": img, "book": book, "spine": float(_overlay.call("book_spine"))}


## 433（作者 12-09）：新页已经开好（活的）；翻页层盖在它上面，正面贴旧页截图、背面从屏幕上取新左页（[PageTurn]）
func _turn_page(turn: Dictionary) -> void:
	var leaf := PageTurn.new()
	leaf.name = "PageTurn"
	leaf.z_index = OVERLAY_Z + 1
	add_child(leaf)
	leaf.start(turn["img"], turn["book"], turn["spine"])


## 157：新上来的一屏从透明淡到不透明（墨水扫过那种 shader 等美术方案）。关着就什么也不造；返回造的那个 Tween（测试看）
func _fade_in(s: Control, seconds: float) -> Tween:
	if not fades_allowed or flow.settings == null or not flow.settings.ui_fades:
		return null
	s.modulate.a = 0.0
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 1.0, seconds)
	return tw


## [param silent]：不响「关」（204：马上又要开一个叠层）
func _drop_overlay(silent: bool = false) -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null
		_sync_base()
		if not silent:
			AudioHub.play(&"ui.close")


## 236 第三项：盖死底屏的叠层（[method GameScreen.covers_base]）完全显出来之后，底屏藏起来、停掉 —— 地图每帧的重绘、
## 读数层、地上弹开解算都不跑；叠层撤掉 / 换掉 / 收起时恢复。透出底屏的叠层开着时告诉底屏一声（地图隔帧重绘）
func _sync_base() -> void:
	if _base == null:
		return
	var hide_ := _overlay != null and _overlay.covers_base() and _overlay.modulate.a >= 1.0
	if _base.visible == hide_:
		_base.visible = not hide_
		_base.process_mode = Node.PROCESS_MODE_DISABLED if hide_ else Node.PROCESS_MODE_INHERIT
	_base.set_overlaid(_overlay != null and not hide_)


func _drop_minimized() -> void:
	if _minimized != null:
		_minimized.queue_free()
		_minimized = null


## 084：现在藏着的那一屏（测试看）；没有就 null
func minimized() -> GameScreen:
	return _minimized


## 090（作者定）：Esc 是通用「返回」—— 叠层在上面就问叠层（搜索 / 商店 / 战利品收起回地图，事件屏关背包……），
## 没叠层问底屏（地图关对话框 / 背包；开局、基地、设置、读取存档回主菜单）。谁都不接就不管（拖拽层自己先吃掉拖着时的 Esc）
## 277 第 1 条：确认键给最上面那一屏的主按钮（[method GameScreen.confirm_key]）。走 shortcut 这一层：
## 比各屏的 `_unhandled_key_input` 早（地图的空格不会抢走叠层的确认），比聚焦的输入框晚（打字不受影响）；
## 按着鼠标（拖着东西）、百科开着时不接
func _shortcut_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or not key.is_action_pressed(InputKeys.CONFIRM):
		return
	if _codex != null or _replays != null or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	var top := _overlay if _overlay != null else _base
	if ModalFocus.top_in(top) != null or (top != null and ModalFocus.on_key(top)):
		return     # 弹着窗、键盘停在一颗键上：这一下归它们（清单 77、79、85）
	if top != null and top.visible and top.confirm_key(key.keycode == KEY_SPACE):
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.is_action_pressed(InputKeys.TOGGLE_FULLSCREEN):     # 172：F11（可改键）切窗口 / 全屏，记进设置
		toggle_fullscreen()
		get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_ESCAPE and escape():
		get_viewport().set_input_as_handled()


## 172：窗口 ↔ 全屏，当场套用并存盘；开着的设置屏跟着刷新
func toggle_fullscreen() -> void:
	WindowSetup.toggle_mode(flow.settings)
	WindowSetup.apply(flow.settings, get_window())
	flow.save_settings()
	get_tree().call_group(DISPLAY_GROUP, "refresh_display")     # 设置屏开着（独立一屏或嵌在暂停菜单里）就跟着刷新


## 172：开着的设置屏挂在这一组里（F11 切了模式要刷新它的「显示」一节）
const DISPLAY_GROUP := &"display_settings"


## 按一次 Esc 该做的事；返回有没有人接（测试直接调）
func escape() -> bool:
	if _codex != null:
		return _codex.escape()
	if _replays != null:
		return _replays.escape()
	if FirstWindow.showing():
		FirstWindow.shut()
		return true
	var over := NoticeModal.top_on(_overlay if _overlay != null else _base)
	if over != null:     # 清单 78、79：先关最上面那扇，页面不动
		over.call("close")
		return true
	var page := ModalFocus.top_in(_overlay if _overlay != null else _base)
	if page != null and page.has_meta(ModalFocus.ESC):     # 清单 83
		(page.get_meta(ModalFocus.ESC) as Callable).call()
		return true
	if _overlay != null:
		return _overlay.escape()
	return _base != null and _base.escape()


## 196：这一屏用哪个脚本 —— 事件屏看事件的 [member EventDef.scene]（营地歇完、两份用完的那一屏载荷带 `camp`）
static func script_for(screen: int, payload: Dictionary = {}) -> String:
	if screen == GameFlow.Screen.EVENT:
		var def = payload.get("def", payload.get("camp", null))
		if def is EventDef and (def as EventDef).scene == EventDef.SCENE_REST_CAMP:
			return CAMP_SCRIPT
	return String(SCREEN_SCRIPTS[screen])


func _make(screen: int, payload: Dictionary = {}) -> GameScreen:
	PerfMark.begin()
	var script := load(script_for(screen, payload)) as GDScript
	PerfMark.end(PerfMark.LOAD)
	var s: GameScreen = script.new()
	s.screen = screen
	s.flow = flow
	s.font = _font
	s.remake_requested.connect(_remake_base.bind(s), CONNECT_DEFERRED)
	return s


func _to_launcher() -> void:
	if get_tree().change_scene_to_file(LAUNCHER) != OK:
		push_error("GameDirector: 回不去启动选择器")


## 截图工具的钩子（tools/capture_scene.gd）：环境变量 `DEMO_SCREEN` 定把流程推到哪一屏。
## 101 第 6 刀：那段推流程的演示代码（200 行，造假难度、走到撤离点、把叠层看完）搬进了 `tools/demo_fill.gd` ——
## 它只在设了环境变量时才 `load`，所以正式游戏里一行都不跑，导演也不必带着它
func demo_fill() -> void:
	if OS.get_environment("DEMO_SCREEN") == "" or flow.chapters.is_empty():
		return
	var script: GDScript = load("res://tools/demo_fill.gd")
	if script == null:
		push_warning("GameDirector: 找不到 tools/demo_fill.gd")
		return
	script.new().fill(self, flow)


func _remake_base(payload: Dictionary, source: GameScreen) -> void:
	if not is_instance_valid(source) or _base != source or _overlay != null:
		return
	var screen_id := source.screen
	_base.queue_free()
	_base = _make(screen_id, payload)
	add_child(_base)
	_base.open(payload)
