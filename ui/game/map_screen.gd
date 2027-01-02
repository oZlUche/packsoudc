## 地图屏（M6）：一局的主屏。挑出生点 → 点相邻的点走一步 → 事件由 [GameFlow] 排成叠层一屏一屏来 → 撤离。
##
## 它是当年地图沙盒（M3-6 → M5，066 删了）的正式版：同一个 [MapView]，同一份 HUD；沙盒的换种子 / 重开 / 读档在这里没有，
## 那些是开局屏与主菜单的事。「背包」把整理面板叠在地图上，随时开。
## 所有动作都是公开方法，鼠标只是调它们；测试直接调。
## 150 补 1：原来的右栏没了 —— 按钮、技能、路线、调试台箭头都是这一屏的「部件」（[method hud_part]），装进读数层的组件里按布局摆。
## 166（作者定）：地图铺满整屏，读数浮在上面（顶端栏、左下图例与路线、右下腰带；地图按 [method HudHost.content_inset] 躲开它们）；
## 背包 / 本局回放（472，放大镜删了）/ 主动技能是顶端栏右槽的图标按钮；撤离按钮删了（撤离点的事件屏里有「撤离」），「存档并回主菜单」删了（进点自动存档，
## 暂停菜单「回主菜单」前静默存一次）；日志与「地上 N 件」挪进调试台，调试台盖在地图上、顶缘在顶端栏下面；序章开头的静态教程（[CoachOverlay]）
extends GameScreen

const PrivateServices := preload("res://core/run/roles/private_services.gd")

## 227：悬浮窗里敌人棋盘的格子（正常 60，框又占两边各 40 —— 缩一档放得进纸签）
## §4.2 行动预览里金币图的边长（浮窗正文字号上下）
const HudBar := preload("res://ui/hud/widgets/hud_bar.gd")
const StatusSlate := preload("res://ui/hud/widgets/status_slate_widget.gd")
const PREVIEW_COIN_PX := 16
const SettingsScreenScript := preload("res://ui/game/settings_screen.gd")
const EncyclopediaScreenScript := preload("res://ui/game/encyclopedia_screen.gd")
## 路线卡片的宽（左下角）
const PART_WIDTH := 300
## 166：地图底下浮着的预览几行（走过去花多少、敌人一行）
const PREVIEW_LINES := 2
## 调试台里日志那一块的高
const LOG_HEIGHT := 220

var _run: RunState = null
var _marks: MapMarks = null
var _view: MapView
## 150（作者定）：顶上的读数（倒计时、行动点、体力、货币、信仰……）都是能摆放的组件，按布局文件摆在地图那一块上
var _hud_host: HudHost
## 150：调试台抽屉（139 那个），里面是「摆读数」
var _drawer: DevDrawer = null
## 180：调试台里的「下局种子」
var _next_seed: SpinBox = null
## P07-L1-14：浮窗最近一次说的是哪个点
var _tip_id := -1
## 抽屉离右缘的空（[method DevDrawer.dock] 的 margin）
const DRAWER_MARGIN := 12.0
var _hud_edit_btn: Button = null
var _debug_line: Label = null
var _status: Label
var _routes_box: VBoxContainer
var _log: RichTextLabel
## 166：调试台里的「地上 N 件」
var _ground_line: Label
## 472：顶端栏「本局回放」
var _replays_btn: IconButton
var _skills_box: HBoxContainer
## ROLE-ACTIONS-01：顶栏「角色操作」一格（改星、换命、星路、传动、拆分、取货），默认显示；没按钮的角色这格不占位置
var _role_box: HBoxContainer
var _dock = preload("res://ui/game/map_action_dock.gd").new()
## 【问路】【守规矩】这一排键和它们翻开的小纸片：在右下角那排图标上面、腰包左边，腰包拉开也碰不到（CHK-1225-190）
const KEYS_IN := 148.0
const KEYS_UP := 146.0
const PAPER_UP := 206.0
## 星路菜单里的几行：[文字, 回调]；整句的进度写在 [member _guide_tip]（星路键的悬浮窗）
var _guide_rows: Array = []
var _guide_tip: String = ""
## 166：序章开头的静态教程（开着时盖在最上面）
var _coach: CoachOverlay = null
## 150 补 1：这一屏交给读数层摆的部件（id → 控件）；没被组件领走的（调试模式关着时的日志）挂在藏着的架子上，照样在
var _parts: Dictionary = {}
var _shelf: Control = null
var _confirm: Control = null
## 090（作者定）：地图上按 Esc 呼出的暂停菜单（继续 / 设置 / 存档并回主菜单）；设置嵌在它里面，返回回暂停菜单、一局还在
var _pause: Control = null
var _pause_settings: Control = null
## 114：暂停菜单里嵌着的百科
var _pause_book: Control = null
## 091（作者定 10.2 第 3 条）：「本图规则」卡 —— 第一次进这一章弹出来（局外记住看过了），暂停菜单里能再看
var _rules: Control = null
var _rules_first: bool = false
## 240：开场一问「要带你走一遍吗？」（新存档序章一读完开场事件后弹，[signal GameFlow.tutorial_ask]）
var _ask: Control = null
## 180 §4：入局转场 —— 从开局第三页的预览拉近到这张图（[method begin_reveal]）。总长、各段起止（秒）
const REVEAL_SEC := 1.4
const REVEAL_PAPER := Vector2(0.0, 0.5)
const REVEAL_CAMERA := Vector2(0.2, 1.0)
const REVEAL_NODES := Vector2(0.5, 1.2)
const REVEAL_DECO := Vector2(0.6, 1.3)
const REVEAL_HUD := Vector2(1.2, 1.35)
## 转场里盖在地图上的那张纸（圆里透明、越化越大），没在转场 = null
var _paper: Control = null
## 转场的起止：{zoom0, pan0, zoom1, pan1, r0, r1, levels}；空 = 没在转场
var _reveal: Dictionary = {}
var _reveal_tween: Tween = null
## 浮在地图上的读数：转场最后才出来
var _floating: Array[Control] = []
## 277 第 3 条：连走还剩的点（第一个是下一步）；空 = 没在连走
var _walk: Array[int] = []
## 第几次动身：上一次留下的计时到点时对不上号，就不替这一次催步（MOD-553）
var _walk_no := 0
## 277 第 3 条：连走两步之间等多久（棋子跳完落地；动画关着不等）
const WALK_PAUSE_SEC := 0.05
## P04「试试留空」：这次开的搜索会话是不是新版废墟的普通搜索（是 = 会话本身，结算时看要不要给入口卡）
var _demo_search: SearchSession = null
## P04「试试留空」入口卡（右下角，非阻塞；没出 null）
var _demo_offer: EmptySlotOffer = null


const Exhibit := preload("res://core/run/roles/collector_exhibit.gd")

func open(payload: Dictionary) -> void:
	_run = flow.run
	if _run != null:
		_run.map_spots = map_spots     # LATER-01
	if _run.sign_node >= 0:
		tree_exiting.connect(_dismiss_sign)
	_build()
	_adopt()
	_init_caravan()
	_init_station()
	_say_street()
	var failed: Dictionary = payload.get("probe_failed", {})
	if not failed.is_empty() and probe_box() != null:
		probe_box().failed(int(failed["target"]), int(failed["n"]))     # QA-Action-Ledger ten-write：探头没写成档、整局已退回
	notice_layer().set_top(notice_top())     # 235：上一屏留下的告示卷（开局屏的「先挑出生点」）也让开日晷
	if payload.get("depart", false):
		AudioHub.play(&"depart")     # 作者 12-09：出征号角是这件事的声，不是按钮声 —— 新开一局进图时和入局转场 / 淡入一起起
	var reveal: Dictionary = payload.get("reveal", {})
	if reveal_allowed(reveal):
		begin_reveal(reveal)     # 180：规则卡、教程等转场完再放
		return
	_after_open()


var _trade_button: Button
## SCENE-01：求援点、安全点、失火的神坛上的那一颗键（和商队的键同一个位置：这几样不会在同一局）
var _scene_button: Button = null
var _station_button: Button


func _init_caravan() -> void:
	if _run == null or _run.travel == null:
		return
	_view.library = _run.library
	_view.race_run = weakref(_run)
	_view.caravan_clock = _run.travel.clock
	_init_scene()
	_init_leave()
	for node: MapNode in _run.map.nodes.values():
		if node.content.has("caravan_until"):
			_trade_button = _button(UiText.pick({"zh":"与商队交易", "en":"Trade with caravan"}), trade_caravan, 20)
			add_child(_trade_button)
			_trade_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
			_trade_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
			_trade_button.offset_top = -130
			_trade_button.offset_bottom = -76
			_trade_button.hide()
			return


const Signs := preload("res://ui/game/core_signs.gd")
var _sign_text := ""
var _rack_button: Button = null
var _clock_vent_button: Button = null
var _magus_lamp_button: Button = null


func _init_station() -> void:
	if _station_button != null:
		return
	if _run == null or _run.hourglass_station_node < 0:
		return
	_station_button = _button(HourglassStation.action_text(), use_hourglass_station, 20)
	_station_button.name = "HourglassStation"
	add_child(_station_button)
	_station_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_station_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_station_button.offset_top = -196
	_station_button.offset_bottom = -142
	_station_button.hide()


#region ROLE-MERCHANT-01 行商运输单
var _merchant: MerchantLedger = null
## 上一次看到的账：比出「交货了」「作废了」「开了新单」
var _merchant_seen := {}
var _merchant_regular := 0


func _sync_merchant() -> void:
	if _run == null or MerchantRoute.state(_run).is_empty():
		return
	if _merchant == null:
		_merchant = MerchantLedger.new(flow)
		add_child(_merchant)
		_merchant.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		_merchant.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_merchant.offset_bottom = -96
		_place_merchant()
	var now := {}
	var orders := {}
	for o in MerchantRoute.state(_run).get("orders", []):
		orders[int((o as Dictionary)["n"])] = o
		now[int((o as Dictionary)["n"])] = String((o as Dictionary)["state"])
	for n in now:
		var was := String(_merchant_seen.get(n, ""))
		if was == now[n]:
			continue
		if now[n] == MerchantRoute.DONE:
			_note(MerchantRoute.tx("delivered") % MerchantRoute.pay_of(orders[n]))
		elif now[n] == MerchantRoute.LOST:
			_note(MerchantRoute.tx("lost"))
		elif now[n] == MerchantRoute.DROPPED:
			_note(MerchantRoute.tx("abandoned"))
		elif now[n] == MerchantRoute.OPEN and was == "":
			for uid in MerchantRoute.left_uids(orders[n]):
				var inst := _run.storage.get_item(uid) if _run.storage != null else null
				if inst != null:
					_on_card_gift(inst, true)     # 作者 12-05：直接给的东西 —— 弹窗，东西在地上
	_merchant_seen = now
	var paid := MerchantCards.regular_paid(_run)     # MERCHANT-02【熟客】
	if paid > _merchant_regular:
		_note(MerchantCards.tx("regular") % (MerchantCards.REGULAR_COINS * (paid - _merchant_regular)))
	_merchant_regular = paid
	_merchant.refresh()


## 让开左下角的图例：图例多宽看图上有几样、什么字号和语言，读数层每排一次就跟一次
func _place_merchant() -> void:
	if _merchant == null:
		return
	var key := _hud_host.widget(&"legend")
	var beside := key != null and key.visible and key.position.x < _hud_host.size.x / 4.0
	_merchant.offset_left = maxf(236.0, key.position.x + key.size.x + 8.0) if beside else 236.0


func merchant_ledger() -> MerchantLedger:
	return _merchant
#endregion


#region FACTION-04 沿途补绘
var _sketch: Button = null


## 「问路」：技能钮上面，问过就收起
func _sync_sketch() -> void:
	var mod := RoadSketchModule.of(_run)
	if mod == null or mod.asked:
		if _sketch != null:
			_sketch.visible = false
		return
	if _sketch == null:
		_sketch = ScrollKey.make(UiText.t("sketch.key"), func(): ask_way())
		_sketch.name = "AskWay"
		add_child(_sketch)
		_sketch.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		_sketch.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_sketch.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_sketch.offset_right = -KEYS_IN
		_sketch.offset_bottom = -KEYS_UP
		mod.updated.connect(_sync_sketch)
	var why := mod.why_not()
	_sketch.disabled = why != ""
	_sketch.tooltip_text = UiText.t("sketch.tip") + ("\n" + why if why != "" else "")


func ask_way() -> String:
	var mod := RoadSketchModule.of(_run)
	var said := mod.ask() if mod != null and not walking() else ""
	if said != "":
		say(said)
		flow.save()
	return said
#endregion


#region RULE-RUN-01 守规矩
var _rule_key: Button = null
var _rule_page: Control = null


## 技能钮上面那颗，写着守哪一条；放弃了就收起。排在「问路」和联合服务的左边
func _sync_trophy() -> void:
	var m := TrophyModule.of(_run)
	if m != null and not m.notice.is_connected(_on_trophy):
		m.notice.connect(_on_trophy)


func _on_trophy(text: String) -> void:
	_note("　" + text)
	_hud_host.notice(text, true)
	_refresh_hud()


func _sync_rule() -> void:
	var rule := RuleRunModule.rule_of(_run)
	if rule == &"":
		if _rule_key != null:
			_rule_key.visible = false
		return
	if _rule_key == null:
		_rule_key = ScrollKey.make(BoardVow.name_of(rule), func(): ask_rule())
		_rule_key.name = "RuleKey"
		_rule_key.tooltip_text = BoardVow.text_of(rule)
		add_child(_rule_key)
		_rule_key.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		_rule_key.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_rule_key.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_rule_key.offset_bottom = -KEYS_UP
		RuleRunModule.of(_run).updated.connect(_sync_rule)
	var right := KEYS_IN
	for key: Button in [_sketch, _joint_key]:
		if key != null and key.visible:
			right += key.get_combined_minimum_size().x + 12.0
	_rule_key.offset_right = -right


## 翻开那页：这条规矩是什么、放不放弃
func ask_rule() -> void:
	var rule := RuleRunModule.rule_of(_run)
	if rule == &"" or walking() or _rule_page != null:
		return
	_rule_page = _shade(0.6, true)
	_rule_page.name = "RulePage"
	ModalFocus.esc(_rule_page, close_rule)
	var panel := _modal_panel(BoardVow.name_of(rule), 24)
	_rule_page.get_child(0).add_child(panel)
	var col := _vbox(16)
	panel.content.add_child(col)
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, SKIP_PAPER_PAD.x, SKIP_PAPER_PAD.y, SKIP_PAPER_PAD.x, SKIP_PAPER_PAD.y)
	col.add_child(paper)
	paper.add_child(UiTheme.rich_block(420, 16, BoardVow.text_of(rule) + ("\n\n" + UiText.t("rule.give_up_text") if flow.road == null else "")))
	var keys := _hbox(24)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	if flow.road == null:     # DAILY-01：这周的路上大家守的都一样，不能放弃
		keys.add_child(ScrollKey.make(UiText.t("rule.give_up"), give_up_rule))
	keys.add_child(ScrollKey.primary(UiText.t("rule.keep"), close_rule))


func close_rule() -> void:
	if _rule_page != null:
		_rule_page.queue_free()
		_rule_page = null


func give_up_rule() -> void:
	close_rule()
	var mod := RuleRunModule.of(_run)
	if mod != null and mod.give_up():
		flow.save()


func rule_page() -> Control:
	return _rule_page
#endregion


#region JOINT-02 联合服务
var _joint_key: Button = null
var _joint_panel: JointPanel = null


## 技能钮上面那颗：还没用、或者留着一份饭时在；和「问路」并排往左
func _sync_joint() -> void:
	var mod := JointModule.of(_run)
	if _joint_panel != null and _joint_panel.at != _run.travel.current_id:
		_joint_panel.queue_free()     # 走开了，步数和方位都不对了
		_joint_panel = null
	if mod == null or not mod.alive():
		if _joint_key != null:
			_joint_key.visible = false
		return
	if _joint_key == null:
		_joint_key = ScrollKey.make("", func(): use_joint())
		_joint_key.name = "JointKey"
		add_child(_joint_key)
		_joint_key.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		_joint_key.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_joint_key.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_joint_key.offset_bottom = -KEYS_UP
		mod.updated.connect(_sync_station)
	_joint_key.offset_right = -KEYS_IN - (_sketch.get_combined_minimum_size().x + 12.0 if _sketch != null and _sketch.visible else 0.0)
	var holding := mod.kept != &""
	_joint_key.text = UiText.t("joint.eat_kept") % Names.of(mod.item(mod.kept)) if holding else JointServices.name_of(mod.service)
	var why := mod.why_not() if not holding else "" if mod.kept_ready() else UiText.t("joint.next_rest")
	_joint_key.disabled = why != ""
	_joint_key.tooltip_text = why if why != "" else "" if holding else JointServices.text_of(mod.service, mod.tier)


## 点那颗钮：留着的饭当场吃；没用过就翻开小纸片（再点合上）
func use_joint() -> void:
	var mod := JointModule.of(_run)
	if mod == null or walking():
		return
	if _joint_panel != null:
		close_joint()
	elif mod.kept != &"":
		_joint_done(mod.eat_kept())
	elif mod.why_not() == "":
		_joint_panel = JointPanel.new(mod, func(at: int) -> String: return SpecialtyBearing.text(self, {"from": _run.travel.current_id, "to": at}))
		_joint_panel.done.connect(_joint_done)
		_joint_panel.looked.connect(_view.focus)
		add_child(_joint_panel)
		_joint_panel.pin(KEYS_IN, PAPER_UP)
		_sync_station()


func joint_panel() -> JointPanel:
	return _joint_panel


func close_joint() -> void:
	if _joint_panel != null:
		_joint_panel.queue_free()
		_joint_panel = null
		_sync_station()


func _joint_done(said: String) -> void:
	close_joint()
	if said == "":
		_view.focus(_run.travel.current_id)     # 没标：转回脚下
	if said != "":
		say(said)
		flow.save()


## 标在地图点下面的字：标过的写步数，正在挑的写编号
func _joint_tags(into: Dictionary) -> void:
	var mod := JointModule.of(_run)
	var mine := mod.tags() if mod != null else {}
	if _joint_panel != null:
		mine.merge(_joint_panel.numbers)
	if _way_panel != null:
		mine.merge(_way_panel.numbers)     # TECH-LAB-01
	for at in mine:
		into[at] = "%s · %s" % [into[at], mine[at]] if into.has(at) else mine[at]
#endregion


#region ENVOY-01 取证、现场核对
var _case_key: Button = null
var _case_panel: CasePanel = null


## 技能钮上面那颗：站在标出来的点上、还没办时在，排在「问路」和联合服务左边
func _sync_case() -> void:
	var comm := CommissionModule.of(_run)
	var pair: Array = comm.case_at(_run.current_node()) if comm != null else []
	if _case_panel != null and (pair.is_empty() or _case_panel.at != _run.travel.current_id):
		close_case()
	if pair.is_empty():
		if _case_key != null:
			_case_key.visible = false
		return
	if _case_key == null:
		_case_key = ScrollKey.make("", func(): use_case())
		_case_key.name = "CaseKey"
		add_child(_case_key)
		_case_key.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		_case_key.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_case_key.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_case_key.offset_bottom = -KEYS_UP
	var right := -KEYS_IN
	for b: Button in [_sketch, _joint_key]:
		if b != null and b.visible:
			right -= b.get_combined_minimum_size().x + 12.0
	_case_key.offset_right = right
	_case_key.text = UiText.t("case.key_" + String((pair[0] as CommissionDef).stages[int(pair[1])].goal))
	_case_key.visible = true


## 点那颗钮：翻开小纸片（再点合上）
func use_case() -> void:
	var comm := CommissionModule.of(_run)
	var pair: Array = comm.case_at(_run.current_node()) if comm != null and not walking() else []
	if _case_panel != null:
		close_case()
	elif not pair.is_empty():
		close_joint()
		_case_panel = CasePanel.new(pair[0], int(pair[1]), _run)
		_case_panel.closed.connect(close_case)
		_case_panel.taken.connect(func(what: StringName):
			var inst := flow.testify_here(what)
			close_case()
			_on_card_gift(inst, true)
			_sync_station())
		_case_panel.pointed.connect(func(line: int):
			if flow.compare_here(line).is_empty():
				_case_panel.wrong()
			else:
				close_case()
				say(UiText.t("case.found"))
				_sync_station())
		add_child(_case_panel)
		_case_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		_case_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_case_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_case_panel.offset_right = -KEYS_IN
		_case_panel.offset_bottom = -PAPER_UP


func case_panel() -> CasePanel:
	return _case_panel


func close_case() -> void:
	if _case_panel != null:
		_case_panel.queue_free()
		_case_panel = null
#endregion


#region TECH-LAB-01 路标拓印
var _way_key: Button = null
var _way_panel: WaymarkPanel = null


## 技能钮上面那颗：站在岔路上有走过的路可标、或者两处标记能比回程时在，排在最左边
func _sync_waymark() -> void:
	var mod := WaymarkModule.of(_run)
	if _way_panel != null and (mod == null or _way_panel.at != _run.travel.current_id):
		close_waymark()
	if mod != null and not mod.returned.is_connected(_on_waymark_back):
		mod.returned.connect(_on_waymark_back)
		mod.updated.connect(_refresh_kit_marks)
	var shown := mod != null and (not mod.choices().is_empty() or mod.level >= 3 and not mod.compared and mod.marks.size() >= 2)
	if not shown:
		if _way_key != null:
			_way_key.visible = false
		return
	if _way_key == null:
		_way_key = ScrollKey.make(UiText.t("waymark.key"), func(): use_waymark())
		_way_key.name = "WaymarkKey"
		_way_key.tooltip_text = UiText.t("waymark.tip")
		add_child(_way_key)
		_way_key.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		_way_key.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_way_key.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_way_key.offset_bottom = -KEYS_UP
	var right := -KEYS_IN
	for b: Button in [_sketch, _joint_key, _case_key]:
		if b != null and b.visible:
			right -= b.get_combined_minimum_size().x + 12.0
	_way_key.offset_right = right
	_way_key.visible = true


## 点那颗钮：翻开小纸片（再点合上）
func use_waymark() -> void:
	var mod := WaymarkModule.of(_run)
	if mod == null or walking():
		return
	if _way_panel != null:
		close_waymark()
		return
	close_joint()
	close_case()
	_way_panel = WaymarkPanel.new(mod, _run.travel.current_id, _way_side)
	_way_panel.closed.connect(close_waymark)
	_way_panel.picked.connect(func(_to: int): flow.save())
	_way_panel.compare_asked.connect(compare_ways)
	add_child(_way_panel)
	_sync_station()
	_way_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_way_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_way_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_way_panel.offset_right = -KEYS_IN
	_way_panel.offset_bottom = -PAPER_UP


func waymark_panel() -> WaymarkPanel:
	return _way_panel


func close_waymark() -> void:
	if _way_panel != null:
		_way_panel.queue_free()
		_way_panel = null
		_sync_station()


func _way_side(from: int, to: int) -> String:
	return SpecialtyBearing.text(self, {"from": from, "to": to})


## 「南（战斗）」：同一边有两条路时靠头一个点分得开
func _way_name(mark: Dictionary) -> String:
	var type := NodeEvents.shown_type(_run.map.get_node(int(mark["to"])))
	return UiText.t("waymark.name") % [_way_side(int(mark["fork"]), int(mark["to"])), NodeText.label_of(type)]


## 回到标记的岔口：说一句那条路上哪些点变了
func _on_waymark_back(mark: Dictionary, rows: Array[Dictionary]) -> void:
	var said := UiText.t("waymark.back") % [_way_name(mark), WaymarkModule.text_of(rows)]
	_say(said)
	_hud_host.notice(said)


## 【比回程】：两条各要付什么、哪条省；用掉两处标记
func compare_ways() -> String:
	var mod := WaymarkModule.of(_run)
	var got := mod.compare() if mod != null and not walking() else {}
	if got.is_empty():
		return ""
	var parts: Array[String] = []
	var sides: Array[String] = []
	for w: Dictionary in got["ways"]:
		var side := _way_name(w["mark"])
		sides.append(side)
		var line := UiText.t("waymark.way") % [side, int(w["steps"]), int(w["actions"])]
		if int(w["vitality"]) > 0:
			line += UiText.t("tip.list_sep") + UiText.t("preview.vitality") % int(w["vitality"])
		if int(w["money"]) > 0:
			line += UiText.t("tip.list_sep") + UiText.t("waymark.money") % int(w["money"])
		if not bool(w["sure"]):
			line += UiText.t("tip.list_sep") + UiText.t("waymark.unsure")
		parts.append(line)
	var better := int(got["better"])
	parts.append(UiText.t("waymark.better") % sides[better] if better >= 0 else UiText.t("waymark.even" if better == -1 else "waymark.mixed"))
	var said := "\n".join(parts)
	if _way_panel != null:
		_way_panel.show_result(parts)
	else:
		say(said)
	_sync_station()
	flow.save()
	return said
#endregion


#region CARGO-01 难带的货
var _cargo_shade: Control = null


## 送到了：弹出那一句、给了多少、三样里挑一样。没挑完读档回来还在
func _sync_cargo() -> void:
	var mod := CargoModule.of(_run)
	if mod == null or not mod.waiting or cargo_sheet() != null or not _map_available():
		return
	_cargo_shade = _shade(0.7, true)
	_cargo_shade.name = "CargoSheet"
	var panel := _modal_panel(Names.of(_run.items.get_def(mod.cargo)), 24)
	panel.custom_minimum_size.x = 460
	_cargo_shade.get_child(0).add_child(panel)
	var col := _vbox(14)
	panel.content.add_child(col)
	col.add_child(UiTheme.make_wrapped(Cargo.line_of(mod.cargo, mod.tier), 19, UiPalette.FG, 412))
	var got := _hbox(16)
	got.add_child(CoinLabel.make(Cargo.pay_of(mod.tier, mod.grade), 18))
	got.add_child(_label(UiText.t("commission.reward_rep") % Cargo.rep_for(mod.tier, mod.grade), 18, UiPalette.FG))
	col.add_child(got)
	if mod.pool.is_empty():
		var ok := _button(UiText.t("arrive.ok"), pick_cargo.bind(-1), 14)
		ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(ok)
		return
	col.add_child(_label(UiText.t("cargo.choose"), 15, UiPalette.DIM))
	for i in mod.pool.size():
		var def := _run.items.get_def(StringName(String(mod.pool[i]["id"])))
		var n := int(mod.pool[i]["n"])
		var row := _hbox(12)
		row.name = "Pick_%d" % i
		var icon := TextureRect.new()
		icon.texture = ItemPainter.art_of(def, 56.0)
		icon.custom_minimum_size = Vector2(56, 56)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var name_l := _label(Names.of(def) if n == 1 else "%s ×%d" % [Names.of(def), n], 18, UiPalette.rarity_color(def.rarity))
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(name_l)
		var key := _button(UiText.t("commission.choose"), pick_cargo.bind(i), 14)
		key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(key)
		col.add_child(row)


func cargo_sheet() -> Control:
	return _cargo_shade if _cargo_shade != null and is_instance_valid(_cargo_shade) and not _cargo_shade.is_queued_for_deletion() else null


## 挑第 [param at] 样（-1 = 没东西挑，收起）
func pick_cargo(at: int) -> void:
	var got := CargoModule.of(_run).pick(at)
	if cargo_sheet() != null:
		_cargo_shade.queue_free()
	_cargo_shade = null
	for inst in got:
		_on_card_gift(inst, true)
	flow.save()
#endregion


