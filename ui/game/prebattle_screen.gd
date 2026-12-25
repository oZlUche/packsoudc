## 战前准备屏（084，作者定）：踩上战斗点（或事件里选了开打、搜索遭遇了）先到这里，不是直接开打。
##
## 右边是对手（作者 2026-10-21 18:19：和回放统一，自己在左）：从节点内容重建的棋盘（[method EnemyKit.board_of]）与一排属性签（生命 / 耐力 / 耗气 / DPS / 特殊能力）—— 和真打出来的是同一份编译（4.2）；
## 左边是自己的棋盘与地上（[InventoryPanel]），棋盘里随便挪；249（作者 2026-10-24）：开战前不丢东西 —— 棋盘上的出不去（拖出去弹回、
## 右键「放到地上」灰着、双击不搬），不想让它打就右键「不参战」；地上的照样能拾进棋盘。
## 只有一个按钮「开战」：棋盘上一件会出手的东西都没有时灰掉（打不起来的仗不让开）。这一屏是**必须过的**：不能收起回地图，也走不了 ——
## 248：地图上看得见的战斗 / 精英点可以「退回」（退回上一个点、照走一步，这一场留着）
extends GameScreen

var _node: MapNode = null
var _content: Dictionary = {}
var _type: StringName = &"battle"
var _enemy_view: InventoryView
## 铜面板三屏：两列、中缝、两排属性签（敌人那排自己建；自己那排是背包面板摘出来的）
var _left: VBoxContainer = null
var _right: VBoxContainer = null
var _lane: PrebattleLane = null
var _enemy_strip: StatsStrip = null
var _player_strip: StatsStrip = null
## 内容离铜面板外沿（含面板自己的 40 内缩）；作者 15:44：右列离右沿再远一点 —— 两边一起放宽，中缝仍在正中
const PANEL_MARGIN := 50
## 属性签上沿离较低那块棋盘的外框下沿（battle_stats v2 `prebattle_row`：+18；竖排本身隔 10）
const STRIP_GAP := 18
const ENEMY_FRAME := "corpse"
const PLAYER_FRAME := "player"
var _start_btn: Button
## 231：面板里的整列（开战过场时淡掉，铜面板本身留着）
var _col: VBoxContainer = null
## 作者 2026-10-21 定（战旗 / 纸卷）：「开战」是一面战旗，四态，字画在图里；可点的是旗面
const FIGHT_ART := "res://assets/ui/battle/"
const FIGHT_HIT := Rect2(22, 10, 156, 108)
var _why: Label
var _marcus_opening: Label
## MAP04-C：秤砣巨像的称包敌情（现在超重几档、它会多多少护甲），放下东西立刻跟着变
var _colossus_note: Label
## FOE-READ-01：对手棋盘上的图标、【详细】和它开着没有
var _foe_signs: FoeSignLayer = null
var _detail_btn: Button = null
var _detail_open := false
var _echo_line: EchoLine     # RIDGE-BOSS-03
var _terrain_line: HBoxContainer     # TERRAIN-01
var _weather_line: HBoxContainer
var _missing_dial: MissingDial     # HOUR-BOSS-03
## 256 补（架构 2026-10-26 17:05）：「为什么开不了 / 空棋盘」那句写在旗旁边的一张便条上 —— 不另起一行（铜面板不超出顶端栏下面），226 落在纸上
var _why_note: PanelContainer = null
const WHY_W := 200.0
var _slip_btn: Button = null
## COLLECTOR-03 收藏家【私人商店】
var _shop_btn: Button = null
## COLLECTOR-05 收藏家【一掷千金】这一场投几成，和写花费、余款、开场伤害的那一行
const CollectorWealth := preload("res://core/run/roles/collector_wealth.gd")
var _throw_btn: Button = null
var _throw_pct := 0
var _wealth: Label = null
const WEALTH_W := 340.0
## 256：偷袭（安德烈乌斯）的平石键（作者 15:49 定稿：和「退回」同一种四态整图 `battle/ambush_key*`，字由代码写）
var _ambush_btn: IconButton = null
const AMBUSH_ART := "battle/ambush_key"
## 248：「退回」（作者 2026-10-24 14:44 选丙「回头脚印」：平的白灰石键，左头两只脚印，四态 `battle/retreat_key*`）。
## 图里不带字：字由代码写在 json 的 `text_rect` 里（中英文同一张图）。退不了的场合不建
var _retreat_btn: IconButton = null
var _release_btn: Button = null
## TECH-NEW-01【预演】
var _rehearse_btn: Button = null
var _rehearsal: Label = null
var _rehearsal_box: PanelContainer = null
const RETREAT_ART := "battle/retreat_key"
const RETREAT_W := 112.0
## P07-L1-16：「逃跑 N%」键（用「退回」的石键图）、建页时的样子（确认时原样交回）、共享次数那一行
var _escape_btn: IconButton = null
var _escape_view: Dictionary = {}
var _chances: Label = null
const ESCAPE_FONT := 15
## 147：腰带里能在这儿用的（烟雾弹）一件一个按钮
const RemedyPolicy := preload("res://core/run/skills/remedy_policy.gd")
var _remedy: Button
var _threshold := 0
var _belt_row: HBoxContainer = null
var _hunt_btn: Button = null     # P07-L1-03
var _hunt_page: Control = null
## P07-L1-17：「偷取」键、按下时那一页的样子、选物那一块
var _steal_btn: Button = null
var _steal_view: Dictionary = {}
var _theft_page: Control = null
var _chaos_btn: Button = null     # P07-L1-18
var _chaos_view: Dictionary = {}
var _ten_feint_btn: Button = null     # P07-L1-18 A2
var _ten_rush_btn: Button = null
var _ten_note: P07AndreusTenNote = null
var _ten_peek: P07AndreusTenPeek = null     # ANDREUS-02
var _four: P07FourSecondPanel = null     # P07-L1-22 A2
var _save_note: Label = null     # QA-Action-Ledger ten-write
var _save_box: PanelContainer = null
var _sun_btn: Button = null     # P07-L1-05
var _sun_page: Control = null
var _yield_btn: Button = null     # P07-L1-12
var _yield_page: Control = null
## SKILL-HUNDRED-01：【百器】的键和它点开的小窗
var _hundred: Button = null
var _hundred_box: HundredBox = null
var _inv: Control
## 157：两边的名牌
var _enemy_plate_node: Nameplate = null
var _player_plate_node: Nameplate = null
## 218 补充一（217 批三）：战前屏的教程（章节 `coaches` 的 `prebattle`），名牌与两排签刷出来之后放
var _coach: CoachOverlay = null
## 218 补充一：战前屏教程能指的地方（[method control_rect]）
const COACH_TARGETS: Array[StringName] = [&"enemy_board", &"stats", &"my_board", &"fight_button"]