func _sync_station() -> void:
	_sync_cargo()
	_sync_sketch()
	_sync_joint()
	_sync_rule()
	_sync_trophy()
	_sync_case()
	_sync_waymark()
	if _view != null:
		var tags := LockedStoreView.labels(_run)
		for order in MerchantRoute.open_orders(_run):     # ROLE-MERCHANT-01：运输单的收货点
			var two := MerchantRoute.dest_choices(order)
			if two.is_empty():
				tags[int(order["to"])] = MerchantRoute.tx("dest_tag")
			else:     # MERCHANT-02【挑终点】还没挑
				tags[two[0]] = MerchantRoute.tx("dest_near")
				tags[two[1]] = MerchantRoute.tx("dest_far")
		var goods := CargoModule.of(_run).tags() if CargoModule.of(_run) != null else {}     # CARGO-01
		for id in goods:
			tags[id] = goods[id] if not tags.has(id) else "%s · %s" % [tags[id], goods[id]]
		var wants := MerchantMarket.labels(_run)     # TRADE-01：看见过的店想要什么
		for id in wants:
			tags[id] = wants[id] if not tags.has(id) else "%s · %s" % [tags[id], wants[id]]
		var odd := OddShop.labels(_run)     # SHOP-KIND-01：走到隔壁就看得出是哪种店
		for id in odd:
			tags[id] = odd[id] if not tags.has(id) else "%s · %s" % [odd[id], tags[id]]
		tags.merge(PrivateServices.tip_labels(_run))     # COLLECTOR-04：打听到的那一件
		tags.merge(RescueParcel.labels(_run))     # SCENE-01
		tags.merge(GateCallers.labels(_run))     # GATE-01
		tags.merge(ShrineFire.labels(_run))
		if not _run.loft.is_empty():     # HIDDEN-02
			var loft_tag := StillLoftBox.label(_run, int(_run.loft.node))
			if loft_tag != "":
				tags[int(_run.loft.node)] = loft_tag
		if not _run.ice_road.is_empty():     # HIDDEN-03
			var ice_tag := IceRoadBox.label(_run, int(_run.ice_road.node))
			if ice_tag != "":
				tags[int(_run.ice_road.node)] = ice_tag
		if not _run.bunkhouse.is_empty():     # HIDDEN-04
			var bunk_tag := BunkhouseBox.label(_run, int(_run.bunkhouse.node))
			if bunk_tag != "":
				tags[int(_run.bunkhouse.node)] = bunk_tag
		if not _run.cloud.is_empty():     # HIDDEN-05
			var cloud_tag := CloudStationBox.label(_run, int(_run.cloud.node))
			if cloud_tag != "":
				tags[int(_run.cloud.node)] = cloud_tag
		if RollingHold.found(_run):     # HIDDEN-07
			var hold_tag := RollingHoldBox.label(_run, int(_run.rolling_hold.node))
			if hold_tag != "":
				tags[int(_run.rolling_hold.node)] = hold_tag
		if not _run.root_house.is_empty():     # HIDDEN-06
			var house_tag := RootHouseBox.label(_run, int(_run.root_house.node))
			if house_tag != "":
				tags[int(_run.root_house.node)] = house_tag
		tags.merge(WaysOutText.wagon_tags(WagonModule.of(_run)), true)     # WAGON-01
		tags.merge(SpotScreen.labels(_run))     # SEARCH-01
		tags.merge(ErrandHunter.labels(_run))     # HUNTER-04
		tags.merge(FellMark.marks(_run))     # FELL-01
		var signs := MendedPlaces.signs(_run)     # TRACE-01 林海：路牌修好了，「？」点写着是什么
		signs.merge(OldMapEvents.signs(_run))     # EVENT-MORE-03 矿井：最深一层指过了
		for id: int in signs:
			if not tags.has(id):
				tags[id] = signs[id]
		var roads := RoadSigns.labels(_run)     # SIGN-01：「小心」照见的，牌子自己
		roads.merge(RoadSignText.tags(_run))
		for id: int in roads:
			tags[id] = roads[id] if not tags.has(id) else "%s · %s" % [tags[id], roads[id]]
		_joint_tags(tags)
		var fields := {}
		for id in GardenerField.planted(_run):     # GARDENER-02：园丁的田
			var f := GardenerField.at(_run, id)
			tags[id] = GardenerField.label(_run, id)
			fields[id] = {"art": ItemPainter.icon_by_id(StringName(String(f["crop"]))), "ripe": GardenerField.ripe(f)}
		_view.fields = fields
		_view.store_labels = tags
		_sync_merchant()
		_note_chest_coins()
	_view.mended = MendedPlaces.look(_run)
	_view.road_signs = RoadSigns.spots(_run)
	_sync_rack()
	_sync_clock_vent()
	_sync_magus_lamp()
	if not HourglassStation.visible_to_player(_run):
		_view.hourglass_station = {}
		return
	var label := UiText.pick({"zh":"校时台 · 可改为先反摆，4 秒转正", "en":"Station · optional reverse start, forward at 4s"})
	if _run.hourglass_station_used:
		label = HourglassStation.used_text()
	_view.hourglass_station = {"id": _run.hourglass_station_node, "used": _run.hourglass_station_used, "label": label}


## MAP05-B：打开火堆（点顶栏的雪花）
func open_fire() -> bool:
	return _map_available() and flow.open_fire()


#region MAP06-B 根须
## 上次开背包之后又长了根须（背包键上的红点）
var _roots_new := false


func _on_rooted(_cells: Array[Vector2i]) -> void:
	_roots_new = _bag == null
	_mark_roots()


## MAP06-E 修枝刀自动收的：弹窗写明，东西在地上
func _on_gathered(items: Array[ItemInstance]) -> void:
	for inst in items:
		_on_card_gift(inst, true)


func _mark_roots() -> void:
	var bar := _hud_host.widget(&"hud_bar") if _hud_host != null else null
	var key: Control = bar.call("end_key", &"right") if bar != null and bar.has_method("end_key") else null
	if key != null:
		RedDot.attach(key, 1 if _roots_new else 0)


## 头一回背包里长出根须：地图空下来时说一句，局外记住，以后不再弹
func _explain_roots() -> void:
	var m := RootModule.of(_run)
	if m != null and not _run.board.root_cells().is_empty() and flow.meta != null and flow.meta.flag(&"guide_roots") == 0 and _coach == null and _map_available():
		say_once(&"guide_roots", UiText.t("root.first") % m.rule.steps_per_root, "map_wood")
		if _guide != null:
			_guide.offset_top = notice_top()


## 背包里按了【拔掉】/【全部拔掉】。换来的弹窗写明、放在地上
func pull_roots(at: Vector2i) -> bool:
	var ok := flow.pull_roots(at)
	var got: Dictionary = flow.last_roots
	if not ok:
		var why := String(got.get("reason", ""))
		if why in ["busy", "no_time", "readonly", "save_failed"]:
			say(UiText.t("root." + why))
		if why == "save_failed" and _bag != null:
			_close_bag()     # 退回去的是一局新读的，开着的背包还接着旧的
		return false
	if flow.screen != GameFlow.Screen.MAP or _run.is_over():
		if _bag != null:
			_close_bag()
		return true
	for inst: ItemInstance in got["items"]:
		_on_card_gift(inst, true)
	_tell_house(got.get("house", &""))
	_refresh_hud()
	return true
#endregion


#region HIDDEN-06 根下人家
var _house_button: Button = null
var _house_shade: Control = null
var _house_box: RootHouseBox = null


## 拔起一片之后：露出洞口，或者差一点
func _tell_house(what: StringName) -> void:
	if what == &"":
		return
	var line := RootHouseBox.clue() if what == &"open" else RootHouseBox.hint()
	_say(line)
	_note("　" + line)
	_hud_host.notice(line)
	_sync_station()


## 站在洞口上亮出键；人在里面时窗就开着
func _sync_house() -> void:
	if _house_button == null:
		_house_button = _button(RootHouseBox.enter_text(), _open_house, 20)
		_house_button.name = "RootHouse"
		add_child(_house_button)
		_house_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_house_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_house_button.offset_top = -130
		_house_button.offset_bottom = -76
	var free := _map_available() and _coach == null
	_house_button.visible = free and RootHouse.can_enter(_run)
	if free and RootHouse.inside(_run):
		_open_house()


func _open_house() -> void:
	if not RootHouse.inside(_run) and not (_map_available() and _coach == null and RootHouse.can_enter(_run)):
		return
	_confirm = _shade(0.7, true)
	_house_shade = _confirm
	var panel := _modal_panel(RootHouseBox.title(), 20)
	_confirm.get_child(0).add_child(panel)
	_house_box = RootHouseBox.new()
	_house_box.setup(_run, func(act: StringName, at: Vector2i) -> void: house_do(act, at))
	panel.content.add_child(_house_box)


func house_box() -> RootHouseBox:
	return _house_box if _confirm != null and _confirm == _house_shade else null


func house_do(act: StringName, at: Vector2i = Vector2i.ZERO) -> bool:
	if house_box() != null:
		cancel_extract()
	if act == &"cancel":
		return true
	var ok := flow.root_house_do(act, at)
	if not is_inside_tree():
		return ok
	if ok:
		_after_move()
		for inst in flow.last_house_got:
			_on_card_gift(inst, true)
		if act == &"leave":
			_note("　" + RootHouseBox.bye())
			_hud_host.notice(RootHouseBox.bye())
			_sync_station()
	if RootHouse.inside(_run) and _map_available():
		_open_house()
	return ok
#endregion


#region HIDDEN-07 晃货舱
var _hold_button: Button = null
var _hold_shade: Control = null
var _hold_box: RollingHoldBox = null


## 地图空下来时：门露出来了、或欠着一句提示就说；站在门口亮出键；人在里面时窗就开着
func _sync_hold() -> void:
	if _hold_button == null:
		_hold_button = _button(RollingHoldBox.enter_text(), _open_hold, 20)
		_hold_button.name = "RollingHold"
		add_child(_hold_button)
		_hold_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_hold_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_hold_button.offset_top = -130
		_hold_button.offset_bottom = -76
	var free := _map_available() and _coach == null
	_hold_button.visible = free and RollingHold.can_enter(_run)
	if not free:
		return
	var news := RollingHold.news(_run)
	if news != &"":
		var line := RollingHoldBox.clue() if news == &"open" else RollingHoldBox.hint()
		_say(line)
		_note("　" + line)
		_hud_host.notice(line)
		flow.save()
	if RollingHold.inside(_run):
		_open_hold()


func _open_hold() -> void:
	if not RollingHold.inside(_run) and not (_map_available() and _coach == null and RollingHold.can_enter(_run)):
		return
	_confirm = _shade(0.7, true)
	_hold_shade = _confirm
	var panel := _modal_panel(RollingHoldBox.title(), 20)
	_confirm.get_child(0).add_child(panel)
	_hold_box = RollingHoldBox.new()
	_hold_box.setup(_run, func(act: StringName, dir: int) -> void: hold_do(act, dir))
	panel.content.add_child(_hold_box)


func hold_box() -> RollingHoldBox:
	return _hold_box if _confirm != null and _confirm == _hold_shade else null


func hold_do(act: StringName, dir: int = 0) -> bool:
	if hold_box() != null:
		cancel_extract()
	if act == &"cancel":
		return true
	var coins := _run.wallet.balance
	var ok := flow.rolling_hold_do(act, dir)
	if not is_inside_tree():
		return ok
	if ok:
		_after_move()
		for inst in flow.last_hold_got:
			_on_card_gift(inst, true)
		if _run.wallet.balance > coins:
			_hud_host.notice(RollingHoldBox.coins_text(_run.wallet.balance - coins))
		if act == &"leave":
			_note("　" + RollingHoldBox.bye())
			_hud_host.notice(RollingHoldBox.bye())
	if RollingHold.inside(_run) and _map_available():
		_open_hold()
	return ok
#endregion


## 头一回进有寒意的图：地图空下来时说一句，局外记住，以后不再弹
func _explain_chill() -> void:
	var chill := ChillModule.of(_run)
	if chill != null and flow.meta != null and flow.meta.flag(&"guide_chill") == 0 and _coach == null and _map_available():
		say_once(&"guide_chill", UiText.t("chill.first") % [chill.rule.steps_per_level, chill.rule.stacks_per_level], "map_ford")
		if _guide != null:
			_guide.offset_top = notice_top()     # 让开顶端栏的日晷


## MAP07-A：头一回进会歪的图，地图空下来时说一句，局外记住
func _explain_hull() -> void:
	var hull := HullModule.of(_run)
	if hull != null and flow.meta != null and flow.meta.flag(&"guide_hull") == 0 and _coach == null and _map_available():
		say_once(&"guide_hull", UiText.t("hull.first") % hull.rule.period, "map_hulk")
		if _guide != null:
			_guide.offset_top = notice_top()


## 头一回进有自己规矩的小图（以物换物、装车、只能往下……）：地图空下来时开说明窗。主图已有「本图规则」卡，不再开
func _explain_map() -> void:
	if _run != null and _run.chapter != null and _coach == null and _guide == null and _map_available():
		FirstWindow.offer(self, flow, _run.chapter.id)


func _on_chilled(level: int, was: int, vitality: int) -> void:
	if vitality > 0:
		_note("[color=#d9534f]　%s[/color]" % (UiText.t("chill.note_vitality") % vitality))
		_hud_host.notice(UiText.t("chill.note_vitality") % vitality)
	if level != was:
		_note("　" + UiText.t("chill.note_up" if level > was else "chill.note_down") % level)


## WEATHER-02 暖冬
func _on_ice_broke(_a: int, _b: int) -> void:
	_note("　" + UiText.t("weather.ice_broke"))
	_hud_host.notice(UiText.t("weather.ice_broke"), true)


## NIGHT-01：天亮了、灯暗了、店关着门
func _on_night(key: String) -> void:
	_note("　" + UiText.t(key))
	_hud_host.notice(UiText.t(key), true)
	_refresh_hud()


## MAP05-E：手炉自动添火，说清烧了什么
func _on_warmer_burned(inst: ItemInstance, why: StringName) -> void:
	if why != HandWarmer.REASON:
		return
	var line := UiText.t("chill.warmer") % Names.of(inst.def)
	_note("　" + line)
	_hud_host.notice(line)


#region WAGON-01 旧驿道的货车、EXTRACT-01 信号烟
var _ways_out: VBoxContainer = null     # 货车、信号烟的键上下排在一起
var _wagon_button: Button = null
var _smoke_button: Button = null
var _smoke_note := -1
## 货车说到哪一步了（拿回车轴、能走了各说一声）；空 = 刚进这一屏，先记下不说
var _wagon_told := ""


func _ways_out_key(key_name: String, act: Callable) -> Button:
	if _ways_out == null:
		_ways_out = VBoxContainer.new()
		_ways_out.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_ways_out)
		_ways_out.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_ways_out.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_ways_out.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_ways_out.offset_bottom = -40
	var b := _button("", act, 20)
	b.name = key_name
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ways_out.add_child(b)
	b.hide()
	return b


## 货车三个点上各有一颗键：接活、装车轴、坐车离开；带着信号烟、点得着时亮出「点信号烟」，点着以后换成「接着等」
func _sync_ways_out() -> void:
	var free := _map_available() and _coach == null
	var m := WagonModule.of(_run)
	var act := "" if m == null or not free else ("take" if m.can_take() else ("start" if m.can_start() else ("leave" if m.can_leave() else "")))
	if act != "" and _wagon_button == null:
		_wagon_button = _ways_out_key("WagonKey", wagon_act)
	if _wagon_button != null:
		_wagon_button.visible = act != ""
		_wagon_button.disabled = not flow.writable()
		if act != "":
			_wagon_button.text = WaysOutText.tx("key_start") % m.rule.wait if act == "start" else WaysOutText.tx("key_" + act)
	if m != null and free:
		var now := "ready" if m.left() == 0 else ("axle" if m.taken and m.won and m.left() < 0 else ("lost" if m.lost() else "none"))
		if _wagon_told != "" and now != _wagon_told and now != "none":
			say(WaysOutText.tx("said_" + now))
			_note("　" + WaysOutText.tx("said_" + now))
		_wagon_told = now
	var lit := SignalSmoke.burning(_run)
	var p := SignalSmoke.preview(_run) if free and not lit else {}
	var show_smoke: bool = free and (SignalSmoke.can_wait(_run) if lit else p["shown"])
	if show_smoke and _smoke_button == null:
		_smoke_button = _ways_out_key("SmokeKey", smoke_act)
	if _smoke_button != null:
		if show_smoke and not _smoke_button.visible:
			_maybe_hint.call_deferred()     # HINT-01
		_smoke_button.visible = show_smoke
		if show_smoke:
			_smoke_button.text = WaysOutText.wait_key(_run) if lit else WaysOutText.light_key(p)
			_smoke_button.disabled = not flow.writable() or (not lit and p["why"] != "")
	if not _run.smoke.is_empty():
		var left := int(_run.smoke["left"])
		if left == -1 and _smoke_note >= 0:     # 刚刚作废
			say(WaysOutText.tx("void"))
			_note("　" + WaysOutText.tx("void"))
		_smoke_note = left


## HINT-01：站到哪个点时说过一句了（一个点最多一句）
var _hinted_at := -1


func _maybe_hint() -> void:
	if _run == null or _coach != null or FirstWindow.showing() or _hinted_at == _run.travel.current_id or not _map_available():
		return
	if hint_first(_view.node_rects) != null:
		_hinted_at = _run.travel.current_id


## 地图上面开着别的界面（[FirstMetNote] 先收起来）
func hint_covered() -> bool:
	return GameFlow.is_overlay(flow.screen)


func first_things() -> Array:
	var out: Array = []
	var m := WagonModule.of(_run)
	if m != null and not m.taken and not m.lost():
		out.append([CodexMet.WAYS_OUT, _view.node_rect.bind(int(m.spots[WagonModule.POST]))])
	if _smoke_button != null and _smoke_button.visible:
		out.append([&"smoke", FirstMetNote.rect_of.bind(_smoke_button)])
	if SideAreas.is_side(_run.chapter):
		out.append([CodexMet.SIDE, _view.node_rect.bind(_run.travel.current_id)])
	if Night.dark(_run):
		out.append([CodexMet.NIGHT, _hud_host.rect_of.bind(&"bag_end")])
	if _run.weather != &"":
		out.append([CodexMet.WEATHER, _hud_host.rect_of.bind(&"role_actions")])
	if _sign_key != null and _sign_key.visible and RoadSigns.why_put(_run) == "":
		out.append([CodexMet.SIGN, FirstMetNote.rect_of.bind(_sign_key)])
	return out


## 货车的键：装车轴直接做，接活和离开先问一声
func wagon_act() -> bool:
	var m := WagonModule.of(_run)
	if m == null or not _map_available():
		return false
	if m.can_start():
		return wagon_do()
	var act := "take" if m.can_take() else ("leave" if m.can_leave() else "")
	if act == "":
		return false
	_confirm = _shade(0.7, true)
	_confirm.name = "WagonAsk"
	var panel := _modal_panel(WaysOutText.tx("post" if act == "take" else "wagon"), 20)
	_confirm.get_child(0).add_child(panel)
	var col := _vbox(12)
	panel.content.add_child(col)
	col.add_child(_wrapped(WaysOutText.tx("ask_" + act), 16, UiPalette.FG, 420))
	var keys := _hbox(8)
	col.add_child(keys)
	var go := ScrollKey.primary(WaysOutText.tx("yes_take" if act == "take" else "key_leave"), wagon_do)
	go.name = "Go"
	keys.add_child(go)
	keys.add_child(ScrollKey.make(WaysOutText.tx("no_" + act), cancel_extract))
	return true


func wagon_do() -> bool:
	cancel_extract()
	var m := WagonModule.of(_run)
	var did := flow.wagon_act()
	if did == "":
		return false
	if did != "leave" and is_inside_tree():
		_wagon_told = ""     # 这一步的话在下面说过了
		var line := WaysOutText.tx("said_start") % m.rule.wait if did == "start" else WaysOutText.tx("said_axle" if m.won else "said_take")
		_after_move()
		say(line)
		_note("　" + line)
	return true


## 点烟先问一声（写明等多久、走开就作废）；已经点着就接着等
func smoke_act() -> bool:
	if not _map_available():
		return false
	if SignalSmoke.burning(_run):
		flow.wait_smoke()
		if is_inside_tree() and not _run.is_over():
			_after_move()
		return true
	var p := SignalSmoke.preview(_run)
	if not p["shown"] or p["why"] != "":
		return false
	_confirm = _shade(0.7, true)
	_confirm.name = "SmokeAsk"
	var panel := _modal_panel(WaysOutText.tx("smoke"), 20)
	_confirm.get_child(0).add_child(panel)
	var col := _vbox(12)
	panel.content.add_child(col)
	col.add_child(_wrapped(WaysOutText.smoke_ask(_run, p), 16, UiPalette.FG, 420))
	var keys := _hbox(8)
	col.add_child(keys)
	var go := ScrollKey.primary(WaysOutText.tx("light"), light_smoke)
	go.name = "Light"
	keys.add_child(go)
	keys.add_child(ScrollKey.make(WaysOutText.tx("no"), cancel_extract))
	return true


func light_smoke() -> bool:
	cancel_extract()
	if not flow.light_smoke():
		return false
	_smoke_note = int(_run.smoke["left"])
	if is_inside_tree() and not _run.is_over():
		_after_move()
	return true
#endregion


#region HIDDEN-04 老班房
var _bunk_button: Button = null
var _bunk_told := false
var _bunk_shade: Control = null
var _bunk_box: BunkhouseBox = null


## 和停摆夹层同一套：认出入口说一句线索，站在入口上亮出键，人在里面时窗自己开着
func _sync_bunkhouse() -> void:
	if _bunk_button == null:
		_bunk_told = _run.bunkhouse.found and (_run.bunkhouse_learned or _run.bunkhouse.entered)
		_bunk_button = _button(BunkhouseBox.enter_text(), func() -> void: bunkhouse_do(&"enter"), 20)
		_bunk_button.name = "Bunkhouse"
		add_child(_bunk_button)
		_bunk_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_bunk_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_bunk_button.offset_top = -130
		_bunk_button.offset_bottom = -76
	var free := _map_available() and _coach == null
	if _run.bunkhouse.found and not _bunk_told and free:
		_bunk_told = true
		_say(BunkhouseBox.clue())
		_note("　" + BunkhouseBox.clue())
		_hud_host.notice(BunkhouseBox.clue())
		_sync_station()
	_bunk_button.visible = free and Bunkhouse.can_enter(_run)
	if free and Bunkhouse.inside(_run):
		_open_bunkhouse()


func _open_bunkhouse() -> void:
	_confirm = _shade(0.7, true)
	_bunk_shade = _confirm
	var panel := _modal_panel(BunkhouseBox.title(), 20)
	_confirm.get_child(0).add_child(panel)
	_bunk_box = BunkhouseBox.new()
	_bunk_box.setup(_run, func(act: StringName, arg: int) -> void: bunkhouse_do(act, arg))
	panel.content.add_child(_bunk_box)


func bunkhouse_box() -> BunkhouseBox:
	return _bunk_box if _confirm != null and _confirm == _bunk_shade else null


func bunkhouse_do(act: StringName, arg: int = 0) -> bool:
	if act == &"enter" and not (_map_available() and _coach == null):
		return false
	if bunkhouse_box() != null:
		cancel_extract()
	var ok := flow.bunkhouse_do(act, arg)
	if ok and act in [&"enter", &"leave", &"walk"] and is_inside_tree():
		_after_move()     # 倒计时、撤离点关没关都重读
	if is_inside_tree() and Bunkhouse.inside(_run) and _map_available():
		_open_bunkhouse()
	return ok
#endregion


#region HIDDEN-03 冰下的路
var _ice_button: Button = null
var _ice_told := false
var _ice_shade: Control = null
var _ice_box: IceRoadBox = null


## 和停摆夹层同一套：认出入口说一句线索，站在入口上亮出键，人在冰下时窗自己开着。多一步：下去之前先看会冷到几级
func _sync_ice_road() -> void:
	if _ice_button == null:
		_ice_told = _run.ice_road.found and (_run.ice_road_learned or _run.ice_road.entered)
		_ice_button = _button(IceRoadBox.enter_text(), open_ice_road, 20)
		_ice_button.name = "IceRoad"
		add_child(_ice_button)
		_ice_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_ice_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_ice_button.offset_top = -130
		_ice_button.offset_bottom = -76
	var free := _map_available() and _coach == null
	if _run.ice_road.found and not _ice_told and free:
		_ice_told = true
		_say(IceRoadBox.clue())
		_note("　" + IceRoadBox.clue())
		_hud_host.notice(IceRoadBox.clue())
		_sync_station()
	_ice_button.visible = free and IceRoad.can_enter(_run)
	if free and IceRoad.inside(_run):
		open_ice_road()


## 开窗：人在外面是下去之前那一问，在里面是脚下这一格
func open_ice_road() -> void:
	if not _map_available() or not (IceRoad.inside(_run) or IceRoad.can_enter(_run)):
		return
	_confirm = _shade(0.7, true)
	_ice_shade = _confirm
	var panel := _modal_panel(IceRoadBox.title(), 20)
	_confirm.get_child(0).add_child(panel)
	_ice_box = IceRoadBox.new()
	_ice_box.setup(_run, func(act: StringName, arg: int) -> void: ice_road_do(act, arg))
	panel.content.add_child(_ice_box)


func ice_road_box() -> IceRoadBox:
	return _ice_box if _confirm != null and _confirm == _ice_shade else null


func ice_road_do(act: StringName, arg: int = 0) -> bool:
	if ice_road_box() != null:
		cancel_extract()
	if act == &"cancel":
		return true
	var ok := flow.ice_road_do(act, arg)
	if ok and act in [&"enter", &"walk"] and is_inside_tree():
		_after_move()     # 倒计时、寒意、撤离点关没关都重读
	if is_inside_tree() and IceRoad.inside(_run) and _map_available():
		open_ice_road()
	return ok
#endregion


#region HIDDEN-02 停摆夹层
var _loft_button: Button = null
var _loft_told := false
var _loft_shade: Control = null     # 夹层窗那一层；认它不认名字（旧的一层还没释放时会撞名）
var _loft_box: StillLoftBox = null


## 认出入口的那一刻说一句线索；站在入口上亮出进门的键；人在里面、地图上又空着，窗就开着
func _sync_loft() -> void:
	if _loft_button == null:
		_loft_told = _run.loft.found and (_run.loft_learned or _run.loft.entered)
		_loft_button = _button(StillLoftBox.enter_text(), func() -> void: loft_do(&"enter"), 20)
		_loft_button.name = "StillLoft"
		add_child(_loft_button)
		_loft_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_loft_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_loft_button.offset_top = -130
		_loft_button.offset_bottom = -76
	var free := _map_available() and _coach == null
	if _run.loft.found and not _loft_told and free:
		_loft_told = true
		_say(StillLoftBox.clue())
		_note("　" + StillLoftBox.clue())
		_hud_host.notice(StillLoftBox.clue())
		_sync_station()
	_loft_button.visible = free and StillLoft.can_enter(_run)
	if free and StillLoft.inside(_run):
		_open_loft()


func _open_loft() -> void:
	_confirm = _shade(0.7, true)
	_loft_shade = _confirm
	var panel := _modal_panel(StillLoftBox.title(), 20)
	_confirm.get_child(0).add_child(panel)
	_loft_box = StillLoftBox.new()
	_loft_box.setup(_run, func(act: StringName, arg: int) -> void: loft_do(act, arg))
	panel.content.add_child(_loft_box)


func loft_box() -> StillLoftBox:
	return _loft_box if _confirm != null and _confirm == _loft_shade else null


func loft_do(act: StringName, arg: int = 0) -> bool:
	if act == &"enter" and not (_map_available() and _coach == null):
		return false
	if loft_box() != null:
		cancel_extract()     # 先收窗：挑了东西要让位给战利品屏，还在里面的话下面当场再开
	var ok := flow.loft_do(act, arg)
	if ok and act in [&"enter", &"leave", &"wind"] and is_inside_tree():
		_after_move()     # 记号、倒计时、撤离点关没关都重读
	if is_inside_tree() and StillLoft.inside(_run) and _map_available():
		_open_loft()
	return ok
#endregion


#region HIDDEN-05 云上驿站
var _cloud_button: Button = null
var _cloud_told := false
var _cloud_shade: Control = null
var _cloud_box: CloudStationBox = null


## 和停摆夹层同一套：认出入口说一句线索，站在入口上亮出键，人在里面窗就开着
func _sync_cloud() -> void:
	if _cloud_button == null:
		_cloud_told = _run.cloud.found and (_run.cloud_learned or _run.cloud.entered)
		_cloud_button = _button(CloudStationBox.enter_text(), _open_cloud, 20)
		_cloud_button.name = "CloudStation"
		add_child(_cloud_button)
		_cloud_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_cloud_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_cloud_button.offset_top = -130
		_cloud_button.offset_bottom = -76
	var free := _map_available() and _coach == null
	if _run.cloud.found and not _cloud_told and free:
		_cloud_told = true
		_say(CloudStationBox.clue())
		_note("　" + CloudStationBox.clue())
		_hud_host.notice(CloudStationBox.clue())
		_sync_station()
	_cloud_button.visible = free and CloudStation.can_enter(_run)
	if free and CloudStation.inside(_run):
		_open_cloud()


## 没进门时先写明两边各通往哪一层，再决定进不进
func _open_cloud() -> void:
	if not CloudStation.inside(_run) and not (_map_available() and _coach == null and CloudStation.can_enter(_run)):
		return
	_confirm = _shade(0.7, true)
	_cloud_shade = _confirm
	var panel := _modal_panel(CloudStationBox.title(), 20)
	_confirm.get_child(0).add_child(panel)
	_cloud_box = CloudStationBox.new()
	_cloud_box.setup(_run, func(act: StringName, arg: int) -> void: cloud_do(act, arg))
	panel.content.add_child(_cloud_box)


func cloud_box() -> CloudStationBox:
	return _cloud_box if _confirm != null and _confirm == _cloud_shade else null


func cloud_do(act: StringName, arg: int = 0) -> bool:
	if cloud_box() != null:
		cancel_extract()     # 先收窗：落地的那个点有自己的事要看，还在里面的话下面当场再开
	if act == &"cancel":
		return true
	var ok := flow.cloud_do(act, arg)
	if ok and act in [&"enter", &"leave"] and is_inside_tree():
		_after_move()
	if is_inside_tree() and CloudStation.inside(_run) and _map_available():
		_open_cloud()
	return ok
#endregion


func _station_ready() -> bool:
	if _run == null or _station_button == null:
		return false
	if _run.hourglass_station_node < 0 or _run.hourglass_station_used:
		return false
	if not _map_available() or _view.hopping() or _coach != null or not HourglassStation.can_activate(_run):
		return false
	return true


func use_hourglass_station() -> bool:
	if not _station_ready():
		return false
	if not flow.use_hourglass_station():
		return false
	_hud_host.notice(HourglassStation.used_text())
	_say(HourglassStation.used_text())
	_station_button.hide()
	_sync_station()
	return true


func _init_rack() -> void:
	if _rack_button != null:
		return
	_rack_button = _button(GuardianRack.action_text(), use_guardian_rack, 20)
	_rack_button.name = "GuardianRack"
	add_child(_rack_button)
	_rack_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_rack_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rack_button.offset_top = -366.0
	_rack_button.offset_bottom = -312.0
	_rack_button.hide()


func _sync_rack() -> void:
	if _run == null or _view == null:
		return
	if _rack_button == null:
		_init_rack()
	if not GuardianRack.visible_to_player(_run):
		_view.guardian_rack = {}
		if _rack_button != null:
			_rack_button.hide()
		return
	var used: bool = _run.guardian_rack_used
	var label := UiText.pick({"zh": "已卸扣", "en": "Unlatched"}) if used else UiText.pick({"zh": "铆钉架", "en": "Rivet rack"})
	_view.guardian_rack = {"id": _run.guardian_rack_node, "used": used, "label": label}
	if _rack_button == null:
		return
	_rack_button.text = GuardianRack.used_text() if used else GuardianRack.action_text()
	var here: MapNode = _run.current_node()
	var show_button: bool = false
	if here != null and not used and here.id == _run.guardian_rack_node:
		show_button = GuardianRack.can_activate(_run) and not _view.hopping() and _map_available()
	_rack_button.visible = show_button
	if show_button:
		_rack_button.disabled = not flow.writable()


func _rack_ready() -> bool:
	if _run == null or _rack_button == null:
		return false
	if _run.guardian_rack_node < 0 or _run.guardian_rack_used:
		return false
	if not _map_available() or _view.hopping() or _coach != null:
		return false
	return GuardianRack.can_activate(_run)


func use_guardian_rack() -> bool:
	if not _rack_ready():
		return false
	if not flow.use_guardian_rack():
		return false
	_hud_host.notice(GuardianRack.used_text())
	_say(GuardianRack.used_text())
	if _rack_button != null:
		_rack_button.hide()
	_sync_station()
	return true


func _init_clock_vent() -> void:
	if _clock_vent_button != null:
		return
	_clock_vent_button = _button(ClockVentStation.action_text(), use_clock_vent, 20)
	_clock_vent_button.name = "ClockVentStation"
	add_child(_clock_vent_button)
	_clock_vent_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_clock_vent_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_clock_vent_button.offset_top = -366.0
	_clock_vent_button.offset_bottom = -312.0
	_clock_vent_button.hide()


func _sync_clock_vent() -> void:
	if _run == null or _view == null:
		return
	if _clock_vent_button == null:
		_init_clock_vent()
	if not ClockVentStation.visible_to_player(_run):
		_view.clock_vent_station = {}
		if _clock_vent_button != null:
			_clock_vent_button.hide()
		return
	var used: bool = _run.clock_vent_used
	var label := UiText.pick({"zh": "已排汽", "en": "Vented"}) if used else UiText.pick({"zh": "排汽点", "en": "Vent point"})
	_view.clock_vent_station = {"id": _run.clock_vent_node, "used": used, "label": label}
	if _clock_vent_button == null:
		return
	_clock_vent_button.text = ClockVentStation.used_text() if used else ClockVentStation.action_text()
	var here: MapNode = _run.current_node()
	var show_button: bool = false
	if here != null and not used and here.id == _run.clock_vent_node:
		show_button = ClockVentStation.can_activate(_run) and not _view.hopping() and _map_available()
	_clock_vent_button.visible = show_button
	if show_button:
		_clock_vent_button.disabled = not flow.writable()


func _clock_vent_ready() -> bool:
	if _run == null or _clock_vent_button == null:
		return false
	if _run.clock_vent_node < 0 or _run.clock_vent_used:
		return false
	if not _map_available() or _view.hopping() or _coach != null:
		return false
	return ClockVentStation.can_activate(_run)


func use_clock_vent() -> bool:
	if not _clock_vent_ready():
		return false
	if not flow.use_clock_vent_station():
		return false
	_hud_host.notice(ClockVentStation.used_text())
	_say(ClockVentStation.used_text())
	if _clock_vent_button != null:
		_clock_vent_button.hide()
	_sync_station()
	return true


func _init_magus_lamp() -> void:
	if _magus_lamp_button != null:
		return
	_magus_lamp_button = _button(MagusLamp.action_text(), use_magus_lamp, 20)
	_magus_lamp_button.name = "MagusLamp"
	add_child(_magus_lamp_button)
	_magus_lamp_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_magus_lamp_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_magus_lamp_button.offset_top = -366.0
	_magus_lamp_button.offset_bottom = -312.0
	_magus_lamp_button.hide()


func _sync_magus_lamp() -> void:
	if _run == null or _view == null:
		return
	if _magus_lamp_button == null:
		_init_magus_lamp()
	if not MagusLamp.visible_to_player(_run):
		_view.magus_lamp = {}
		if _magus_lamp_button != null:
			_magus_lamp_button.hide()
		return
	var used: bool = _run.magus_lamp_used
	var label := UiText.pick({"zh": "已改接", "en": "Patched"}) if used else UiText.pick({"zh": "失明灯架", "en": "Lamp"})
	_view.magus_lamp = {"id": _run.magus_lamp_node, "used": used, "label": label}
	if _magus_lamp_button == null:
		return
	_magus_lamp_button.text = MagusLamp.used_text() if used else MagusLamp.action_text()
	var here: MapNode = _run.current_node()
	var show_button: bool = false
	if here != null and not used and here.id == _run.magus_lamp_node:
		show_button = MagusLamp.can_activate(_run) and not _view.hopping() and _map_available()
	_magus_lamp_button.visible = show_button
	if show_button:
		_magus_lamp_button.disabled = not flow.writable()


func _magus_lamp_ready() -> bool:
	if _run == null or _magus_lamp_button == null:
		return false
	if _run.magus_lamp_node < 0 or _run.magus_lamp_used:
		return false
	if not _map_available() or _view.hopping() or _coach != null:
		return false
	return MagusLamp.can_activate(_run)


func use_magus_lamp() -> bool:
	if not _magus_lamp_ready():
		return false
	if not flow.use_magus_lamp():
		return false
	_hud_host.notice(MagusLamp.used_text())
	_say(MagusLamp.used_text())
	if _magus_lamp_button != null:
		_magus_lamp_button.hide()
	_sync_station()
	return true


func _process(delta: float) -> void:
	if _view != null and flow != null and is_visible_in_tree():
		var still := _pause != null or _view.throttled or flow.screen != GameFlow.Screen.MAP
		_view.chapter_motes.advance(delta, UiMotion.enabled(flow.settings), still)
	if _run != null and _run.map != null and _run.map.layout_meta.has(AstrologerChart.REVEALED) and _map_available():
		_triad_panel()
	_show_sign()
	if _run != null and _run.clock_vent_node >= 0 and _view != null:
		if ClockVentStation.visible_to_player(_run) == _view.clock_vent_station.is_empty():
			_sync_clock_vent()
		if _clock_vent_button != null:
			_clock_vent_button.visible = _clock_vent_ready()
	if _run != null and _run.magus_lamp_node >= 0 and _view != null:
		if MagusLamp.visible_to_player(_run) == _view.magus_lamp.is_empty():
			_sync_magus_lamp()
		if _magus_lamp_button != null:
			_magus_lamp_button.visible = _magus_lamp_ready()
	if _trade_button != null:
		_trade_button.visible = _trade_ready()
	_sync_scene()
	_sync_leave()
	if _run != null and not _run.loft.is_empty():
		_sync_loft()
	if _run != null and not _run.ice_road.is_empty():
		_sync_ice_road()
	if _run != null and not _run.bunkhouse.is_empty():
		_sync_bunkhouse()
	if _run != null and not _run.cloud.is_empty():
		_sync_cloud()
	_sync_sign()
	if _run != null and not _run.root_house.is_empty():
		_sync_house()
	if _run != null and not _run.rolling_hold.is_empty():
		_sync_hold()
	if _run != null:
		_sync_ways_out()
	if _station_button != null:
		if HourglassStation.visible_to_player(_run) == _view.hourglass_station.is_empty():
			_sync_station()
		_station_button.visible = _station_ready()
	_explain_chill()
	_explain_roots()
	_explain_hull()
	_explain_map()


func _dismiss_sign() -> void:
	if _sign_text != "":
		var layer := NoticeLayer.current()
		if layer != null:
			layer.dismiss(_sign_text)
		_sign_text = ""


func _show_sign() -> void:
	if _run == null or _run.sign_node < 0 or not is_visible_in_tree():
		return
	if flow.run != _run or _run.boss_cleared or _run.is_over():
		_dismiss_sign()
		return
	if _run.sign_shown >= 2 or not _map_available() or _coach != null or _view.hopping():
		return
	if _run.has_pending_arrival() or not _run.map.has_node(_run.sign_node):
		return
	_run.settle_sign_arrival()
	if _run.sign_shown == 1 and _run.sign_done < 0:
		return
	var layer := notice_layer()
	if not layer.lines().is_empty() or not layer.pending().is_empty():
		return
	var node := _run.map.get_node(_run.sign_node)
	var next := Signs.pending(_run, node)
	if next == 0:
		return
	var text := Signs.message(_run, node, next)
	if text != "":
		_hud_host.notice(text)
		if text in layer.lines() or text in layer.pending():
			_sign_text = text
			_run.sign_shown = next
			_sync_station()


func _trade_ready() -> bool:
	return _map_available() and CaravanStop.can_trade(_run.events, _run.current_node())


#region SIGN-01 立一块牌子（[RoadSigns]）
var _sign_key: Button = null
var _sign_shade: Control = null
var _sign_box: RoadSignBox = null


## 能立就亮出键；刚走到一块牌子跟前就打开看
func _sync_sign() -> void:
	if _run == null or not _map_available() or _coach != null:
		if _sign_key != null:
			_sign_key.hide()
		return
	var can := RoadSigns.why_put(_run) == ""
	var gather := RoadSigns.can_gather(_run)
	if _sign_key == null and (can or gather):
		_sign_key = _dock.action("sign", UiText.t("sign.key_tip"), _sign_act)
		_sign_key.name = "RoadSign"
		_sign_key.hide()
		_dock.add_child(_sign_key)
		_dock.move_child(_sign_key, _dock.pouch.get_index())
	if _sign_key != null:
		if can and not _sign_key.visible:
			_maybe_hint.call_deferred()     # HINT-01：键亮出来才指得着
		_sign_key.visible = can or gather
		if _sign_key.visible:
			var text := RoadSignBox.gather_text(_run) if gather else UiText.t("sign.key")
			_sign_key.tooltip_text = text + "\n" + (RoadSignText.use(RoadSigns.REST) if gather else UiText.t("sign.key_tip"))
	var row := RoadSigns.take_say(_run)
	if not row.is_empty():
		_sign_window(UiText.t("sign.title")).read(_run, row)


func _sign_act() -> void:
	if RoadSigns.can_gather(_run):
		gather_at_sign()
	else:
		open_sign()


func open_sign() -> bool:
	if not _map_available() or RoadSigns.why_put(_run) != "":
		return false
	_sign_window(UiText.t("sign.key")).plant(_run, RoadSigns.of(flow.meta, _run.chapter.id))
	return true


func _sign_window(title: String) -> RoadSignBox:
	_confirm = _shade(0.7, true)
	_sign_shade = _confirm
	var panel := _modal_panel(title, 22)
	_confirm.get_child(0).add_child(panel)
	_sign_box = RoadSignBox.make()
	panel.content.add_child(_sign_box)
	_sign_box.closed.connect(cancel_extract)
	_sign_box.gathered.connect(gather_at_sign)
	_sign_box.planted.connect(plant_sign)
	return _sign_box


func sign_box() -> RoadSignBox:
	return _sign_box if _confirm != null and _confirm == _sign_shade else null


func plant_sign(tiles: Array, swap: int = 0) -> bool:
	if not flow.plant_sign(tiles, swap):
		return false
	if sign_box() != null:
		cancel_extract()
	say(UiText.t("sign.planted"))
	_after_move()
	return true


func gather_at_sign() -> bool:
	if sign_box() != null:
		cancel_extract()
	var n := flow.gather_at_sign()
	if n > 0:
		say(UiText.t("sign.gathered") % n)
		_after_move()
	return n > 0
#endregion


## COMM-02：站在委托要的点上，把那一件留下
var _leave_button: Button = null


func _init_leave() -> void:
	var mod := CommissionModule.of(_run)
	if mod == null or mod.waiting(&"leave_item").is_empty() or _leave_button != null:
		return
	_leave_button = _button("", leave_item, 20)
	_leave_button.name = "LeaveKey"
	add_child(_leave_button)
	_leave_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_leave_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_leave_button.offset_top = -130
	_leave_button.offset_bottom = -76
	_leave_button.hide()


func _sync_leave() -> void:
	if _leave_button == null:
		return
	var inst := CommissionModule.of(_run).leave_ready() if _map_available() else null
	_leave_button.visible = inst != null
	if inst != null:
		_leave_button.text = UiText.t("commission.leave") % Names.of(inst.def)


func leave_item() -> bool:
	var left := flow.leave_commission_item() if _map_available() else ""
	if left == "":
		return false
	say(UiText.t("commission.item_left") % left)
	_sync_leave()
	return true


func _init_scene() -> void:
	if _run.scene.is_empty() or _scene_button != null:
		return
	_scene_button = _button("", scene_act, 20)
	_scene_button.name = "SceneKey"
	add_child(_scene_button)
	_scene_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_scene_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_scene_button.offset_top = -130
	_scene_button.offset_bottom = -76
	_scene_button.hide()


func _sync_scene() -> void:
	if _scene_button == null:
		return
	var act := RescueParcel.action(_run)
	_scene_button.visible = _map_available() and (act != "" or ShrineFire.ready(_run))
	if not _scene_button.visible:
		return
	var text := ShrineFire.tx("key")
	if act == "take":
		text = RescueParcel.tx("take")
	elif act == "give":
		text = RescueParcel.tx("give") % RescueParcel.item_name(_run)
	if _scene_button.text != text:
		_scene_button.text = text


## SCENE-01：按下那一颗键：接包裹、交包裹，或打开失火的神坛的取舍框
func scene_act() -> bool:
	if not _map_available():
		return false
	var act := RescueParcel.action(_run)
	if act != "":
		var why := flow.rescue_step()
		if why != "":
			say(why)
			return false
		if act == "take":
			say(RescueParcel.tx("took"))
		_sync_station()
		return true
	if not ShrineFire.ready(_run):
		return false
	_confirm = _shade(0.7, true)
	_confirm.name = "ShrineFire"
	var panel := _modal_panel(ShrineFire.tx("title"), 20)
	_confirm.get_child(0).add_child(panel)
	var box := ShrineFireBox.new(flow)
	panel.content.add_child(box)
	box.closed.connect(cancel_extract)
	box.chosen.connect(func(line: String) -> void:
		cancel_extract()
		if line != "":
			say(line)
		_sync_station()
		_maybe_level_pick.call_deferred())     # 改信拿掉的牌接着补选
	return true


func _map_available() -> bool:
	if not is_inside_tree() or flow.screen != GameFlow.Screen.MAP or flow.run != _run or _run.phase != RunState.Phase.ON_MAP:
		return false
	if _bag != null or _confirm != null or _pause != null or _ask != null or _rules != null or _gift_popup != null:
		return false
	if _run.pending_loot != null or _level_pick != null or _arrival_pick != null or revealing() or walking() or _view.settling() or ground_warn_open():
		return false
	return true


## ESCAPE-BAG-01：地图上的「抛包」—— 列出会失去什么、能换什么；扔成了留在地图上（离章就去结算）
func open_escape_bag() -> bool:
	if not _map_available() or not EscapeBag.offered(_run):
		return false
	_confirm = _shade(0.7, true)
	_confirm.name = "EscapeBag"
	var panel := _modal_panel(EscapeBag.tx("title"), 20)
	_confirm.get_child(0).add_child(panel)
	var box := EscapeBagBox.new(flow)
	panel.content.add_child(box)
	box.closed.connect(cancel_extract)
	box.thrown.connect(func(line: String) -> void:
		cancel_extract()
		if line != "":
			say(line))
	return true


## SCAV-MAKE-01【拼装】：在休息点能动手，别处只看图
func open_assemble() -> bool:
	if not _map_available() or not AssembleBox.Make.learned(_run):
		return false
	_confirm = assemble_modal(cancel_extract)
	return true


## COLLECTOR-03 收藏家【私人商店】：叫随行商人来
func private_shop() -> bool:
	if flow.screen != GameFlow.Screen.PREBATTLE and not _map_available():     # 战前准备屏上顶栏这颗键还露着，也能叫
		return false
	return flow.open_private_shop() == ""


func trade_caravan() -> bool:
	if not _trade_ready() or not _run.events.trade_caravan(_run.current_node()):
		return false
	flow.resume()
	return true


func _after_open() -> void:
	var spec := SpecialtyModule.of(_run)     # FACTION-01：刚出发就把勘探员指的路说一句；读档接回来的不再说
	if spec != null and _run.travel.clock.total == 0:
		_tell_route(spec)
	for gift in flow.take_gifts():
		_on_card_gift(gift, true)     # P06-1：试验开关开局发的信使背囊 —— 弹窗写给了什么，东西在地上
	if flow.rules_card_pending():
		show_rules(true)     # 091：第一次进这一章：本图规则卡
	_maybe_level_pick.call_deferred()     # 372：欠着选牌就弹（388：开局那次质变先选，选完再讲地图）
	_maybe_changed.call_deferred()
	_maybe_dig.call_deferred()     # 大地之神【发掘】：读档回来还欠着的那次搜索
	_maybe_coach.call_deferred()     # 166：开场没有事件压着就直接放


func refresh() -> void:
	# 写盘失败回到同一局的快照，底屏仍是原实例。
	if flow.run != null and flow.run != _run and flow.run.run_id == _run.run_id:
		_run = flow.run
		_adopt()
		_view.library = _run.library
		_view.race_run = weakref(_run)
		_view.caravan_clock = _run.travel.clock
		_sync_station()
	_after_move()
	_say_street()


## AREA-01：集市里等着说的那一句
func _say_street() -> void:
	var street := LanternModule.of(_run)
	var heard := street.take_line() if street != null else ""
	if heard != "":
		_hud_host.notice(heard, false)


## 236 第三项：透出地图的叠层压在上面时地图隔帧重绘（呼吸、虚线 60 → 30 Hz，压暗了看不出）
func set_overlaid(on: bool) -> void:
	if _view != null:
		_view.throttled = on


#region 公开动作
## 182：新的一局在开局第三页就挑好了出生点、直接站在上面；这条路只留给停在挑出生点阶段的旧存档（与不经开局屏的直开）一版
func pick_spawn(id: int) -> bool:
	if not flow.pick_spawn(id):
		return false
	if _trade_button == null:
		_init_caravan()
	if _station_button == null:
		_init_station()
	if _rack_button == null:
		_init_rack()
	if _clock_vent_button == null:
		_init_clock_vent()
	_view.current_id = id
	_view.bold_route = _route_index_of_entry(id)
	_after_move()
	_rebuild_routes()
	_say("出发了。点相邻的点走一步；B 开背包")
	return true


## 走一步。087 起地上按点保留（走了东西留在那个点上、回来能拿）。这里直接走；点地图时地上有东西先问一句的是 [method open_ground_warn]（作者 2026-11-19）
func step(to_id: int) -> bool:
	_view.clear_hover()     # 反馈：进点后悬浮窗一直挂着 —— 走之前收起，鼠标再动才按新位置重算
	if show_bet(to_id):
		return false     # 赌徒：先押下一手，押定了接着走
	var lvm := LevelModule.of(_run) if _run != null else null
	_arrive_pending = lvm.pending() if lvm != null else -1
	var ok := flow.step_to(to_id, not _walk.is_empty())
	if not ok and _run != null and (_run.phase != RunState.Phase.ON_MAP or not _run.events.pending_battle.is_empty()):
		say(UiText.t("notice.busy"))     # 186：等着开打 / 不在图上（旅程不发 refused）
	return ok


## 277 第 3 条：去 [param to_id] 的连走路线（不含脚下，最后一个是终点）：中间只穿走过的点，终点可以是新点（作者选 B）；
## 按每条路的行动点算最短。到不了 / 就在隔壁返回空（隔壁照常走一步）
func walk_path(to_id: int) -> Array[int]:
	var out: Array[int] = []
	if _run == null or _run.phase != RunState.Phase.ON_MAP or not _run.map.has_node(to_id):
		return out
	var from := _run.travel.current_id
	var cost := {from: 0}
	var prev := {}
	var frontier: Array[int] = [from]
	while not frontier.is_empty():
		var best := 0
		for i in frontier.size():
			if int(cost[frontier[i]]) < int(cost[frontier[best]]):
				best = i
		var at: int = frontier.pop_at(best)
		if at == to_id:
			break
		if at != from and not _run.map.get_node(at).is_visited():
			continue     # 新点只能当终点
		for nb in MapNavigator.available_moves(_run.map, at):
			var intent := MapNavigator.resolve_step(_run.map, at, nb)
			if intent == null:
				continue
			var c := int(cost[at]) + maxi(1, intent.action_cost)
			if not cost.has(nb) or c < int(cost[nb]):
				cost[nb] = c
				prev[nb] = at
				if not frontier.has(nb):
					frontier.append(nb)
	if not prev.has(to_id):
		return out
	var back := to_id
	while back != from:
		out.push_front(back)
		back = int(prev[back])
	return out if out.size() > 1 else [] as Array[int]


## 277 第 3 条：沿 [method walk_path] 一步一步走过去，每步照常走 [method step]（扣步数、推猎手 / 侵蚀、存档）；
## 走完一步不在地图上了（有事弹出来）、走不动了就停。返回动没动身
func walk_to(to_id: int) -> bool:
	_walk_no += 1
	_walk = walk_path(to_id)
	if _walk.is_empty():
		return false
	_walk_next()
	return true


## 作者 11-28：棋子还在跳（进点的界面等它落地再开）
func hopping() -> bool:
	return _view != null and _view.hopping()


## 作者 11-30：走进一个点，这个点的界面先等着：棋子还没站定，或站定了欠着升级选牌（这里顺手弹出来）就是忙。
## [GameDirector] 每帧问一次，不忙了才开那个点
func arrival_busy() -> bool:
	if _view != null and _view.settling():
		return true
	var lv := LevelModule.of(_run) if _run != null else null
	if _level_pick == null and lv != null and _arrive_pending >= 0 and lv.pending() > _arrive_pending:
		_maybe_level_pick(true)
		_arrive_pending = -1     # 只弹这一步升出来的那次；收起了就不再拦
	return _level_pick != null and _level_pick == _arrival_pick     # 早先就开着的选牌（开局那次）不拦：照旧叠在它上面


## 走这一步之前欠着几次选牌（[method arrival_busy] 只为这一步新升的级先弹选牌）；-1 = 不看
var _arrive_pending := -1
## 进点时为这一步弹的那块选牌（[method arrival_busy] 只等它）
var _arrival_pick: Control = null


## 棋子站定了发 [signal MapView.settled]；没有地图视图 = 空信号
func hop_signal() -> Signal:
	return _view.settled if _view != null else Signal()


func walking() -> bool:
	return not _walk.is_empty()


## 409 第 6 条：连走途中右键 = 停在已经走到的点。返回停没停
func stop_walk() -> bool:
	if _walk.is_empty():
		return false
	_walk.clear()
	return true


func _walk_on(no: int) -> void:
	if no == _walk_no:
		_walk_next()


func _walk_next() -> void:
	if _walk.is_empty() or _run == null or not is_inside_tree():
		_walk.clear()
		return
	if flow.screen != GameFlow.Screen.MAP or _run.phase != RunState.Phase.ON_MAP or _bag != null or _confirm != null or _pause != null:
		_walk.clear()
		return
	var to: int = _walk.pop_front()
	if not step(to) or flow.screen != GameFlow.Screen.MAP:
		_walk.clear()
		return
	if _walk.is_empty():
		return
	if _animate_moves():
		get_tree().create_timer(_view.settle_left() + WALK_PAUSE_SEC).timeout.connect(_walk_on.bind(_walk_no))     # 作者 12-05：一步的时长按路长定，等这一步站定再走下一步
	else:
		_walk_next()


## 在撤离点上按「撤离」：先确认 —— 付多少钱、地上有什么带不出去（3.4）。返回 false = 不在撤离点上
func extract() -> bool:
	var node := _run.current_node()
	if node == null or _run.phase != RunState.Phase.ON_MAP or NodeEvents.effective_type(node) != &"extract":
		say(UiText.t("notice.not_extract"))
		return false
	if _countdown_closed(node):
		say(UiText.t("notice.extract_closed"))
		return false
	if _run.hooks.extract_out_of_reach(node):
		say(UiText.t("hull.ladder_out"))     # MAP07-A
		return false
	_open_confirm(node)
	return true


## 确认撤离。付不起返回 false，留在地图上
func confirm_extract() -> bool:
	cancel_extract()
	var node := _run.current_node()
	if not flow.extract():
		say(UiText.t("notice.extract_fee") % (_run.events.extract_fee(node) if node != null else 0))
		return false
	return true


func cancel_extract() -> void:
	_end_pick(true)
	if _confirm != null:
		_confirm.queue_free()
		_confirm = null


func confirm_open() -> bool:
	return _confirm != null


func _open_confirm(node: MapNode) -> void:
	cancel_extract()
	_confirm = _shade(0.7, true)
	var panel := _modal_panel(UiText.t("map.extract_title"), 20)
	panel.custom_minimum_size.x = 520
	_confirm.get_child(0).add_child(panel)
	var col := _vbox(10)
	panel.content.add_child(col)
	var fee := _run.events.extract_fee(node)
	var goods := _run.events.hooks.fee_in_goods(fee) if fee > 0 and not _run.wallet.can_afford(fee) else 0     # RULE-RUN-01：身上没钱，拿散货抵
	var affordable := fee <= 0 or _run.wallet.can_afford(fee) or goods > 0
	# 226 批三：三句说明换成小号账目行（撤离费 / 背出去进仓库 / 带出的钱 / 留在地上）
	var ledger := LedgerRows.new()
	ledger.name = "ExtractLedger"
	if _haul_mode() == "star" and not Haul.options(_run, "star").is_empty():
		col.add_child(_button(UiText.t("role.guide_recover"), _recover_star.bind(_confirm), 14))
	col.add_child(ledger)
	if fee > 0:
		ledger.add_row(UiText.t("map.row_fee"), (UiText.t("rule.fee_goods") % goods if goods > 0 else UiText.t("map.row_fee_value") % fee) + ("" if affordable else UiText.t("map.extract_cant_afford")), Color(0, 0, 0, 0) if affordable else UiPalette.HP)
	var close := {}
	if Exhibit.is_collector(_run):     # ROLE-COLLECTOR-01：先把交给收藏家的分出来，带回那行不再算它们
		close = Exhibit.close_out(_run.board, maxi(0, _run.wallet.balance - maxi(0, fee)))
	var bringing := RunResult.bringing(_run).filter(func(i: ItemInstance) -> bool: return not (close.get("delivered", []) as Array).has(i.uid))
	ledger.add_row(UiText.t("map.row_carried"), UiText.tn("map.row_items", bringing.size()) % [bringing.size(), StorageWarning.worth(bringing, _run.board), ""])
	if GamblerPanel.at_risk(_run) > 0:
		ledger.add_row(UiText.t("bet.row_forfeit"), UiText.t("map.row_coin_value") % GamblerPanel.at_risk(_run), UiPalette.HP)
	if GamblerPanel.hearts_at_risk(_run) > 0:
		ledger.add_row(UiText.t("bet.row_forfeit"), UiText.t("bet.loss_hearts") % GamblerPanel.hearts_at_risk(_run), UiPalette.HP)
	if GamblerPanel.items_at_risk(_run) > 0:
		ledger.add_row(UiText.t("bet.row_forfeit"), UiText.t("bet.item_loss") % GamblerPanel.items_at_risk(_run), UiPalette.HP)
	if not close.is_empty():
		var given := (close.delivered as Array).size()
		if given > 0:
			ledger.add_row(UiText.pick({"zh": "展柜交给收藏家", "en": "Case goes to the Collector"}),
				UiText.tn("map.row_items", given) % [given, int(close.total), ""], UiPalette.STAMINA)
			var kept := flow.meta.vault.preview(int(close.total))     # VAULT-01：回去二选一，两边都先给看
			ledger.add_row(UiText.t("vault.keep"), UiText.t("vault.keep_gain") % [int(kept["chances"]), int(kept["left"])])
			ledger.add_row(UiText.t("vault.sell"), UiText.t("vault.sell_gain") % int(close.auction))
		ledger.add_row(UiText.pick({"zh": "收藏家分走一半", "en": "Collector's half"}), UiText.t("map.row_coin_value") % int(close.collector))
		ledger.add_row(UiText.t("map.row_coins"), UiText.t("map.row_coin_value") % int(close.player))
	else:
		ledger.add_row(UiText.t("map.row_coins"), UiText.t("map.row_coin_value") % maxi(0, _run.wallet.balance - maxi(0, fee)))     # 付不起时不写负数
	var comm := CommissionModule.of(_run)
	if comm != null:
		for w in comm.ways():     # NOTE-02：是不是指定的那一处
			ledger.add_row(UiText.t("commission.way"), StatusSlate.way_text(self, w))
	var ground := StorageWarning.left_behind(_run)
	var left := ground.size()
	if left > 0:
		var rare := 0
		for inst in ground:
			if (inst as ItemInstance).def.rarity >= 2:
				rare += 1
		ledger.add_row(UiText.t("map.row_ground"), UiText.tn("map.row_items", left) % [left, StorageWarning.worth(ground), UiText.t("map.extract_ground_rare") % rare if rare > 0 else ""], UiPalette.STAMINA)
	var pawned := PawnBoard.left(_run)
	if pawned > 0:     # PAWN-01：离开前提醒一次，没赎的归商人
		ledger.add_row(UiText.t("map.row_pawn"), UiText.tn("map.row_items", pawned) % [pawned, PawnBoard.left_value(_run), ""], UiPalette.STAMINA)
	var buttons := _hbox(8)
	var go := _button(UiText.t("map.extract_confirm"), func(): confirm_extract(), 14)
	go.disabled = not affordable
	if left > 0:
		go.tooltip_text = UiText.t("map.extract_ground_tip")     # 地上的东西不带出 —— 原来那句的后半截
	buttons.add_child(go)
	if flow.entrust_open(node):     # 287：免费、没关的出口 —— 托付给接应的人（就是原来的保险箱）
		var entrust := _vbox(2)
		var entrust_key := _button(UiText.t("map.entrust"), entrust_here, 14)
		entrust_key.size_flags_vertical = Control.SIZE_EXPAND_FILL     # 和旁边两枚一样高（小字压在下面）
		entrust.add_child(entrust_key)
		var held := SafeModule.of(_run).item_count()
		if held > 0:
			var note := _label(UiText.t("map.entrust_held") % held, 12, UiPalette.DIM)
			note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			entrust.add_child(note)
		buttons.add_child(entrust)
	var mod := CommissionModule.of(_run)     # 336：带着委托 —— 查验这处出口、把信交给接应员
	if mod != null and mod.can_inspect(node):
		buttons.add_child(_button(UiText.t("map.inspect"), inspect_here, 14))
	if mod != null and mod.can_deliver(node):
		buttons.add_child(_button(UiText.t("map.deliver"), deliver_here, 14))
	buttons.add_child(_button(UiText.t("map.extract_cancel"), cancel_extract, 14, UiPalette.Tier.MINOR))
	col.add_child(buttons)