func open(payload: Dictionary) -> void:
	_node = payload.get("node", null)
	_content = payload.get("content", {})
	_type = StringName(String(payload.get("type", "battle")))
	# 铜面板三屏（UI替换美术 bronze3，作者 2026-10-21 16:15）：铜面板、没有标题条和玩法说明；两列中间一条刻线中缝，正中一枚双剑铜章
	var panel := _bronze_panel(Vector2(0, 0), PANEL_MARGIN)
	# 256 补（架构 17:05）：铜面板不超出顶端栏下面（1000 − 16 − 顶端栏 = 884）—— 对手六行的棋盘时两排之间只留 4（旗图上沿自带 10 的透明边，看着仍是 14）
	var col := _vbox(4)
	panel.add_child(col)
	_col = col

	# 157：对阵式，两列等宽；作者 2026-10-21 18:19：和战斗回放统一 —— 自己在左、对手在右。属性签在两块棋盘下面同一条线上（battle_stats v2 `prebattle_row`）
	var row := _hbox(0)
	col.add_child(row)
	_left = _vbox(10)
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_left)
	_enemy_plate_node = _enemy_plate(_content)
	_left.add_child(_enemy_plate_node)
	_enemy_view = InventoryView.make(flow.run.events.pending_battle_board() if not flow.run.events.pending_battle.is_empty() else EnemyKit.board_of(_content, flow.items, true, true), font, true)
	_enemy_view.mouse_filter = Control.MOUSE_FILTER_STOP     # 只看（没登记进拖拽层，点了没事），停上去有说明
	_left.add_child(_enemy_view)
	BoardFrame.around(_enemy_view, ENEMY_FRAME)
	var tip := HoverTip.new()
	add_child(tip)
	tip.watch(_enemy_view)
	_foe_signs = FoeSignLayer.over(_enemy_view, tip)     # FOE-READ-01
	_left.add_child(_strip_gap())
	_enemy_strip = StatsStrip.new()
	_enemy_strip.use_inlay(true, StatsStrip.ORDER_ENEMY)
	_enemy_strip.tip = tip
	_left.add_child(_enemy_strip)
	_terrain_line = TerrainMark.line(WHY_W)
	_left.add_child(_terrain_line)
	_weather_line = WeatherMark.battle_line(WHY_W)
	_left.add_child(_weather_line)
	_colossus_note = _wrapped("", 13, UiTheme.INK, WHY_W)
	_colossus_note.name = "ColossusWeigh"
	_colossus_note.visible = false
	_detail_btn = UiTheme.make_stone_button(UiText.t("sign.more"), _toggle_detail, false, Vector2(84, 32), 15)     # FOE-READ-01：棋盘上有图标的，原来那段字收在这里
	_detail_btn.name = "FoeDetail"
	_detail_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_detail_btn.visible = false
	_left.add_child(_detail_btn)
	_left.add_child(_colossus_note)
	_echo_line = EchoLine.new()
	_echo_line.name = "EchoLine"
	_echo_line.visible = false
	_left.add_child(_echo_line)
	_missing_dial = MissingDial.new()
	_missing_dial.name = "MissingDial"
	_missing_dial.visible = false
	_left.add_child(_missing_dial)

	_lane = PrebattleLane.new()
	_lane.center_on = _overlay_frame
	_lane.pressed.connect(_on_lane_pressed)     # 2026-10-22：点正中那枚双剑铜章 = 按「开战」
	row.add_child(_lane)

	_right = _vbox(10)
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_right)
	_player_plate_node = _player_plate()
	_right.add_child(_player_plate_node)
	_inv = InventoryPanelScript.new()
	_inv.setup(flow.run, font)
	if flow.meta != null:
		_inv.vault = flow.meta.vault     # VAULT-01：没有撤离确认的决战前也看得到
	_inv.ground_exit_notice = UiText.t("pre.no_drop")     # 249：开战前不丢东西（「不参战」照旧）
	_right.add_child(_inv)
	for line in [_inv.exhibit_line, _inv.combo_list]:
		if line != null:
			UiTheme.label(line, 12, UiTheme.INK)     # 铜底上灰字看不清
	BoardFrame.around(_inv.board_view, PLAYER_FRAME)
	var hull := HullModule.of(flow.run)
	if hull != null:
		_inv.enable_hull(hull.low())     # MAP07-A：先看这一场真会用的那种
	_inv.hold_nine()     # 255 补充一：面板按九格定宽，窄的棋盘居中
	_right.add_child(_strip_gap())
	_player_strip = _inv.detach_strip()
	_player_strip.use_inlay(true, StatsStrip.ORDER_PLAYER)
	_right.add_child(_player_strip)
	_marcus_opening = _wrapped("", 13, UiTheme.INK, WHY_W)
	_marcus_opening.name = "MarcusOpeningOrder"
	_right.add_child(_marcus_opening)
	row.move_child(_right, 0)     # 自己那列放最左，中缝其次，对手那列在右
	row.move_child(_lane, 1)

	# 「开战」居中、主档；腰带件在左，信仰 / 技能给的动作在右，开不了的原因写在旗右边的便条上
	var buttons := _hbox(10)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_belt_row = _hbox(10)     # 147：腰带里能在战前用的（160：名字后面带数量）
	buttons.add_child(_belt_row)
	_remedy = _button("", _cycle_remedy, 14)
	_remedy.name = "RemedyPolicy"
	buttons.add_child(_remedy)
	if flow.run != null and flow.run.active_faith_id() == &"skill" and SkillHundredPerk.has(LevelModule.of(flow.run)):
		_hundred = _button("", toggle_hundred, 14)
		_hundred.name = "HundredKey"
		_hundred.tooltip_text = UiText.t("hundred.key_tip")
		buttons.add_child(_hundred)
	var flag := IconButton.make_art(FIGHT_ART, "fight" if UiText.lang == "zh" else "fight_en", UiText.t("pre.fight"), "", start_battle)
	flag.hit_rect = FIGHT_HIT
	_start_btn = flag
	KeyWalk.home(_start_btn)
	buttons.add_child(_start_btn)
	_why_note = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_SUMMARY_NOTE, 12, 18, 12, 8)     # 上边给图钉留地方（同熔炉的便条）
	UiTheme.apply_tone(_why_note, UiTheme.PANEL_SUMMARY_NOTE)
	_why_note.name = "WhyNote"
	_why_note.visible = false
	_why = _wrapped("", 13, UiTheme.INK_WARN, WHY_W)
	_why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_why.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_why_note.add_child(_why)
	buttons.add_child(_why_note)
	# QA-Action-Ledger ten-write：写档没成功的那一句，写在同样的便条上（平时不占地方）
	_save_box = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_SUMMARY_NOTE, 12, 18, 12, 8)
	UiTheme.apply_tone(_save_box, UiTheme.PANEL_SUMMARY_NOTE)
	_save_box.name = "SaveNoteBox"
	_save_box.visible = false
	_save_note = _wrapped("", 13, UiTheme.INK_WARN, WHY_W)
	_save_note.name = "SaveNote"
	_save_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_save_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_save_box.add_child(_save_note)
	buttons.add_child(_save_box)
	# 093（蛮神 3 级）：信仰级效果给的额外动作。188 补充一：一条效果可以给几个（耗体力 / 耗信力立即击败），不够的灰着、写原因
	var altar := AltarModule.of(flow.run)     # 101：信仰级效果在神坛模块里取
	for p in (altar.perks() if altar != null else []):
		var perk := p as FaithPerk
		for a in perk.prebattle_actions(flow.run, _type):
			var option: StringName = a["option"]
			var pb := _button(String(a["label"]), func(): smite(option), 14)
			pb.disabled = String(a["why"]) != ""
			pb.tooltip_text = String(a["why"]) if pb.disabled else perk.describe()
			pb.set_meta("perk_option", option)
			buttons.add_child(pb)
	# P07-L1-03：本趟接受了狩猎「分标」试用 —— 多一枚「分标」键，按下弹选择预览（二线判定接通前只能看，不改这一场）
	if P07HuntRun.active(flow.run):
		_hunt_btn = _button(_hunt_label(), func(): open_hunt_pick(), 14)
		_hunt_btn.name = "HuntRunKey"
		buttons.add_child(_hunt_btn)
	# P07-L1-05：本趟接受了日神「借明」—— 多一枚「借明」键，按下弹选择（选一件这一战能在夜里出手的武器）
	if P07SunRun.active(flow.run):
		_sun_btn = _button(_sun_label(), func(): open_sun_pick(), 14)
		_sun_btn.name = "SunRunKey"
		_sun_btn.mouse_entered.connect(func(): _mark_sun(int(P07SunRun.plan_now(flow.run).get("uid", 0))))     # 指着键，背包上描出定了的那件
		_sun_btn.mouse_exited.connect(func(): _mark_sun(0))
		buttons.add_child(_sun_btn)
	# P07-L1-12：本趟接受了技巧「让手」—— 多一枚「让手」键，按下弹选择（选一件让出、一件接手）
	if P07SkillYieldRun.pick_open(flow.run):
		_yield_btn = _button(_yield_label(), func(): open_yield_pick(), 14)
		_yield_btn.name = "YieldKey"
		buttons.add_child(_yield_btn)
	# 136：脱身（安德烈乌斯）：这一场不打。166 补充一：主动技能藏着时不建
	var slip := flow.slip_skill()
	if slip != null and not RunSkills.ACTIVE_HIDDEN:
		_slip_btn = _button("", func(): slip_battle(), 14)
		_slip_btn.tooltip_text = slip.describe()
		buttons.add_child(_slip_btn)
	# ROLE-MERCHANT-01：行商 —— 普通战斗 / 精英可「绕行」；首领面前可「谈判过关」（不够条件灰着、写原因）
	if MerchantRoute.is_merchant(flow.run):
		if MerchantRoute.detour_reason(flow.run) == "":
			_detour_btn = _button(MerchantRoute.detour_label(flow.run), func(): detour(), 14)
			_detour_btn.name = "MerchantDetour"
			_detour_btn.tooltip_text = MerchantRoute.tx("detour_tip")
			buttons.add_child(_detour_btn)
		var pass_why := MerchantRoute.pass_reason(flow.run)
		if pass_why == "" or pass_why in [MerchantRoute.X_PROFIT, MerchantRoute.X_FUNDS]:
			_pass_btn = _button(MerchantRoute.tx("pass") % MerchantRoute.pass_price(flow.run), func(): pass_core(), 14)
			_pass_btn.name = "MerchantPass"
			_pass_btn.disabled = pass_why != ""
			_pass_btn.tooltip_text = (MerchantRoute.tx("pass_tip") % MerchantRoute.pass_profit(flow.run)) + "\n" + \
				(MerchantRoute.tx("profit") % MerchantRoute.profit(flow.run)) + ("\n" + MerchantRoute.reason_text(pass_why, flow.run) if pass_why != "" else "")
			buttons.add_child(_pass_btn)
	# ESCAPE-BAG-01：扔逃生袋退出这一场（首领不给）；战前整理会改包里的东西，露不露每次刷新再问
	_toss_btn = _button(EscapeBag.tx("key"), func(): open_escape_bag(), 14)
	_toss_btn.name = "EscapeBagKey"
	_toss_btn.tooltip_text = EscapeBag.tx("key_tip")
	_toss_btn.visible = EscapeBag.offered(flow.run)
	buttons.add_child(_toss_btn)
	# GLOVE-01：穿着软底鞋走过去；战前挪靴子会变，露不露每次刷新再问
	_past_btn = _button(UiText.t("pre.walk_past"), func(): walk_past(), 14)
	_past_btn.name = "WalkPastKey"
	_past_btn.tooltip_text = UiText.t("pre.walk_past_tip")
	_past_btn.visible = BootsRun.can_pass(flow.run)
	buttons.add_child(_past_btn)
	# P07-L1-17：偷取 —— 普通固定战点、安德烈乌斯：从敌人身上拿一件（打赢后不再掉）
	_steal_view = flow.steal_view()
	if bool(_steal_view.get("shown", false)):
		_steal_btn = _button(P07TheftSettlement.tx("steal") % int(_steal_view["pct"]), func(): steal_try(), 14)
		_steal_btn.name = "StealKey"
		_steal_btn.tooltip_text = P07TheftSettlement.tx("steal_tip")
		var steal_why := String(_steal_view["why"])
		if steal_why != "":
			_steal_btn.disabled = true
			_steal_btn.tooltip_text = steal_why
		buttons.add_child(_steal_btn)
	# P07-L1-18：趁乱脱身 —— 持牌、偷到并整理回原页后试一次（不耗次数），和耗 1 次的溜走分开
	_chaos_view = flow.chaos_view()
	if bool(_chaos_view.get("shown", false)):
		_chaos_btn = _button(P07AndreusTen.tx("chaos_key") % int(_chaos_view["pct"]), func(): chaos_try(), 14)
		_chaos_btn.name = "ChaosKey"
		_chaos_btn.tooltip_text = P07AndreusTen.tx("chaos_line") % [int(_chaos_view["cells"]), int(_chaos_view["weight"]),
			int(_chaos_view["capacity"])]
		if int(_chaos_view["count"]) != int(_chaos_view["cells"]):
			_chaos_btn.tooltip_text += P07AndreusTen.tx("chaos_count") % int(_chaos_view["count"])     # 轻手轻脚
		var chaos_why := String(_chaos_view["why"])
		if chaos_why != "":
			_chaos_btn.disabled = true
			_chaos_btn.text = P07AndreusTen.tx("chaos_name")     # 还不能按：不写概率
			_chaos_btn.tooltip_text = P07AndreusTen.chaos_why_text(chaos_why)
		buttons.add_child(_chaos_btn)
	# P07-L1-18 A2：假退迎战 —— 持牌就给（普通迎战、偷后迎战、偷取失手后都可），前两次来袭必闪，与偷袭互斥，不扣次
	if P07AndreusTen.holds(flow.run, P07AndreusTen.FEINT) and not flow.run.events.pending_battle.is_empty():
		_ten_feint_btn = _button(P07AndreusTen.tx("feint_key"), func(): feint_try(), 14)
		_ten_feint_btn.name = "TenFeintKey"
		_ten_feint_btn.tooltip_text = P07AndreusTen.tx("feint_tip")
		buttons.add_child(_ten_feint_btn)
	# P07-L1-18 A2：抢先一步 —— 持牌就给，像偷袭一样耗一次：削血改 20%（暗记照加），先出手的那件武器早 1.5 秒
	if P07AndreusTen.holds(flow.run, P07AndreusTen.RUSH) and not flow.run.events.pending_battle.is_empty():
		_ten_rush_btn = _button(P07AndreusTen.tx("rush_key"), func(): rush_try(), 14)
		_ten_rush_btn.name = "TenRushKey"
		_ten_rush_btn.tooltip_text = P07AndreusTen.tx("rush_tip") % P07AndreusTen.rush_pct(flow.run)
		var rush_why := ambush_reason()
		if rush_why != "":
			_ten_rush_btn.disabled = true
			_ten_rush_btn.tooltip_text = rush_why
		buttons.add_child(_ten_rush_btn)
	# 256：偷袭 —— 战前屏的平石键，按下 = 用掉一次 + 开战
	var amb := flow.prebattle_skill()
	if amb != null:
		_ambush_btn = _make_art_key(AMBUSH_ART, UiText.t("pre.ambush"), amb.describe(), func(): ambush())
		buttons.add_child(_ambush_btn)
	# COLLECTOR-03：收藏家战前也能叫随行商人（雇护卫就在这里）
	if flow.run != null and flow.run.character_id == &"collector":
		_shop_btn = _button(UiText.t("role.private_shop"), func(): private_shop(), 14)
		_shop_btn.name = "PrivateShopKey"
		_shop_btn.tooltip_text = UiText.t("role.private_shop_tip")
		buttons.add_child(_shop_btn)
		# COLLECTOR-07：贵宾通行证 —— 普通战斗、精英付钱绕行（证没带在柜外、钱不够就灰着写原因）
		if Curation.detour_offered(flow.run):
			_detour_btn = _button(Curation.detour_label(flow.run), func(): detour(), 14)
			_detour_btn.name = "CollectorDetour"
			buttons.add_child(_detour_btn)
		# COLLECTOR-05：键和那一行叠在旗子这一排里，不另占高度（八行棋盘下面没有空位）
		var stake_box := _vbox(4)
		if not CollectorWealth.tiers(flow.run).is_empty():
			_throw_btn = _button("", cycle_throw, 14)
			_throw_btn.name = "ThrowKey"
			_throw_btn.tooltip_text = UiText.t("role.throw_tip")
			stake_box.add_child(_throw_btn)
		_wealth = _wrapped("", 13, UiTheme.INK, WEALTH_W)
		_wealth.name = "CollectorWealth"
		stake_box.add_child(_wealth)
		buttons.add_child(stake_box)
	if KnackModule.level_of(flow.run, KnackModule.REHEARSE) > 0:     # TECH-NEW-01【预演】：算过的写在键上面
		var box := _vbox(4)
		_rehearsal = _wrapped("", 13, UiTheme.INK, WHY_W)
		_rehearsal.name = "RehearsalRows"
		_rehearsal_box = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_SUMMARY_NOTE, 12, 18, 12, 8)
		UiTheme.apply_tone(_rehearsal_box, UiTheme.PANEL_SUMMARY_NOTE)
		_rehearsal_box.add_child(_rehearsal)
		box.add_child(_rehearsal_box)
		_rehearse_btn = UiTheme.make_stone_button("", rehearse, false, Vector2(100, 36), 16)     # 和旁边【偷袭】【退回】同一种平石键
		_rehearse_btn.name = "RehearseKey"
		box.add_child(_rehearse_btn)
		buttons.add_child(box)
	var guild := GuildModule.of(flow.run)
	if guild != null and guild.can_release():     # GUILD-02：纸条标着的野兽，能放它走
		_release_btn = _button(UiText.t("guild.release"), func(): flow.release_beast(), 14)
		_release_btn.name = "ReleaseKey"
		_release_btn.tooltip_text = UiText.t("guild.release_tip")
		buttons.add_child(_release_btn)
	for c in buttons.get_children():
		(c as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER     # 旗比按钮高：别的按钮不跟着拉长
	# 248：「退回」放在左下角（战旗居中，右边垫一块同宽的空位让它不偏）；地图上看得见的战斗 / 精英点才有
	var foot := _hbox(0)
	var corner := VBoxContainer.new()
	corner.alignment = BoxContainer.ALIGNMENT_END
	corner.custom_minimum_size = Vector2(RETREAT_W, 0)
	_escape_view = flow.escape_view()     # P07-L1-16：这一趟的固定战点 —— 「退回」的位置改为「逃跑」
	if P07EncounterActions.on(flow.run) and P07EncounterActions.has_pool(flow.run):
		var ch := P07EncounterActions.chances(flow.run)
		_chances = UiTheme.make_label(P07EncounterActions.tx("chances") % [ch.x, ch.y], 14, UiTheme.INK)
		_chances.name = "EncounterChances"
		_chances.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var plate := PanelContainer.new()     # 浅石小格上（不是裸字），同选牌框的标题格
		plate.theme_type_variation = UiTheme.PANEL_HUD_WELL
		UiTheme.apply_tone(plate, UiTheme.PANEL_HUD_WELL)
		plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_child(_chances)
		corner.add_child(plate)
	if bool(_escape_view.get("shown", false)):
		var sure := bool(_escape_view["sure"])
		var slip_away := String(_escape_view["act"]) == P07ActionLedger.A_SLIP     # A2：这次偷到了东西 = 保证溜走，耗 1
		_escape_btn = _make_art_key(RETREAT_ART, P07EncounterActions.tx("slip" if slip_away else "escape") % int(_escape_view["pct"]),
			P07EncounterActions.tx("slip_tip" if slip_away else ("escape_sure_tip" if sure else "escape_tip")), func(): escape_try())
		_escape_btn.name = "EscapeKey"
		_escape_btn.art_label_size = mini(_escape_btn.art_label_size, ESCAPE_FONT)
		var why := String(_escape_view["why"])
		if why != "":
			_escape_btn.disabled = true
			_escape_btn.tooltip_text = why
		corner.add_child(_escape_btn)
	elif flow.retreat_reason() == "":
		_retreat_btn = _make_art_key(RETREAT_ART, UiText.t("pre.retreat"), UiText.t("pre.retreat_tip"), func(): retreat())
		corner.add_child(_retreat_btn)
	if P07EncounterActions.on(flow.run) and narrow() and (_ambush_btn != null or _steal_btn != null or _chaos_btn != null or _ten_feint_btn != null or _ten_rush_btn != null):
		_fold_actions(corner)     # P07-L1-16 A2：窄屏把偷袭、偷取（L1-17）收进「行动」，逃跑留在原处
	foot.add_child(corner)
	buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(buttons)
	var mirror := VBoxContainer.new()
	mirror.alignment = BoxContainer.ALIGNMENT_END
	mirror.custom_minimum_size = Vector2(RETREAT_W, 0)
	mirror.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(mirror)
	_ten_note = P07AndreusTenNote.for_page(flow.run, flow.run.events.pending_battle_node())     # P07-L1-18：洞察与暗记预告
	_ten_peek = P07AndreusTenPeek.for_page(flow)     # ANDREUS-02 识货：偷之前看见下一手
	if _ten_note != null and _ten_peek != null:     # 两块并排：不多占一行，页面不长高
		var pair := _hbox(10)
		pair.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pair.add_child(_ten_note)
		pair.add_child(_ten_peek)
		col.add_child(pair)
	elif _ten_note != null:
		col.add_child(_ten_note)
	elif _ten_peek != null:
		col.add_child(_ten_peek)
	_four = P07FourSecondPanel.for_page(flow.run, flow.run.events.pending_battle_node(), _inv.drag_layer())     # P07-L1-22 A2：前 4 秒估算（只读）
	if _four != null:
		_four.foe_item = func(uid: int) -> ItemInstance: return _enemy_view.inventory.get_item(uid)     # SMALL-READ-01
		# 作者 12-24：不贴着名牌。固定在右下角，和左下角的「退回」对称；对手棋盘多高都在这里。左边垫一样宽，战旗仍居中
		_four.size_flags_horizontal = Control.SIZE_SHRINK_END
		_four.size_flags_vertical = Control.SIZE_SHRINK_END
		mirror.add_child(_four)
		corner.custom_minimum_size.x = maxf(RETREAT_W, _four.get_combined_minimum_size().x)
	col.add_child(foot)
	flow.run.board.changed.connect(_refresh)
	if flow.run.wallet != null:
		flow.run.wallet.changed.connect(_on_wallet)
	var belt := BeltModule.of(flow.run)
	if belt != null:
		belt.changed.connect(_refresh_belt)
	_refresh_belt()
	_refresh()
	_fit_duel_panel()
	_maybe_coach.call_deferred()
	_unfurl_flag.call_deferred()
	var waiting := P07TheftSettlement.open_offer(flow.run)
	if not waiting.is_empty():
		open_steal_pick(waiting)     # P07-L1-17：偷中了还没选（读档回来）：先选


## 231：进场时「开战」战旗从挂杆往下展开（排版定了再展；灰着的旗不摆）
func _unfurl_flag() -> void:
	if _start_btn != null and is_instance_valid(_start_btn):
		UiMotion.unfurl(_start_btn, UiMotion.enabled(flow.settings), UiMotion.UNFURL_SEC, not _start_btn.disabled)


## 231：开战过场的前半（战斗屏 [method BattleScreen.intro_from] 调）：战旗收起、两列内容淡掉，铜章交出去。返回铜章的屏幕框
func outro(on: bool, sec: float = 0.2) -> Rect2:
	if _start_btn != null:
		UiMotion.furl(_start_btn, on, sec)
	if _col != null:
		UiMotion.fade(_col, on, 1.0, 0.0, sec)
	if _lane != null:
		_lane.medal_hidden = true     # 铜章交给战斗屏（它从同一个位置接着画）
	return _lane.medal_rect() if _lane != null else Rect2()


#region 公开动作
## TECH-NEW-01【预演】：照现在的摆法先算一遍，结果写在键上面；次数随档存下
func rehearse() -> bool:
	if Rehearsal.run_it(flow.run).is_empty():
		return false
	flow.save()
	_refresh_rehearsal()
	return true


func _refresh_rehearsal() -> void:
	if _rehearse_btn == null:
		return
	var why := Rehearsal.why_not(flow.run)
	_rehearse_btn.text = UiText.t("knack.rehearse") % KnackModule.of(flow.run).left(KnackModule.REHEARSE)
	_rehearse_btn.disabled = why != ""
	_rehearse_btn.tooltip_text = UiText.t(why if why not in ["", "no"] else "knack.rehearse_tip")
	var rows := Rehearsal.rows(flow.run)
	var lines := PackedStringArray()
	for i in rows.size():
		var said := Rehearsal.text_of(rows[i])
		lines.append(said if rows.size() == 1 else UiText.t("knack.rehearse_nth") % [i + 1, said])
	_rehearsal.text = "\n".join(lines)
	_rehearsal_box.visible = not rows.is_empty()


## 按「开战」。没有待打的仗返回 false。222（作者定）：棋盘上一件会出手的都没有也能开战，照常打、照常按打输结算
func start_battle() -> bool:
	if can_start() != "":
		return false
	HudHost.hold_in(get_tree())     # 231 补充二：结算是同步算完的，顶栏等回放看完再变
	var skills := flow.run.skills
	skills.remedy_percent = _threshold
	var run := flow.run
	run.collector_throw = _throw_pct
	var started := flow.start_battle()
	run.collector_throw = 0
	skills.remedy_percent = 0
	return started


## 2026-10-22（作者）：战前屏正中那枚双剑铜章看着像能按，就让它真是按键 —— 点它等于按「开战」。
## 走和「开战」战旗同一条路（[method start_battle]），声音也是那个按钮音（ui.press）
func _on_lane_pressed() -> void:
	if can_start() != "":
		return
	AudioHub.play(&"ui.press")
	start_battle()


## 093：蛮神秒杀（按钮）。顶栏同样按住到回放看完（231 补充二）
func smite(option: StringName) -> bool:
	HudHost.hold_in(get_tree())
	var ok := flow.smite(option)
	if not ok:
		HudHost.release_in(get_tree(), false)
	return ok


## 277 第 1 条：确认键 = 「开战」（灰着不接）
func confirm_key(_space: bool) -> bool:
	if _toss_shade != null:
		return false
	if _start_btn == null or _start_btn.disabled or not _start_btn.is_visible_in_tree():
		return false
	return start_battle()


## 现在能不能开战：空串 = 能，否则是原因
func can_start() -> String:
	if flow.run == null or flow.run.events.pending_battle.is_empty():
		return UiText.t("pre.no_battle")
	return ""


## 222：棋盘上一件会出手的东西都没有 —— 只提醒一句，不拦「开战」
func unarmed() -> bool:
	if flow.run == null:
		return false
	var spec := flow.run.compile_player()
	return spec.active_items().is_empty() and spec.hundred == null


## 248：按「退回」：这一场先不打、退回上一个点（照走一步）。返回空串 = 退了
func retreat() -> String:
	return flow.retreat_battle()


## 248：这一屏有没有「退回」键
func retreat_button() -> IconButton:
	return _retreat_btn


## P07-L1-16：按「逃跑」。成功回地图（人留在点上）；没逃掉直接开战。同一页再按只回第一次的结果。返回结果（键灰着 = 空）
func escape_try() -> Dictionary:
	if _escape_btn == null or _escape_btn.disabled:
		return {}
	_escape_btn.disabled = true     # 一页只确认一次
	HudHost.hold_in(get_tree())     # 没逃掉就是开战：同「开战」，顶栏等回放看完再变
	var res := flow.escape_battle(_escape_view)
	if not bool(res.get("ok", false)) or String(res.get("outcome", "")) != P07ActionLedger.O_BATTLE:
		HudHost.release_in(get_tree(), false)
	if String(res.get("why", "")) == P07EncounterActions.X_SAVE:
		_escape_btn.disabled = false     # QA-Action-Ledger：没写成档、已放回原样，这一页还能原样再按
	return res


## P07-L1-16 A2：按字号折算后的版面宽比这窄就把行动收进一个键（画面宽固定 1600 起：大字号 1600 / 1.25 = 1280 算窄）
const NARROW_W := 1400.0
var _actions: P07EncounterActionsMenu = null


func narrow() -> bool:
	var w := get_viewport_rect().size.x if is_inside_tree() else float(DisplayServer.window_get_size().x)
	return w / maxf(UiTheme.text_scale, 0.01) < NARROW_W


## 「行动 2/3」：随机应变那一行让位给它，偷袭进它的列表；逃跑 / 溜走留在角上（两块棋盘、两排属性签不动）
func _fold_actions(corner: VBoxContainer) -> void:
	var ch := P07EncounterActions.chances(flow.run)
	_actions = P07EncounterActionsMenu.new(P07EncounterActions.tx("actions") % [ch.x, ch.y], P07EncounterActions.tx("actions_tip"))
	if _chances != null:
		_chances.get_parent().visible = false
	_actions.hold(_steal_btn)
	_actions.hold(_chaos_btn)     # P07-L1-18
	_actions.hold(_ten_feint_btn)
	_actions.hold(_ten_rush_btn)
	_actions.hold(_ambush_btn)
	corner.add_child(_actions)
	corner.move_child(_actions, 0)     # 逃跑键之上


func actions_menu() -> P07EncounterActionsMenu:
	return _actions


## P07-L1-16：这一屏的「逃跑」键、共享次数那一行（测试看；没有 = null）
func escape_button() -> IconButton:
	return _escape_btn


func chances_label() -> Label:
	return _chances


func escape_view() -> Dictionary:
	return _escape_view


## 248 / 256：一颗四态整图的平石键（退回、偷袭），字照 `<art>.json` 的 `text_rect` 写
func _make_art_key(art: String, label: String, tip: String, handler: Callable) -> IconButton:
	var b := IconButton.make_art(UiTheme.asset_root + art.get_base_dir() + "/", art.get_file(), label, tip, handler)
	var meta := UiTheme.art_meta(art)
	var r: Array = meta.get("text_rect", [36, 0, 108, 40])     # 左上、右下（图的像素）
	b.art_label = label
	b.art_label_rect = Rect2(Vector2(float(r[0]), float(r[1])), Vector2(float(r[2]) - float(r[0]), float(r[3]) - float(r[1])))
	b.art_label_size = int(meta.get("font_size", 18))
	var ink: Dictionary = meta.get("ink", {})
	b.art_label_color = Color(String(ink.get("normal", "#2e2219")))
	b.art_label_disabled_color = Color(String(ink.get("disabled", "#605a50")))
	b.art_label_drop = 1.0
	return b


## 256：按「偷袭」：用掉一次，敌人开战就先失去几成生命。返回空串 = 打了
func ambush() -> String:
	var why := ambush_reason()
	if why != "":
		return why
	HudHost.hold_in(get_tree())     # 同「开战」：顶栏等回放看完再变
	var skills := flow.run.skills
	skills.remedy_percent = _threshold
	var run := flow.run
	run.collector_throw = _throw_pct
	why = flow.ambush_battle()
	run.collector_throw = 0
	skills.remedy_percent = 0
	if why != "":
		HudHost.release_in(get_tree(), false)
	return why


## 256：现在能不能偷袭：空串 = 能
func ambush_reason() -> String:
	var amb := flow.prebattle_skill()
	if amb == null:
		return UiText.t("log.no_skill")
	var why := can_start()
	if why == "":
		why = P07EncounterActions.ambush_why(flow.run)     # P07-L1-16 A2：这次已偷到 / 失手被缠：本场不再偷袭
	return why if why != "" else flow.run.skills.can_use(amb.id)


## 256：战前屏的「偷袭」键（测试看）
func ambush_button() -> Button:
	return _ambush_btn


const Curation := preload("res://core/run/roles/collector_curation.gd")


## COLLECTOR-03：叫随行商人。返回空串 = 开了
func private_shop() -> String:
	return flow.open_private_shop()


func private_shop_button() -> Button:
	return _shop_btn


## GLOVE-01：「轻轻走过」键
var _past_btn: Button = null


func walk_past_button() -> Button:
	return _past_btn


func walk_past() -> bool:
	_past_btn.disabled = true
	var gone := flow.walk_past()
	_past_btn.disabled = gone
	return gone


## ESCAPE-BAG-01：「抛包脱身」键与它的确认框
var _toss_btn: Button = null
var _toss_shade: ColorRect = null


func open_escape_bag() -> bool:
	if _toss_shade != null or not EscapeBag.offered(flow.run):
		return false
	_toss_shade = escape_bag_modal(close_escape_bag)
	return true


func escape() -> bool:
	if _toss_shade == null:
		return super()
	close_escape_bag()
	return true


func close_escape_bag() -> void:
	if _toss_shade != null:
		_toss_shade.queue_free()
		_toss_shade = null


## 136：按「溜走」。返回空串 = 溜了
## ROLE-MERCHANT-01：行商的「绕行」「谈判过关」键（没有 = null）
var _detour_btn: Button = null


func _on_wallet(_balance: int, _delta: int, _reason: StringName) -> void:
	_refresh()     # ELITE-02：收路钱的护甲跟着现钱走
	_refresh_pass()


## 整理背包、花了钱之后重看一眼：通行证在不在柜外、钱够不够
func _refresh_pass() -> void:
	if _detour_btn == null or not Curation.is_collector(flow.run):
		return
	var why := Curation.detour_reason(flow.run)
	_detour_btn.disabled = why != ""
	_detour_btn.tooltip_text = why if why != "" else Curation.detour_tip()
var _pass_btn: Button = null


func detour_button() -> Button:
	return _detour_btn


func pass_button() -> Button:
	return _pass_btn


## ROLE-MERCHANT-01：按「绕行」。返回空串 = 绕开了
func detour() -> String:
	if _detour_btn == null or _detour_btn.disabled:
		return MerchantRoute.reason_text(MerchantRoute.X_NOT_DETOUR)
	_detour_btn.disabled = true
	var why := flow.collector_detour() if Curation.is_collector(flow.run) else flow.merchant_detour()
	if why != "":
		_detour_btn.disabled = false
	return why


## ROLE-MERCHANT-01：按「谈判过关」。返回空串 = 过了
func pass_core() -> String:
	if _pass_btn == null or _pass_btn.disabled:
		return MerchantRoute.reason_text(MerchantRoute.pass_reason(flow.run), flow.run)
	_pass_btn.disabled = true
	var why := flow.merchant_pass()
	if why != "":
		_pass_btn.disabled = false
	return why


func slip_battle() -> String:
	var why := slip_reason()
	if why != "":
		return why
	return flow.slip_battle()


## 136：现在能不能溜：空串 = 能
func slip_reason() -> String:
	var slip := flow.slip_skill()
	if slip == null:
		return UiText.t("pre.no_slip")
	var why := SlipSkill.blocked_reason(flow.run)
	return why if why != "" else flow.run.skills.can_use(slip.id)


func enemy_view() -> InventoryView:
	return _enemy_view


## 147：用腰带里的一个（按钮；160 补一：按随身技能 id）。返回空串 = 用了
func use_belt(skill_id: StringName) -> String:
	return flow.use_belt(skill_id)


## 147：腰带里能在战前准备屏上用的那几种（按腰带里的顺序）
func belt_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	var belt := BeltModule.of(flow.run) if flow != null else null
	if belt == null:
		return out
	for sid in belt.ids():
		var def := BeltSkillDef.find(sid)
		if def != null and def.on_prebattle():
			out.append(sid)
	return out
#endregion


func _refresh_belt() -> void:
	if _belt_row == null or not is_instance_valid(_belt_row):
		return
	for c in _belt_row.get_children():
		c.queue_free()
	var belt := BeltModule.of(flow.run)
	for sid in belt_ids():
		var def := BeltSkillDef.find(sid)
		var name_ := "%s ×%d" % [Names.of(def), belt.count_of(sid)]
		var why := belt.can_use(sid)
		var b := _button((UiText.t("pre.use_belt") % name_) if why == "" else (UiText.t("pre.belt_blocked") % [name_, why]), func(): use_belt(sid), 14)
		b.tooltip_text = def.describe()
		b.disabled = why != ""
		_belt_row.add_child(b)


## 【百器】小窗：开 / 收
func toggle_hundred() -> void:
	if _hundred_box != null:
		_hundred_box.queue_free()
		_hundred_box = null
		return
	_hundred_box = HundredBox.new()
	_hundred_box.setup(flow.run)
	_hundred_box.changed.connect(_refresh)
	_hundred_box.resized.connect(_seat_hundred)
	add_child(_hundred_box)
	_seat_hundred()


## 靠中缝右边放：自己的棋盘露着，挪东西时六招跟着变
func _seat_hundred() -> void:
	if _hundred_box == null or _hundred == null:
		return
	var key := _hundred.get_global_rect()
	var at := Vector2(get_global_rect().get_center().x + 24.0, key.position.y - _hundred_box.size.y - 8.0)
	_hundred_box.global_position = Vector2(clampf(at.x, 8.0, maxf(8.0, size.x - _hundred_box.size.x - 8.0)), maxf(8.0, at.y))


func _cycle_remedy() -> void:
	_threshold = 60 if _threshold == 0 else (25 if _threshold == 60 else 0)
	_show_remedy()


## COLLECTOR-05：【一掷千金】换一档（不投 → 10% → 25% → 50% → 不投，只有开放的）
func cycle_throw() -> void:
	var options: Array[int] = [0]
	options.append_array(CollectorWealth.tiers(flow.run))
	_throw_pct = options[(options.find(_throw_pct) + 1) % options.size()]
	_show_wealth()


func _show_wealth() -> void:
	if _throw_btn != null:
		_throw_btn.text = CollectorWealth.throw_text(flow.run, _throw_pct)
	if _wealth == null:
		return
	_wealth.text = CollectorWealth.summary(flow.run, _throw_pct)
	_wealth.visible = _wealth.text != ""


func _show_remedy() -> void:
	var zh := UiText.lang == "zh"
	var value := ("默认" if zh else "Auto") if _threshold == 0 else "≤%d%%" % _threshold
	_remedy.text = ("用药 " if zh else "Healing: ") + value
	_remedy.tooltip_text = ("本场自用治疗药的生命触发线。点击切换默认、60%、25%。药效和次数不变。" if zh
			else "This fight only. Cycle self-healing remedies between default, 60% and 25% HP. Same strength and uses.")


func _refresh() -> void:
	_refresh_pass()
	var player_spec := flow.run.compile_player(true) if flow.run != null else null
	_remedy.visible = player_spec != null and RemedyPolicy.available(player_spec)
	if _hundred != null:
		_hundred.text = UiText.t("hundred.key") % UiText.t("hundred.mode_" + String(SkillHundredPerk.mode_of(LevelModule.of(flow.run))))
		if _hundred_box != null:
			_hundred_box.refresh()
	if _sun_btn != null:
		_sun_btn.text = _sun_label()     # 定了的那件拿出背包就不算了
	_marcus_opening.text = marcus_opening_hint(flow.run, player_spec)
	_marcus_opening.visible = _marcus_opening.text != ""
	_show_wealth()
	if not _remedy.visible:
		_threshold = 0
	else:
		_show_remedy()
	var bv: Variant = _inv.get("board_view") if _inv != null and flow.run != null else null
	if bv is InventoryView:
		(bv as InventoryView).doom_uid = EarthHeavenPerk.jade_uid(flow.run)     # 玉石俱焚：这一场会消耗哪件，拖动跟着变
	if bv is InventoryView:
		var food := Cursed.meal(flow.run.board)     # CURSE-01：饿匣子打完这一场吃哪件
		(bv as InventoryView).meal_uid = food.uid if food != null else -1
	var spec := flow.run.events.pending_battle_spec() if flow.run != null else null
	var snared := snare_uid(flow.run, spec, player_spec)
	if bv is InventoryView:
		(bv as InventoryView).terrain = flow.run.events.terrain_now() if flow.run != null else {}     # TERRAIN-01
		(bv as InventoryView).snare_key = "trick.loop_mark" if spec != null and spec.trick == &"loop_snare" else "snare.mark"
		(bv as InventoryView).snare_uid = snared     # MAP06-D：老树第一下会缠哪把，挪动跟着变
		(bv as InventoryView).foe_zone = spec.trick if spec != null else &""     # MAP07-D：司锚人砸哪列、水淹哪几行
		(bv as InventoryView).foe_swing = LampSweep.swing_of(spec) if spec != null and spec.trick == &"lamp_sweep" else 0     # MINE-BOSS-03
	if _inv != null and _inv.hull_view != null:
		_inv.hull_view.refresh()
	if snared > 0 and spec.snares:
		spec.snare_aim = Names.of_item(flow.run.board.get_item(snared))
	if spec != null:
		_enemy_strip.refresh(spec, null)
		if spec.mimic or spec.trick == IceTwin.TRICK:     # ELITE-01：玩家一换位，它手里那把跟着换；FORD-BOSS-03：整块棋盘跟着翻
			_enemy_view.set_inventory(flow.run.events.pending_battle_board())
	_colossus_note.text = colossus_hint(flow.run, spec) + crown_hint(flow.run, spec)     # MAP05-D：霜冠的寒意敌情同一张便条
	if _colossus_note.text == "":
		_colossus_note.text = StatsStrip.elite_intel(spec)
	_echo_line.show_line(flow.run.events.echo_preview(spec) if flow.run != null else {}, flow.run.battle_board() if flow.run != null else null)
	_missing_dial.show_from(MissingHour.start_of(spec.trick_value) if spec != null and spec.trick == MissingHour.ID else -1)
	if bv is InventoryView:
		(bv as InventoryView).foe_counts = flow.run.events.hour_preview(spec) if flow.run != null else {}
	var fight: Dictionary = flow.run.events.pending_battle.get("content", {}) if flow.run != null else {}
	TerrainMark.show_on(_terrain_line, fight)     # TERRAIN-01
	WeatherMark.show_battle(_weather_line, Weather.now(flow.run))     # RAIN-SNOW-02
	_enemy_view.terrain = Terrain.of(fight)
	var origin := EliteOrigin.intel(flow.run.events.pending_battle.get("content", {})) if flow.run != null else ""     # ELITE-MOD-01
	if origin != "":
		_colossus_note.text = origin + ("\n" + _colossus_note.text if _colossus_note.text != "" else "")
	var signs := FoeSigns.of(spec, _enemy_view.inventory)
	_foe_signs.show_signs(signs)
	if bv is InventoryView:
		(bv as InventoryView).foe_hits = FoeSigns.hits(spec, flow.run.battle_board(), player_spec)
		(bv as InventoryView).foe_hit_kind = signs[0]["kind"] if not signs.is_empty() else &""
	_detail_btn.visible = not signs.is_empty() and _colossus_note.text != ""
	_colossus_note.visible = _colossus_note.text != "" and (signs.is_empty() or _detail_open)     # battle_stats v2：原来那行「生命 / DPS」和「免疫」都归进敌人那排签（免疫在特殊能力签的悬浮窗里）
	_even_columns()
	_refresh_rehearsal()
	if _toss_btn != null:
		_toss_btn.visible = EscapeBag.offered(flow.run)
	if _past_btn != null:
		_past_btn.visible = BootsRun.can_pass(flow.run)
	var why := can_start()
	_start_btn.disabled = why != ""
	if _lane != null:
		_lane.set_enabled(why == "")     # 2026-10-22：铜章跟着「开战」一起灰、一起亮
	(_start_btn as IconButton).sync_art()
	_why.text = why if why != "" else (UiText.t("pre.no_attacker") if unarmed() else "")
	if _why.text == "":
		_why.text = burn_hint(flow.run, _type, _content)
	_why_note.visible = _why.text != ""     # 空着不占地方
	if _slip_btn != null:
		var slip := flow.slip_skill()
		var left := flow.run.skills.uses_of(slip.id)
		var sw := slip_reason()
		_slip_btn.text = UiText.t("pre.slip_btn") % [UiText.t("pre.slip") if sw == "" else (UiText.t("pre.slip_blocked") % sw), UiText.t("pre.slip_unlimited") if left < 0 else UiText.t("pre.slip_left") % left]
		_slip_btn.disabled = sw != ""
	if _ambush_btn != null:
		var amb := flow.prebattle_skill()
		var aw := ambush_reason()
		_ambush_btn.art_label = UiText.t("pre.ambush_btn") % [UiText.t("pre.ambush"), flow.run.skills.uses_of(amb.id)]     # 「偷袭 ×3」
		_ambush_btn.disabled = aw != ""
		_ambush_btn.queue_redraw()
		_ambush_btn.tooltip_text = amb.describe() if aw == "" else aw


## FOE-READ-01：【详细】开合原来那段字
func _toggle_detail() -> void:
	_detail_open = not _detail_open
	_refresh()
	_duel_min = Vector2.ZERO     # 收起来就缩回原来那么高
	_fit_duel_panel.call_deferred()


## MAP04-C：巨像这一场的称包敌情；不是巨像返回空。护甲按同一份已称过的编译读，所以和开战时一样
## MAP05-D：霜冠这一场的寒意敌情（此刻寒意几级、开场带几层）；不是霜冠返回空。烤过火寒意一降，刷新就跟着变
static func crown_hint(run: RunState, spec: CombatantSpec) -> String:
	if run == null or spec == null or not spec.frost_crown:
		return ""
	return FrostCrown.intel(run.hooks.cold_level())


## MAP06-D：对手是合抱老树时，第一下会缠玩家的哪把（uid；别的敌人、没得缠 = -1）
static func snare_uid(run: RunState, foe: CombatantSpec, me: CombatantSpec) -> int:
	if run == null or foe == null:
		return -1
	var uid := 0
	if foe.trick == &"loop_snare":     # HUNTER-03 下套子的
		uid = FoePrepare.strongest_uid(run.battle_board(), me)
	elif foe.snares:
		uid = BranchSnare.target_of(run.battle_board(), me)
	return uid if uid > 0 else -1


static func colossus_hint(run: RunState, spec: CombatantSpec) -> String:
	if run == null or spec == null or not spec.colossus:
		return ""
	var level := run.fight_load_level()
	var total := StatMath.to_int(CombatantRuntime.from_spec(spec, 1).resources.maximum(BattleStats.resource_of_max(BattleStats.MAX_ARMOR)))
	return ColossusWeigh.intel(total - ColossusWeigh.bonus(level), level)


## 两列一样宽（中缝和铜章都在面板正中）：各列按两列里较宽的那份内容撑
func _even_columns() -> void:
	if _left == null or _right == null:
		return
	var w := maxf(_content_width(_left), _content_width(_right))
	for c in [_left, _right]:
		if (c as Control).custom_minimum_size.x != w:
			(c as Control).custom_minimum_size.x = w


static func _content_width(box: Container) -> float:
	var w := 0.0
	for c in box.get_children():
		if c is Control and (c as Control).visible:
			w = maxf(w, (c as Control).get_combined_minimum_size().x)
	return w


## 属性签上面那段空：把两排签压到两列底下同一条线（两块棋盘一高一矮时矮的那边撑开）
func _strip_gap() -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, STRIP_GAP - 10)
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