## 287：撤离确认框上的【托付】—— 开托付屏（092 的保险箱屏）。开不了返回 false
func entrust_here() -> bool:
	cancel_extract()
	return flow.open_safe(_run.current_node())


## 336：撤离确认框上的【查验】—— 记一处，框重开（键没了）。返回记上没有
func inspect_here() -> bool:
	var node := _run.current_node()
	var got := flow.inspect_extract(node)
	if got.is_empty():
		return false
	_say_commissions(got, UiText.t("notice.inspected"))
	_open_confirm(node)
	return true


## 336：撤离确认框上的【交信】—— 信交出去当场算数，框重开。返回交了没有
func deliver_here() -> bool:
	var node := _run.current_node()
	var got := flow.deliver_letter(node)
	if got.is_empty():
		return false
	_say_commissions(got, "")
	_open_confirm(node)
	return true


## 记上的几份各报一句（进最近记录）：这一步做完了说办成 / 送达，没做完说 [param plain]
func _say_commissions(got: Array, plain: String) -> void:
	for row in got:
		var d := Commissions.def(StringName(String(row["id"])))
		var cname := Names.of(d)
		if bool(row.get("finished", false)):
			say(UiText.t("notice.commission_done") % cname)
		elif String(row.get("goal", "")) == "deliver_letter":
			say(UiText.t("notice.delivered") % cname)
		elif plain != "":
			say(plain)


## 193 §3.2：叠层（背包、撤离确认、暂停、规则卡）一打开就收掉浮窗 —— 叠层盖住了源，不一定还有鼠标事件来收
func _shade(alpha: float = 0.7, centered: bool = false) -> ColorRect:
	if _tip != null:
		_tip.hide_tip()
	return super(alpha, centered)


## 背包整理面板叠在地图上，再按一次收起。084：是能拖着走的浮窗，关掉再开还在上次放的位置
func toggle_bag() -> void:
	if _bag != null:
		_close_bag()
		_maybe_changed.call_deferred()     # LATER-01：在背包里打开了盒子，收起背包再弹
		return
	_open_bag(_run, null, say)     # 188：顶出来了、放不下、合成了 —— 走提示行
	var knob := _bag_knob()
	if knob.has_area():     # 作者 12-25：背包钮再按一次收起；窗压在它上面时先归窗
		var again := Button.new()
		again.name = "BagAgain"
		again.flat = true
		again.focus_mode = Control.FOCUS_NONE
		again.set_meta(ModalFocus.SKIP, true)
		again.position = knob.position
		again.size = knob.size
		again.pressed.connect(toggle_bag)
		_bag.add_child(again)
		_bag.move_child(again, 0)
	var panel := bag_panel() as InventoryPanelScript
	if panel != null:
		panel.vault = flow.meta.vault     # VAULT-01：展柜下面预览入藏能换几次
	if panel != null and panel.has_method("enable_earth_drag"):
		panel.call("enable_earth_drag")     # P07-1U：地图背包里拖盾时看大地守护变化
	if panel != null and flow.settings != null and flow.settings.p06_entrust:     # P06-1：右键生效的信使背囊 →「远程托付」
		panel.remote_entrust_why = flow.remote_entrust_why
		panel.remote_entrust = func() -> void:
			if _bag != null:
				_close_bag()
			flow.open_remote_entrust()
	if panel != null:
		panel.enable_roots(pull_roots)     # MAP06-B
		panel.enable_hull(BoardSlide.FLAT)     # MAP07-A
		if _roots_new:
			_roots_new = false
			_mark_roots()
	if panel != null and panel.has_method("enable_honor_preview"):
		panel.call("enable_honor_preview")     # LIVE-MARCUS-01：马库斯拖军功牌时预览落点变化（正式，不是马库斯什么也不做）


## 134（作者定）：地上双击 —— 背包开着就交给背包面板；没开就进包并打开背包（放不下只开背包、面板里提示）
func ground_double_clicked(uid: int) -> bool:
	if _bag != null or _confirm != null or _pause != null or _rules != null or _ask != null:
		return false
	return _ground_to_bag(uid)


## 084：还没走，重新打开这个点的最后一个界面（没拿完的战利品 / 还开着的搜索或商店 / 等着的事件或一场）。没有可开的返回 false
func reopen() -> bool:
	if _bag != null or _confirm != null or _pause != null or _rules != null or _ask != null:
		return false
	_view.clear_hover()
	var ok := flow.reopen_node()
	if not ok:
		var here := _run.current_node() if _run != null else null
		var closed_exit := here != null and NodeEvents.effective_type(here) == &"extract" and _countdown_closed(here)
		say(UiText.t("notice.extract_closed" if closed_exit else "notice.nothing_to_reopen"))     # 反馈 11-21
	return ok


func can_reopen() -> bool:
	return flow.can_reopen()


## 090（作者定）：Esc —— 开着什么就关什么（暂停菜单里的设置 → 暂停菜单 → 撤离确认 → 背包）；
## 什么都没开着就呼出暂停菜单。地图上的 Esc 总有事做
func escape() -> bool:
	if _close_book():
		return true
	if _pause_settings != null:
		return _pause_settings.escape()
	if _coach != null:
		_coach.next()     # 166：Esc 也是下一步
		return true
	if _rules != null:
		close_rules()
		return true
	if _ask != null:
		return true     # 240：开场一问得二选一，Esc 不替玩家选
	if _level_pick_panel != null and _level_pick_panel.layout_open():
		return true     # P07-1R：试摆窗开着，退出键归它（先取消拖动、再按才回选牌），选牌框不收
	if _joint_panel != null:
		close_joint()     # JOINT-02
		return true
	if _case_panel != null:
		close_case()     # ENVOY-01
		return true
	if _bag != null and ModalFocus.top_in(self) == _bag:
		toggle_bag()     # 清单 86：选牌时翻开的背包盖在上面，先收它
		return true
	if _level_pick != null:
		close_level_pick()     # 372：先收起来，点经验值管再开
		return true
	if _skip != null:
		close_skip_tutorial()     # 跳过确认页：Esc = 接着学
		return true
	if _recent != null:
		close_recent()     # §10：最近记录叠在暂停菜单上，先收它
		return true
	if _pause_book != null:
		close_pause_encyclopedia()
		return true
	if _pause != null:
		toggle_pause()
		return true
	if _confirm != null:
		if _confirm is MapPick:
			(_confirm as MapPick).back()
		elif not _confirm.has_meta("triad"):
			cancel_extract()
		return true
	if _bag != null:
		toggle_bag()
		return true
	toggle_pause()
	return true


## 090：暂停菜单开 / 关：继续（Esc）、设置、存档并回主菜单。开着的时候地图不响应点与快捷键
func toggle_pause() -> void:
	_leave_unsaved = false
	if _pause != null:
		close_pause_settings()
		close_pause_encyclopedia()
		close_recent()
		_pause.queue_free()
		_pause = null
		return
	notice_layer().clear_replies()     # 地图那一屏的告示不压在暂停窗上（UI替换美术 10-22）；要你知道的等窗关了接着说
	_pause = _shade(0.72, true)
	var panel := _modal_panel(UiText.t("map.pause_title"), 28)
	_pause.get_child(0).add_child(panel)
	var col := _vbox(12)
	panel.content.add_child(col)
	# UI替换美术：一列商店纸卷键，整宽一样宽（「继续」排第一、不另标色）
	col.add_child(ScrollKey.make(UiText.t("map.pause_resume"), toggle_pause))
	col.add_child(ScrollKey.make(UiText.t("map.pause_settings"), pause_settings))
	col.add_child(ScrollKey.make(UiText.t("map.pause_encyclopedia"), func(): pause_encyclopedia()))     # 114
	if _run != null and _run.chapter != null and not _run.chapter.rules.is_empty():
		col.add_child(ScrollKey.make(UiText.t("map.pause_rules"), func(): show_rules()))     # 091：再看一遍规则卡
	if not coach_steps().is_empty():
		col.add_child(ScrollKey.make(UiText.t("map.pause_coach"), replay_map_coach))     # 统一教程 C（方案 §3.6）：重看这一段的地图教程，不改进度和奖励
	if not NoticeLayer.history().is_empty():
		col.add_child(ScrollKey.make(UiText.t("map.pause_recent"), show_recent))     # 局内界面布局方案 §10：最近记录
	if can_skip_tutorial():
		col.add_child(ScrollKey.make(UiText.t("map.pause_skip_tutorial"), show_skip_tutorial))     # 统一教程 F（方案 §8.2）
	col.add_child(ScrollKey.make(UiText.t("map.pause_main_menu"), leave_to_menu))     # 166：进点自动存档；这里回去之前也静默存一次


func pause_open() -> bool:
	return _pause != null


## 清单 172：存档写不进去时头一下先不走、说一句；再点一次才不存就走
var _leave_unsaved := false


func leave_to_menu() -> void:
	if flow.screen == GameFlow.Screen.MAIN_MENU or flow.save_and_quit(_leave_unsaved) or _leave_unsaved:
		return
	_leave_unsaved = true
	warn(UiText.t("map.leave_unsaved"))


#region 统一教程 F（方案 §8.2）：局内暂停菜单的「跳过剩余教程」—— 和基地出征页同一张确认页；确认走开场一问【不需要】那条路
## （[method GameFlow.decline_tutorial]：这一局悄悄结束、不记场次、补没领的固定奖励、回基地）
var _skip: Control = null


## 这一局是教程、教程还没全通
func can_skip_tutorial() -> bool:
	return _run != null and _run.chapter != null and flow.tutorial_gate() != null and flow.tutorial_chapters().any(func(c: ChapterDef) -> bool: return c.id == _run.chapter.id)


func show_skip_tutorial() -> void:
	if _skip != null or not can_skip_tutorial():
		return
	_skip = skip_tutorial_page(confirm_skip_tutorial, close_skip_tutorial, true)
	_skip.z_index = 20     # 压在暂停菜单上面


func skip_tutorial_open() -> bool:
	return _skip != null


func confirm_skip_tutorial() -> void:
	close_skip_tutorial()
	if _pause != null:
		toggle_pause()
	flow.decline_tutorial()


func close_skip_tutorial() -> void:
	if _skip != null:
		_skip.queue_free()
		_skip = null
#endregion


## 暂停菜单「重看教程」：关掉暂停菜单，从头放这一章的地图教程（看过也放）
func replay_map_coach() -> bool:
	if _pause != null:
		toggle_pause()
	return show_coach(true)


## 090：暂停菜单里的「设置」：设置屏嵌进暂停菜单（它的「返回」回暂停菜单，不回主菜单 —— 一局还在）
func pause_settings() -> void:
	if _pause == null or _pause_settings != null:
		return
	_pause_settings = _embed_in_pause(SettingsScreenScript, GameFlow.Screen.SETTINGS, {}, close_pause_settings)


func close_pause_settings() -> void:
	if _pause_settings != null:
		_pause_settings.queue_free()
		_pause_settings = null
	refresh_backdrop()     # 091：设置里可能换了底色
	_refresh_hud()     # 日晷读数、数字写法可能改了
	apply_debug_mode()     # 150 补 2：设置里可能开关了调试模式


func settings_open() -> bool:
	return _pause_settings != null


## 114：暂停菜单里的「百科」：和设置同款嵌法（「返回」回暂停菜单；Esc 先关它）
func pause_encyclopedia(page: String = "") -> void:
	if _pause == null or _pause_book != null:
		return
	_pause_book = _embed_in_pause(EncyclopediaScreenScript, GameFlow.Screen.ENCYCLOPEDIA, {"page": page} if page != "" else {}, close_pause_encyclopedia)


func close_pause_encyclopedia() -> void:
	if _pause_book != null:
		_pause_book.queue_free()
		_pause_book = null


func encyclopedia_open() -> bool:
	return _pause_book != null


## 090 / 114：把一屏嵌进暂停菜单（设置、百科）：它的「返回」回暂停菜单，不回主菜单 —— 一局还在
func _embed_in_pause(script: GDScript, screen_id: int, payload: Dictionary, on_close: Callable) -> GameScreen:
	var s = script.new()
	s.screen = screen_id
	s.flow = flow
	s.font = font
	s.back = on_close
	_pause.add_child(s)
	s.open(payload)
	ModalFocus.open(s, false)
	return s


## 218 补充一：调试台里「下一次再放」的那几种教程 → 按钮上的屏名
const REPLAY_LATER := {&"battle": "战斗", &"bag": "背包", &"prebattle": "战前"}


## 226 批四：规则纸的内边距（左右让开纸的毛边）


## 有规则卡的图 → 它的百科页，卡上多一颗【看百科】
const RULE_PAGES := {&"thunder_ridge": "map_ridge", &"sunken_mine": "map_mine", &"frozen_ford": "map_ford", &"tangled_wood": "map_wood", &"stranded_hulk": "map_hulk", &"post_road": "map_post_road"}


## 091：「本图规则」卡：章节写的 ≤ 3 条，一页；[param first] = 第一次进这一章弹的（关掉时记住看过了）
func show_rules(first: bool = false) -> void:
	if _rules != null or _run == null or _run.chapter == null or _run.chapter.rules.is_empty():
		return
	_rules_first = first
	_rules = _shade(0.72, true)
	var panel := _modal_panel(UiText.t("map.rules_title") % Names.of(_run.chapter), 28)
	_rules.get_child(0).add_child(panel)
	var col := _vbox(12)
	panel.content.add_child(col)
	# 226 批四：几条规矩写在一张羊皮纸上（浅底墨字），「知道了」在纸下面
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, RULES_PAPER_PAD.x, RULES_PAPER_PAD.y, RULES_PAPER_PAD.x, RULES_PAPER_PAD.y)
	paper.name = "RulesPaper"
	col.add_child(paper)
	var lines := _vbox(12)
	paper.add_child(lines)
	var ctx := TextTemplate.context_for(_run)     # 112：规则卡也过占位符（{item:…} 按稀有度上色）
	var rules := _run.chapter.rule_lines()
	for i in rules.size():
		lines.add_child(UiTheme.rich_block(560, 15, "%d. %s" % [i + 1, TextTemplate.render(rules[i], ctx)]))
	# 226 批二：末尾那两句（「看不懂的词……百科」「暂停菜单里能再看」）删了
	var ok := ScrollKey.primary(UiText.t("map.rules_ok"), close_rules)     # 乙 石刻：主键（纸卷 + 蜡封）
	var keys := UiTheme.hbox(24)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	var page: String = RULE_PAGES.get(_run.chapter.id, "")
	if page != "" and HoverTip.open_codex.is_valid():
		keys.add_child(ScrollKey.make(UiText.t("intro.codex"), HoverTip.open_codex.bind(page)))
	keys.add_child(ok)


func close_rules() -> void:
	if _rules == null:
		return
	_rules.queue_free()
	_rules = null
	if _rules_first:
		_rules_first = false
		flow.mark_rules_seen()
	_maybe_coach.call_deferred()     # 166：规则卡收起来才轮到教程


## 反馈：地图缩放全局沿用 —— 记进设置并存盘（0 = 回到自动）
func _remember_zoom(z: float) -> void:
	if flow == null or flow.settings == null:
		return
	flow.settings.map_zoom = GameSettings.normalize_zoom(z)
	flow.save_settings()


func rules_open() -> bool:
	return _rules != null


## 240：开场一问 —— 规则卡同款：压暗 + 铜框 + 羊皮纸，两把石刻键【需要】【不需要】并排
func show_tutorial_ask() -> void:
	if _ask != null or _run == null:
		return
	_ask = _shade(0.72, true)
	_ask.name = "TutorialAsk"
	var panel := _modal_panel(UiText.t("tut_ask.title"), 28)
	_ask.get_child(0).add_child(panel)
	var col := _vbox(16)
	panel.content.add_child(col)
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, RULES_PAPER_PAD.x, RULES_PAPER_PAD.y, RULES_PAPER_PAD.x, RULES_PAPER_PAD.y)
	paper.name = "TutorialAskPaper"
	col.add_child(paper)
	paper.add_child(UiTheme.rich_block(520, 16, UiText.t("tut_ask.body")))
	var keys := _hbox(24)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	keys.add_child(ScrollKey.primary(UiText.t("tut_ask.yes"), accept_tutorial))
	keys.add_child(ScrollKey.make(UiText.t("tut_ask.no"), decline_tutorial))


func tutorial_ask_open() -> bool:
	return _ask != null


## 240：【需要】—— 记下问过、关卡，教程接着走
func accept_tutorial() -> void:
	if _ask == null:
		return
	_close_ask()
	flow.accept_tutorial()
	_maybe_coach.call_deferred()     # 卡收起来才轮到教程


## 240：【不需要】—— 这一局悄悄收掉，直接去开局屏（[method GameFlow.decline_tutorial]）
func decline_tutorial() -> void:
	if _ask == null:
		return
	_close_ask()
	flow.decline_tutorial()


func _close_ask() -> void:
	_ask.queue_free()
	_ask = null
#endregion


#region 接线：RunState 与 NodeEvents 的信号写进日志
func _adopt() -> void:
	NoticeLayer.claim_history(_run.get_instance_id())     # §10：最近记录只记这一局的（读档 = 新实例，从空的开始）
	_view.chapter_motes.select_chapter(_run.chapter.id if _run.chapter != null else &"")
	_view.skin = _run.chapter.map_skin if _run.chapter != null else &""     # 每章一张手绘底图
	_view.graph = _run.map
	_view.current_id = _run.travel.current_id if _run.phase != RunState.Phase.PICK_SPAWN else -1
	_open_view()
	_view.reachable = {}
	_view.bold_route = -1
	_view.spawn_mask = _run.phase == RunState.Phase.PICK_SPAWN     # 096：挑出生点时全图蒙灰，只露出生点
	_sync_station()
	_run.travel.moved.connect(_on_moved)
	_run.ice_broke.connect(_on_ice_broke)
	_run.night_told.connect(_on_night)     # NIGHT-01
	_run.events.shop_shut.connect(func(_n: MapNode) -> void: _on_night("night.shut"))
	_run.travel.waited.connect(func(actions: int):
		_note("　原地等待：%s −%d" % [Glossary.COUNTDOWN_WORD, actions])
		_after_move())
	_run.travel.refused.connect(_on_refused)
	var lvm := _run.modules.get(LevelModule.ID) as LevelModule
	if lvm != null:
		lvm.leveled.connect(func(_lv: int): _maybe_level_pick.call_deferred())     # 372：在地图上升了级（走进更深一环）
		lvm.still_returned.connect(func(cid: StringName):     # FACTION-05：静思的牌出不了，退回跳过
			var bd := _run.buff_defs.get(cid, null) as RunBuffDef
			_hud_host.notice(UiText.t("still.back") % (Names.of(bd) if bd != null else String(cid)), false))
		lvm.gifted.connect(_on_card_gift)     # 作者 12-05：牌直接给的道具：弹窗，东西在地上
		lvm.picked.connect(_on_card_picked)     # 日神【奇迹】：换了哪件说一声
	_run.item_changed.connect(func(): _maybe_changed.call_deferred())     # TRANSFORM-01
	var belt := _run.modules.get(BeltModule.ID) as BeltModule
	if belt != null:
		belt.used.connect(func(sid: StringName):     # 大地之神【穿行】：备好了就把 3 个点距离之内的点标出来
			if sid == EarthHeavenPerk.WALK_SKILL:
				say(UiText.t("map.earth_walk_pick") % EarthHeavenPerk.WALK_RANGE)
			_after_move())
	var problems: Array[String] = []
	_hud_host.debug = debug_mode()     # 150 补 2
	_hud_host.setup(_run, self, HudLayout.load_for("map", problems))     # 150
	for p in problems:
		_note("[color=#f0ad4e]　读数布局：%s[/color]" % p)
	_run.wallet.changed.connect(func(_b: int, _d: int, _r: StringName): _refresh_hud())
	_run.vitality.changed.connect(func(_c: int, _m: int, _d: int, _r: StringName): _refresh_hud())
	_run.storage.changed.connect(_refresh_hud)
	_run.board.changed.connect(_on_load_changed)     # 背包轻了、重了：每步花几点跟着变
	_run.encumbrance_changed.connect(func(lv: int):     # 129
		_refresh_hud()
		if _run.encumbrance != null:
			_note("负重变成「%s」%s" % [_run.encumbrance.name_of(lv), "：" + _run.encumbrance.effect_text(lv) if lv > 0 else ""])
			_hud_host.notice(UiText.t("notice.encumbrance") % _run.encumbrance.name_of(lv)))
	_run.module_enabled_changed.connect(func(_mid: StringName, _enabled: bool):
		_refresh_hud()
		_refresh_erosion_view()
		_refresh_hunter_marks()
		_refresh_skills())
	var buff_mod := _run.modules.get(BuffModule.ID) as BuffModule     # 101：一局里拿到的 buff 在模块里
	if buff_mod != null:
		buff_mod.buffs_changed.connect(_refresh_hud)
	var food_mod := _run.modules.get(FoodModule.ID) as FoodModule     # 458：吃下 / 过期的食物，顶栏状态牌跟着刷
	if food_mod != null:
		food_mod.food_changed.connect(_refresh_hud)
	var comm := CommissionModule.of(_run)     # GUILD-01：标着的足迹、歇脚处；走到了说一句看见什么
	if comm != null:
		comm.marked.connect(_refresh_kit_marks)
		comm.said.connect(func(text: String): _hud_host.notice(text))
	if CargoModule.of(_run) != null:     # CARGO-01
		CargoModule.of(_run).changed_state.connect(func() -> void: _sync_station.call_deferred())
		CargoModule.of(_run).said.connect(func(text: String): _hud_host.notice(text))
	if PackBagModule.of(_run) != null:     # BAG-PACK-04：井口袋掉了东西
		PackBagModule.of(_run).said.connect(func(text: String): _hud_host.tell(text))
	if JointModule.of(_run) != null:
		JointModule.of(_run).noticed.connect(func(text: String): _hud_host.notice(text))     # JOINT-05：见到缺件
	var spec := SpecialtyModule.of(_run)     # FACTION-01
	if spec != null:
		spec.updated.connect(func():
			_refresh_hud()
			_tell_route(spec))
	var garden := GardenModule.of(_run)     # GARDENER-02：田、种子、料理
	if garden != null:
		garden.garden_changed.connect(_on_garden)
		garden.matured.connect(func(crops: Array[ItemInstance]):
			_hud_host.notice(UiText.t("garden.matured") % UiText.t("tip.list_sep").join(crops.map(func(i: ItemInstance) -> String: return Names.of(i.def)))))
		garden.spread.connect(func(events: Array[Dictionary]):     # GARDENER-04
			for e in events:
				var host := e["host"] as ItemInstance
				_hud_host.notice(UiText.t("fungus.grew") % Names.of_item(e["bag"]) if host == null else UiText.t("fungus.infected") % [Names.of_item(host), FungusBag.host_weight(host)]))
		garden.carried.connect(func(crop: StringName): _hud_host.notice(UiText.t("garden.carried") % Names.of(_run.items.get_def(crop))))
	# 082：技能按钮与信力
	_run.skills.changed.connect(func():
		_refresh_skills()
		_refresh_hud())
	var countdown := _run.modules.get(CountdownModule.ID) as CountdownModule     # 101：倒计时是一局的模块，数与信号都在它身上
	if countdown != null and not countdown.paused and countdown.penalty_steps() > 0:     # 094：超带换的倒计时
		_note("[color=#f0ad4e]　带入超出预算 %d：倒计时 −%d[/color]" % [countdown.over_value(), countdown.penalty_steps()])
	for note in flow.take_notes():     # 088：开局拿到的特殊道具（望远镜）等通知
		_note("[color=#f0ad4e]　%s[/color]" % note)
	_run.faith_power.changed.connect(func(_id: StringName, _p: int):
		_refresh_hud())
	_refresh_skills()
	var node_storage := _run.modules.get(NodeStorageModule.ID) as NodeStorageModule     # 101：按点暂存是一局的模块，信号在它身上
	if node_storage != null:
		node_storage.dropped.connect(func(node_id: int, items: Array):
			_note("　离开点 %d：地上的 %s留在了那里（回来能拿）" % [node_id, StorageWarning.describe(items)]))
		node_storage.restored.connect(func(node_id: int, items: Array):
			_note("　回到点 %d：留在这里的 %d 件回到了地上" % [node_id, items.size()]))
	_run.loot_cleared.connect(_after_move)     # 084：没拿的战利品没了（拿完了、或走了），「回到这个点」跟着灰
	var crafting := _run.modules.get(CraftingModule.ID) as CraftingModule     # 101：合成是一局的模块
	if crafting != null:
		crafting.done.connect(func(detail: Dictionary):
			for line in detail.get("log", []):
				_note("　" + String(line)))
	# 猎手（071）：进了感知范围提示一句；动了就重画标记；被赶回上一个点。140 R-23：直接接猎手系统
	if _run.retained_hunters != null:
		_run.retained_hunters.sensed.connect(func(h: Hunter):
			var def: HunterDef = _run.retained_hunters.def_of(h)
			var seen := _run.retained_hunters.visible_hunters().has(h)
			_note("[color=#d9534f]　附近有动静……%s[/color]" % ("（" + def.display_name + "）" if def != null and seen else ""))
			_hud_host.notice(UiText.t("notice.hunter_sensed"), true))
		_run.retained_hunters.hurried.connect(func(_h: Hunter): _hud_host.notice(UiText.t("hunter.greed"), true))     # BAG-PACK-01
		_run.retained_hunters.heard.connect(func(_h: Hunter): _hud_host.notice(UiText.t("chest.heard"), true))     # CHEST-01
		_run.retained_hunters.told.connect(func(key: String): _hud_host.notice(UiText.t(key), true))     # HUNTER-04
		_run.retained_hunters.nudged.connect(func(inst: ItemInstance): _hud_host.notice(UiText.t("errand.nudged") % Names.of_item(inst)))
		_run.retained_hunters.changed.connect(_refresh_hunter_marks)
		_run.retained_hunters.player_expelled.connect(func(to: int):
			_note("[color=#d9534f]　被赶回了点 %d[/color]" % to)
			_hud_host.notice(UiText.t("notice.expelled"), true)
			_view.current_id = to
			_after_move())
	var meal := _run.modules.get(MealModule.ID) as MealModule     # 355：饱腹快没了提醒一次；没了说一句（加成失效）
	if meal != null:
		meal.warned.connect(func(left: int): _hud_host.notice(UiText.t("notice.meal_warn") % left, true))
		meal.ended.connect(func(): _hud_host.notice(UiText.t("notice.meal_end"), true))
	var roots := RootModule.of(_run)
	if roots != null:
		roots.grown.connect(_on_rooted)
		roots.gathered.connect(_on_gathered)
	var chill := ChillModule.of(_run)
	if chill != null:
		chill.chilled.connect(_on_chilled)
		_run.item_destroyed.connect(_on_warmer_burned)
	# 侵蚀（075）：预警、推进、结算了、终局 —— 都写进日志，地图上垫色。直接接侵蚀场
	var field := _run.travel.retained_erosion
	if field != null:
		field.warned.connect(func(band: int, left: int):
			_note("[color=#f0ad4e]　侵蚀预警：第 %d 档还有 %d 步就被侵蚀[/color]" % [band, left])
			_hud_host.notice(UiText.t("notice.erosion_warned") % left, true)
			_refresh_erosion_view())
		field.advanced.connect(func(bands: int):
			_note("[color=#d9534f]　侵蚀推进：最外 %d 档已被侵蚀[/color]" % (bands + 1))
			_hud_host.notice(UiText.t("notice.erosion_advanced"))
			_refresh_erosion_view()
			_refresh_hud())
		field.applied.connect(func(node: MapNode, detail: Dictionary):
			var bits: Array[String] = []
			if int(detail.get("vitality", 0)) > 0:
				bits.append("体力 -%d" % int(detail["vitality"]))
			if int(detail.get("money", 0)) > 0:
				bits.append("钱 -%d" % int(detail["money"]))
			for name_ in detail.get("items", []):
				bits.append("「%s」烂掉了" % name_)
			for line in detail.get("log", []):
				bits.append(String(line))
			_note("[color=#d9534f]　侵蚀区（点 %d，深 %d 层）：%s[/color]" % [node.id, int(detail.get("depth", 0)), "，".join(bits)]))
		_run.item_destroyed.connect(func(inst: ItemInstance, why: StringName):
			if why != HandWarmer.REASON:
				_hud_host.notice(UiText.t("erosion.item_destroyed") % Names.of(inst.def), true))     # 320 A9：永久损毁要看得见
		field.total_reached.connect(func():
			_note("[color=#d9534f]　全图都被侵蚀了：快撤[/color]")
			_hud_host.notice(UiText.t("notice.erosion_total"), true))
	_refresh_erosion_view()
	# 绝对距离：把布局坐标按环距归一后交给 core（core 不认识布局）—— 大地之神【穿行】量「几个点的距离」、猎手的绝对度量都用它
	_run.map_positions = _view.unit_positions()
	if _run.retained_hunters != null and _run.retained_hunters.metric != null and _run.retained_hunters.metric.mode == MapMetric.ABSOLUTE:
		_run.retained_hunters.metric.set_positions(_run.map_positions)
	_refresh_hunter_marks()
	_refresh_parcel_clue()
	var ev := _run.events
	ev.rewarded.connect(func(n: MapNode, amount: int): _note("　进账 %d 币" % P07BattleReceipt.log_amount(_run, n, amount)))     # P07-L1-15：候选开着写钱包实收
	ev.ticket_won.connect(func(_n: MapNode, id: StringName):     # 作者 11-28：券直接进券夹，看不见掉落就提示一句
		_hud_host.notice(UiText.t("notice.ticket_won") % Names.of(_run.items.get_def(id)), false))
	ev.revealed.connect(func(n: MapNode, type: StringName):
		_note("　点 %d 是个「?」：原来是 %s" % [n.id, MapNodeStyle.of(type)["label"]])
		_view.queue_redraw())
	var field_bags := FieldBagModule.of(_run)
	if field_bags != null and not field_bags.looked.is_connected(_on_field_looked):
		field_bags.looked.connect(_on_field_looked)
	ev.type_changed.connect(func(n: MapNode, type: StringName):
		_note("　点 %d 变成了%s点" % [n.id, MapNodeStyle.of(type)["label"]])
		_view.queue_redraw())
	ev.battle_skipped.connect(func(n: MapNode): _note("　溜走了：点 %d 那一场没打" % n.id))     # 136：脱身
	ev.battle_retreated.connect(func(n: MapNode): _note("　退回了：点 %d 那一场先不打，敌人还在" % n.id))     # 248
	ev.battle_finished.connect(func(n: MapNode, result: BattleResult, won: bool):
		var who := enemy_preview(n.id).get_slice("　", 0)
		_note("　打 %s：%s，%.1f 秒" % [who if who != "" else "敌人", "赢了" if won else ("平局，按输算" if result.is_draw() else "输了"), result.duration_sec()]))
	ev.search_closed.connect(func(_n: MapNode, _haul: GridInventory, why: StringName): _note("　" + search_end_text(why)))
	ev.search_opened.connect(func(n: MapNode, ses: SearchSession):
		_demo_search = ses if EmptySlotDemo.is_normal_search(_run, n, ses) else null)
	ev.search_closed.connect(func(_n: MapNode, _haul: GridInventory, why: StringName): _maybe_offer_demo(why))
	ev.rested.connect(func(_n: MapNode, got: int): _note("　休息：体力 +%d" % got))
	ev.extract_reached.connect(func(_n: MapNode, fee: int):
		_note("　到了撤离点%s：按「撤离」结束这一局" % ("（付费：%d 币，%s）" % [fee, "付得起" if _run.wallet.can_afford(fee) else "钱不够"] if fee > 0 else ""))
		_hud_host.notice(UiText.t("notice.at_extract_paid") % fee if fee > 0 else UiText.t("notice.at_extract")))
	if Gambler.active(_run) and not flow.bet_settled.is_connected(_on_bet_settled):
		flow.bet_settled.connect(_on_bet_settled)
	_run.phase_changed.connect(func(_p: int, why: StringName):
		if why == &"time_out":
			_note("[color=#d9534f]　倒计时归零：行动失败。托付出去的照样带出[/color]")
		_view.spawn_mask = _run.phase == RunState.Phase.PICK_SPAWN     # 096：挑完出生点遮罩撤掉
		_refresh_hud()
		_refresh_skills())     # 挑完出生点技能才能用：按钮跟着阶段亮
	if countdown != null:
		countdown.given.connect(_refresh_hud)     # HOUR-BOSS-03
		countdown.notice.connect(func(text: String):
			_note("[color=#d9534f]　" + text + "[/color]")     # 092
			_hud_host.notice(text, true))     # 186：撤离点关了
	var safe := _run.modules.get(SafeModule.ID) as SafeModule     # 101：保险箱是一局的模块，信号在它身上
	if safe != null:
		safe.closed.connect(func(n: int):
			_note("[color=#c8a2ff]　托付出去 %d 件：交给接应的人，拿不回来了[/color]" % n)
			_hud_host.notice(UiText.t("notice.safe_closed") % UiText.count(n, "unit.item")))
	var altar := _run.modules.get(AltarModule.ID) as AltarModule     # 101：神坛是一局的模块，信号在它身上
	if altar != null:
		altar.noted.connect(func(text: String):
			_note("[color=#f0ad4e]　" + text + "[/color]")
			_hud_host.notice(text)     # 186：神坛的话原样（信仰系统生成）
			_refresh_hud())     # 093
		altar.item_blessed.connect(func(_i: ItemInstance, _f: StringName): _refresh_hud())     # 095
	_rebuild_routes()
	_after_move()
	if _run.phase == RunState.Phase.PICK_SPAWN:
		_say("%s　种子 %d：%d 个点。挑一个出生点（绿圈的「生」）开始" % [
			_run.chapter.display_name, _run.run_seed, _run.map.node_count()])
		super.say(UiText.t("map.pick_spawn"))     # 226 批二：蒙层上那句挪到告示卷轴
	else:
		_say("%s　种子 %d：在点 %d 上（小兵棋子是你），已走 %d 步。点相邻的点走一步；B 开背包" % [
			_run.chapter.display_name, _run.run_seed, _run.travel.current_id, _run.travel.clock.total])