## P07-L1-05：弹「日神 · 借明」（遮罩 + 石板）。返回那一块（没开试用 = null）
func open_sun_pick() -> P07SunRunPick:
	if not P07SunRun.active(flow.run):
		return null
	if _sun_page != null:
		return sun_pick()
	_sun_page = _shade(0.72, true)
	_sun_page.name = "SunRunPage"
	_sun_page.z_index = 10     # 遮罩建出来就已经加进本屏（[method _shade]）
	var frame := _modal_panel(P07SunRun.tx("plan_title"), 28)
	_sun_page.get_child(0).add_child(frame)
	var pick := P07SunRunPick.new(P07SunRun.receivers(flow.run), int(P07SunRun.plan_now(flow.run).get("uid", 0)), P07SunRun.last_line(flow.run))
	frame.content.add_child(pick)
	pick.closed.connect(close_sun_pick)
	pick.looked.connect(_mark_sun)
	_mark_sun(pick.current)
	pick.submitted.connect(func(uid: int) -> void:
		flow.sun_run_submit(uid)
		_sun_btn.text = _sun_label())
	pick.cancelled.connect(func() -> void:
		flow.sun_run_cancel()
		_sun_btn.text = _sun_label())
	return pick


## 「借明」键上的字：定了写那件的名字
func _sun_label() -> String:
	var p := P07SunRun.plan_now(flow.run)
	return P07SunRun.tx("key_set") % String(p["name"]) if not p.is_empty() else P07SunRun.tx("key")