## 184：走一步的动画（棋子跳、镜头跟）跟着换屏淡入的开关
func _animate_moves() -> bool:
	return GameDirector.fades_allowed and flow.settings != null and flow.settings.ui_fades


var _count_told := 0


func _on_moved(intent: MoveIntent, first_visit: bool) -> void:
	_view.current_id = intent.to_id
	_view.animate_moves = _animate_moves()
	_view.hop_from(intent.from_id, intent.kind == MoveIntent.TELEPORT)     # 184：棋子从旧点跳过来
	_view.follow_current(_view.animate_moves)     # 作者 11-28：人出了中央三分之一，镜头跟着这一跳带回来
	var n := _run.map.get_node(intent.to_id)
	var what: String = MapNodeStyle.of(n.type)["label"]
	if intent.kind == MoveIntent.TELEPORT:
		_note("[color=#b38cff]⇢ %d %s，传送（花 %d 点）%s[/color]" % [intent.to_id, what, _run.travel.last_cost, "" if first_visit else "，这里用过了"])
	else:
		_note(("→ %d %s（花 %d 点）" if first_visit else "→ %d %s，穿行（花 %d 点，这里用过了）") % [intent.to_id, what, _run.travel.last_cost])
	var cd := CountdownModule.of(_run)
	if cd != null and cd.has_countdown() and cd.left() > 0 and cd.left() <= 5:
		_note("[color=#d9534f]　%s只剩 %d！[/color]" % [Glossary.COUNTDOWN_WORD, cd.left()])
		var mark := 2 if cd.left() <= 2 else 5     # NOTICE-01：剩 5 步、剩 2 步各说一次，中间的看日晷
		if mark != _count_told:
			_count_told = mark
			_hud_host.notice(UiText.t("notice.countdown") % cd.left(), true)
	else:
		_count_told = 0
	_after_move()


## 侵蚀在地图上：被侵蚀的档垫色、快被侵蚀的那一档闪红环
func _refresh_erosion_view() -> void:
	if _run == null or _view == null:
		return
	var f: ErosionField = _run.travel.erosion if _run.travel != null else null
	if f == null:
		_view.erosion = {}
		return
	var warn_ := f.next_band() if f.actions_left() >= 0 and f.actions_left() <= f.mechanic.warn_lead_actions else -1
	_view.erosion = {"eroded": f.eroded_bands, "warn": warn_}


## 134：这个点上看得见的猎手各一行「名字：输了会怎样」—— 被它感知之后才写档（[HunterSystem.loss_hint]）
func _hunter_tip(id: int) -> String:
	if _run == null or _run.hunters == null:
		return ""
	var lines: Array[String] = []
	for h in _run.hunters.visible_hunters():
		if h.node_id != id:
			continue
		var def: HunterDef = _run.hunters.def_of(h)
		var hint := _run.hunters.loss_hint(h)
		lines.append("[color=#d9534f]%s[/color]%s" % [Names.of(def) if def != null else "?", UiText.t("map.hunter_loss") % hint if hint != "" else ""])
		var rush := _run.hunters.greed_hint(h)     # BAG-PACK-01
		if rush != "":
			lines.append("[color=#d9534f]%s[/color]" % rush)
		if debug_mode() and _run.hunters.chase_percent() > 0:     # 320 A10 开发诊断：追击多走 / 原有移动
			lines.append("[color=#8a8a8a]chase %d / %d · %d%%[/color]" % [h.chased, h.moved, h.chase])
	var other := ErrandHunter.of(_run)
	if other != null and other.node_id == id:
		lines.append("%s%s%s" % [ErrandHunter.title(_run, other), UiText.t("tip.colon"), ErrandHunter.tip(other)])
	return "\n".join(lines)


## 地图上画谁：看得见的猎手（一直可见的、进了 near_range 的、进了侦察距离的）
func _refresh_hunter_marks() -> void:
	if _run == null or _view == null:
		return
	var marks: Array = []
	if _run.hunters != null:
		for h in _run.hunters.visible_hunters():
			var def: HunterDef = _run.hunters.def_of(h)
			marks.append({"node": h.node_id, "label": Names.of(def) if def != null else "?"})
		var other := ErrandHunter.of(_run)     # HUNTER-04
		if other != null:
			marks.append({"node": other.node_id, "label": ErrandHunter.title(_run, other)})
	_view.hunters = marks


## P06-4 r2：地图协会的遗失包裹线索（默认没有，一律静默）
func _refresh_parcel_clue() -> void:
	if _run == null or _view == null:
		return
	_view.parcel_tag = UiText.t("parcel.title")
	_view.parcel_clue = flow.parcel_clue()


## P06-4 r2：结案标记的那个点悬停多一段：是遗失包裹、附近看得见的战斗点（不说里面有什么）
func parcel_tip(id: int) -> String:
	var c := flow.parcel_clue() if _run != null else {}
	if String(c.get("level", "")) != P06ParcelTrip.CLUE_CASE or int(c.get("node", -1)) != id:
		return ""
	var risk: Dictionary = c.get("risk", {})
	var parts: Array[String] = []
	for t in ["battle", "elite"]:
		if int(risk.get(t, 0)) > 0:
			parts.append(UiText.t("parcel.risk_" + t) % int(risk[t]))
	var line := UiText.t("parcel.risk") % UiText.t("parcel.risk_sep").join(parts) if not parts.is_empty() else UiText.t("parcel.risk_none")
	return UiText.t("parcel.marked") + "\n" + line


func _after_move() -> void:
	if _run == null or _view == null:
		return
	_sync_station()
	var reach := {}
	var cost := {}
	var teleport := {}
	if _run.phase == RunState.Phase.ON_MAP:
		for id in _run.travel.available_moves():
			reach[id] = true
			# 184：墨路上的「计二步」与传送签 —— 和悬停预览（129）同一份算法
			var intent := MapNavigator.resolve_step(_run.map, _run.travel.current_id, id)
			cost[id] = _step_cost(intent)
			if intent != null and intent.kind == MoveIntent.TELEPORT:
				teleport[id] = true
		if EarthHeavenPerk.walk_armed(_run) and not _run.map_positions.has(_run.travel.current_id):
			_run.map_positions = _view.unit_positions()     # 坐标没注入（或图换了）：补上
		for id in EarthHeavenPerk.walk_targets(_run):     # 大地之神【穿行】攒着：3 个点距离之内的都标成能去（不用有路；传送签）
			if not reach.has(id):
				reach[id] = true
				cost[id] = 1
				teleport[id] = true
	_view.home_id = _run.travel.history[0] if not _run.travel.history.is_empty() else -1
	_view.reachable = reach
	_view.reach_cost = cost
	_view.reach_teleport = teleport
	_view.animate_moves = _animate_moves()
	# 镜头跟人在 [method _on_moved]（作者 11-28 改回 184 的「出了中央三分之一就带回来」）；空格回正、按住锁住
	_view.queue_redraw()
	_refresh_hud()
	_refresh_hunter_marks()
	if _run.character_id == &"astrologer":
		if _has_guide() and _map_available() and GuideRoute.on_map(_run) and not flow.save():
			_say(UiText.t("role.route_unsaved"))
	_refresh_skills()     # ROLE-ACTIONS-01：取货额度、星路进度跟着每一步变（原来只有占星师跟着刷）
	_refresh_parcel_clue()
	_maybe_level_pick()     # 372：走进更深一环升了级
	_maybe_changed.call_deferred()
	_maybe_dig.call_deferred()     # 大地之神【发掘】还欠着（叠层收掉回到地图）
	_refresh_stay()     # P07-L1-16
	_refresh_probe()     # P07-L1-18
	_maybe_bet.call_deferred()
	_maybe_hint.call_deferred()     # HINT-01


func _step_cost(intent: MoveIntent) -> int:
	return _run.travel.cost_of(intent) if intent != null else 1


## 人没动、花费变了（丢了东西、捡重了、负重上限变了）：墨路上的「计二步」重算。能去哪几个点不在这里改
func _refresh_step_cost() -> void:
	if _run == null or _view == null or _run.phase != RunState.Phase.ON_MAP or _view.current_id != _run.travel.current_id:
		return
	var moves := _run.travel.available_moves()
	var cost := _view.reach_cost.duplicate()
	for id: int in cost:
		if moves.has(id):     # 【穿行】标出来的远处点不走路，照旧
			cost[id] = _step_cost(MapNavigator.resolve_step(_run.map, _run.travel.current_id, id))
	_view.reach_cost = cost


func _on_load_changed() -> void:
	_refresh_step_cost()
	_marks.sync()


## P07-L1-16：脱身后还站在固定战点上 =「已脱身 · 敌人仍在」+「再次挑战」；走开了、又等着开打了就收掉
var _stay: P07EncounterActionsStay = null


func _refresh_stay() -> void:
	var here := P07EncounterActions.stay_node(_run) if _run != null else null
	if here == null:
		if _stay != null and is_instance_valid(_stay):
			_stay.queue_free()
		_stay = null
		return
	if _stay == null or not is_instance_valid(_stay):
		_stay = P07EncounterActionsStay.new(flow)
		add_child(_stay)


## P07-L1-18：站在目标旁边、持探头 = 底部「探头」那块；每次刷新按现在的样子重建（付过、走开、目标打完就变或收掉）
var _probe: P07AndreusTenProbe = null


func _refresh_probe() -> void:
	if _probe != null and is_instance_valid(_probe):
		_probe.queue_free()
	_probe = null
	if _run != null and P07AndreusTenProbe.wanted(_run):
		_probe = P07AndreusTenProbe.new(flow)
		add_child(_probe)


## P07-L1-18：地图上那块「探头」（测试看；没有 = null）
func probe_box() -> P07AndreusTenProbe:
	return _probe if _probe != null and is_instance_valid(_probe) and not _probe.is_queued_for_deletion() else null


## P07-L1-16：地图上那块「已脱身」（测试看；没有 = null）
func stay_box() -> P07EncounterActionsStay:
	return _stay if _stay != null and is_instance_valid(_stay) and not _stay.is_queued_for_deletion() else null


func _on_node_pressed(id: int, button: int, _shift: bool) -> void:
	if button == MOUSE_BUTTON_RIGHT and not _covered():
		_marks.flag(id)
		return
	if button != MOUSE_BUTTON_LEFT or _bag != null or _confirm != null or _pause != null or _rules != null or _ask != null:
		return
	if _run.phase == RunState.Phase.PICK_SPAWN:
		if not pick_spawn(id):
			say(UiText.t("notice.pick_spawn"))
	elif id == _view.current_id:
		_walk.clear()
		# 090（作者定）：点当前节点 = 打开被收起的界面（同「回到这个点」）
		if not parcel_actions():
			reopen()
	elif not _walk.is_empty():
		_walk.clear()     # 277 第 3 条：连走途中再点 = 停下（这一下不另走）
	elif show_bet(id):
		pass     # 赌徒：先押下一手，押定了接着走
	elif not _run.travel.available_moves().has(id) and EarthHeavenPerk.walk_targets(_run).has(id):
		flow.earth_walk(id)     # 大地之神【穿行】：不相邻的直接传过去
	elif oneway_warn_due(id):
		open_oneway_warn(id)     # MAP03-A：这一步切断免费撤离、钱又不够付费点，先问一句
	else:
		_after_oneway(id)


## 图上面盖着别的
func _covered() -> bool:
	return _bag != null or _confirm != null or _pause != null or _rules != null or _ask != null


func _after_oneway(id: int) -> void:
	if ground_warn_due():
		open_ground_warn(id)     # 作者 2026-11-19：地上还有东西，先问一句
	else:
		_go_toward(id)


## MAP03-A：走过去就再也到不了免费撤离点、而钱不够付后面的付费撤离点 → 走之前先问
func oneway_warn_due(to_id: int) -> bool:
	return bool(OneWayExits.cut_off(_run, to_id).get("short", false))


## 「往上就回不来了」：后面最便宜的撤离费、钱不够那一句；「继续往上」照原来那一下走，「先留下」不动
func open_oneway_warn(to_id: int) -> void:
	cancel_extract()
	var cut := OneWayExits.cut_off(_run, to_id)
	_confirm = _shade(0.7, true)
	_confirm.name = "OneWayWarn"
	var panel := _modal_panel(UiText.t("map.oneway_title"), 20)
	panel.custom_minimum_size.x = 460
	_confirm.get_child(0).add_child(panel)
	var col := _vbox(10)
	panel.content.add_child(col)
	var msg := CoinLabel.inline_bbcode(oneway_line(cut) + "\n" + UiText.t("map.oneway_short"), PREVIEW_COIN_PX)
	var body := UiTheme.rich_block(420, 15, msg)
	body.name = "Body"
	col.add_child(body)
	var buttons := _hbox(8)
	buttons.add_child(_button(UiText.t("map.oneway_go"), func(): oneway_go(to_id), 14))
	buttons.add_child(KeyWalk.home(_button(UiText.t("map.oneway_stay"), cancel_extract, 14, UiPalette.Tier.MINOR)))
	col.add_child(buttons)


func oneway_warn_open() -> bool:
	return _confirm != null and _confirm.name == "OneWayWarn"


func oneway_go(to_id: int) -> void:
	cancel_extract()
	_after_oneway(to_id)


## 路线提示那一句（带金币码）；不切断 = 空
static func oneway_line(cut: Dictionary) -> String:
	if cut.is_empty():
		return ""
	if int(cut.get("fee", -1)) > 0:
		return UiText.t("map.oneway_tip") % int(cut["fee"])
	return UiText.t("map.oneway_tip_boss")


func _go_toward(id: int) -> void:
	if _run.travel.available_moves().has(id) or not walk_to(id):
		step(id)


## 作者 2026-11-19（改 109）：离开时地上还有东西、设置没关提醒 → 走之前先问一句。只管玩家点地图，[method step] 本身照旧直接走
func ground_warn_due() -> bool:
	return _run != null and _run.storage != null and _run.storage.item_count() > 0 \
		and flow.settings != null and flow.settings.leave_ground_warn


## P06-4 r2（4B 接线）：确认框弹出那一刻记下的原请求
var parcel_req: Dictionary = {}


## P06-4 r2：点当前节点时，这个点上有遗失包裹的操作就先列出来（和「回到这个点」并列）；只有包裹一项就直接走那一项。
## 没有包裹的操作返回 false（照旧 [method reopen]）
func parcel_actions() -> bool:
	var fresh := flow.parcel_visible()
	var box := flow.parcel_box_here() and flow.can_reopen() and flow.run.events.current_search != null
	if not fresh and not box:
		return false
	var view := flow.parcel_request(P06ParcelOpen.VIEW)     # 4B 接线：弹出这一刻的身份，点下去原样交回
	var act := open_parcel_ask if fresh else func() -> void: parcel_view(view)
	if not flow.can_reopen():
		act.call()
		return true
	cancel_extract()
	_confirm = _shade(0.7, true)
	_confirm.name = "ParcelActions"
	var panel := _modal_panel(UiText.t("parcel.title"), 20)
	panel.custom_minimum_size.x = 420
	_confirm.get_child(0).add_child(panel)
	var col := _vbox(10)
	panel.content.add_child(col)
	var first := _button(UiText.t("parcel.open" if fresh else "parcel.view"), func() -> void:
		cancel_extract()
		act.call(), 14)
	first.name = "ParcelKey"
	col.add_child(first)
	var resume := "parcel.resume_search" if flow.run.events.current_search != null else "parcel.resume"     # 能接着做的写操作名
	var back := _button(UiText.t(resume), func() -> void:
		cancel_extract()
		reopen(), 14, UiPalette.Tier.MINOR)
	back.name = "ResumeKey"
	col.add_child(back)
	return true


## P06-4 r2：开启前的确认（只说开了以后会怎样，不露内容）。「开启」才提交；「暂不开启」回地图，什么都不动
func open_parcel_ask() -> void:
	cancel_extract()
	_confirm = _shade(0.7, true)
	_confirm.name = "ParcelAsk"
	parcel_req = flow.parcel_request(P06ParcelOpen.CONFIRM)     # 4B 接线：确认框弹出时的原请求，「开启」时原样交回
	var panel := _modal_panel(UiText.t("parcel.title"), 20)
	panel.custom_minimum_size.x = 460
	_confirm.get_child(0).add_child(panel)
	var col := _vbox(10)
	panel.content.add_child(col)
	var body := _wrapped(UiText.t("parcel.ask"), 16, UiPalette.FG, 420.0)
	body.name = "ParcelBody"
	col.add_child(body)
	var buttons := _hbox(8)
	var yes := _button(UiText.t("parcel.yes"), parcel_yes, 14)
	yes.name = "ParcelYes"
	buttons.add_child(yes)
	var no := _button(UiText.t("parcel.no"), cancel_extract, 14, UiPalette.Tier.MINOR)
	no.name = "ParcelNo"
	buttons.add_child(no)
	col.add_child(buttons)


func parcel_ask_open() -> bool:
	return _confirm != null and _confirm.name == "ParcelAsk"


func parcel_actions_open() -> bool:
	return _confirm != null and _confirm.name == "ParcelActions"


## 「开启」：带着弹窗时的原请求交判定。写进去了就给看容器；没开成提示一行（退回 / 待核 / 旧请求各一句，不提内容）
func parcel_yes() -> void:
	var req := parcel_req
	cancel_extract()
	var why := flow.open_parcel(req)
	if why != "":
		say(UiText.t(P06ParcelTrip.text_key(why)))


## 回到开过的容器（[param req] = 菜单弹出时的原请求）；对不上提示一行
func parcel_view(req: Dictionary) -> void:
	if not flow.open_parcel_box(req):
		var held := String(flow.last_parcel_decision.get("action", "")) == P06ParcelOpen.HOLD
		say(UiText.t("parcel.checking" if held else "parcel.stale"))


## 「地上还有东西」：几件、值多少；「走」照原来那一下走（隔壁一步 / 连走），「先收拾」留下；勾了「不再提醒」再走就记进设置
func open_ground_warn(to_id: int) -> void:
	cancel_extract()
	_confirm = _shade(0.7, true)
	_confirm.name = "GroundWarn"
	var panel := _modal_panel(UiText.t("map.ground_title"), 20)
	panel.custom_minimum_size.x = 460
	_confirm.get_child(0).add_child(panel)
	var col := _vbox(10)
	panel.content.add_child(col)
	var ledger := LedgerRows.new()
	col.add_child(ledger)
	var left := _run.storage.item_count()
	ledger.add_row(UiText.t("map.row_ground"), UiText.tn("map.row_items", left) % [left, StorageWarning.worth(_run.storage.items()), ""], UiPalette.STAMINA)
	col.add_child(_label(UiText.t("map.ground_note"), 14, UiPalette.DIM))
	var never := StoneChip.toggle(UiText.t("map.ground_never"), func(): pass)
	never.name = "Never"
	col.add_child(never)
	var buttons := _hbox(8)
	buttons.add_child(_button(UiText.t("map.ground_go"), func(): ground_go(to_id, never.button_pressed), 14))
	buttons.add_child(KeyWalk.home(_button(UiText.t("map.ground_stay"), cancel_extract, 14, UiPalette.Tier.MINOR)))
	col.add_child(buttons)


func ground_warn_open() -> bool:
	return _confirm != null and _confirm.name == "GroundWarn"


## 「走」：[param never] = 勾了「不再提醒」
func ground_go(to_id: int, never: bool = false) -> void:
	cancel_extract()
	if never and flow.settings != null:
		flow.settings.leave_ground_warn = false
		flow.save_settings()
	_go_toward(to_id)


func _tip_follow(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _tip != null:
		if not _tip.is_showing() and _view.hovered() >= 0:
			_update_tooltip(_view.hovered())     # MOD-654：背包、暂停盖过之后收掉了，鼠标还在这个点上就再摆出来
		_tip.follow(get_global_mouse_position())     # 084：浮窗跟着鼠标走，和道具悬浮窗一样


func _on_node_hovered(id: int) -> void:
	_update_tooltip(id)
	_view.hover_trail = hover_trail(id)
	if _run.phase == RunState.Phase.PICK_SPAWN:
		_view.bold_route = _route_index_of_entry(id) if id >= 0 else -1


## 084：节点浮窗（章节开关 `node_tooltips`）：文字按 NodeTooltip 的模板渲染（作者 11-30：不画缩略图）
func _update_tooltip(id: int) -> void:
	if _tip == null:
		return
	if _bag != null or (_confirm != null and not _confirm is MapPick) or _pause != null:     # 在图上选点时照样看得到每个点的说明
		_tip.hide_tip()
		return
	if id < 0 or not _run.map.has_node(id):
		_tip.release()     # 作者 2026-10-17：离开点，钉住的浮窗留着
		return
	if not _tip.is_pinned():
		_tip_id = id     # 钉住的窗不被别的点换掉，它说的仍是原来那个点
	var text := node_tip_text(id)
	if text == "":
		_tip.release()
	else:
		_tip.show_text(text, get_global_mouse_position(), null)     # 作者 11-30：浮窗不再画对手棋盘缩略图（P07-L1-14：钉住后由 [P07EnemyWealthPin] 展开只读敌盘）


## 浮窗那一整段（地上的东西、行动代价、猎手；节点浮窗开着时前面是这个点的模板文字，P07-L1-14 再接敌人身家一行）；没有可说的 = 空串
func node_tip_text(id: int) -> String:
	if _run == null or id < 0 or not _run.map.has_node(id):
		return ""
	var node := _run.map.get_node(id)
	var stash := NodeTooltip.stash_text(_run, node)     # 反馈：每个点的地上悬停就能看，不受「节点浮窗」开关管
	# 局内界面布局方案 §4.2：这一步（连走就是这一串）实际扣几倒计时、进去会受什么侵蚀、看得见的猎手够不够得着 ——
	# 和真走一步同一套算法（[ActionPreview]）；不受「节点浮窗」开关管。走不过去（脚下、到不了）退回 320 A9 的侵蚀预告
	var path := _view.guide_path
	if path.size() > 1 and id != path[1] and id in _run.map.neighbors(_run.travel.current_id):
		if not MapGenerator.reachable_from(_run.map, [id]).has(path[0]):
			stash = UiText.t("role.guide_oneway") + ("\n" + stash if not stash.is_empty() else "")
	if path.size() > 1 and id in [path[1], path[-1]]:
		var state: Dictionary = _run.map.layout_meta.star_guide
		var preview := ActionPreview.of(_run, path.slice(1))
		var target := _run.map.get_node(path[-1])
		var next_star := int(state.get("stars", 0)) + 1
		var home: bool = state.kind == "extract"
		var reward := UiText.t("role.guide_home_gain") % (mini(next_star, 6) * 3) if home else UiText.t("role.guide_core_gain") % (mini(next_star, 6) * 5)
		var tip := UiText.t("role.guide_next") % [reward, preview.get(ActionPreview.ACTIONS, 0)]
		if home and target != null:
			tip += UiText.t("role.guide_fee") % _run.events.extract_fee(target)
			var cd := CountdownModule.of(_run)
			var left := int(preview.get(ActionPreview.COUNTDOWN, -1))
			if cd != null and left >= 0:
				tip += UiText.t("role.guide_spare") % (cd.left() - left - maxi(0, cd.closing_at(target)))
		stash = tip if stash.is_empty() else tip + "\n" + stash
	var oneway := oneway_line(OneWayExits.cut_off(_run, id)) if id in _run.travel.available_moves() else ""
	if oneway != "":
		oneway = CoinLabel.inline_bbcode(oneway, PREVIEW_COIN_PX)
		stash = oneway if stash.is_empty() else oneway + "\n" + stash
	var eroding := ""
	if _run.progress_on(Mod09Keys.PREVIEW):     # MOD-10：行动预览关 = 不算不显示，真走的代价不变
		eroding = CoinLabel.inline_bbcode(ActionPreview.lines(ActionPreview.of(_run, preview_path(id))), PREVIEW_COIN_PX)
	if eroding == "":
		eroding = ItemErosion.entry_warning(_run, node)     # 320 A9：进去会侵蚀一件随身道具
	if eroding != "":
		stash = eroding if stash == "" else stash + "\n" + eroding
	var library := preload("res://ui/game/inverted_library_view.gd").label(_run.library, id, true)
	if library == "":
		library = preload("res://ui/game/supply_race_view.gd").label(_run,id,true)
	if library == "":
		library = StillLoftBox.label(_run, id, true)     # HIDDEN-02
	if library == "":
		library = IceRoadBox.label(_run, id, true)     # HIDDEN-03
	if library == "":
		library = BunkhouseBox.label(_run, id, true)     # HIDDEN-04
	if library == "":
		library = CloudStationBox.label(_run, id, true)     # HIDDEN-05
	if library == "":
		library = RootHouseBox.label(_run, id, true)     # HIDDEN-06
	if library == "":
		library = String(WaysOutText.wagon_tags(WagonModule.of(_run)).get(id, ""))     # WAGON-01
	if library == "":
		library = RollingHoldBox.label(_run, id, true)     # HIDDEN-07
	if library == "":
		library = GardenerField.label(_run, id)     # GARDENER-02
	if library == "":
		library = SpotScreen.label(_run, id, true)     # SEARCH-01
	if library != "":
		stash = library if stash == "" else stash + "\n" + library
	var tip_def := PrivateServices.tip_item(_run, node)     # COLLECTOR-04：收买情报
	if tip_def != null:
		var heard := UiText.t("shop.intel_node") % Names.of(tip_def)
		stash = heard if stash == "" else stash + "\n" + heard
	if OddShop.seen(_run.map, node, _run.travel.current_id):     # SHOP-KIND-01
		var odd := UiText.t("oddshop.%s_tip" % OddShop.of(node))
		stash = odd if stash == "" else stash + "\n" + odd
	var wants := String(MerchantMarket.labels(_run).get(id, ""))     # TRADE-01
	if wants != "":
		stash = wants if stash == "" else stash + "\n" + wants
	var clue := parcel_tip(id)     # P06-4 r2：结案标记
	if clue != "":
		stash = clue if stash == "" else stash + "\n" + clue
	var kit_mark := String(_view.kit_marks.get(id, ""))     # KIT-02
	if kit_mark != "":
		stash = kit_mark if stash == "" else stash + "\n" + kit_mark
	var hunt := _hunter_tip(id)     # 134：站在这个点上、看得见的猎手输了会怎样（感知之后才说）
	if hunt != "":
		stash = hunt if stash == "" else stash + "\n" + hunt
	if not flow.tooltips_enabled():
		return stash
	# 101 第 5 刀：浮窗文字里的样式码（`{c:hp}`）—— 169 起由悬浮窗按自己的底换成真颜色（浅纸暗字）
	var text := NodeTooltip.text_for(_run, _run.chapter, node)
	var intel := preload("res://ui/game/core_intel_preview.gd").describe(_run, node)
	if intel != "":
		text += "\n" + intel
	var wealth := wealth_line(id)     # P07-L1-14：敌人信息下、行动代价上一行金币（敌情隐藏时是空串，不留空行）
	if wealth != "":
		text += "\n" + wealth
	return text + ("\n" + stash if stash != "" else "")


## 浮窗最近一次说的是哪个点（-1 = 没有）
func tip_id() -> int:
	return _tip_id


func hover_tip() -> HoverTip:
	return _tip


## 作者 11-30：悬停的点要沿走过的路连走过去 → 那条路（[脚下, …, 终点]）加粗描边；隔壁、脚下、到不了、正在连走 = 空
func hover_trail(id: int) -> Array[int]:
	var out: Array[int] = []
	if id < 0 or walking() or _run == null or _run.travel == null:
		return out
	var path := preview_path(id)
	if path.size() < 2:
		return out
	out.append(_run.travel.current_id)
	out.append_array(path)
	return out


## 预览按哪条路算：隔壁 = 这一步；远处 = 连走的路线（[method walk_path]）；脚下、到不了 = 空
func preview_path(id: int) -> Array[int]:
	if _run == null or _run.travel == null or id == _run.travel.current_id:
		return [] as Array[int]
	if _run.travel.available_moves().has(id):
		return [id] as Array[int]
	return walk_path(id)


func tooltip_text() -> String:
	return _tip.text() if _tip != null and _tip.is_showing() else ""


## 这个点里的敌人一行摘要（5.10：全图可见）；没有敌人就是空串
## 135：搜索结束那一句日志按原因说人话（遭遇打输 / 搜满 / 自己走）
static func search_end_text(why: StringName) -> String:
	match why:
		&"encounter":
			return "被赶跑，这个点不能再搜"
		&"exhausted":
			return "搜完了"
		&"slipped":
			return "溜走了，这个点不能再搜"
	return "离开"


func enemy_preview(id: int) -> String:
	if _run == null or id < 0 or not _run.map.has_node(id):
		return ""
	var content := _run.map.get_node(id).content
	if not EnemyKit.has_enemy(content):
		return ""
	if not _run.intel_visible(id):
		return UiText.t("node.unknown_enemy")     # 360 A11
	var line := EnemyKit.summary(content, flow.enemies, _run.pool, flow.items)
	if _run.drop_rule != null and GameSettings.dev_build():     # 期望掉落是调数值的读数，只在开发版显示
		var ctx := LootContext.new()
		ctx.difficulty = _run.chapter.difficulty
		ctx.apply_difficulty(_run.difficulty)
		var ntype := NodeEvents.effective_type(_run.map.get_node(id))
		line += "　预计掉 %.1f 件，珍宝 %.0f%%" % [
			DropResolver.expected_count(content, _run.drop_rule, ctx, flow.items, ntype == &"core", ntype == &"elite", NodeEvents.is_regular(ntype)),
			DropResolver.treasure_chance(_run.drop_rule, ctx) * 100.0]
	if _run.economy != null and wealth_on():     # P07-L1-14：旧摘要与浮窗同一份基础额
		line += UiText.t("map.enemy_reward") % P07EnemyWealth.base_of(_run, _run.map.get_node(id))
	elif _run.economy != null:
		var depth: float = EnemyPlacer.depths_of(_run.map).get(id, 0.0)
		line += UiText.t("map.enemy_reward") % _run.economy.battle_reward(int(content.get("strength", 0)), depth, _run.chapter.difficulty)
	return line


## P07-L1-14 敌人身家：LIVE-SIGHT-01 起对所有角色默认可用（不再跟大地试用开关）；教程图不给
func wealth_on() -> bool:
	return flow != null and _run != null and not flow.tutorial_chapters().has(_run.chapter)


## P07-L1-14：这个点的收益行（[P07EnemyWealth]，只读）；悬停、钉住、手柄聚焦都走 [method _update_tooltip] 这一处
func enemy_wealth(id: int) -> Dictionary:
	return P07EnemyWealth.of(_run, id, preview_path(id)) if wealth_on() and _run != null else {"state": P07EnemyWealth.HIDDEN}


## 浮窗里那一行（金币图已换好）；隐藏或开关关着 = 空串
func wealth_line(id: int) -> String:
	return CoinLabel.inline_bbcode(P07EnemyWealth.lines(enemy_wealth(id)), PREVIEW_COIN_PX) if wealth_on() else ""


## 150：读数都在组件里；这里只叫宿主整体刷一遍（组件也各自订了信号），外加地图上撤离点的关闭标记
func _refresh_hud() -> void:
	if _run == null or _hud_host == null:
		return
	_refresh_countdown()
	_hud_host.refresh()
	_view.bet_goal = GamblerPanel.goal_mark(_run)     # 赌徒：赶路的目的地
	_refresh_kit_marks()
	_refresh_step_cost()
	_marks.sync()     # MARK-01
	if _ground_line != null:
		_ground_line.text = "地上 %d 件" % _run.storage.item_count()     # 166：在调试台里

## KIT-02：测距轮、足印拓板标出的点
func _refresh_kit_marks() -> void:
	var kits := KitModule.of(_run)
	if kits != null and not kits.tools.marked.is_connected(_refresh_kit_marks):
		kits.tools.marked.connect(_refresh_kit_marks)
	var guild := GuildModule.of(_run)
	if guild != null and not guild.lured.is_connected(_on_lured):
		guild.lured.connect(_on_lured)     # GUILD-02
	var out: Dictionary = (kits.tools.marks() as Dictionary).duplicate() if kits != null else {}
	var more: Array = [CommissionModule.of(_run).marks() if CommissionModule.of(_run) != null else {},
		SpecialtyRoute.marks(SpecialtyModule.of(_run)),     # GUILD-01：足迹、歇脚处、母兽；追迹者的踪迹
		LanternModule.of(_run).marks() if LanternModule.of(_run) != null else {},     # AREA-01：每一摊卖哪一类
		WaymarkModule.of(_run).tags() if WaymarkModule.of(_run) != null else {},     # TECH-LAB-01
		RouteQuoteModule.of(_run).marks() if RouteQuoteModule.of(_run) != null else {},     # ENVOY-01：问到的那家店卖哪一类
		EventChain.marks(_run),     # CHAIN-01：连环事件的后一段
		Night.marks(_run)]     # NIGHT-01：关门的店、夜市
	for add: Dictionary in more:
		for id: int in add:
			out[id] = "%s%s%s" % [out[id], UiText.t("tip.gap"), add[id]] if out.has(id) else String(add[id])
	_view.kit_marks = out
	var exits := _run.map.node_ids().filter(func(id: int) -> bool: return NodeTooltip.boss_exit(_run, _run.map.get_node(id))) if _run.boss_stay != RunState.BossStay.ASK else []
	_view.boss_exit = exits[0] if not exits.is_empty() else -1
	_view.night = Night.dark(_run)     # NIGHT-01
	_view.fogged = Weather.hidden_ids(_run)     # WEATHER-01


## GUILD-02：饵把一场战斗引过来了，两个点换了样子
func _on_lured(_from: int, _to: int) -> void:
	refresh()
	flow.save()


## BAG-FIELD-01：折页图囊看清了一个点
func _on_field_looked(_node_id: int) -> void:
	_view.queue_redraw()


## 092：地图上关闭中的撤离点的标记（倒计时那一行大字是读数组件 `countdown`，150）
func _refresh_countdown() -> void:
	var cd := CountdownModule.of(_run)
	# 移动和归还行动点不会总是换屏。战斗期间底图刷新不能盖过战斗曲。
	if flow != null and flow.screen == GameFlow.Screen.MAP:
		AudioHub.music(GameDirector.exploration_music(cd, _run.chapter))
	var closing := cd.closing_extract_id() if cd != null and cd.has_countdown() else -1
	if closing < 0:
		_view.closing = {}
		return
	var node := _run.map.get_node(closing)
	_view.closing = {"id": closing, "closed": cd.extract_closed(node), "left": cd.left() - cd.closing_at(node), "at": cd.closing_at(node), "away": _run.hooks.extract_out_of_reach(node)}


## 这个撤离点被倒计时关掉了没（没装倒计时模块 = 不会关）
func _countdown_closed(node: MapNode) -> bool:
	var cd := CountdownModule.of(_run)
	return cd != null and cd.extract_closed(node)



## ROLE-ACTIONS-01：角色专属操作搬出「技能」格（那一格随旧主动技能默认藏着）。栏里只放短按钮，整句的进度、回收提示写在按钮悬浮窗里
func _refresh_role_actions() -> void:
	if _role_box == null or _run == null:
		return
	UiTheme.clear_children(_role_box)
	UiTheme.clear_children(_dock.skills)
	_dock.bind_belt(BeltModule.of(_run))
	if _run.weather != &"":
		var weather := Control.new()
		weather.name = "MapWeather"
		var kind = _run.weather
		var title = Weather.title(kind)
		var face = preload("res://assets/fonts/serif_bold.otf")
		var w = face.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x
		weather.custom_minimum_size = Vector2(w+65,52)
		weather.tooltip_text = Weather.tip(kind)
		weather.draw.connect(func():
			var y = weather.size.y*0.5
			WeatherMark.draw_kind(weather,kind,Rect2(0,y-23,46,46),Color("46596a"))
			weather.draw_string(face,Vector2(50,y+9),title,HORIZONTAL_ALIGNMENT_LEFT,-1,25,Color("503420")))
		_role_box.add_child(weather)
	if _run.map == null:
		return
	if _run.character_id == &"brutus":
		var light := RoleRules.rank(_run, "light") > 0
		var home := RoleRules.rank(_run, "home") > 0
		var tip := ""
		if light or home:
			tip = preload("res://core/run/brutus_refund.gd").hint(_run.map.layout_meta.get("brutus_refund", {}), light, home)
		var can_haul := not _haul_mode().is_empty()
		if can_haul or not tip.is_empty():
			_role_button(UiText.t("role.haul"), _haul_menu, tip).disabled = not can_haul
	elif _run.character_id == &"astrologer":
		_guide_controls()
		var star := UiText.t("role.star_free") if AstrologerChart.route_free(_run) else UiText.t("role.star") % AstrologerChart.stars(_run)
		var key = _dock.action("restar", (star + "\n" + AstrologerChart.sequence_hint(_run)).strip_edges(), _role_menu, "" if AstrologerChart.route_free(_run) else str(AstrologerChart.stars(_run)))
		key.name = "Restar"
		_dock.skills.add_child(key)
		if RoleRules.rank(_run, "swap") > 0:
			_role_button(UiText.t("role.swap"), _swap_menu, "")
		if _has_guide() and not _run.travel.is_holding():
			_role_button(UiText.t("role.route"), _route_menu, _guide_tip).disabled = _guide_rows.is_empty()
	elif _run.character_id == &"mechanist" and (RoleRules.rank(_run, "parallel") > 0 or RoleRules.rank(_run, "series") > 0):
		_role_button(UiText.t("role.train"), func() -> void: _note(MechanistRun.train_hint(_run)), MechanistRun.train_hint(_run))
	elif _run.character_id == &"scavenger":
		_role_button(UiText.t("role.salvage"), _role_menu, "")
		if AssembleBox.Make.learned(_run):     # SCAV-MAKE-01：不在休息点也能看图
			var last := AssembleBox.Make.rest_note(_run)
			_role_button(AssembleBox.Make.tx("title"), open_assemble, AssembleBox.Make.tx("key_tip") + ("\n" + last if last != "" else "")).name = "AssembleKey"
	elif _run.character_id == &"collector":
		_role_button(UiText.t("role.private_shop"), private_shop, UiText.t("role.private_shop_tip")).name = "PrivateShopKey"
	elif _run.character_id == GardenerForage.CHARACTER:
		_garden_buttons()
	if EscapeBag.context(_run) == EscapeBag.MAP and EscapeBag.offered(_run):     # ESCAPE-BAG-01：带够了步数、现在扔有用才露出来
		_role_button(EscapeBag.tx("key_map"), open_escape_bag, EscapeBag.tx("key_tip")).name = "EscapeBagKey"
	if MendedPlaces.can_drop_ladder(_run):     # TRACE-01 山径：脚下有下一层上来的路、这一局还没放过才露出来
		_role_button(UiText.t("mend.ladder_key"), drop_ladder, UiText.t("mend.ladder_tip")).name = "LadderKey"


## TRACE-01：放下绳梯，下面那一层又走得到了
func drop_ladder() -> void:
	if _map_available() and flow.drop_ladder():
		_after_move()
		_sync_station()
		_refresh_role_actions()
		say(UiText.t("mend.ladder_done"))


#region GARDENER-02 园丁
func _garden_buttons() -> void:
	if GardenerField.can_harvest(_run):
		var f := GardenerField.at(_run, _run.travel.current_id)
		var crop := Names.of(_run.items.get_def(StringName(String(f["crop"]))))
		var tip := UiText.t("garden.harvest_paid" if f["paid"] else "garden.harvest_tip") % [crop, roundi(GardenerField.risk(_run) * 100.0)]
		if RoleRules.rank(_run, "woods") > 0:
			tip += "\n" + UiText.t("garden.woods_after") % GardenerField.woods_after(_run)
		_role_button(UiText.t("garden.harvest"), _garden_harvest, tip).name = "GardenHarvest"
	if RoleRules.rank(_run, "transplant") > 0:
		var plant := _role_button(UiText.t("garden.plant"), _plant_menu, UiText.t("garden.plant_tip"))
		plant.name = "GardenPlant"
		plant.disabled = not GardenerField.can_plant(_run)
	if RoleRules.rank(_run, "campfire") > 0:
		var pot := _role_button(UiText.t("garden.cook"), _open_pot, UiText.t("garden.cook_tip"))
		pot.name = "GardenCook"
		pot.disabled = not GardenerCook.can_cook(_run)
	if RoleRules.rank(_run, "woods") > 0:
		var s := GardenerField.shares(_run)
		var pct := int(s["total"]) * GardenerField.WOODS_PCT
		var tip := UiText.t("garden.woods_tip") % [pct, s["fresh"], s["grove"], s["ripe"], s["field"]]
		_role_button(UiText.t("garden.woods") % pct, func() -> void: say(UiText.t("garden.woods") % pct), tip).name = "GardenWoods"


func _on_garden() -> void:
	if _view == null or _run == null or not is_inside_tree():
		return
	_sync_station()
	_refresh_role_actions()


func _garden_harvest() -> void:
	if _map_available():
		_garden_act(&"harvest")


func _garden_act(act: StringName, args: Array[int] = []) -> bool:
	var ok := flow.garden_do(act, args)
	if ok and is_inside_tree() and flow.run == _run:
		_after_move()
	return ok


## 移栽：包里能种的一行一件，写明减多少重、得不得种子；点了才种
func _plant_menu() -> void:
	if not _map_available() or not GardenerField.can_plant(_run):
		return
	_confirm = _shade(0.7, true)
	_confirm.name = "PlantMenu"
	var panel := _modal_panel(UiText.t("garden.plant_title"), 20)
	_confirm.get_child(0).add_child(panel)
	var col := _vbox(8)
	panel.content.add_child(col)
	var list := GardenerField.plantables(_run)
	col.add_child(_wrapped(UiText.t("garden.plant_cost" if not list.is_empty() else "garden.plant_none"), 14, UiPalette.DIM, 560))
	for inst in list:
		var seeded := GardenerForage.is_crop(_run.items, inst.def.id) and RoleRules.rank(_run, "saveseed") > 0
		var weight := TextTemplate.num(ItemWeight.of_in(inst, _run.board))
		var row := _button(UiText.t("garden.plant_row_seed" if seeded else "garden.plant_row") % [Names.of_item(inst), weight], _plant_pick.bind(inst.uid), 14)
		row.icon = ItemPainter.seed_art(inst) if GardenerSeeds.is_seed(inst) else ItemPainter.art_of(inst.def)
		row.expand_icon = true
		row.custom_minimum_size = Vector2(560, 48)
		col.add_child(row)
	col.add_child(_button(UiText.t("role.cancel"), cancel_extract, 14))


func _plant_pick(uid: int) -> void:
	var inst := _run.board.get_item(uid)
	if _confirm == null or inst == null:
		return
	var crop := GardenerField.crop_in(_run, inst)
	cancel_extract()
	if _garden_act(&"plant", [uid]) and not _run.is_over():
		say(UiText.t("garden.planted") % Names.of(_run.items.get_def(crop)))


## 野炊窗
func _open_pot() -> void:
	if not _map_available() or not GardenerCook.can_cook(_run):
		return
	_confirm = _shade(0.7, true)
	_confirm.name = "CampPot"
	var frame := _modal_panel(UiText.t("garden.cook"), 24)
	_confirm.get_child(0).add_child(frame)
	var pot := CampPotPanel.new(flow)
	frame.content.add_child(pot)
	pot.closed.connect(cancel_extract)
	pot.cooked.connect(func(uids: Array[int]) -> void:
		cancel_extract()
		_garden_act(&"cook", uids))
#endregion


func _role_button(text: String, handler: Callable, tip: String) -> Button:
	var b := _button(text, handler, 14, UiPalette.Tier.MINOR)     # 顶栏里的短键：最小一档，不比读数抢眼
	HudBar.style_key(b)
	b.tooltip_text = tip
	_role_box.add_child(b)
	return b


## 星路：归航、征途（和撤离前整理）合成一颗键，点开再选，费用写在每一行上
func _route_menu() -> void:
	if not _map_available() or not _has_guide():
		return
	_guide_controls()
	_confirm = _shade(0.7, true)
	var panel := _modal_panel(UiText.t("role.route_title"), 20)
	_confirm.get_child(0).add_child(panel)
	var col := _vbox(8)
	panel.content.add_child(col)
	if not _guide_tip.is_empty():
		col.add_child(_wrapped(_guide_tip, 14, UiPalette.DIM, 430))
	for row in _guide_rows:
		col.add_child(_button(String(row[0]), _route_pick.bind(row[1]), 14))
	if _guide_rows.is_empty():
		col.add_child(_label(UiText.t("role.route_none"), 14, UiPalette.DIM))
	col.add_child(_button(UiText.t("role.cancel"), cancel_extract, 14))


func _route_pick(action: Callable) -> void:
	if _confirm == null:
		return
	cancel_extract()
	action.call()


## 局内技能（082）：一个主动技能一颗按钮，能用的亮着；被动的不占按钮。
## 166（作者定）：顶端栏右槽里的图标按钮（`icon_skill_<id>.png`，缺图写技能名），右下角标剩几次；状态写在悬浮窗里
func _refresh_skills() -> void:
	_refresh_role_actions()
	if _skills_box == null or _run == null:
		return
	UiTheme.clear_children(_skills_box)
	if _run.skills == null:
		return
	for s in _run.skills.active_skills():
		var d := s as RunSkill
		var bits: Array[String] = []
		if _run.skills.is_armed(d.id):
			bits.append(UiText.t("map.skill_armed"))
		if _run.skills.uses_of(d.id) >= 0:
			bits.append(UiText.t("map.skill_uses") % _run.skills.uses_of(d.id))
		if _run.skills.cooldown_of(d.id) > 0:
			bits.append(UiText.t("map.skill_cooldown") % _run.skills.cooldown_of(d.id))
		var hint := d.summary() + ("\n" + Names.description_of(d) if d.description != "" else "") + ("" if d.map_usable() else "\n" + UiText.t("map.skill_prebattle_only"))
		var btn := IconButton.make("skill_" + String(d.id), Names.of(d),
			UiText.t("map.skill_state") % [Names.of(d), UiText.t("map.skill_sep").join(bits)] if not bits.is_empty() else Names.of(d), hint, func(): use_skill(d.id))
		btn.badge = _run.skills.uses_of(d.id)
		btn.disabled = _run.skills.can_use(d.id) != "" or not d.map_usable()
		_skills_box.add_child(btn)
	if _run.skills.evading():
		_skills_box.add_child(_label(UiText.t("map.skill_evading") % _run.skills.evade_left, 12, UiPalette.DIM))


## 用一个技能。用不了把原因写在状态栏；用了写进日志
func use_skill(id: StringName) -> bool:
	var why := flow.use_skill(id)
	if why != "":
		say(why)
		return false
	var d := _run.skills.skill(id)
	_note("　用了「%s」：%s" % [d.display_name if d != null else String(id), d.describe() if d != null else ""])
	_refresh_skills()
	_refresh_hud()
	return true


func _route_index_of_entry(id: int) -> int:
	for i in _run.map.routes.size():
		if int(_run.map.routes[i].get("entry_id", -1)) == id:
			return i
	return -1


## 作者 2026-10-17：路线卡（风险 / 收益）对玩家隐藏 —— 挑出生点就在地图上点；数还在 [member MapGraph.routes] 里，地图编辑器照看
const SHOW_ROUTES := false
## 右栏：挑出生点阶段每条路线一张卡 —— 这是这一章第一个真正的决策；开局之后收起
func _rebuild_routes() -> void:
	UiTheme.clear_children(_routes_box)
	if not SHOW_ROUTES or _run.phase != RunState.Phase.PICK_SPAWN:
		return
	var g := _run.map
	for i in g.routes.size():
		var route: Dictionary = g.routes[i]
		var entry := int(route.get("entry_id", -1))
		var card := Button.new()
		card.text = "出生点 %d · %s → %s\n风险 %.1f　收益 %.1f" % [
			entry, route.get("style", "?"),
			"核心（打 BOSS）" if String(route.get("ends_at", "core")) == "core" else "撤离点（可以不打）",
			float(route.get("risk_x100", 0)) / 100.0, float(route.get("reward_x100", 0)) / 100.0]
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.add_theme_font_size_override("font_size", UiTheme.sz(13))
		card.add_theme_color_override("font_color", MapNodeStyle.route_color(i))     # 121 特例：路线色和地图上画的那条线同色（画布色）
		var idx := i
		card.mouse_entered.connect(func(): if _run.phase == RunState.Phase.PICK_SPAWN: _view.bold_route = idx)
		card.mouse_exited.connect(func(): if _run.phase == RunState.Phase.PICK_SPAWN: _view.bold_route = -1)
		card.pressed.connect(func(): pick_spawn(entry))
		_routes_box.add_child(card)
#endregion


#region 界面
func _build() -> void:
	_backdrop()
	# 166：整屏 = 铺满的地图 + 浮在上面的读数层（顶端栏、左下、右下）；地图按读数层占着的边算「刚好放下」
	var area := Control.new()
	area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(area)
	_view = MapView.new()
	_view.atlas = true
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	area.add_child(_view)
	var fall := SkyFall.make(Weather.now(_run), UiMotion.enabled(flow.settings))     # RAIN-SNOW-01：盖在地图上、读数层底下
	if fall != null:
		area.add_child(fall)
	_hud_host = HudHost.new()
	_hud_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_host.arranged.connect(func():
		var inset := _hud_host.content_inset()
		inset.size.y += PREVIEW_LINES * 22.0     # 底下两行预览也别压着路网
		_view.content_inset = inset
		if _drawer != null:
			_drawer.dock(_hud_host.bar_height() + 8.0, DRAWER_MARGIN)
		_place_merchant())
	area.add_child(_hud_host)
	area.add_child(_dock)
	_dock.setup(self)
	_floating = [_hud_host, _dock]
	_view.node_pressed.connect(_on_node_pressed)
	_view.settled.connect(func(): _maybe_level_pick.call_deferred())     # 作者 11-30：在地图上升了级，棋子站定了再弹选牌
	_view.settled.connect(func(): _maybe_bet.call_deferred())
	_marks = MapMarks.new()     # MARK-01：右键插旗，连走途中的右键照旧只是停下
	_marks.setup(self, _view)
	add_child(_marks)
	_view.node_hovered.connect(_on_node_hovered)
	_view.zoom_changed.connect(_remember_zoom)
	_view.gui_input.connect(_tip_follow)
	# 226 批二：地图底边那两行（「→ 节点名　倒计时 −N」、敌人摘要）删了 —— 墨路签写步数，节点的事在悬浮窗里
	_tip = HoverTip.new()
	add_child(_tip)
	var wealth_pin := P07EnemyWealthPin.new()     # P07-L1-14：钉住的浮窗展开只读敌盘（候选开关关着什么都不做）
	wealth_pin.name = "EnemyWealthPin"
	wealth_pin.map = self
	add_child(wealth_pin)
	_build_parts()
	_build_drawer()
	if not flow.tutorial_ask.is_connected(show_tutorial_ask):
		flow.tutorial_ask.connect(show_tutorial_ask)     # 240
	flow.screen_changed.connect(func(s: int, _p: Dictionary):
		if s != GameFlow.Screen.MAP and _tip != null:
			_tip.hide_tip()     # 193 §3.2：换屏（进点开事件屏……）那一刻收掉浮窗，不等鼠标事件
		if s == GameFlow.Screen.MAP:
			_maybe_changed.call_deferred()
			_maybe_dig.call_deferred()     # 作者 12-05：走进点时弹的选牌里拿了【发掘】，那一刻是点的界面；回到地图再开
			_maybe_bet.call_deferred()
			_maybe_coach.call_deferred())


## 150 补 1：原来右栏里的东西，一件一个部件（读数层的组件按 id 领走，见 [method hud_part]）
func _build_parts() -> void:
	_shelf = Control.new()
	_shelf.name = "HudShelf"
	_shelf.visible = false
	_shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shelf)
	# 150：调试台抽屉（139）—— 箭头是一件部件，抽屉盖在右边；里面是「摆读数」。186：只在开发包里造（[DevGate]）
	if DevGate.on():
		_drawer = DevDrawer.new()
		HudBar.style_key(_drawer.arrow)
		_part(&"dev_drawer", _drawer.arrow)
	# 作者 2026-10-12：提示行（章节、种子、在哪个点、操作说明，「布局已保存」这类回话）挪进调试台，不再是部件
	_status = _wrapped("", 12, UiPalette.DIM, PART_WIDTH)
	# 090（作者定）：三个互动按键放大到 300%
	# 166（作者定）：「回到这个点」是顶端栏里的图标按钮（放大镜），快捷键照旧。235：背包是栏的右头（[method hud_end]）
	# 472（作者 12-12）：放大镜删了（作者：「已经没有意义」；N 键、点脚下的点照旧重开），原位是「本局回放」—— 开回放簿
	var open_book := func() -> void:
		if ReplayBookScreen.opener.is_valid():
			ReplayBookScreen.opener.call("")
	# 473：顶端栏新皮有回放石键的图就用石键（三态，2 倍图画一半），没有照旧 48 的图标
	if UiTheme.has_art(HudBar.SKIN + "knob_replay"):
		_replays_btn = IconButton.make_art(UiTheme.asset_root + HudBar.SKIN, "knob_replay", UiText.t("replays.open"),
			UiText.t("replays.title") + "\n" + UiText.t("replays.open_tip"), open_book)
		HudBar.fit_knob(_replays_btn)
	else:
		_replays_btn = IconButton.make("replay_book", UiText.t("replays.open"), UiText.t("replays.title"), UiText.t("replays.open_tip"), open_book)
	_part(&"replays_button", _replays_btn)
	_role_box = _hbox(4)
	_part(&"role_actions", _role_box)
	_skills_box = _hbox(4)
	_part(&"skills", _skills_box)
	_routes_box = _vbox(6)
	_part(&"routes", _routes_box, true)
	# 166：日志与「地上 N 件」在调试台里（[method _build_drawer]）
	_log = _log_box(12)
	_log.custom_minimum_size = Vector2(0, LOG_HEIGHT)
	_ground_line = _label("", 13, UiPalette.FG)


func _part(id: StringName, c: Control, full_width: bool = false) -> void:
	if full_width:
		c.custom_minimum_size.x = PART_WIDTH
	_parts[id] = c
	_shelf.add_child(c)


## 235：顶端栏两头按下 —— 左 = 本局菜单（和 Esc 同一个开关），右 = 背包（和 B 同一个开关）
func hud_end(side: StringName) -> void:
	if side == &"left":
		toggle_pause()
	else:
		toggle_bag()


## 读数层的组件来领这一屏的部件（[HudPartWidget]）。没有这个 id 返回 null
func hud_part(id: StringName) -> Control:
	return _parts.get(id, null)