func close_sun_pick() -> void:
	if _sun_page != null:
		_sun_page.queue_free()
		_sun_page = null
	_mark_sun(0)


## 背包上描出正在看的那件（0 = 收掉），借选中的描边
func _mark_sun(uid: int) -> void:
	_inv.board_view.set_selection([uid] if uid > 0 else [])


## P07-L1-12：弹「让手」（遮罩 + 石板）。返回那一块（没接受让手 = null）
func open_yield_pick() -> P07SkillYieldRunPick:
	if not P07SkillYieldRun.pick_open(flow.run):
		return null
	if _yield_page != null:
		return yield_pick()
	_yield_page = _shade(0.72, true)
	_yield_page.name = "SkillYieldRunPage"
	_yield_page.z_index = 10     # 遮罩建出来就已经加进本屏（[method _shade]）
	var frame := _modal_panel(P07SkillYieldRun.tx("pick_title"), 28)
	_yield_page.get_child(0).add_child(frame)
	var run := flow.run
	var judge := func(y: int, r: int) -> String:
		var w := P07SkillYieldRun.pair_why(run, y, r)
		return "" if w == "" else P07SkillYieldRun.why_text(w)
	var pick := P07SkillYieldRunPick.new(P07SkillYieldRun.rows(run), judge, P07SkillYieldRun.plan_now(run), P07SkillYieldRun.plan_stale(run),
		P07SkillYieldRun.last_line(run))
	frame.content.add_child(pick)
	pick.closed.connect(close_yield_pick)
	pick.submitted.connect(func(y: int, r: int) -> void:
		flow.skill_yield_set(y, r)
		_yield_btn.text = _yield_label()
		close_yield_pick())
	pick.cancelled.connect(func() -> void:
		flow.skill_yield_clear()
		_yield_btn.text = _yield_label())
	return pick