## 组件换掉之前把部件还回来：挂回藏着的架子上（日志照样在记）
func hud_shelve(part: Control) -> void:
	if part != null and is_instance_valid(part) and _shelf != null:
		part.reparent(_shelf, false)


## 150 补 2：调试模式（设置里的开关；没有设置 = 默认）。186：玩家包里永远关着
func debug_mode() -> bool:
	if flow != null and flow.settings != null:
		return flow.settings.debug_on()
	return DevGate.on() and GameSettings.DEBUG_MODE_DEFAULT


## 照设置里的调试模式重摆读数层（变了才重摆）：关掉时日志那件不造，开回来日志里之前写的都还在
func apply_debug_mode() -> void:
	if _hud_host == null or _hud_host.layout == null or _hud_host.debug == debug_mode():
		return
	_hud_host.debug = debug_mode()
	_hud_host.setup(_run, self, _hud_host.layout)
	if _debug_line != null:
		_debug_line.text = _debug_text()


## 150：调试台里的「摆读数」：开着时读数能拖（吸附网格）、右键切显隐、滚轮切大小；保存写回布局文件，重置回默认
func _build_drawer() -> void:
	if _drawer == null:     # 186：玩家包没有调试台：提示行、日志照样记，收在藏着的架子上，跟着这一屏一起没（清单 176）
		for part: Control in [_status, _ground_line, _log]:
			_shelf.add_child(part)
		return
	add_child(_drawer)
	# 166（作者定）：侧边悬浮 —— 顶缘在顶端栏下面（不盖右上角的箭头），开着时盖在地图上、不再挤地图（和基地屏一致）
	_drawer.dock(HudHost.BAR_HEIGHT + 8.0, DRAWER_MARGIN)
	var c := _drawer.content
	_debug_line = _label(_debug_text(), 13, UiPalette.STAMINA)     # 150 补 2：头部写着现在的调试模式
	c.add_child(_debug_line)
	c.add_child(_status)     # 作者 2026-10-12：提示行放在调试模式那一行下面
	c.add_child(_ground_line)     # 166：地上几件
	c.add_child(_label("日志", 16, UiPalette.FG))
	c.add_child(_log)     # 166：日志从地图上挪进来
	# 180：玩家看不见种子；调试时在这里指定下一局的（-1 = 开局屏随机取）
	var seed_row := _hbox(8)
	seed_row.add_child(_label("下局种子", 13, UiPalette.DIM))
	_next_seed = SpinBox.new()
	_next_seed.min_value = -1
	_next_seed.max_value = 999999
	_next_seed.value = flow.next_run_seed
	_next_seed.value_changed.connect(func(v: float): flow.next_run_seed = int(v))
	seed_row.add_child(_next_seed)
	c.add_child(seed_row)
	if _run != null and _run.chapter != null and _run.chapter.coach_for(&"map") != &"":
		c.add_child(_button("重放教程", func(): show_coach(true), 13))     # 166
	for kind in REPLAY_LATER:     # 166 补充二 / 218 补充一：别的屏下一次露出来再放
		if _run != null and _run.chapter != null and _run.chapter.coach_for(kind) != &"":
			c.add_child(_button("重放%s教程" % REPLAY_LATER[kind], replay_coach.bind(kind), 13))
	c.add_child(_label("摆读数", 16, UiPalette.FG))
	c.add_child(_wrapped("开着时：拖动读数换位置（松手吸附 %d 像素网格，记成离它最近的锚点 + 偏移）；右键切显示 / 隐藏；滚轮切大小两档。保存写到 %s。" % [
		HudLayout.GRID, HudLayout.save_path("map")], 12, UiPalette.DIM, DevDrawer.WIDTH - 40))
	_hud_edit_btn = _button("摆读数：关", func(): set_hud_editing(not _hud_host.editing), 13)
	c.add_child(_hud_edit_btn)
	c.add_child(_button("保存布局", func(): _say("读数布局已保存" if save_hud_layout() else "读数布局没存上"), 13))
	c.add_child(_button("重置", func():
		reset_hud_layout()
		_say("读数布局回到默认"), 13, UiPalette.Tier.MINOR))
	_drawer.wrap_contents()


func _debug_text() -> String:
	return "调试模式：%s（设置里开关）" % ("开" if debug_mode() else "关")


func hud() -> HudHost:
	return _hud_host


func dev_drawer() -> DevDrawer:
	return _drawer


func set_hud_editing(on: bool) -> void:
	_hud_host.set_editing(on)
	if _hud_edit_btn != null:
		_hud_edit_btn.text = "摆读数：开" if on else "摆读数：关"


func save_hud_layout(path: String = "") -> bool:
	return _hud_host.save(path)


func reset_hud_layout() -> void:
	_hud_host.reset()
	_hud_host.set_editing(_hud_host.editing)


## MARK-01：手柄做记号
func _unhandled_input(event: InputEvent) -> void:
	var pad := event as InputEventJoypadButton
	if pad != null and pad.pressed and not _covered() and not revealing() and is_visible_in_tree() and _marks.pad(pad.button_index):
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.keycode == KEY_SPACE and not key.pressed:
		_view.lock_on_player = false     # 作者 10-27：松开空格就不锁
		return
	if key == null or not key.pressed or key.echo or FirstWindow.showing():
		return
	var modal := ModalFocus.top_in(get_viewport())
	if modal != null and modal != _bag and modal != _level_pick:     # 弹着窗：B 不收背包，也不动地图（清单 81）；选牌时照样能翻背包
		return
	if InputKeys.is_key_of(key, InputKeys.MAP_FIT):     # 切片 v6.14 D：看全图走改键表
		_view.fit()
		_remember_zoom(0.0)     # 看全图 = 回到自动
		get_viewport().set_input_as_handled()
		return
	match key.keycode:
		KEY_SPACE:     # 作者 10-27：空格 = 镜头回正到自己；按住 = 锁住跟着（战略游戏那样）
			if _confirm != null or _pause != null or _rules != null or _ask != null or revealing():
				return
			_view.recenter_on_player()
			_view.lock_on_player = true
		KEY_B:
			if _confirm == null and _pause == null and _rules == null and _ask == null:
				toggle_bag()
		KEY_N:
			reopen()
		KEY_1:
			_view.zoom = 1.0
			_view.focus(_view.current_id)
			_remember_zoom(1.0)
		_:
			return
	get_viewport().set_input_as_handled()


func _say(text: String) -> void:
	_status.text = CoinShort.strip(text)     # 作者 2026-10-12：开发提示行在调试台里（「金币不够」记号去掉）


## 每个点画在哪（LATER-01 按它分左右）
func map_spots() -> Dictionary:
	var view := map_view()
	return view.positions() if view != null else {}


func map_view() -> MapView:
	return _view


## FACTION-01：新指出来的路说一句（勘探员开局、随行救护换来的）
func _tell_route(spec: SpecialtyModule) -> void:
	var h := spec.latest()
	var more := spec.hints.size() > _routes_told
	_routes_told = maxi(_routes_told, spec.hints.size())
	if h.is_empty() or h == _route_said or not (more or (spec.asked and h == spec.newest)):     # 问来的可能顶掉同一种的旧的，条数不变
		return
	_route_said = h
	_hud_host.notice(UiText.t("spec.hint_say") % [SpecialtyRoute.name_of(h), SpecialtyBearing.text(self, h), int(h["steps"])])


var _routes_told := 0     # 这一屏说过几条
var _route_said := {}     # 刚说过的那条


## 186：给玩家的一句 —— 226 批一起是告示卷轴（[method GameScreen.say]），调试台的提示行也记一份。组件（腰带）也走它
func say(text: String) -> void:
	_say(text)
	super(text)


## 186：要紧的一句（朱红、停得久）：倒计时、撤离点关闭、侵蚀、动静
func warn(text: String) -> void:
	_say(text)
	super(text)


## 235：告示卷排在顶端栏的日晷下凸下面（没有石刻栏 = 照旧）
func notice_top() -> float:
	var h := _hud_host.overhang() if _hud_host != null else 0.0
	return h + NoticeLayer.GAP if h > 0.0 else 0.0


## 186：提示行（测试看）—— 226 批一起就是告示层
func notice_widget() -> NoticeLayer:
	return notice_layer()


func _note(text: String) -> void:
	_log.append_text(text + "\n")
#endregion


#region 166：序章静态教程
## 这一章要放的教程步骤（章节的 `coach`，没有 = 不放）
func coach_steps() -> Array:
	if _run == null or _run.chapter == null or _run.chapter.coach_for(&"map") == &"":
		return []
	return CoachOverlay.load_steps(_run.chapter.coach_for(&"map"))


## 第一次露出地图（开场事件关掉、规则卡收起、地图在最上面）时放一次；放过了记在局外（[member MetaState.coach_seen]）
#region 372：升级选牌（叠在地图上，不是单独一屏）
var _level_pick: Control = null
var _level_pick_panel: LevelPickPanel = null
## 玩家按 Esc 收起时欠着几次：再升级（欠得更多）才自己弹
var _level_pick_dismissed := 0


## [param arriving] = 刚走进一个点、那个点的界面等着开（[method arrival_busy]）：流程那边已经换到那一屏了，照样先选牌
func _maybe_level_pick(arriving: bool = false) -> void:
	var lv := LevelModule.of(_run)
	if lv == null or lv.pending() <= 0 or _level_pick != null or lv.pending() <= _level_pick_dismissed:
		return
	if _view != null and _view.settling():
		return     # 作者 11-30：棋子站定了再弹（[signal MapView.settled] 接着叫）
	if (flow.screen != GameFlow.Screen.MAP and not arriving) or _coach != null or _rules != null or _ask != null or _pause != null or _confirm != null or revealing():
		return
	if not is_visible_in_tree():
		return
	show_level_pick()
	if _arrive_pending >= 0 and lv.pending() > _arrive_pending:
		_arrive_pending = -1
		_arrival_pick = _level_pick     # MOD-576：关掉动画时这里比 [method arrival_busy] 先弹，也要认成进点的那块，事件才等它


## 打开选牌（经验值管点一下也走这里）。不欠选牌返回 false
func show_level_pick() -> bool:
	var lv := LevelModule.of(_run)
	if lv == null or lv.pending() <= 0 or _level_pick != null:
		return false
	_level_pick_dismissed = 0
	_level_pick = _shade(0.72, true)
	_level_pick.name = "LevelPick"
	_clear_bag_key(_level_pick)
	var frame := _modal_panel("", 28)     # 作者 12-25：第几级看页里那一排，不写标题
	frame.title_bar.visible = false
	frame.band = false
	UiTheme.slab(frame, "slab_edge_plain")     # 没有标题刻线的板边
	_level_pick.get_child(0).add_child(frame)
	var panel := LevelPickPanel.new(lv)
	_level_pick_panel = panel
	frame.content.add_child(panel)
	var backdrop := PickBackdrop.new(panel, frame, UiMotion.enabled(flow.settings))     # 作者 12-27：质变铺满全屏，信仰的神殿、角色的石料
	_level_pick.add_child(backdrop)
	_level_pick.move_child(backdrop, 0)
	panel.layout_run = _run     # P07-1R：质变选牌时可拿本局背包试摆（入口由面板按 1M 的判断给）
	panel._refresh_layout()
	panel.done.connect(func():
		_level_pick_dismissed = 0
		_drop_level_pick())
	var trial := flow.earth_trial_offer()     # P07-1E：普通选牌时附一块可跳过的「分担防护」试用（不占原来的三张牌）
	if trial != "":
		var box := EarthTrialBox.new(flow, trial)
		panel.add_child(box)     # 选牌面板本身是竖排：排在三张牌和下面那排键之后
		_close_on_pick(lv, box)     # 这一时机选完了牌：这一块跟着收（没答 = 这次不试，下次普通选牌再给）
	var hunt := flow.hunt_run_offer()     # P07-L1-03：奉狩猎、见过第一档线索后，普通选牌附一块可跳过的「分标」试用
	if hunt != "":
		var hbox := P07HuntRunBox.new(flow, hunt)
		panel.add_child(hbox)
		_close_on_pick(lv, hbox)
	var sun := flow.sun_run_offer()     # P07-L1-05：奉日神、见过昼夜线索（或开着偏好）后，普通选牌附一块可跳过的「借明」
	if sun != "":
		var sbox := P07SunRunBox.new(flow, sun)
		panel.add_child(sbox)
		_close_on_pick(lv, sbox)
	var brute := flow.brute_delay_run_offer()     # P07-L1-10：奉蛮神、见过怒气线索后，普通选牌附一块可跳过的「压怒」
	if brute != "":
		var bbox := P07BruteDelayRunBox.new(flow, brute)
		panel.add_child(bbox)
		_close_on_pick(lv, bbox)
	var graft := flow.nature_graft_run_offer()     # P07-L1-11：奉自然、见过治疗线索后，普通选牌附一块可跳过的「接枝」
	if graft != "":
		var gbox := P07NatureGraftRunBox.new(flow, graft)
		panel.add_child(gbox)
		_close_on_pick(lv, gbox)
	var yld := flow.skill_yield_run_offer()     # P07-L1-12：奉技巧、见过两件武器的连击线索后，普通选牌附一块可跳过的「让手」
	if yld != "":
		var ybox := P07SkillYieldRunBox.new(flow, yld)
		panel.add_child(ybox)
		_close_on_pick(lv, ybox)
	if CoachOverlay.due(flow, LEVEL_COACH):
		if not frame.visible:
			frame.visibility_changed.connect(_show_level_coach, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		else:
			_show_level_coach.call_deferred()     # 377：第一次升级讲一遍三选一（等这一帧排好版再指）
	return true


## 377（作者 11-22：序章三删了，升级靠第一次弹牌时的讲解教）：三张挑一张、重选、禁用各指一下；看完记进 coach_seen
const LEVEL_COACH := &"level_pick"


func _show_level_coach() -> void:
	if _level_pick_panel == null or _coach != null or not CoachOverlay.due(flow, LEVEL_COACH):
		return
	var panel := _level_pick_panel
	var steps := CoachOverlay.load_steps(LEVEL_COACH).filter(func(st: Dictionary) -> bool: return panel.coach_shown(StringName(String(st.get("target", "")))))     # 434：没摆的键不讲
	_coach = CoachOverlay.run_steps(self, LEVEL_COACH, steps, flow, font, func(id: StringName) -> Rect2: return panel.coach_rect(id) if is_instance_valid(panel) else Rect2())
	if _coach != null:
		_coach.closed.connect(func(): _coach = null)


## 选牌框下附的那块（[param box]）选完牌跟着收。接的是它自己的 queue_free：它先没了（跳过、关掉选牌框）引擎就自己断开，不留抓着已释放节点的回调
static func _close_on_pick(lv: LevelModule, box: Node) -> void:
	lv.picked.connect(box.queue_free.unbind(1), CONNECT_ONE_SHOT)


## 作者 12-25：选牌时顶端栏照样亮着，右头的背包钮能点；栏上别的键照旧挡住。[param shade] 从栏下沿开始压暗
func _clear_bag_key(shade: Control) -> void:
	var top := HudHost.strip_height_in(get_tree()) if is_inside_tree() else 0.0
	var knob := _bag_knob()
	if top <= 0.0 or not knob.has_area():
		return
	shade.offset_top = top
	for span: Vector2 in [Vector2(0.0, knob.position.x), Vector2(knob.end.x, size.x)]:
		var guard := Control.new()
		guard.name = "BarGuard"
		guard.position = Vector2(span.x, -top)
		guard.size = Vector2(maxf(0.0, span.y - span.x), top)
		shade.add_child(guard)


## 顶端栏右头那颗背包钮在这一屏里的位置；没有 = 空
func _bag_knob() -> Rect2:
	var bar := _hud_host.widget(&"hud_bar") if _hud_host != null else null
	var key: Control = bar.call("end_key", &"right") if bar != null and bar.has_method("end_key") else null
	return Rect2(key.global_position - global_position, key.size) if key != null and key.is_visible_in_tree() else Rect2()


func close_level_pick() -> void:
	var lv := LevelModule.of(_run)
	_level_pick_dismissed = lv.pending() if lv != null else 0
	_drop_level_pick()


func _drop_level_pick() -> void:
	if _level_pick == null:
		return
	_level_pick.queue_free()
	_level_pick = null
	_level_pick_panel = null
	_refresh_hud()
	_maybe_changed.call_deferred()
	_maybe_dig.call_deferred()     # 大地之神【发掘】：选完牌当场搜一次
	_maybe_bet.call_deferred()
	_maybe_coach.call_deferred()     # 388：选完（或收起）才轮到地图讲解


## 作者 12-05：直接给道具（神的牌）= 弹窗写给了什么，东西在地上。同一下给了好几件（收获）攒进一个弹窗
var _gift_popup: Control = null
var _gift_queue: Array[ItemInstance] = []


func _on_card_gift(inst: ItemInstance, _on_ground: bool) -> void:
	if inst == null or inst.def == null:
		return
	_gift_queue.append(inst)
	if _gift_queue.size() == 1:
		_show_gifts.call_deferred()


func _show_gifts() -> void:
	if _gift_queue.is_empty():
		return
	if _gift_popup != null:
		_gift_popup.queue_free()
	_gift_popup = _gift_page(_gift_queue, close_gifts)
	_gift_queue.clear()


func close_gifts() -> void:
	if _gift_popup != null:
		_gift_popup.queue_free()
		_gift_popup = null
		_maybe_changed.call_deferred()
		_maybe_bet.call_deferred()


## TRANSFORM-01：东西变样了、口袋开了。地图空下来（没有别的窗压着）才弹，一次一条
func _maybe_changed() -> void:
	if _run.change_news.is_empty() or _gift_popup != null or not _gift_queue.is_empty() or _level_pick != null or _coach != null or _rules != null or _ask != null or _pause != null or _confirm != null or _bag != null or revealing():
		return
	if flow.screen != GameFlow.Screen.MAP or not is_visible_in_tree():
		return
	var row: Dictionary = _run.change_news.pop_front()
	if row.has("text"):     # CURSE-01：只说一句，不弹窗
		_say(row["text"])
		_hud_host.notice(row["text"], false)
		_maybe_changed.call_deferred()
		return
	if row["inst"] != null:
		_gift_popup = _gift_page([row["inst"]] as Array[ItemInstance], close_gifts, row.get("title", UiText.t("change.title")), "%s → %s" % [Names.of(row["was"]), Names.of((row["inst"] as ItemInstance).def)])
	else:
		_gift_popup = _gift_page(row["gifts"], close_gifts, row.get("title", ""), row.get("said", ""))


func gift_popup() -> Control:
	return _gift_popup


## 日神【奇迹】把背包里一件素材换成了高一档的：告示卷写换成了什么
func _on_card_picked(cid: StringName) -> void:
	if MerchantRoute.is_merchant(_run):
		_sync_station()     # MERCHANT-02：重开的单子、第二单
	_refresh_skills()     # ROLE-ACTIONS-01：新拿的角色牌（取货、传动……）当场出按钮
	var lv := LevelModule.of(_run)
	if lv == null or String(lv.rules().card(cid).get("oneshot", "")) != String(LevelRules.ONESHOT_MIRACLE):
		return
	var m: Dictionary = lv.god_state.get("miracle_last", {})
	var a := _run.items.get_def(StringName(String(m.get("from", ""))))
	var b := _run.items.get_def(StringName(String(m.get("to", ""))))
	var text := UiText.t("notice.miracle_none") if a == null or b == null else UiText.t("notice.miracle") % [Names.of(a), Names.of(b)]
	_say(text)
	_hud_host.tell(text)


## 大地之神【发掘】欠着搜索：地图上空下来（没有选牌窗、讲解、弹窗压着）就开搜索屏
func _maybe_dig() -> void:
	if _level_pick != null or _coach != null or _rules != null or _ask != null or _pause != null or _confirm != null or revealing():
		return
	if flow.screen != GameFlow.Screen.MAP or not is_visible_in_tree() or (_view != null and _view.settling()):
		return
	flow.start_due_dig()


#region 赌徒的下注窗（ROLE-GAMBLER-01）
const Gambler := preload("res://core/run/roles/gambler_table.gd")
## 玩家先收起过的是第几手（同一手不再自己弹，动身时才弹）
var _bet_seen := -1


## 地图空下来了就弹：开局（选完质变之后）、每一手结算之后
## [param coach_first] = false：教程刚收起，这一回不再放
func _maybe_bet(coach_first: bool = true) -> void:
	if not is_inside_tree() or not Gambler.active(_run):
		return
	if coach_first:
		_maybe_coach()     # 地图教程先讲完，再问下一手
	var short := Gambler.Cards.can_step(_run)     # 赶路差一步：先问用不用袖里藏步
	if _coach != null or not _gift_queue.is_empty() or (not short and (not Gambler.due(_run) or int(Gambler.state(_run)["seq"]) == _bet_seen)):
		return
	var lv := LevelModule.of(_run)
	if lv != null and lv.pending() > _level_pick_dismissed:
		return     # 先选完升级
	show_bet()


var _chest_coins := -1


## 打开下注窗；[param then_to] = 押定之后接着走去哪个点。不用押、现在开不了返回 false
func show_bet(then_to: int = -1) -> bool:
	var short := Gambler.active(_run) and Gambler.Cards.can_step(_run)
	if (not short and not Gambler.due(_run)) or _confirm != null or _pause != null or _bag != null or _rules != null or _ask != null or _level_pick != null or _gift_popup != null or revealing():
		return false
	if flow.screen != GameFlow.Screen.MAP or not is_visible_in_tree() or _view.settling() or ground_warn_open():
		return false
	_walk.clear()
	_confirm = _shade(0.7, true)
	_confirm.name = "Bet"
	if short:
		_show_step()
		return true
	var frame := _modal_panel(UiText.t("bet.title"), 24)
	_confirm.get_child(0).add_child(frame)
	var panel := GamblerPanel.new(flow, true)
	frame.content.add_child(panel)
	_bet_seen = int(Gambler.state(_run)["seq"])
	panel.closed.connect(cancel_extract)
	panel.look.connect(func(id: int) -> void:
		cancel_extract()
		_refresh_hud()
		_view.focus(id))
	panel.placed.connect(func() -> void:
		cancel_extract()
		_refresh_hud()
		if then_to >= 0:
			_on_node_pressed(then_to, MOUSE_BUTTON_LEFT, false))
	return true


## 赌赶路步数用完、只差一步：用不用【袖里藏步】
func _show_step() -> void:
	var frame := _modal_panel(UiText.t("bet.step_title"), 24)
	_confirm.get_child(0).add_child(frame)
	var h := Gambler.hand(_run)
	var box := UiTheme.vbox(16)
	frame.content.add_child(box)
	var word := UiTheme.make_wrapped(UiText.t("bet.step_ask") % GamblerPanel.stake_text(h), 16, UiTheme.INK, 420)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(word)
	var foot := UiTheme.hbox(12)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(foot)
	foot.add_child(UiTheme.make_button(UiText.t("bet.step_use"), func() -> void:
		var why := flow.use_trick(Gambler.Cards.step.bind(_run))
		if why == "save_failed":
			word.text = UiText.t("bet.trick_failed")
			return
		cancel_extract()
		_refresh_hud(), UiPalette.Tier.SECONDARY, 14))
	foot.add_child(UiTheme.make_button(UiText.t("bet.step_skip"), func() -> void:
		cancel_extract()
		flow.give_up_step()
		_maybe_bet.call_deferred(), UiPalette.Tier.MINOR, 14))


## 【口袋里的零钱】：开过宝箱回到地图上，记一句多得了几金（比前后两次；刚读档回来不重说）
func _note_chest_coins() -> void:
	var now := Gambler.More.chest_coins(_run)
	if _chest_coins >= 0 and now > _chest_coins:
		_note(UiText.t("bet.note_change") % (now - _chest_coins))
	_chest_coins = now


func _on_bet_settled(row: Dictionary) -> void:
	for prize: Dictionary in row.get("prizes", []):
		_on_card_gift(_run.storage.get_item(int(prize["uid"])), true)     # 赢来的道具：弹窗，东西在地上
	_refresh_hud()
	_hud_host.notice(GamblerPanel.result_line(_run), false)
#endregion


func level_pick_open() -> bool:
	return _level_pick != null


## 测试用：选牌那块
## P07-1E：选牌框下那一块试用（没附 / 已经答了 = null）
func earth_trial_box() -> EarthTrialBox:
	return _level_pick.find_child("EarthTrial", true, false) as EarthTrialBox if _level_pick != null else null


## P07-L1-03：选牌框下那一块「分标」试用（没附 / 已经答了 = null）
func hunt_run_box() -> P07HuntRunBox:
	return _level_pick.find_child("HuntRun", true, false) as P07HuntRunBox if _level_pick != null else null
## P07-L1-05：选牌框下那一块「借明」（没附 / 已经答了 = null）
func brute_delay_run_box() -> P07BruteDelayRunBox:
	return _level_pick.find_child("BruteDelayRun", true, false) as P07BruteDelayRunBox if _level_pick != null else null


## P07-L1-11：选牌框下那一块「接枝」（没附 / 已经答了 = null）
func nature_graft_run_box() -> P07NatureGraftRunBox:
	return _level_pick.find_child("NatureGraftRun", true, false) as P07NatureGraftRunBox if _level_pick != null else null


## P07-L1-12：选牌框下那一块「让手」（没附 / 已经答了 = null）
func skill_yield_run_box() -> P07SkillYieldRunBox:
	return _level_pick.find_child("SkillYieldRun", true, false) as P07SkillYieldRunBox if _level_pick != null else null


func sun_run_box() -> P07SunRunBox:
	return _level_pick.find_child("SunRun", true, false) as P07SunRunBox if _level_pick != null else null


func level_pick_panel() -> LevelPickPanel:
	return _level_pick_panel
#endregion


func _maybe_coach() -> void:
	if _coach != null or _run == null or _run.chapter == null or _run.chapter.coach_for(&"map") == &"":
		return
	if _confirm != null and Gambler.active(_run):
		return     # 下注窗开着先不讲
	if flow.screen != GameFlow.Screen.MAP or _rules != null or _ask != null or _pause != null or _level_pick != null or not is_visible_in_tree():
		return     # 388：选牌窗开着先不讲（测试 v8.30：讲解叠在开局质变窗上）
	if flow.meta != null and flow.meta.coach_seen.has(String(_run.chapter.coach_for(&"map"))):
		return
	show_coach()


## 放教程（[param replay]：调试台的「重放」，不管看没看过）。没有步骤返回 false
func show_coach(replay: bool = false) -> bool:
	var steps := coach_steps()
	if steps.is_empty() or _coach != null:
		return false
	if _drawer != null and replay:
		_drawer.set_open(false)
	_coach = CoachOverlay.new()
	_coach.font = font
	_coach.target_rect = func(id: StringName) -> Rect2: return _dock.pouch_rect() if id == &"belt" else _hud_host.rect_of(id)
	add_child(_coach)
	_coach.flow = flow
	_coach.closed.connect(func():
		_coach = null
		_maybe_bet.call_deferred(false))
	_coach.finished.connect(func():
		if flow.meta != null and not flow.meta.coach_seen.has(String(_run.chapter.coach_for(&"map"))):
			flow.meta.coach_seen.append(String(_run.chapter.coach_for(&"map")))
			flow.save_meta())
	_coach.start(steps)
	return true


func coach() -> CoachOverlay:
	return _coach


## 反馈：进图用玩家上次的缩放（没有就按点距自动），人在正中；作者 2026-10-16：挑出生点时先装下所有出生点、按相对位置偏移视角
const SIDE_AREA_ZOOM := 0.8


func _open_view() -> void:
	var spawns: Array = _run.map.entry_ids.duplicate() if _run.phase == RunState.Phase.PICK_SPAWN else []
	if _run.chapter != null and _run.chapter.side_area != null:
		_view.open_at(SIDE_AREA_ZOOM, _run.map.node_ids())     # AREA-01：小图一眼看全，最上一排让开日晷
		return
	_view.open_at(flow.settings.map_zoom if flow.settings != null else 0.0, spawns)


#region 入局转场（180 §4）
## 能不能走转场：带了预览的几何、换屏淡入开着（跑测试时关着）、是同心环的图
func reveal_allowed(reveal: Dictionary) -> bool:
	if reveal.is_empty() or float(reveal.get("ring_gap", 0.0)) <= 0.0:
		return false
	if not GameDirector.fades_allowed or flow.settings == null or not flow.settings.ui_fades:
		return false
	if _view == null or _view.graph == null or _view.canvas_rect().size.x <= 0.0:
		return false
	var lay := MapLayout.for_graph(_view.graph)
	return lay is RingLayoutBase or lay is LatticeMapLayout     # 213：格阵的行距和环距一样宽，转场同一套式子


## 起点对齐第三页：缩放 = 预览的圈距 ÷ 环距（[constant RingLayoutBase.RING_STEP]），画布中心落在预览圆心 —— 第一帧的圈和预览上的圈重合；
## 终点是平时进图的视角（[method MapView.open_at] 算好的；182：第三页挑好了出生点，人已经站在上面，于是终点就是以出生点为中心）。
## 纸从预览的半径化开到盖过全屏。视图还没尺寸就等它一下
func begin_reveal(reveal: Dictionary) -> void:
	if _view.size.x <= 0.0 or _view.size.y <= 0.0:
		await _view.resized
		if not is_instance_valid(_view):
			return
	var to_local := _view.get_global_transform().affine_inverse()
	var center := to_local * (reveal.get("center", _view.size * 0.5) as Vector2)
	# 182：第三页微放大过时圈的圆心跟着挪了，墨化的那片没动 —— 纸上的洞开在那片上（没给就是圈的圆心）
	var hole := to_local * (reveal.get("mask_center", reveal.get("center", _view.size * 0.5)) as Vector2)
	var zoom0 := float(reveal["ring_gap"]) / RingLayoutBase.RING_STEP
	var far := 0.0
	for corner in [Vector2.ZERO, Vector2(_view.size.x, 0.0), Vector2(0.0, _view.size.y), _view.size]:
		far = maxf(far, hole.distance_to(corner))
	_view.stop_follow()
	_reveal = {"zoom0": zoom0, "pan0": center - _view.canvas_rect().get_center() * zoom0,
		"r0": maxf(0.0, float(reveal.get("radius", 0.0))), "r1": far * 1.3 + MapPreview.SOFTNESS * 2.0, "center": center, "hole": hole}
	_paper = _make_paper(hole)
	var half: Vector2 = reveal.get("rect_half", Vector2.ZERO)
	if half.x > 0.0 and half.y > 0.0 and float(_reveal["r0"]) > 0.0:
		# 作者 12-05 (3)：矩形框的图 —— 洞从同一块圆角矩形起，按比例放大到短边也盖过全屏
		var m := _paper.material as ShaderMaterial
		m.set_shader_parameter(&"rect_half", half)
		m.set_shader_parameter(&"rect_ref", _reveal["r0"])
		m.set_shader_parameter(&"rect_corner", MapPreview.FRAME_CORNER)
		_reveal["r1"] = float(_reveal["r0"]) * (far * 1.3 + MapPreview.SOFTNESS * 2.0) / minf(half.x, half.y)
	var area := _view.get_parent()
	area.add_child(_paper)
	area.move_child(_paper, _view.get_index() + 1)
	apply_reveal(0.0)
	_reveal_tween = create_tween()
	_reveal_tween.tween_method(apply_reveal, 0.0, REVEAL_SEC, REVEAL_SEC)
	_reveal_tween.tween_callback(finish_reveal)


## 那张纸：开局第三页的背景画（和那一页同一种铺法）；挂反过来的墨化着色器
func _make_paper(center: Vector2) -> Control:
	var paper := TextureRect.new()
	paper.texture = UiTheme.art(UiTheme.ART_SETUP_MAP_BG)
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	paper.name = "RevealPaper"
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = MapPreview.SHADER
	m.set_shader_parameter(&"invert", true)
	m.set_shader_parameter(&"softness", MapPreview.SOFTNESS)
	m.set_shader_parameter(&"noise", MapPreview.noise_texture())
	m.set_shader_parameter(&"center", center)
	paper.material = m
	return paper


## 时间线上的第 [param t] 秒（测试直接调）：纸化开、镜头拉近、节点一环一环长出来、装饰浮现、读数最后出来
func apply_reveal(t: float) -> void:
	if _reveal.is_empty():
		return
	var paper := _seg(t, REVEAL_PAPER)
	if _paper != null:
		(_paper.material as ShaderMaterial).set_shader_parameter(&"radius", lerpf(float(_reveal["r0"]), float(_reveal["r1"]), paper * paper))
	var cam := smoothstep(0.0, 1.0, _seg(t, REVEAL_CAMERA))
	var to := reveal_target()
	var z0 := float(_reveal["zoom0"])
	var z1 := float(to["zoom"])
	_view.zoom = z0 * pow(z1 / z0, cam) if z0 > 0.0 and z1 > 0.0 else lerpf(z0, z1, cam)     # 按倍数插值，拉近匀速
	_view.pan = (_reveal["pan0"] as Vector2).lerp(to["pan"], cam)
	_view.node_front = _seg(t, REVEAL_NODES) * float(_view.level_count() + 1)
	_view.deco_alpha = _seg(t, REVEAL_DECO)
	for c in _floating:
		if is_instance_valid(c):
			c.modulate.a = _seg(t, REVEAL_HUD)
	_view.queue_redraw()


## 终点视角：每次现算（读数层摆好、视图换尺寸之后平时进图的视角会变）—— 按平时那样开一次、读回来、再还原
func reveal_target() -> Dictionary:
	var z := _view.zoom
	var p := _view.pan
	_open_view()
	var out := {"zoom": _view.zoom, "pan": _view.pan}
	_view.zoom = z
	_view.pan = p
	return out


## 这一段走了几成
static func _seg(t: float, span: Vector2) -> float:
	return clampf((t - span.x) / maxf(0.001, span.y - span.x), 0.0, 1.0)


## 到头（或被点掉）：撤纸、视角落到终点、节点与装饰画全、读数出来，再放规则卡 / 教程
func finish_reveal() -> void:
	if _reveal.is_empty():
		return
	if _reveal_tween != null:
		_reveal_tween.kill()
		_reveal_tween = null
	_open_view()
	_view.node_front = INF
	_view.deco_alpha = 1.0
	for c in _floating:
		if is_instance_valid(c):
			c.modulate.a = 1.0
	_reveal = {}
	if _paper != null:
		_paper.queue_free()
		_paper = null
	_view.queue_redraw()
	_after_open()


func revealing() -> bool:
	return not _reveal.is_empty()


func reveal_paper() -> Control:
	return _paper


## 转场中任意点击 / 按键 = 直接到头
func _input(event: InputEvent) -> void:
	if _reveal.is_empty():
		return
	var press := (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo)
	if press:
		finish_reveal()
		get_viewport().set_input_as_handled()
#endregion


## P04「试试留空」：新版废墟普通搜索第一次正常结算（自己走 / 搜满走，至少搜过一次）后给一张入口卡；账号上处理过就不给
func _maybe_offer_demo(why: StringName) -> void:
	var ses := _demo_search
	_demo_search = null
	if ses == null or ses.searches_done <= 0 or _demo_offer != null or flow == null:
		return
	if not EmptySlotDemo.should_offer(flow.meta, _run, true, why):
		return
	_demo_offer = EmptySlotOffer.new().setup(_run, flow, say)
	add_child(_demo_offer)
	_demo_offer.resolved.connect(func(_tried: bool): _demo_offer = null)
	_demo_offer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	_demo_offer.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_demo_offer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_place_demo_offer.call_deferred()


## 入口卡贴右下，让开右下那组读数（腰带）和右边那一条
func _place_demo_offer() -> void:
	if _demo_offer == null or not is_instance_valid(_demo_offer):
		return
	var lift := maxf(_hud_host.bottom_inset("right"), size.y - _dock.position.y if _dock.is_visible_in_tree() else 0.0) if _hud_host != null else 0.0
	var right := _hud_host.right_inset() if _hud_host != null else 0.0
	var box := _demo_offer.get_combined_minimum_size()
	_demo_offer.size = box
	_demo_offer.position = size - box - Vector2(24.0 + right, 16.0 + lift)


## 测试用：入口卡（没出 null）
func demo_offer() -> EmptySlotOffer:
	return _demo_offer


## 166 补充二 / 218 补充一：调试台「重放战斗 / 背包 / 战前教程」—— 把看过的那条删掉，那一屏下一次露出来再放
func replay_coach(kind: StringName) -> void:
	if flow.meta == null or _run == null or _run.chapter == null:
		return
	flow.meta.coach_seen.erase(String(_run.chapter.coach_for(kind)))
	flow.save_meta()
	_say("下一次进%s会再放一次教程" % REPLAY_LATER.get(kind, ""))
#endregion


## 2026-10-17：拒绝的原因是内部说明（点号、规则），玩家只看一句（186：提示行，按 [param code] 选话）；原文只进开发提示行
func _on_refused(_intent: MoveIntent, why: String, code: StringName) -> void:
	_say("走不了：" + why)
	super.say(UiText.t("notice.not_adjacent" if code == MapTravel.NOT_ADJACENT else "notice.cannot_move"))


const RoleRules = preload("res://core/run/role_rules.gd")


## 在地图上选点（[MapPick]）。读数暗下去：这时只有亮着的点和这一层的键按得动
func _map_pick(go_text: String) -> MapPick:
	if _tip != null:
		_tip.hide_tip()
	var pick := MapPick.open(self, _view, go_text)
	pick.top = _hud_host.overhang()
	_dim_hud(true)
	_confirm = pick
	pick.cancelled.connect(cancel_extract)
	pick.gui_input.connect(_tip_follow)
	return pick


func _end_pick(back: bool) -> void:
	if _confirm is MapPick:
		(_confirm as MapPick).close(back)
		_dim_hud(false)
		if _tip != null:
			_tip.hide_tip()


## 栏压暗；两角的读数和图例收起来，不挡着后面亮起来的点
func _dim_hud(on: bool) -> void:
	_hud_host.modulate = Color(0.6, 0.6, 0.6) if on else Color.WHITE
	for w: HudWidget in _hud_host.widgets.values():
		if w.id != &"hud_bar" and not HudLayout.in_bar(String(_hud_host.layout.entry_of(w.id).get("anchor", ""))):
			w.modulate.a = 0.0 if on else 1.0


## 选定了，要动手：收掉这一层，镜头留在选的地方看结果
func _pick_done() -> void:
	_end_pick(false)
	cancel_extract()


func _role_menu() -> void:
	if not _map_available():
		return
	if _run.character_id == &"astrologer":
		_star_menu()
		return
	_confirm = _shade(0.7, true)
	var panel := _modal_panel(UiText.t("role.salvage_title"), 20)
	_confirm.get_child(0).add_child(panel)
	var col := _vbox(8)
	panel.content.add_child(col)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(600, 280)
	col.add_child(scroll)
	var list := _vbox(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	list.add_child(_label(UiText.t("role.salvage_cost"), 14, UiPalette.DIM))
	for it: ItemInstance in _run.board.items():
		if ScavengerRun.can_salvage(_run, it):
			var parts: Array[String] = []
			for id in ScavengerRun.products(_run, it):
				parts.append(Names.of(_run.items.get_def(id)))
			var caption := "%s %s → %s" % [Names.of(it.def), it.origin, UiText.t("role.worth_join").join(parts)]
			var pick := _button(caption, _salvage.bind(it.uid), 14)
			pick.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART     # 英文名字长，折行，不横着滚
			list.add_child(pick)
	for it in ScavengerRun.sources(_run):     # SCAV-MOVE-01
		list.add_child(_button(UiText.t("move.open") % [Names.of_item(it), it.origin.y + 1, it.origin.x + 1], _move_menu.bind(it.uid), 18, UiTheme.TIER_PLAIN))
	if list.get_child_count() == 1:
		list.add_child(_label(UiText.t("role.salvage_none"), 14, UiPalette.DIM))
	col.add_child(_button(UiText.t("role.cancel"), cancel_extract, 14))


## SCAV-MOVE-01【拆东补西】：放弃这件，选一条词条移到哪件的哪一位。每行写着盖住什么、数值从多少到多少，点了就移
func _move_menu(uid: int) -> void:
	cancel_extract()
	var source := _run.board.get_item(uid)
	if source == null or not _map_available():
		return
	_confirm = _shade(0.7, true)
	var panel := _modal_panel(UiText.t("move.title") % Names.of_item(source), 20)
	_confirm.get_child(0).add_child(panel)
	var col := _vbox(8)
	panel.content.add_child(col)
	col.add_child(_label(UiText.t("move.cost"), 14, UiPalette.DIM))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(640, 300)
	col.add_child(scroll)
	var list := _vbox(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var keep := ""
	for target: ItemInstance in _run.board.items():
		var rows := ScavengerRun.options(_run, source, target)
		if rows.is_empty():
			continue
		var had := MovedAffix.of(target)
		list.add_child(_label(UiText.t("move.target") % [Names.of_item(target), target.origin.y + 1, target.origin.x + 1], 16, UiPalette.FG))
		if not had.is_empty():
			list.add_child(_label(UiText.t("move.replace"), 14, UiPalette.DIM))
		for row in rows:
			list.add_child(_button(ScavengerRun.option_text(_run, target, row), _move_apply.bind(uid, target.uid, int(row["source_index"]), int(row["target_index"])), 18, UiTheme.TIER_PLAIN))
			if int(row["chance"]) > 0:
				keep = UiText.t("move.keep") % int(row["chance"])
	if keep != "":
		col.add_child(_label(keep, 14, UiPalette.DIM))
	col.add_child(_button(UiText.t("role.cancel"), cancel_extract, 14))


func _move_apply(source: int, target: int, source_index: int, target_index: int) -> void:
	cancel_extract()
	if flow.screen != GameFlow.Screen.MAP or flow.run != _run:
		return
	var got := ScavengerRun.take(_run, source, target, source_index, target_index)
	if not got["ok"]:
		_say(UiText.t("move.fail"))
		return
	var part: ItemInstance = got["part"]
	_say(UiText.t("move.done") % Names.of_item(_run.board.get_item(target)) + (UiText.t("move.kept") % Names.of_item(part) if part != null else ""))
	if not flow.save():
		_say(UiText.t("move.unsaved"))
	refresh()


## 改星：能改的点在图上亮起来，点一下选中，再点一次（或点旁边的键）就改。有【观星】时会变成什么画在点旁边
func _star_menu() -> void:
	var ids := AstrologerChart.targets(_run, true)
	var free := AstrologerChart.route_free(_run)
	var usable := free or AstrologerChart.stars(_run) > 0
	if ids.is_empty():
		say(UiText.t("role.star_nowhere" if usable else "role.star_none"))
		return
	var quotes := {}
	for id in ids:
		quotes[id] = AstrologerChart.options(_run, _run.map.get_node(id))
	var pick := _map_pick(UiText.t("role.star_free" if free else "role.star_go"))
	pick.usable = usable
	pick.offer = func(_chosen: Array) -> Array: return ids
	if RoleRules.rank(_run, "oracle") > 0:
		pick.preview = func(_chosen: Array) -> Dictionary: return quotes.duplicate()
	pick.refused.connect(func() -> void: say(UiText.t("role.star_none")))
	pick.confirmed.connect(func(chosen: Array[int]) -> void: _star_confirm(chosen[0], quotes[chosen[0]]))
	pick.start()


func _star_confirm(id: int, quote: Array) -> void:
	if not _confirm is MapPick or _confirm.has_meta("triad") or flow.run != _run or _run.map.layout_meta.has(AstrologerChart.REVEALED):
		return
	if id not in AstrologerChart.targets(_run) or AstrologerChart.options(_run, _run.map.get_node(id)) != quote:
		cancel_extract()
		say(UiText.t("role.star_gone"))
		return
	if RoleRules.rank(_run, "triad") == 0:
		_star_apply(id)
		return
	var pool := AstrologerChart.star_pool(_run, _run.map.get_node(id))
	var row := AstrologerChart.Redraw.start(pool, RoleRules.rank(_run, "avoid"))
	if row.is_empty():
		return
	_pick_done()
	_run.map.layout_meta[AstrologerChart.REVEALED] = {"id": id, "row": row}
	if not flow.save():
		_run.map.layout_meta.erase(AstrologerChart.REVEALED)
		say(UiText.t("role.star_unsaved"))
		return
	_triad_panel()


## 三解：翻出来的几种围着那个点摆，点一张就定。已经翻开，不能退
func _triad_panel() -> void:
	var meta := _run.map.layout_meta
	var pending: Dictionary = meta.get(AstrologerChart.REVEALED, {})
	var id := int(pending.get("id", -1))
	var row: Dictionary = pending.get("row", {})
	if id not in AstrologerChart.targets(_run) or not AstrologerChart.Redraw.valid(AstrologerChart.star_pool(_run, _run.map.get_node(id)), row, RoleRules.rank(_run, "avoid")):
		meta.erase(AstrologerChart.REVEALED)
		say(UiText.t("role.star_gone"))
		return
	var pick_layer := _map_pick("")
	pick_layer.set_meta("triad", true)
	var line := _hbox(14)
	line.name = "Cards"
	for i in row.cards.size():
		var col := _vbox(10)
		line.add_child(col)
		var kind := StringName(row.cards[i])
		var label := ""
		var visits: Array = meta.get("sequence", {}).get("visits", [])
		if RoleRules.rank(_run, "sequence") > 0 and visits.size() == 2:
			var pair := String(visits[0]) == String(visits[1])
			var same := String(kind) in visits
			label = (UiText.t("role.orion") if pair and same else (UiText.t("role.libra") if pair or same else UiText.t("role.traveler")))
		var pick := _button(label, _triad_action.bind(_confirm, id, i, false), 16)
		pick.icon = MapNodeStyle.icon(kind)
		pick.expand_icon = true
		UiTheme.icon_tint(pick, (MapNodeStyle.of(kind)["color"] as Color).lightened(0.35))
		pick.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pick.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		pick.custom_minimum_size = Vector2(84, 84)
		pick.tooltip_text = NodeText.label_of(kind)
		pick.set_meta("pick", i)
		col.add_child(pick)
		if RoleRules.rank(_run, "avoid") > 0:
			var roll := _button(UiText.t("role.redraw") % int(row.left), _triad_action.bind(_confirm, id, i, true), 14)
			roll.disabled = int(row.left) <= 0
			roll.set_meta("roll", i)
			col.add_child(roll)
	pick_layer.fan(id, line)


func _triad_action(panel: Control, id: int, index: int, redraw: bool) -> void:
	if _confirm != panel or flow.run != _run or flow.screen != GameFlow.Screen.MAP:
		return
	var meta := _run.map.layout_meta
	var node := _run.map.get_node(id)
	var prior := meta.duplicate(true)
	var content := node.content.duplicate(true)
	if redraw:
		var pending: Dictionary = meta[AstrologerChart.REVEALED]
		var row := AstrologerChart.Redraw.replace_one(AstrologerChart.star_pool(_run, node), pending.row, index)
		if row.is_empty():
			return
		pending.row = row
	elif not AstrologerChart.rechart(_run, id, index):
		return
	if not flow.save():
		meta.clear()
		meta.merge(prior)
		node.content = content
		say(UiText.t("role.redraw_unsaved"))
		return
	_pick_done()
	if redraw:
		_triad_panel()
	else:
		_view.bursts[id] = MapPick.BURST_SEC
		refresh()


func _star_apply(id: int) -> void:
	_pick_done()
	if flow.screen != GameFlow.Screen.MAP or flow.run != _run or not AstrologerChart.rechart(_run, id, 0):
		say(UiText.t("role.star_gone"))
		return
	_view.bursts[id] = MapPick.BURST_SEC
	if not flow.save():
		say(UiText.t("role.unsaved"))
	refresh()


func _salvage(uid: int) -> void:
	cancel_extract()
	if flow.screen != GameFlow.Screen.MAP or flow.run != _run:
		return
	if not ScavengerRun.salvage(_run, uid):
		_say(UiText.t("role.not_now"))
		return
	_say(UiText.t("role.salvage_done"))
	if not flow.save():
		_say(UiText.t("move.unsaved"))
	refresh()


## 换命：先选近处一个，能和它对换的点接着亮；选了第二个，两点连上线、各画上换过来的样子，再确认
func _swap_menu() -> void:
	if not _map_available():
		return
	var pairs := AstrologerChart.swap_pairs(_run)
	var free := AstrologerChart.route_free(_run) or bool(_run.map.layout_meta.get("star_credit", false))
	if pairs.is_empty():
		say(UiText.t("role.swap_nowhere" if free or AstrologerChart.stars(_run) > 0 else "role.star_none"))
		return
	var pick := _map_pick(UiText.t("role.swap_free" if free else "role.swap_go"))
	pick.need = 2
	pick.offer = func(chosen: Array) -> Array: return pairs.keys() if chosen.is_empty() else pairs[chosen[0]]
	pick.preview = func(chosen: Array) -> Dictionary:
		if chosen.size() < 2:
			return {}
		return {chosen[0]: [_seen_kind(chosen[1])], chosen[1]: [_seen_kind(chosen[0])]}
	pick.confirmed.connect(func(chosen: Array[int]) -> void: _swap_confirm(chosen[0], chosen[1]))
	pick.start()


## 这个点现在看上去是什么：起雾、天黑看不清的不说破
func _seen_kind(id: int) -> StringName:
	var node := _run.map.get_node(id)
	var kind := MapNodeStyle.kind_key(node)
	return &"random" if _view.fogged.has(id) else (kind if kind != &"" else node.type)


func _swap_confirm(first: int, second: int) -> void:
	_pick_done()
	if not _map_available():
		return
	if AstrologerChart.swap_sites(_run, first, second, flow.save):
		for id in [first, second]:
			_view.bursts[id] = MapPick.BURST_SEC
		refresh()
	else:
		say(UiText.t("role.star_gone"))


const Haul := preload("res://core/run/remote_haul.gd")


const GuideRoute := preload("res://core/run/guide_route.gd")


func _has_guide() -> bool:
	return _run.character_id == &"astrologer" and _run.active_faith_id() == &"" and RoleRules.rank(_run, "guide") > 0 and not _run.has_pending_arrival()


func _guide_controls() -> void:
	_guide_rows.clear()
	_guide_tip = ""
	if _view != null:
		_view.guide_path.clear()
		_view.queue_redraw()
	if not _has_guide() or _run.travel.is_holding():
		return
	if _haul_mode() == "star" and not Haul.options(_run, "star").is_empty():
		_guide_rows.append([UiText.t("role.guide_tidy"), extract])
	var state: Dictionary = _run.map.layout_meta.get("star_guide", {})
	if _view != null and not state.is_empty() and not state.get("deviation", false) and not state.get("switch_ready", false):
		var path: Array = state.get("path", [])
		_view.guide_path.assign(path.slice(int(state.get("lit", 0))))
	_guide_tip = preload("res://core/run/star_guide.gd").hint(state) if not state.is_empty() else UiText.t("role.guide_pick")
	if (state.get("locked", false) and not state.get("switch_ready", false)) or state.get("arrived", false):
		return
	var choices := GuideRoute.choices(_run)
	for kind in ["extract", "core"]:
		if choices.has(kind):
			var plan: Dictionary = choices[kind]
			var title := UiText.t("role.guide_home") if kind == "extract" else UiText.t("role.guide_core")
			_guide_rows.append([UiText.t("role.guide_row") % [title, plan.cost, plan.fee], _select_guide.bind(kind, plan)])


func _select_guide(kind: String, quote: Dictionary) -> void:
	if not _map_available() or not _has_guide():
		return
	if GuideRoute.choices(_run).get(kind, {}) != quote or not GuideRoute.choose(_run, kind):
		_say(UiText.t("role.route_changed"))
	elif not flow.save():
		_say(UiText.t("role.route_unsaved"))
	refresh()


func _recover_star(panel: Control) -> void:
	if _confirm != panel or _haul_mode() != "star":
		return
	cancel_extract()
	_haul_menu()


func _haul_mode() -> String:
	if _has_guide():
		var state: Dictionary = _run.map.layout_meta.get("star_guide", {})
		var node := _run.current_node()
		if node != null and NodeEvents.effective_type(node) == &"extract" and not _countdown_closed(node) and state.get("kind") == "extract" and state.get("arrived", false) and not state.get("taken", false) and int(state.get("target", -1)) == _run.travel.current_id:
			return "star"
		return ""
	if _run.character_id != &"brutus" or _run.has_pending_arrival():
		return ""
	if RoleRules.rank(_run, "roads") > 0:
		return "all"
	if RoleRules.rank(_run, "haul") > 0 and int(_run.map.layout_meta.get("haul_left", 0)) > 0:
		return "near"
	return ""


func _haul_menu() -> void:
	var mode := _haul_mode()
	if mode.is_empty() or not _map_available():
		return
	var rows := Haul.options(_run, mode)
	var limit := rows.size() if mode == "all" else (1 if mode == "star" else int(_run.map.layout_meta.haul_left))
	_confirm = _shade(0.7, true)
	var panel := _modal_panel(UiText.t("role.fetch_title"), 20)
	_confirm.get_child(0).add_child(panel)
	var sides := _hbox(16)
	panel.content.add_child(sides)
	var goods := _haul_map(rows) if not rows.is_empty() else null     # 货在哪几个点：亮着的点一下只看那里的，再点一下看全部
	if goods != null:
		sides.add_child(goods)
	var col := _vbox(8)
	sides.add_child(col)
	var filters := _hbox(5)
	col.add_child(filters)
	var category := OptionButton.new()
	category.add_item(UiText.t("role.fetch_all_tags"))
	var order := OptionButton.new()
	for title in ["none", "value", "rarity", "weight", "cells", "per_cell", "per_weight"]:
		order.add_item(UiText.t("role.sort_" + title))
	var descending := CheckBox.new()
	descending.text = UiText.t("role.fetch_desc")
	var selected := CheckBox.new()
	selected.text = UiText.t("role.fetch_only_picked")
	for tick: CheckBox in [descending, selected]:
		UiTheme.ink_box(tick)
	for control in [category, order, descending, selected]:
		filters.add_child(control)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(510, 280)
	col.add_child(scroll)
	var list := _vbox(5)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var tip := HoverTip.new()
	_confirm.add_child(tip)
	scroll.get_v_scroll_bar().value_changed.connect(func(_v): tip.hide_tip())
	var tags := [""]
	var boxes: Array[CheckBox] = []
	var chosen: Array = []
	var info := _label("", 14, UiPalette.DIM)
	var accept := _button(UiText.t("role.fetch_take"), _haul_take.bind(mode, chosen, _confirm), 14)
	var update := func() -> void:
		var places := {}
		for row in chosen:
			places[row.node] = true
		var amount := str(chosen.size()) if mode == "all" else "%d/%d" % [chosen.size(), limit]
		info.text = UiText.t("role.fetch_info") % [amount, places.size()]
		accept.disabled = chosen.is_empty()
		var hidden_n := 0
		var sorted := boxes.duplicate()
		for box: CheckBox in boxes:
			var index := int(box.get_meta("index"))
			var row: Dictionary = rows[index]
			var it: ItemInstance = row.item
			box.visible = (goods == null or goods.selected_id in [-1, row.node]) and (category.selected == 0 or it.def.has_tag(tags[category.selected])) and (not selected.button_pressed or box.button_pressed)
			if not box.visible and box.button_pressed:
				hidden_n += 1
		if hidden_n > 0:
			info.text += UiText.t("role.fetch_hidden") % hidden_n
		sorted.sort_custom(func(a: CheckBox, b: CheckBox) -> bool:
			var x: float = a.get_meta("values")[order.selected]
			var y: float = b.get_meta("values")[order.selected]
			if x == y:
				return int(a.get_meta("index")) < int(b.get_meta("index"))
			if is_inf(x) or is_inf(y):
				return is_inf(y)
			return x > y if descending.button_pressed else x < y)
		for i in sorted.size():
			list.move_child(sorted[i], i)
		tip.hide_tip()
	for row in rows:
		var it: ItemInstance = row.item
		var box := CheckBox.new()
		UiTheme.ink_box(box)
		var weight := ItemWeight.of_in(it, null)
		var cells := it.def.cell_count()
		var price := it.def.value * it.stack_count()
		box.set_meta("index", boxes.size())
		box.set_meta("values", [0, price, it.def.rarity, weight, cells, float(price) / cells if cells > 0 else INF, float(price) / weight if weight > 0 else INF])
		boxes.append(box)
		for tag in it.def.tags:
			if not tags.has(tag):
				tags.append(tag)
				category.add_item(Glossary.tag_name(tag))
		box.mouse_entered.connect(func():
			goods.point_at(row.node)     # 图上圈出它在哪
			if flow.tooltips_enabled():
				tip.show_item(ItemTooltip.describe_full(it), get_global_mouse_position(), box.get_global_rect(), it.def))
		box.mouse_exited.connect(func():
			goods.clear_hover()
			tip.hide_tip())
		box.text = UiText.t("role.fetch_row") % [Names.of(it.def), it.stack_count(),
			price, weight, cells]
		box.toggled.connect(func(on: bool) -> void:
			if on and chosen.size() >= limit:
				box.set_pressed_no_signal(false)
				return
			if on:
				chosen.append(row)
			else:
				chosen.erase(row)
			update.call())
		list.add_child(box)
	for menu in [category, order]:
		menu.item_selected.connect(func(_i): update.call())
	if goods != null:
		goods.node_pressed.connect(func(id: int, button: int, _shift: bool) -> void:
			if button == MOUSE_BUTTON_LEFT and goods.pick_ids.has(id):
				goods.selected_id = -1 if goods.selected_id == id else id
				update.call())
	descending.toggled.connect(func(_on): update.call())
	selected.toggled.connect(func(_on): update.call())
	if rows.is_empty():
		list.add_child(_label(UiText.t("role.fetch_none"), 14, UiPalette.DIM))
	if mode == "all" and not rows.is_empty():
		var tools := _hbox(6)
		col.add_child(tools)
		for how in ["all", "clear", "flip"]:
			tools.add_child(_button(UiText.t("role.fetch_" + how), func() -> void:
				for box: CheckBox in boxes:
					if not box.visible:
						continue
					box.set_pressed_no_signal(not box.button_pressed if how == "flip" else how == "all")
				chosen.clear()
				for i in boxes.size():
					if boxes[i].button_pressed:
						chosen.append(rows[i])
				update.call()))
	col.add_child(info)
	col.add_child(accept)
	col.add_child(_button(UiText.t("role.cancel"), cancel_extract, 14))
	update.call()


## 取货窗左边的小地图：有货的点亮着，下面写几件
func _haul_map(rows: Array) -> MapView:
	var counts := {}
	for row in rows:
		counts[row.node] = int(counts.get(row.node, 0)) + 1
	var view := MapView.new()
	view.name = "HaulMap"
	view.custom_minimum_size = Vector2(430, 400)
	view.clip_contents = true
	view.skin = _view.skin
	view.graph = _run.map
	view.current_id = _run.travel.current_id
	view.fogged = _view.fogged
	view.night = _view.night
	view.pick_ids = counts
	for id: int in counts:
		view.store_labels[id] = UiText.t("role.haul_count") % counts[id]
	view.resized.connect(view.frame_spawns.bind(counts.keys() + [view.current_id]))
	return view


func _haul_take(mode: String, chosen: Array, owner_panel: Control) -> void:
	if _confirm != owner_panel:
		return
	cancel_extract()
	if not _map_available() or mode != _haul_mode() or not Haul.commit(_run, mode, chosen):
		_say(UiText.t("role.fetch_changed"))
		return
	_say(UiText.t("role.fetch_done") % chosen.size())
	if not flow.save():
		_say(UiText.t("role.fetch_unsaved"))
	refresh()