## 「让手」键上的字：定了写「X 让给 Y」
func _yield_label() -> String:
	var p := P07SkillYieldRun.plan_now(flow.run)
	if p.is_empty():
		return P07SkillYieldRun.tx("key")
	return P07SkillYieldRun.tx("key_set") % P07SkillYieldRun.pair_text(flow.run, int(p["yielder"]["uid"]), int(p["receiver"]["uid"]))


func close_yield_pick() -> void:
	if _yield_page != null:
		_yield_page.queue_free()
		_yield_page = null


## 测试用：「让手」键 / 选择那一块
func yield_button() -> Button:
	return _yield_btn


func yield_pick() -> P07SkillYieldRunPick:
	return _yield_page.find_child("SkillYieldRunPick", true, false) as P07SkillYieldRunPick if _yield_page != null else null


## 测试用：「借明」键 / 选择那一块
func sun_button() -> Button:
	return _sun_btn


func sun_pick() -> P07SunRunPick:
	return _sun_page.find_child("SunRunPick", true, false) as P07SunRunPick if _sun_page != null else null


## 两排属性签（测试看）
## P07-L1-18：按「趁乱脱身」：交给 [method GameFlow.chaos_escape]（成功回地图，失败立刻开战）
func chaos_try() -> Dictionary:
	if _chaos_btn == null or _chaos_btn.disabled:
		return {"ok": false}
	_chaos_btn.disabled = true     # 一页只按一次
	var res := flow.chaos_escape(_chaos_view)
	if String(res.get("why", "")) == P07AndreusTen.X_SAVE:
		_chaos_btn.disabled = false     # QA-Action-Ledger ten-write：没写成档、已放回原样：这一页原样可再按，焦点回它
		_say_save_failed(_chaos_btn)
	return res


## QA-Action-Ledger ten-write（Codex save-feedback）：确已放回原样时，动作区就地一句「保存失败，本次操作未生效。请重试。」；
## 连续失败还是这一句，不自动重试；成功了这一页就换掉了
func _say_save_failed(key: Button) -> void:
	_save_note.text = P07AndreusTen.tx(P07AndreusTen.X_SAVE)
	_save_box.visible = true
	if key != null and key.is_visible_in_tree():
		key.grab_focus()


func save_note() -> Label:
	return _save_note


## P07-L1-18 A2：按「假退迎战」：交给 [method GameFlow.feint_fight]（两次必闪、收掉偷袭、开战）
func feint_try() -> bool:
	if _ten_feint_btn == null or _ten_feint_btn.disabled:
		return false
	_ten_feint_btn.disabled = true
	return flow.feint_fight()


## P07-L1-18 A2：按「抢先一步」：交给 [method GameFlow.ten_rush_battle]（耗一次、削血 20%、首次出手早 1.5 秒、开战）。空串 = 打了
func rush_try() -> String:
	var why := ambush_reason()
	if why != "" or _ten_rush_btn == null or _ten_rush_btn.disabled:
		return why if why != "" else P07AndreusTen.tx(P07AndreusTen.X_OFF)
	_ten_rush_btn.disabled = true
	HudHost.hold_in(get_tree())
	why = flow.ten_rush_battle()
	if why != "":
		HudHost.release_in(get_tree(), false)
	return why


func ten_rush_button() -> Button:
	return _ten_rush_btn


func ten_feint_button() -> Button:
	return _ten_feint_btn


func chaos_button() -> Button:
	return _chaos_btn


func ten_peek() -> P07AndreusTenPeek:
	return _ten_peek


func ten_note() -> P07AndreusTenNote:
	return _ten_note


func four_second() -> P07FourSecondPanel:
	return _four


## P07-L1-17：按「偷取」：交给 [method GameFlow.steal]。偷中 = 弹选物；失手 / 查空 = 这一页重排（流程那边）
func steal_try() -> Dictionary:
	if _steal_btn == null or _steal_btn.disabled:
		return {}
	_steal_btn.disabled = true     # 一页只按一次（结果出来前不再发）
	var res := flow.steal(_steal_view)
	if bool(res.get("ok", false)) and bool(res.get("hit", false)):
		_save_box.visible = false
		open_steal_pick(res["offer"])
	elif String(res.get("why", "")) == P07TheftSettlement.X_SAVE:
		_steal_btn.disabled = false     # 没写成档、已放回原样：同趁乱脱身，原样可再按
		_say_save_failed(_steal_btn)
	elif not bool(res.get("ok", false)) and not bool(res.get("empty", false)):
		_steal_btn.disabled = false
		_steal_btn.tooltip_text = P07TheftSettlement.tx("no")
	return res


## P07-L1-17：偷中之后选拿哪一件（遮罩 + 石板，不能关）。返回那一块
func open_steal_pick(offer: Array) -> P07TheftSettlementPick:
	if _theft_page != null:
		return steal_pick()
	_theft_page = _shade(0.72, true)
	_theft_page.name = "TheftPage"
	_theft_page.z_index = 10
	var frame := _modal_panel(P07TheftSettlement.tx("pick_title"), 28)
	_theft_page.get_child(0).add_child(frame)
	var pick := P07TheftSettlementPick.new(flow.run, offer)
	frame.content.add_child(pick)
	pick.taken.connect(func(key: String) -> void: flow.steal_pick(key))
	return pick


func steal_pick() -> P07TheftSettlementPick:
	return _theft_page.find_child("TheftPick", true, false) as P07TheftSettlementPick if _theft_page != null else null


func steal_button() -> Button:
	return _steal_btn


## P07-L1-03：弹「狩猎 · 分标」选择预览（遮罩 + 石板）。返回那一块（没开试用 / 没有对手 = null）
func open_hunt_pick() -> P07HuntRunPick:
	if not P07HuntRun.active(flow.run):
		return null
	if _hunt_page != null:
		return hunt_pick()
	var foe := P07HuntRun.foe_of(flow.run)
	if foe == null:
		return null
	_hunt_page = _shade(0.72, true)
	_hunt_page.name = "HuntRunPage"
	_hunt_page.z_index = 10     # 遮罩建出来就已经加进本屏（[method _shade]）
	var frame := _modal_panel(P07HuntRun.tx("plan_title"), 28)
	_hunt_page.get_child(0).add_child(frame)
	var st := P07HuntRun.stages(flow.run)
	var now := P07HuntRun.plan_now(flow.run)
	var pick := P07HuntRunPick.new(flow.run, foe, st.x, st.y, String(now.get("secondary", "")), String(now.get("primary", "")))
	frame.content.add_child(pick)
	pick.closed.connect(close_hunt_pick)
	pick.submitted.connect(func(_second: String) -> void:
		flow.hunt_run_submit(_second, String(pick.current.get("main", "")))     # 面板里改过的主目标一起绑
		_hunt_btn.text = _hunt_label())
	pick.cancelled.connect(func() -> void:
		flow.hunt_run_cancel()
		_hunt_btn.text = _hunt_label())
	return pick


## 「分标」键上的字：定了写副目标
func _hunt_label() -> String:
	var p := P07HuntRun.plan_now(flow.run)
	return P07HuntRun.tx("key_set") % UiText.t("hunt.mark_" + String(p["secondary"])) if not p.is_empty() else P07HuntRun.tx("key")


func close_hunt_pick() -> void:
	if _hunt_page != null:
		_hunt_page.queue_free()
		_hunt_page = null


## 测试用：「分标」键 / 预览那一块
func hunt_button() -> Button:
	return _hunt_btn


func hunt_pick() -> P07HuntRunPick:
	return _hunt_page.find_child("HuntRunPick", true, false) as P07HuntRunPick if _hunt_page != null else null


func enemy_strip() -> StatsStrip:
	return _enemy_strip


func player_strip() -> StatsStrip:
	return _player_strip


## 中缝（测试看）
func lane() -> PrebattleLane:
	return _lane


#region 218 补充一：战前屏教程
## HINT-01
func first_things() -> Array:
	var out: Array = []
	if CoachOverlay.due(flow, coach_id()) or flow.run == null:
		return out
	var fight: Dictionary = flow.run.events.pending_battle.get("content", {})
	if EliteOrigin.of(fight) != &"":
		out.append([CodexMet.ELITE, FirstMetNote.rect_of.bind(_colossus_note)])
	if not Terrain.of(fight).is_empty():
		out.append([CodexMet.TERRAIN, FirstMetNote.rect_of.bind(_terrain_line)])
	return out


func coach_id() -> StringName:
	return flow.run.chapter.coach_for(&"prebattle") if flow.run != null and flow.run.chapter != null else &""


func coach() -> CoachOverlay:
	return _coach


## 第一次进战前屏（这个存档没看过）放一次：等一帧，名牌、两块棋盘、两排签都摆好了再挖洞
func _maybe_coach() -> void:
	if not CoachOverlay.due(flow, coach_id()) or not is_inside_tree():
		return
	get_tree().process_frame.connect(show_coach, CONNECT_ONE_SHOT)     # 屏关了连接跟着断


func show_coach() -> bool:
	if _coach != null or not is_inside_tree():
		return false
	_coach = CoachOverlay.run_on(self, coach_id(), flow, font, control_rect)
	if _coach == null:
		return false
	_coach.closed.connect(func(): _coach = null)
	return true


## 教程目标的全局包围盒（[constant COACH_TARGETS]）：对手 = 名牌 + 棋盘，自己 = 名牌 + 棋盘；没有 / 不在屏上 = 空矩形
func control_rect(id: StringName) -> Rect2:
	match id:
		&"enemy_board": return _union([_enemy_plate_node, _enemy_view])
		&"stats": return _union([_enemy_strip, _player_strip])
		&"my_board": return _union([_player_plate_node, _inv.get("board_view") if _inv != null else null])
		&"fight_button": return _union([_start_btn])
	return Rect2()


static func _union(parts: Array) -> Rect2:
	var out := Rect2()
	for c in parts:
		if c == null or not is_instance_valid(c) or not (c as Control).is_visible_in_tree():
			continue
		var r := (c as Control).get_global_rect()
		out = r if out.size == Vector2.ZERO else out.merge(r)
	return out
#endregion

static func marcus_opening_hint(run: RunState, spec: CombatantSpec) -> String:
	if run == null or run.board == null:
		return ""
	var zh := UiText.lang == "zh"
	var dirs := ["上", "右", "下", "左"] if zh else ["Top", "Right", "Bottom", "Left"]
	var entries: Array[String] = []
	for uid in MarcusBattle.opening_preview(spec):
		var item := run.board.get_item(uid)
		if item != null:
			entries.append("%s %s" % [dirs[int((spec.role as MarcusBattle).directions[uid])], Names.of(item.def)])
	if entries.size() < 2:
		return ""
	var chain := " → ".join(entries)
	return ("齐步首动 · %s\n按开战时的资源和道具条件结算。" if zh else "In Step opening · %s\nNormal costs and item requirements apply.") % chain


static func burn_hint(run: RunState, kind: StringName, content: Dictionary) -> String:
	if run == null or run.character_id != &"brutus" or preload("res://core/run/role_rules.gd").rank(run, "burn") == 0:
		return ""
	var cost := int(run.events.pending_battle.get("loss_cost", NodeEvents.LOSS_DEFAULT))
	if run.events.loss_cost_for(kind, content, cost) == 0:
		return UiText.pick({"zh":"本战无代价，燃命不触发", "en":"No loss cost. Burn for Life is off."})
	if run.vitality == null or run.vitality.current < 2:
		return UiText.pick({"zh":"不足两心，燃命不触发", "en":"Burn for Life needs 2 hearts."})
	return UiText.pick({"zh":"燃命：首次致命伤自动扣一心，生命回到32%", "en":"First lethal hit costs 1 heart and sets HP to 32%."})

