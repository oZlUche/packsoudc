## 战斗回放（架构文档 4.8）。
##
## [b]整场战斗在开战瞬间就算完了[/b]，这里只是照着 [member BattleResult.log] 重演。
## 因此：
##
## - 快进、倍速、跳过都只是**移动游标**，不会改变任何结果；
## - 表现层不认识 [BattleSim]、[CombatantRuntime] 或棋盘，只认识事件；
## - 玩家在战斗中除了看和跳过没有任何操作 —— 界面上也就只有这两样。
##
## 回放起点取自 [member BattleResult.initial]，而不是自己去编译一遍棋盘：
## 让表现层认识编译器，1.1 的分离就破了。
##
## [b]单位换算集中在这一层。[/b] 日志载荷是定点，而 [method BattleResult.initial]
## 里的快照已经取过整 —— 两边混着往面板送，血条会显示 0 / 0 却画成满格。
## 面板只收取整后的显示值。
class_name BattleView
extends Control

signal finished
## P04-4（A9）：点了一条战后事实（[PostBattleFacts]）。没人接就自己把战记打开、跳到那一刻
signal fact_pressed(fact: Dictionary)
## 109：玩家切了倍速（战斗屏接它写回设置，下一场照这个速度开场）
signal speed_changed(speed: float)
## 220：回放里弹了一次反应字（[param side] = 挨反应的那一方）；跳转 / 跳过时不发。战斗屏拿它停下来解释第一次见的反应
signal reaction_shown(id: StringName, side: int)
## 309（E03）：[method hold_after_moment] 等到了：这一刻放完、回放停住
signal moment_held(side: int)
## 231：一条事件照常播到了画面上（跳转、跳过补的那些不发）—— 战斗屏的双剑铜章跟着它动
signal event_applied(e: BattleEvent)
## 272：玩家按「战记」键收起 / 展开了战记栏（战斗屏接它写回设置）
signal log_toggled(open: bool)
## 平衡检测方案 §8.1：玩家跳到底 / 拖了时间轴（观看记录用；[method seek] 里重放那一遍不算播放）
signal skipped
signal seeked(t: float)
## 回放正要放到 [param t] 秒，这一刻的事件还没上屏
signal advancing(t: float)
## 435：伤害统计变了（喂进一条我方造成的伤害、或者从头重放清零了）
signal meter_changed

const SPEEDS := GameSettings.BATTLE_SPEEDS
const ECHO_FLASH := 0.4     # RIDGE-BOSS-03
## 167：原来底下那行常驻说明，挪进播放键的悬浮窗
static func play_hint() -> String:
	return UiText.t("battle.play_hint")
## 167（作者定 D 版）：回放控件的符石按键图（`<id>.png` / `_hover` / `_pressed`）
const ART_DIR := "res://assets/ui/replay/"
## 166 补充二：战斗教程能指的控件（[method control_rect] 认这些；`next_button` 由战斗屏 [method add_coach_target] 登记）
const COACH_TARGETS: Array[StringName] = [&"timeline", &"play_button", &"speed_button", &"skip_button", &"buffs_mine", &"buffs_enemy", &"next_button"]

var label_font: Font

var _result: BattleResult = null
var _names := [UiText.t("battle.side_mine"), UiText.t("battle.side_enemy")]
var _panels: Array[CombatantPanel] = []
## AV2：宿主按玩家动效设置启用。回放工具未指定时沿用原样。
var impact_motion := false
## 103 第 7 条：双方棋盘（只读展示）与盖在上面的冷却遮罩；没给棋盘的一方不画
var _boards: Array[InventoryView] = []
## STAR-READ-01：开战就给了护甲的那几条星轨（石座、负重前行）上的东西，一开场亮一下。[method play] 之前给
var opening_stars: Array[int] = []
var _overlays: Array[CooldownOverlay] = []
var _board_slots: Array[Control] = []
## 棋盘在回放里的缩放。157 补充一（作者定：去掉文字播报、放大棋盘）：0.5 → 1.0，格子和战前准备一样 60 像素
const BOARD_SCALE := 1.0
## 272（卡上推荐 B）：铜面板里棋盘缩到 2/3（格子 40 像素）给战记栏腾出栏位；作者 11-07：收起战记棋盘也不变
const LOG_BOARD_SCALE := 2.0 / 3.0
## 272：铜面板里战记栏的高（面板仍放得进 1000 高）
const LOG_HEIGHT := 106.0
## 星轨触发时那条线亮多久（秒）
const STAR_FLASH := 0.8
## 451（作者 12-05「上下两行被遮蔽了，字调到容纳三到四行」）：战记的字号（再按字号档放大）、栏的上下内边距
const LOG_FONT_SIZE := 16
const LOG_PAD_Y := 4
var _cursor: int = 0
var _now: float = 0.0
var _playing: bool = false
var _speed_idx: int = 0
## 跳转时抑制飘字：一次补上几十条事件会喷一屏数字，那不是信息是噪音
var _suppress_popups: bool = false
var _popups_paused := false

## 087：悬浮窗（buff 图标的具体效果）
var _tip: HoverTip = null

var _clock: Label
## 计时 + 胜负那一行（作者 2026-10-17：游戏里的战斗屏不给玩家看，[method set_header_visible]；回放浏览器照显示）
var _header: HBoxContainer
var _verdict: Label
## 272 战记：逐条的人话记录（[BattleNarrator] 写的行），深底卷栏；[member log_open] 收合
var _ticker: RichTextLabel = null
var _log_box: PanelContainer = null
var _log_btn: IconButton = null
## 472：控制条（[method add_bar_button] 往右头加键）
var _bar: HBoxContainer = null
## 战记栏开着没有（进树之前设 = 开场的样子；之后改走 [method set_log_open]）
var log_open: bool = true
## 这一场的战记行（[method BattleNarrator.lines]，名字变了重算）与贴到了第几行
var _lines: Array[Dictionary] = []
var _lines_dirty := true
var _line_next := 0
## 两方法杖轮读的晶石（uid → [晶石 uid…]），战记把法杖写成「法杖·晶石」
var _loads := [{}, {}]
## 铜面板三屏（UI替换美术 bronze3 `battle_arena`，作者 2026-10-21 16:15；进树之前设，战斗屏给）：斗技场图整张铺满（cover、顶对齐，看台在铭牌背后），
## 条与状态小标直接压在图上（[member CombatantPanel.bronze]），两块棋盘套深色外框（[BoardFrame]），时间轴贴着场地下沿
var bronze: bool = false
## 作者 2026-12-25：三栏（进树之前设，战斗屏给；同战前屏的骨架 [DuelLayout]）—— 两边是双方，伤害统计和战记在中间一栏
var columns: bool = false
## 三栏：棋盘能占多高（战前屏给收藏家让出两行，这里照样让）
var board_room := DuelLayout.BOARD_ROOM
## 回放簿给：每边棋盘最多占多宽多高（零 = 不管，照 [constant LOG_BOARD_SCALE]）。给了就在各自那一半里居中
var board_box := Vector2.ZERO
## 三栏：中间一栏，伤害统计占上面几成、离两边多少
const METER_SHARE := 0.42
const MID_PAD := 12
var _mid: VBoxContainer = null
## RAIN-SNOW-01：场地上下雨、下雪（进树之前设；空 = 晴天）
var sky: StringName = &""
## 铜面板：内容离场地边
const BRONZE_PAD := 4
## 两块棋盘的外框（自己素皮带、对手生皮）
const BOARD_FRAMES := ["player", "corpse"]
## 整块的竖排（[method add_footer] 往它底下加）
var _root: VBoxContainer = null
var _play_btn: IconButton
var _speed_btn: IconButton
## 157：时间轴（可拖）、收尾战报、双方名牌的位置（面板顶上）
var _timeline: ReplayTimeline
## 388 日神：框顶正中的日月盘（没奉日神藏着）
var _dial: SunDial = null
## 日月盘的盘心在视图顶边上面多少（压在铜框顶的铆钉带上：铜面板留边 40）
const DIAL_CENTER_Y := -20.0
var _report: RichTextLabel
## 铜面板：底栏（空 · 宿主的「继续」· 空）；战报不显示（作者 19:09）
var _footer: HBoxContainer = null
## P04-4（A9）：战后事实（铜面板底栏左半、贴着「继续」那一侧；回放簿自己摆，关掉 [member facts_enabled]）
var facts_enabled := true
var _facts: BattleFactsBox = null
## QA-Earth-Facts（主 Codex 裁定）：大地守护那几对单独一块，在「继续」右边；[member _facts] 只放原有的战后事实
var _earth: BattleFactsBox = null
## P07-1D：这一场的大地守护传递（[method P07EarthEvents.fact_of] 那种行），战斗屏开场给；回放簿不给
var earth_facts: Array[Dictionary] = []
var _plate_slots: Array[Control] = []
## 157：拖时间轴之前在不在放（松手按原状态接着放）
var _resume_after_scrub := false
var _skip_btn: IconButton
## 166 补充二：教程压着时停住（[method hold]），收掉按原状态接着放（[method release]）
var _held := false
## 309（E03）：要停在「这一刻」末尾的那一方（[method hold_after_moment]）；-1 = 不等
var _hold_moment_side := -1
## 309（E03）：最近一次反应弹字（反应讲解指它）；停着时它的淡出也停
var _reaction_label: Label = null
## 231：这一次「看完」是跳过 / 拖到头来的（不是一条条放完的）—— 收尾的动画不演、直接终态
var ended_by_jump := false
var _resume_after_hold := false
## 166 补充二：宿主登记的教程目标（id → 控件）
var _coach_extra: Dictionary = {}
## 435：我方造成的伤害按道具 / 反应 / 技能效果记账，跟着回放走（跳转 = 从头重放，账也从头记）
var meter: DamageMeter = DamageMeter.create(0)


func _ready() -> void:
	if label_font == null:
		label_font = UiPalette.cjk_font()
	_build()
	set_process(true)


#region 播放控制
## 载入一场战斗并从头播。[param names] 只影响标题。
func play(result: BattleResult, names: Array = []) -> void:
	if _result != result:
		_lines_dirty = true
	_result = result
	if names.size() == 2:
		_names = [str(names[0]), str(names[1])]
	_cursor = 0
	_now = 0.0
	meter.reset()
	meter_changed.emit()
	ended_by_jump = false
	_playing = not _held
	if _held:
		_resume_after_hold = true

	var sides: Array = result.initial.get("sides", [])
	for i in _panels.size():
		_panels[i].display_name = _names[i]
		_panels[i].passives = result.passives[i] if i < result.passives.size() else []
		_panels[i].reset(sides[i] if i < sides.size() else {})
	if not result.buffs.is_empty():
		set_buff_defs(result.buffs)     # 103：上过身的 buff 都在结果里，不用调用方猜
	var cds: Array = result.initial.get("cooldowns", [])
	for i in _overlays.size():
		var secs := {}
		var raw: Dictionary = cds[i] if i < cds.size() else {}
		for uid in raw:
			secs[uid] = StatMath.to_float(int(raw[uid]))
		_overlays[i].reset(secs)
		_overlays[i].missing_from = MissingHour.seen_in(result.log) if i == 1 else -1     # HOUR-BOSS-03
		_overlays[i].now = 0.0
	_line_next = 0
	if _ticker != null:
		_ticker.clear()
	_verdict.text = ""
	_timeline.load_result(result)
	_dial.load_result(result)
	var sunny: Array[String] = []
	if _dial.visible:
		sunny = [String(SunCycle.DAY), String(SunCycle.NIGHT)]
	if not _panels.is_empty():
		_panels[0].hidden_ids = sunny     # 有日月盘：【白昼】【黑夜】不挂效果栏
	_place_dial()
	_report.text = ""
	_report.visible = false
	if _facts != null:
		_facts.clear()
		_earth.clear()
	_sync_buttons()


## 087：告诉回放双方会出现哪些 buff（id → 定义）：图标用名字、悬浮窗写效果。
## 103：[method play] 已经从 [member BattleResult.buffs] 拿了一份；这里传进来的并进去（老调用方、测试）
func set_buff_defs(defs: Dictionary) -> void:
	for p in _panels:
		var merged: Dictionary = p.buff_defs.duplicate()
		merged.merge(defs, true)
		p.buff_defs = merged
		p.queue_redraw()


## 185 补充一：悬浮窗开着的是哪一格（还剩几秒跟着回放走）、上次写的秒数
var _tip_id := ""
var _tip_side := 0
var _tip_secs := -1


## 停在图标上时开悬浮窗
func _on_buff_hovered(id: String, at: Vector2, side: int = 0) -> void:
	if _tip == null:
		return
	_tip.show_status(buff_tip_parts(id, side), at)
	_tip_id = id
	_tip_side = side
	_tip_secs = -1


## 悬浮窗正文（整段字，测试与老调用方看）
func buff_tip(id: String, side: int = 0) -> String:
	var parts := buff_tip_parts(id, side)
	return String(parts["head"]) + "\n" + String(parts["body"])


## 185（作者 2026-10-17 定稿）：名字行 + 现在的合计（[method Glossary.buff_tip_parts]）；限时的写还剩几秒（作者 16:24）。
## 常驻格、标准轴格、鏖战、格挡套同一版式；机制说明（不可解除、系统层、叠层规则）不给玩家看
func buff_tip_parts(id: String, side: int = 0) -> Dictionary:
	var panel_ := _panels[clampi(side, 0, _panels.size() - 1)]
	if id == CombatantPanel.OVERTIME_CHIP:
		var n := int(panel_.stacks().get(id, 0))
		var sys := _system_of(side, StatAxes.DAMAGE_TAKEN)
		return _parts(Glossary.tip_head(UiText.t("battle.overtime"), Glossary.SYSTEM_NAME_COLOR, "×%d" % n, UiText.t("battle.kind_system")), [StatAxes.effect_text(StatAxes.DAMAGE_TAKEN, sys)])
	if id == CombatantPanel.BLOCK_CHIP:
		return block_tip_parts(panel_)
	if id.begins_with(CombatantPanel.AXIS_PREFIX):
		var a := CombatantPanel.axis_of(id)
		var v := int(panel_.stacks().get(id, 0))
		var kind := UiText.t("battle.kind_debuff") if panel_.is_bad_axis(id) else UiText.t("battle.kind_buff")
		return _parts(Glossary.tip_head(StatAxes.name_of(a, v), "@term", "×%d" % absi(v), kind), [StatAxes.effect_text(a, v + _system_of(side, a))])
	var note := panel_.passive_of(id)
	if note != null:
		return _parts(Glossary.tip_head(note.name, "@term", "", UiText.t("battle.kind_passive")), [note.describe()])
	var def: BuffDef = panel_.buff_defs.get(StringName(id), null)
	if def == null:
		return _parts(Glossary.tip_head(id, "@term"), [UiText.t("battle.missing_paren")])
	return Glossary.buff_tip_parts(def, int(panel_.stacks().get(id, 0)), panel_.time_left(id))


static func _parts(head: String, lines: Array) -> Dictionary:
	var body := Glossary.mark_rich(Glossary.val_numbers("\n".join(lines)), [])
	return {"head": head, "body": "[font_size=%d][color=@tip_fg]%s[/color][/font_size]" % [Glossary.BODY_SIZE, body], "terms": {}}


## 153：「格挡 N」格的悬浮窗 —— 名字行写合计，下面是各层（生效的那层标出来、其余备用）与加固 / 破绽的来源
static func block_tip(p_panel: CombatantPanel) -> String:
	var parts := block_tip_parts(p_panel)
	return String(parts["head"]) + "\n" + String(parts["body"])


static func block_tip_parts(p_panel: CombatantPanel) -> Dictionary:
	var lines: Array[String] = []
	if not p_panel.block_pick.is_empty():     # P07-L1-20：马库斯协防 —— 主盾、副盾折算、其他来源、生效
		lines.append_array(P07MarcusGuardRun.lines(p_panel.block_pick, p_panel.item_names))
	for i in (0 if not p_panel.block_pick.is_empty() else p_panel.block_layers.size()):
		var l: Dictionary = p_panel.block_layers[i]
		var who := UiText.t("battle.innate") if String(l["id"]) == "innate" else String(p_panel.item_names.get(int(l["uid"]), l["id"]))
		lines.append("%s %d%s" % [who, int(l["value"]), UiText.t("battle.block_active") if i == 0 else UiText.t("battle.block_spare")])
	if p_panel.axis_value(StatAxes.BLOCK) != 0:
		var a := p_panel.axis_value(StatAxes.BLOCK)
		lines.append("%s ×%d" % [StatAxes.name_of(StatAxes.BLOCK, a), absi(a)])
	for id in p_panel.stacks():
		var def: BuffDef = p_panel.buff_defs.get(StringName(id), null)
		if def != null and def.axis_stacks_per(StatAxes.BLOCK) != 0:
			var n := def.axis_stacks_per(StatAxes.BLOCK) * int(p_panel.stacks()[id])
			lines.append(UiText.t("battle.block_source") % [StatAxes.name_of(StatAxes.BLOCK, n), absi(n), Names.of(def)])
	return _parts(Glossary.tip_head(UiText.t("battle.block"), "@term", str(p_panel.block_value())), lines)


## 回放到当前游标为止，某一方某条轴的系统层（从日志里最近一条 axis_shifted 读）
func _system_of(side: int, axis: StringName) -> int:
	if _result == null:
		return 0
	var out := 0
	for i in mini(_cursor, _result.log.size()):
		var e := _result.log[i] as BattleEvent
		if e.name == BattleEvent.AXIS_SHIFTED and e.side == side and e.get_name(&"axis") == axis:
			out = e.get_int(&"system_stacks")
	return out


func _on_buff_unhovered() -> void:
	if _tip != null:
		_tip.release()


## 103 第 7 条：把一方的棋盘交给回放（只读展示）。uid 和日志里的一致（就是编译它的那张，[member CombatantSpec.board]）。
## 冷却遮罩盖在上面，跟着回放时刻（含倍速）转
func set_board(side: int, board: GridInventory, terrain := {}) -> void:
	if side < 0 or side >= _board_slots.size() or board == null:
		return
	var view := _boards[side]
	view.inventory = board
	view.terrain = terrain
	_apply_board_scale()     # 三栏：两块用同样大的格子，后给的那块更高时先给的也跟着缩
	_board_slots[side].visible = true
	if _board_slots[side].get_parent() is BoardFrame:
		(_board_slots[side].get_parent() as Control).visible = true


## 272 战记栏的字
func ticker() -> RichTextLabel:
	return _ticker


## 272：战记栏（深底卷栏）
func log_box() -> PanelContainer:
	return _log_box


## 472：控制条右头加一颗键（战斗屏的「回放」）
func add_bar_button(c: Control) -> void:
	if _bar != null:
		_bar.add_child(c)


## 时间轴旁边再摆一样（赌徒的反押键）
func add_beside_timeline(c: Control) -> void:
	_bar.add_child(c)
	_bar.move_child(c, _timeline.get_index() + 1)


func log_button() -> IconButton:
	return _log_btn


## 272：这一场的战记行（名字表变了才重算）
func log_lines() -> Array[Dictionary]:
	if _lines_dirty and _result != null:
		var item_names: Array = []
		for p in _panels:
			item_names.append(p.item_names)
		_lines = BattleNarrator.lines(_result, _names, item_names, _loads)
		_lines_dirty = false
	return _lines


## 战记栏里现在贴了几行
func log_shown() -> int:
	return _line_next


## 272：收起 / 展开战记栏（铜面板里棋盘跟着缩放）；[param user] 真 = 玩家按的键（发 [signal log_toggled]）
func set_log_open(v: bool, user: bool = false) -> void:
	log_open = v
	if _log_box != null:
		_log_box.visible = v
	_apply_board_scale()
	if _log_btn != null:
		_log_btn.set_art(_log_art(), UiText.t("battle.log"), UiText.t("battle.log_tip"))
	if user:
		log_toggled.emit(v)


## 测试反馈（v5.00）：栏高不是行高的整数倍时，滚到底后最上面那行只露半截（中号、大号字）。
## 战记的高按整行取：栏里放得下几整行就给几行高，竖直居中
func _fit_ticker_rows() -> void:
	if _ticker == null or _log_box == null:
		return
	var rows := ticker_rows()
	if rows <= 0:
		return
	var high := rows * _ticker_line_height() + _ticker_pad()
	if columns:
		var well := _ticker.get_parent() as Control
		_ticker.size = Vector2(well.size.x, high)
		_ticker.position = Vector2(0.0, floorf((well.size.y - high) * 0.5))
		return
	_ticker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ticker.custom_minimum_size.y = high


## 战记栏放得下几整行
func ticker_rows() -> int:
	var lh := _ticker_line_height()
	if lh <= 0.0 or _log_box == null:
		return 0
	var box_pad := _log_box.get_theme_stylebox("panel").get_minimum_size().y if _log_box.has_theme_stylebox("panel") else 0.0
	return maxi(1, floori((_log_box.size.y - box_pad - _ticker_pad()) / lh))


func _ticker_line_height() -> float:
	var font := _ticker.get_theme_font("normal_font")
	if font == null:
		return 0.0
	return font.get_height(_ticker.get_theme_font_size("normal_font_size")) + _ticker.get_theme_constant("line_separation")


func _ticker_pad() -> float:
	return _ticker.get_theme_stylebox("normal").get_minimum_size().y if _ticker.has_theme_stylebox("normal") else 0.0


## 战记键的图：栏开着 log_open，收起 log_closed
func _log_art() -> String:
	return "log_open" if log_open else "log_closed"


func toggle_log() -> void:
	set_log_open(not log_open, true)


## 三栏：中间一栏最上面摆一块（战斗屏的伤害统计）
func add_mid(c: Control) -> void:
	_mid.add_child(c)
	_mid.move_child(c, 0)
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = METER_SHARE / (1.0 - METER_SHARE)


## 三栏：中间一栏现在多宽（战记收没收起都一样）
func mid_width() -> float:
	return _mid.size.x


## 棋盘下面加一样（回放簿：不在哪一格上的那几样伤害）
func add_under_board(side: int, c: Control) -> void:
	_plate_slots[side].get_parent().add_child(c)


## 三栏：[param side] 那一栏里名牌下面的整块（生命条到棋盘），战报盖在这里（本控件坐标）
func under_plate(side: int) -> Rect2:
	var col := _plate_slots[side].get_parent() as Control
	var r := col.get_global_rect()
	var top := _plate_slots[side].get_global_rect().end.y + 6.0
	return Rect2(Vector2(r.position.x, top) - global_position, Vector2(r.size.x, r.end.y - top))


## 棋盘现在的缩放（铜面板里一直缩，和战记开不开无关；三栏时和战前屏一样大）
func board_scale() -> float:
	if columns:
		var rows: Array = _boards.map(func(b: InventoryView) -> int: return b.inventory.size.y if b.inventory != null else 1)
		return DuelLayout.cell_for(rows, board_room) / InventoryView.CELL
	if board_box != Vector2.ZERO:
		var most := Vector2i.ONE
		for b in _boards:
			if b.inventory != null:
				most = most.max(b.inventory.size)
		return minf(1.0, floorf(minf(board_box.x / most.x, board_box.y / most.y)) / InventoryView.CELL)
	return LOG_BOARD_SCALE if bronze else BOARD_SCALE     # 作者 11-07：战记开关不改棋盘大小 —— 铜面板里一直是 2/3


func _apply_board_scale() -> void:
	var k := board_scale()
	for i in _boards.size():
		_boards[i].scale = Vector2.ONE * k
		if _boards[i].inventory != null:
			_board_slots[i].custom_minimum_size = _boards[i].custom_minimum_size * k


func board_view(side: int) -> InventoryView:
	return _boards[side] if side >= 0 and side < _boards.size() else null


func overlay(side: int) -> CooldownOverlay:
	return _overlays[side] if side >= 0 and side < _overlays.size() else null


## 告诉回放某一方的 uid 叫什么名字。日志里只有 uid —— 名字纯属表现层的事，
## 塞进日志只会让每条事件都背着一串用不上的字符串。
func set_item_names(side: int, names: Dictionary) -> void:
	if side >= 0 and side < _panels.size():
		_panels[side].item_names = names
		_lines_dirty = true


## 272：一方法杖轮读的晶石（法杖 uid → [晶石 uid…]，[method CombatantSpec.loads_of]）
func set_loads(side: int, loads: Dictionary) -> void:
	if side >= 0 and side < _loads.size():
		_loads[side] = loads
		_lines_dirty = true


## 157：一方的名牌放在它的面板顶上（战斗屏给；回放浏览器不给就没有）
func set_nameplate(side: int, plate: Control) -> void:
	if side < 0 or side >= _plate_slots.size() or plate == null:
		return
	UiTheme.clear_children(_plate_slots[side])
	_plate_slots[side].add_child(plate)
	_plate_slots[side].visible = true
	if side < _panels.size():
		_panels[side].show_title = false     # 作者 2026-10-13：名牌上有名字了，面板顶上那行不再重复


func timeline() -> ReplayTimeline:
	return _timeline


## 157：收尾战报那一行（没播完是空的）
func report() -> String:
	return _report.text if _report != null else ""


## 回放现在的时刻（秒）
func now() -> float:
	return _now


func panel(side: int) -> CombatantPanel:
	return _panels[side] if side >= 0 and side < _panels.size() else null


## 跳过：把游标推到末尾。**结果一模一样** —— 这是事件驱动带来的，不是特例。
## 157：一次补上整场，三种反馈和飘字一起抑制
func skip_to_end() -> void:
	if _result == null:
		return
	_now = _result.duration_sec() + 0.001
	for p in _panels:
		if is_instance_valid(p):
			p.clear_impacts()
	for o in _overlays:
		if is_instance_valid(o):
			o.clear_duel()
	skipped.emit()
	ended_by_jump = true
	_suppress_popups = true
	_drain_until(_now)
	_suppress_popups = false
	_finish()


## 跳到某一时刻并暂停。
##
## 回放是照日志重演，没有任何内部状态需要倒推，所以「跳转」就是
## 从头再快放一遍到那一刻 —— 便宜且不可能和正常播放不一致。
func seek(t: float) -> void:
	if _result == null:
		return
	_hold_moment_side = -1     # 309：跳转了，等着停的那一刻作废
	play(_result, _names)
	_playing = false
	_suppress_popups = true
	_now = maxf(0.0, t)
	seeked.emit(_now)
	_drain_until(_now)
	_sync_overlays()
	_suppress_popups = false
	_clock.text = UiText.t("battle.clock") % _now
	_timeline.cursor = _now
	_sync_buttons()
	if _cursor >= _result.log.size():
		ended_by_jump = true
		_finish()     # 157：拖到了头 = 看完了（战报照出）


## 157：时间轴开拖：记下在不在放，拖着时停着
func _on_scrub_started() -> void:
	_resume_after_scrub = _playing


func _on_scrub_ended() -> void:
	if _resume_after_scrub and _result != null and _cursor < _result.log.size():
		_playing = true
		_sync_buttons()
	_resume_after_scrub = false


## 166 补充二：教程开着 —— 停住（和拖时间轴一样：记下在不在放，[method _process] 不推时间）
## 309（E03）：放完当前这一刻的事件再停（反应讲解用）—— 不是马上停，免得状态那一排还是上一刻的
func hold_after_moment(side: int) -> void:
	_hold_moment_side = side


## 统一教程 C（方案 2026-11-18 §3.5）：谁停的记着谁（[param who]：开战过场、教程、反应讲解……），全都放开了才接着放 ——
## 收掉一张卡不让别人还压着的停失效
var _holders: Array[StringName] = []


func hold(who: StringName = HOLD_COACH) -> void:
	if not _holders.has(who):
		_holders.append(who)
	if _held:
		return
	_held = true
	_resume_after_hold = _playing
	_playing = false
	_sync_popup_pause()
	_sync_buttons()


## 停回放的几方（[method hold] 的 who）
const HOLD_COACH := &"coach"
const HOLD_INTRO := &"intro"
const HOLD_REACTION := &"reaction"


## [param who] 放开；还有别人压着就继续停。都放开了：按停之前的样子接着放（播完了就不动）
func release(who: StringName = HOLD_COACH) -> void:
	_holders.erase(who)
	if not _held or not _holders.is_empty():
		return
	_held = false
	if _resume_after_hold and _result != null:
		if _cursor < _result.log.size():
			_playing = true
		else:
			# 秒杀没有回放事件；入场动画暂停后仍须结束，否则永远没有「继续」。
			_finish()
	_resume_after_hold = false
	_sync_popup_pause()
	_sync_buttons()


## 339（接 309）：回放停着（暂停、教程 / 反应讲解压着、拖时间轴）时，两边面板上的飘字都停在原地，接着放时接着飘；
## 播完了不算停 —— 最后几条字照常飘完
func _popups_should_pause() -> bool:
	return _result != null and not _playing and _cursor < _result.log.size()


func _sync_popup_pause() -> void:
	var paused := _popups_should_pause()
	if paused == _popups_paused:
		return
	_popups_paused = paused
	for p in _panels:
		if p != null and is_instance_valid(p):
			(p as CombatantPanel).pause_popups(paused)


func is_held() -> bool:
	return _held


## 现在是谁压着（测试、调试用）
func holders() -> Array[StringName]:
	return _holders.duplicate()


func at_end() -> bool:
	return _result != null and _cursor >= _result.log.size()


func is_playing() -> bool:
	return _playing


## 宿主（战斗屏）登记一个教程目标（「跳过并继续」在回放层外面）
func add_coach_target(id: StringName, c: Control) -> void:
	_coach_extra[id] = c


## 166 补充二：教程目标的全局包围盒（[constant COACH_TARGETS]）；没有 / 不在屏上 = 空矩形
func control_rect(id: StringName) -> Rect2:
	var c: Control = null
	match id:
		&"timeline": c = _timeline
		&"play_button": c = _play_btn
		&"speed_button": c = _speed_btn
		&"skip_button": c = _skip_btn
		&"reaction_popup": c = _reaction_label     # 309：反应弹字（状态可能已被反应吃掉，指真的那条字）
		&"buffs_mine", &"buffs_enemy":     # 220：对手那一排（反应解释指它）
			var p := panel(0 if id == &"buffs_mine" else 1)
			if p == null or not p.is_visible_in_tree():
				return Rect2()
			var r := p.chips_rect()
			return Rect2(p.get_global_transform() * r.position, r.size * p.get_global_transform().get_scale())
		_: c = _coach_extra.get(id, null)
	if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
		return Rect2()
	return c.get_global_rect()


func toggle_play() -> void:
	if _result == null:
		return
	if _cursor >= _result.log.size():
		play(_result, _names)  # 播完了再按就是重播
		return
	_playing = not _playing
	_sync_popup_pause()
	_sync_buttons()


func cycle_speed() -> void:
	_speed_idx = (_speed_idx + 1) % SPEEDS.size()
	_sync_buttons()
	speed_changed.emit(speed())


## 109：开场倍速（从设置来）；不在 [constant SPEEDS] 里的按 1×。不发 [signal speed_changed] —— 这不是玩家切的
func set_speed(v: float) -> void:
	_speed_idx = maxi(0, SPEEDS.find(GameSettings.normalize_speed(v)))
	if _speed_btn != null:
		_sync_buttons()


func speed() -> float:
	return SPEEDS[_speed_idx]
#endregion


func _process(delta: float) -> void:
	_sync_popup_pause()
	# 先推进旧效果，再放这一帧的新命中。播放完毕后让最后一击自然消退。
	if impact_motion and not _popups_paused:
		for p in _panels:
			if is_instance_valid(p):
				p.advance_impacts(delta * speed())
		for o in _overlays:
			if is_instance_valid(o):
				o.advance_duel(delta * speed())
	if not _playing or _result == null:
		return
	_now += delta * SPEEDS[_speed_idx]
	advancing.emit(_now)
	_drain_until(_now)
	_sync_overlays()
	_clock.text = UiText.t("battle.clock") % _now
	_timeline.cursor = _now
	if _cursor >= _result.log.size():
		_finish()


func _drain_until(t: float) -> void:
	var log_ := _result.log
	while _cursor < log_.size():
		var e := log_[_cursor] as BattleEvent
		if StatMath.to_float(e.time) > t:
			break
		_apply(e)
		_cursor += 1
		# 309（E03）：同一刻的事件都放完（状态那一排已经是这一刻的样子）才停，再发 [signal moment_held]
		if _hold_moment_side >= 0 and not _suppress_popups and not _held:
			if _cursor >= log_.size() or (log_[_cursor] as BattleEvent).time > e.time:
				var side := _hold_moment_side
				_hold_moment_side = -1
				hold(HOLD_REACTION)
				moment_held.emit(side)
		if _held and not _suppress_popups:
			break     # 220：这一条把回放停住了（反应解释）—— 后面的等放开再走，不在停着时偷跑
	_flush_log(_cursor - 1)


## 272：把引出事件已经放过（下标 ≤ [param upto]）的战记行贴上去
func _flush_log(upto: int) -> void:
	if _ticker == null or _result == null:
		return
	var all := log_lines()
	var tone := UiTheme.tone_at(_ticker)
	var added := false
	while _line_next < all.size() and int(all[_line_next]["at"]) <= upto:
		# 451：换行写在行前 —— 行尾的换行会在最底下多出一空行，滚到底时整栏往上错半行，上下两行都被切
		_ticker.append_text(("\n" if _line_next > 0 else "") + UiTheme.ink_bbcode(String(all[_line_next]["text"]), tone))
		_line_next += 1
		added = true
	while added and _ticker.get_paragraph_count() > BattleNarrator.MAX_LINES:
		_ticker.remove_paragraph(0)


## 遮罩的进度是回放时刻的纯函数：倍速、跳转都只是 _now 变了
func _sync_overlays() -> void:
	for o in _overlays:
		o.now = _now
	for p in _panels:
		p.set_now(_now)     # 185：图标上的计时环
	_refresh_tip_time()


## 185 补充一：开着的状态窗里「还剩 N 秒」跟着回放时刻走（秒数变了才换字；暂停时不走）
func _refresh_tip_time() -> void:
	if _tip == null or _tip_id == "" or not _tip.is_showing():
		return
	var panel_ := _panels[clampi(_tip_side, 0, _panels.size() - 1)]
	var left := panel_.time_left(_tip_id)
	if left < 0.0 or ceili(left) == _tip_secs:
		return
	_tip_secs = ceili(left)
	_tip.update_status(buff_tip_parts(_tip_id, _tip_side))


func _finish() -> void:
	if not _playing and _verdict.text != "":
		return
	_playing = false
	_clock.text = UiText.t("battle.clock") % _result.duration_sec()
	_verdict.text = (
		UiText.t("battle.draw") if _result.is_draw() else UiText.t("battle.wins") % _names[_result.winner]
	)
	_timeline.cursor = _result.duration_sec()
	_report.text = BattleNarrator.report(_result, _names)     # 157：收尾战报（跳过也出）
	_flush_log(_result.log.size())     # 272：战记末行 = 战报
	_report.visible = not bronze
	if _facts != null and facts_enabled:
		var names: Dictionary = _panels[0].item_names if not _panels.is_empty() else {}
		_facts.show_facts(PostBattleFacts.of(_result, 0), names)
		_earth.show_facts(earth_facts, names)     # P07-1D：大地守护实际分给邻盾的那几对（QA-Earth-Facts：摆在「继续」右边）
	_sync_buttons()
	if result_cue(_result) != &"":
		_sfx(result_cue(_result))
	finished.emit()


## 157：倍速 ≥ 4 时三种反馈按倍速缩短（不叠加，新的一下打断上一下）
func _feedback_scale() -> float:
	var sp := speed()
	return 1.0 / sp if sp >= 4.0 else 1.0


## 339：飘字（伤害数、反应名）的时长每档倍速都缩短：1 / 倍速（下限在面板上）
func _popup_scale() -> float:
	return 1.0 / maxf(1.0, speed())


#region 事件 → 画面
func _apply(e: BattleEvent) -> void:
	if meter.feed(e):
		meter_changed.emit()
	match e.name:
		BattleEvent.BATTLE_START:
			_sfx(&"battle.start")     # 206 补一：开场号角
			for uid in opening_stars:
				_overlays[0].flash(uid, StatMath.to_float(e.time), STAR_FLASH)
		BattleEvent.RESOURCE_CHANGED, BattleEvent.RESOURCE_MAX:
			if e.side >= 0 and e.side < _panels.size():
				var key := String(e.get_name(&"key"))
				if e.name == BattleEvent.RESOURCE_CHANGED and key == CombatantPanel.ARMOR_KEY and _panels[e.side].armor_value() > 0 and e.get_int(&"current") <= 0:
					_sfx(&"battle.armor_break")     # 206：护甲打穿
				_panels[e.side].set_resource(
					key,
					StatMath.to_int(e.get_int(&"current")),
					StatMath.to_int(e.get_int(&"max"))
				)
		BattleEvent.DAMAGE:
			_on_damage(e)
		BattleEvent.STATUS_STACKED, BattleEvent.STATUS_UNSTACKED:
			if e.side >= 0 and e.side < _panels.size():
				var buff := String(e.get_name(&"buff"))
				var first := e.name == BattleEvent.STATUS_STACKED and e.get_int(&"stacks") > 0 and not _panels[e.side].stacks().has(buff)
				_panels[e.side].set_stacks(buff, e.get_int(&"stacks"))
				if e.name == BattleEvent.STATUS_STACKED:
					_panels[e.side].note_stacked(buff, e.payload, StatMath.to_float(e.time))     # 185 补充一：限时状态的计时
				if e.payload.has("guard"):
					_panels[e.side].guards[buff] = e.get_int(&"guard")     # 175 补充四：凝毒 / 冻疮的保底
				if first and not _suppress_popups:
					_panels[e.side].pop(buff, _feedback_scale())     # 157：buff 上身（首层）
					var def: BuffDef = _panels[e.side].buff_defs.get(StringName(buff), null)
					_sfx(&"battle.buff_down" if def != null and def.is_debuff else &"battle.buff_up")
		BattleEvent.AXIS_SHIFTED:
			if e.side >= 0 and e.side < _panels.size():
				_panels[e.side].set_axis(String(e.get_name(&"axis")), e.get_int(&"stacks"))
		BattleEvent.OVERTIME_STACKED:
			for p in _panels:
				p.set_overtime(e.get_int(&"count"))
		BattleEvent.ITEM_FIRED, BattleEvent.ITEM_SKIPPED:
			if e.side >= 0 and e.side < _panels.size():
				if e.name == BattleEvent.ITEM_FIRED:
					_panels[e.side].queue_redraw()     # 出手那一方的面板重画一遍
					_flash(e)
				if e.payload.has("ready_at") and e.side < _overlays.size():
					_overlays[e.side].note_cycle(e.get_int(&"uid"), StatMath.to_float(e.time), StatMath.to_float(e.get_int(&"ready_at")))
				if e.payload.has("steps") and e.side < _overlays.size():
					_overlays[e.side].note_step(e.get_int(&"uid"), e.get_int(&"next"), e.get_int(&"steps"))     # 175：法杖轮读到第几颗
		BattleEvent.EFFECT_RESOLVED:
			_light_sign(e)
			if e.get_name(&"effect") == Terrain.EFFECT and e.payload.has("moved"):     # TERRAIN-01：地板转了一下
				var moved: Dictionary = e.payload["moved"]
				for uid: Variant in moved:
					_overlays[e.side].hurry_cycle(int(uid), StatMath.to_float(e.time), StatMath.to_float(int(moved[uid])))
				return
			if e.get_name(&"effect") == &"marcus_relay_rotation":
				if e.side >= 0 and e.side < _overlays.size():
					_overlays[e.side].shorten_cycle(
						e.get_int(&"uid"), StatMath.to_float(e.get_int(&"previous_ready")),
						StatMath.to_float(e.get_int(&"ready_at"))
					)
				return
			if String(e.payload.get("effect", "")) == StarLines.EFFECT:     # STAR-LINES-01：那条线上的几件一起亮
				if e.side >= 0 and e.side < _overlays.size():
					if e.payload.has("previous_ready"):
						_overlays[e.side].shorten_cycle(e.get_int(&"target"), StatMath.to_float(e.get_int(&"previous_ready")), StatMath.to_float(e.get_int(&"ready_at")))
					if not _suppress_popups:
						for uid: int in e.payload.get("uids", []):
							_overlays[e.side].flash(uid, StatMath.to_float(e.time), STAR_FLASH)
				return
			if e.get_name(&"effect") == Gloves.FALCON and e.side >= 0 and e.side < _overlays.size():     # GLOVE-01：手套上转着歇的那几秒
				_overlays[e.side].note_cycle(e.get_int(&"uid"), StatMath.to_float(e.time), StatMath.to_float(e.get_int(&"ready_at")))
				return
			if e.get_name(&"effect") == Cursed.PAGE:     # CURSE-01
				if not _suppress_popups and e.side >= 0 and e.side < _panels.size():
					_panels[e.side].popup_text(UiText.t("pop.last_page"), Color.PALE_GREEN, _popup_scale())
				return
			if e.get_name(&"effect") in [RuleBreakers.CLASP, RuleBreakers.TURNED, RuleBreakers.TWIN, RuleBreakers.FLAME]:     # UNIQUE-02
				if e.payload.has("ready_at") and e.payload.has("uid") and e.side >= 0 and e.side < _overlays.size():
					_overlays[e.side].note_cycle(e.get_int(&"uid"), StatMath.to_float(e.time), StatMath.to_float(e.get_int(&"ready_at")))
				var word := RuleBreakers.popup(e)
				if word != "" and not _suppress_popups and e.side >= 0 and e.side < _panels.size():
					_panels[e.side].popup_text(word, Color.PALE_GREEN, _popup_scale())
				return
			if String(e.payload.get("effect", "")) == Instruments.EFFECT:     # INSTR-01：合上时亮一条线；推迟、提前的那把冷却跟着挪
				var rung := Instruments.target_side(e)
				if e.payload.has("target") and rung >= 0 and rung < _overlays.size():
					match String(e.payload.get("phase", "")):
						Instruments.PAIR:
							if not _suppress_popups:
								_overlays[rung].link(e.get_int(&"uid"), e.get_int(&"target"), StatMath.to_float(e.time))
						Instruments.DELAY:
							_overlays[rung].delay_cycle(e.get_int(&"target"), StatMath.to_float(e.time), StatMath.to_float(e.get_int(&"fp")))
						Instruments.HURRY:
							_overlays[rung].hurry_cycle(e.get_int(&"target"), StatMath.to_float(e.time), StatMath.to_float(e.get_int(&"fp")))
				return
			if String(e.payload.get("effect", "")) == Charms.EFFECT:     # CHARM-01：贴上的那件亮一下；静字符的那件冷却往后挪
				if e.side >= 0 and e.side < _overlays.size():
					if not _suppress_popups:
						_overlays[e.side].flash(e.get_int(&"uid"), StatMath.to_float(e.time), STAR_FLASH)
					if e.get_int(&"fp") > 0:
						_overlays[e.side].delay_cycle(e.get_int(&"uid"), StatMath.to_float(e.time), StatMath.to_float(e.get_int(&"fp")))
				return
			if String(e.payload.get("effect", "")) == FlaskToss.EFFECT:     # FLASK-01：扔中了没用，飘在对手那边
				var fizzled := FlaskToss.popup(e)
				if fizzled != "" and not _suppress_popups and e.side >= 0 and 1 - e.side < _panels.size():
					_panels[1 - e.side].popup_text(fizzled, Color.LIGHT_GRAY, _popup_scale())
				return
			if e.get_name(&"effect") in [MotherRevive.EFFECT, ColossusWeigh.EFFECT, ElkAntler.EFFECT, FrostCrown.EFFECT, HiveSwarm.EFFECT]:     # MAP04-C、MAP05-D、MAP06-D
				if not _suppress_popups and e.side >= 0 and e.side < _panels.size() and e.get_name(&"phase") != &"charge":
					var text := _boss_line(e)
					_panels[e.side].popup_text(text, Color.PALE_GREEN, _popup_scale())
				return
			if e.get_name(&"effect") == MagusMirror.EFFECT:
				if not _suppress_popups and e.side >= 0 and e.side < _panels.size():
					_panels[e.side].popup_text(MagusMirror.message(e), Color.SKY_BLUE, _popup_scale())
				return
			if String(e.payload.get("effect", "")) == StaggerWeapons.EFFECT:     # TRINKET-01：被停的每把武器冷却往后推
				var hit_side := e.get_int(&"target_side")
				if hit_side >= 0 and hit_side < _overlays.size():
					for held: int in e.payload.get("targets", []):
						_overlays[hit_side].delay_cycle(held, StatMath.to_float(e.time), StatMath.to_float(e.get_int(&"amount")))
			if e.get_name(&"effect") == ThunderFall.EFFECT:     # MAP03-C：预告时目标亮起，劈中后那件的冷却往后推
				if e.side >= 0 and e.side < _overlays.size() and e.get_int(&"target") > 0:
					var target := e.get_int(&"target")
					if e.get_name(&"phase") == &"hit":
						_overlays[e.side].delay_cycle(target, StatMath.to_float(e.time), StatMath.to_float(ThunderFall.HOLD))
					if not _suppress_popups:
						_overlays[e.side].flash(target, StatMath.to_float(e.time), StatMath.to_float(ThunderFall.WARN))
				return
			if e.get_name(&"effect") == BranchSnare.EFFECT:     # MAP06-D：缠住的那把亮着、冷却往后推
				if e.side >= 0 and e.side < _overlays.size():
					_overlays[e.side].delay_cycle(e.get_int(&"target"), StatMath.to_float(e.time), StatMath.to_float(BranchSnare.HOLD))
					if not _suppress_popups:
						_overlays[e.side].flash(e.get_int(&"target"), StatMath.to_float(e.time), StatMath.to_float(BranchSnare.HOLD))
				return
			if e.get_name(&"effect") == FoeTrick.EFFECT:     # HUNTER-02 割绳人：停住的几件亮着、冷却往后推
				if e.payload.has("water") and e.side >= 0 and e.side < _overlays.size():
					_overlays[e.side].water = e.get_int(&"water")     # MAP07-D
				if e.payload.has("gap"):     # HOUR-BOSS-03：到点的等这一段过完
					for i in _overlays.size():
						var late: Dictionary = e.payload["late"][i]
						for uid in late:
							_overlays[i].delay_cycle(int(uid), StatMath.to_float(e.time), StatMath.to_float(int(late[uid])))
				if e.payload.has("listed") and e.side >= 0 and e.side < _overlays.size():     # RUINS-BOSS-03
					_overlays[e.side].listed[e.get_int(&"round")] = e.payload["listed"]
					_overlays[e.side].queue_redraw()
				if e.payload.has("lamp") and e.side >= 0 and e.side < _overlays.size():     # MINE-BOSS-03
					var lit: Array = e.payload["lamp"]
					_overlays[e.side].lamp = Rect2i(int(lit[0]), int(lit[1]), int(lit[2]), int(lit[3]))
				if e.payload.has("flood") and e.side >= 0 and e.side < _overlays.size():     # HULK-BOSS-03
					var wet: Array = e.payload["flood"]
					_overlays[e.side].flood = Rect2i(int(wet[0]), int(wet[1]), int(wet[2]), int(wet[3]))
				if e.payload.has("phase") and e.payload.has("weapon") and not _suppress_popups and e.side >= 0 and e.side < _overlays.size():
					_overlays[e.side].flash(e.get_int(&"weapon"), StatMath.to_float(e.time), ECHO_FLASH)     # RIDGE-BOSS-03：回声用的是哪件
				for uid in e.payload.get("stopped", []):
					if e.side >= 0 and e.side < _overlays.size():
						if e.payload.has("fell"):     # FORD-BOSS-03：掉到冰下的不会再回来
							_overlays[e.side].fall(int(uid), StatMath.to_float(e.time))
							continue
						_overlays[e.side].delay_cycle(int(uid), StatMath.to_float(e.time), StatMath.to_float(e.get_int(&"hold")))
						if not _suppress_popups:
							_overlays[e.side].flash(int(uid), StatMath.to_float(e.time), StatMath.to_float(e.get_int(&"hold")))
				return
			if e.get_name(&"effect") == FeatherSnatch.EFFECT:     # RIDGE-BOSS-02：抓走的那件亮着、冷却停到丢回来
				if e.get_name(&"phase") == &"grab" and e.get_int(&"target") > 0 and e.side >= 0 and e.side < _overlays.size():
					_overlays[e.side].delay_cycle(e.get_int(&"target"), StatMath.to_float(e.time), StatMath.to_float(FeatherSnatch.AWAY))
					if not _suppress_popups:
						_overlays[e.side].flash(e.get_int(&"target"), StatMath.to_float(e.time), StatMath.to_float(FeatherSnatch.AWAY))
				return
			if String(e.payload.get("effect", "")) == Throws.EFFECT:     # THROW-01：扔出去的那几格空着，冷却停到回来
				if e.payload.get("phase") == Throws.OUT and e.side >= 0 and e.side < _overlays.size():
					var gone_at := StatMath.to_float(e.time)
					var flight := StatMath.to_float(e.get_int(&"fp")) if e.get_int(&"fp") >= 0 else -1.0
					if flight > 0.0:
						_overlays[e.side].delay_cycle(e.get_int(&"target"), gone_at, flight)
					_overlays[e.side].leave(e.get_int(&"target"), gone_at, gone_at + flight if flight >= 0.0 else -1.0)
				return
			if e.get_name(&"effect") == BeatClash.EFFECT:     # ELITE-01：停下的那一方，每把武器的冷却往后推
				var loser := e.get_int(&"loser", -1)
				if loser >= 0 and loser < _overlays.size():
					for uid: int in e.payload.get("stopped", []):
						_overlays[loser].delay_cycle(uid, StatMath.to_float(e.time), StatMath.to_float(BeatClash.HOLD))
						if not _suppress_popups:
							_overlays[loser].flash(uid, StatMath.to_float(e.time), StatMath.to_float(BeatClash.HOLD))
				return
			if e.get_name(&"effect") == OreCarts.EFFECT:
				return     # 伤害数字自己会跳，战报有「第几车」
			if e.get_name(&"effect") == BattleEvent.EFFECT_CLOCK_VENT:
				if not _suppress_popups and e.side >= 0 and e.side < _panels.size():
					if e.get_name(&"phase") == &"hold" and e.get_int(&"request") == 2:
						_panels[e.side].popup_text(UiText.pick({"zh":"下次传火泄压", "en":"Next Scorch releases steam"}), Color.ORANGE, _popup_scale())
				return
			if e.get_int(&"uid") > 0:
				_flash(e)     # 157：规则触发也算那一件出手
			if String(e.payload.get("effect", "")) == ReactionResolver.EFFECT:
				_on_reaction(e)
		BattleEvent.DIED:
			if e.side >= 0 and e.side < _panels.size():
				_panels[e.side].mark_dead()
				_sfx(&"battle.fall")
	if not _suppress_popups:
		event_applied.emit(e)


## 157：出手那件的格子亮一下（跳转时不亮）
## FOE-READ-01：对手的机关发动，和战前同一个图标在它那件东西上亮一下
func _light_sign(e: BattleEvent) -> void:
	var row := FoeSigns.shown(e)
	if row.is_empty() or _suppress_popups or _overlays.size() < 2:
		return
	var uid := FoeSigns.holder(_overlays[1].view.inventory, row[1])
	if uid >= 0:
		_overlays[1].show_sign(uid, row[0], row[2], StatMath.to_float(e.time))


func _flash(e: BattleEvent) -> void:
	if _suppress_popups or e.side < 0 or e.side >= _overlays.size():
		return
	_overlays[e.side].flash(e.get_int(&"uid"), StatMath.to_float(e.time))


## 双持（作者 2026-11-28「双刀应该默认攻击两次」）：同一件道具同一瞬间打出的第 2、3… 下，飘字 / 抖动 / 音效依次晚这么久（秒，按倍速缩短，有下限），
## 一眼看出是两刀而不是一下。只是画面，伤害结算和回放日志不动
const HIT_STAGGER_SEC := 0.16
const HIT_STAGGER_MIN_SEC := 0.06
## 上一下：[受击方, 来源道具 uid, 时刻（定点）, 这是同一刻的第几下]
var _last_hit := [-1, 0, -1, 0]


## 同一件道具同一刻的第几下（从 0 数）；来源不是道具（uid 0，如流血、反应）不错开
func _hit_index(e: BattleEvent) -> int:
	var uid := e.get_int(&"uid")
	if uid == 0:
		return 0
	if _last_hit[0] == e.side and _last_hit[1] == uid and _last_hit[2] == e.time:
		_last_hit[3] += 1
	else:
		_last_hit = [e.side, uid, e.time, 0]
	return _last_hit[3]


func hit_delay(index: int) -> float:
	if index <= 0:
		return 0.0
	return index * maxf(HIT_STAGGER_MIN_SEC, HIT_STAGGER_SEC * _popup_scale())


func _on_damage(e: BattleEvent) -> void:
	if _suppress_popups or e.side < 0 or e.side >= _panels.size():
		return
	# 两块棋盘同时响应这一击。流血、反伤等没有直接攻击来源时，不猜是哪件武器。
	var source := e.get_int(&"source_side", -1)
	if impact_motion and _overlays.size() == 2 and e.get_bool(&"direct") and source == 1 - e.side and not e.get_bool(&"immune"):
		var blocked := e.get_int(&"block") > 0
		if blocked or e.get_int(&"amount") > 0 or e.get_int(&"absorbed") > 0:
			_overlays[source].strike(e.get_int(&"uid"))
			_overlays[e.side].receive_hit(blocked, e.get_int(DamageResolver.BLOCK_UID))
	var delay := hit_delay(_hit_index(e))
	if delay > 0.0 and is_inside_tree():
		get_tree().create_timer(delay).timeout.connect(_show_damage.bind(e))
		return
	_show_damage(e)


func _show_damage(e: BattleEvent) -> void:
	if _suppress_popups or e.side < 0 or e.side >= _panels.size() or not is_instance_valid(_panels[e.side]):
		return
	var amount := e.get_int(&"amount")
	if e.get_int(&"block") > 0:
		_sfx(&"battle.block")     # 206：格挡减了伤（负数是破绽，不算）
		if impact_motion:
			_panels[e.side].impact_block()
	if e.get_bool(&"immune"):
		# 426：元素之躯免疫的那一下 —— 飘「免疫」，用那种伤害的颜色
		_panels[e.side].popup_text(UiText.t("battle.immune"), UiPalette.damage_color(e.get_name(&"type")), _popup_scale())
		return
	if amount == 0:
		return
	if amount > 0:
		_panels[e.side].shake(_feedback_scale())     # 157：挨打的一方整块抖一下
		_sfx(StringName("battle.hit." + String(e.get_name(&"type"))))
		if e.get_bool(&"crit"):
			_sfx(&"battle.crit")     # 叠在命中上
			if impact_motion:
				_panels[e.side].impact_crit()
	# amount 为负表示这一下最终是治疗（受伤前效果把它反转了）
	# 339：反应打的那一下（带 reaction）用两种元素色渐变，一眼看出是反应打的
	_panels[e.side].popup(
		StatMath.to_int(absi(amount)), e.get_name(&"type"), amount < 0, e.get_bool(&"crit"),
		_popup_scale(), reaction_colors(e) if e.payload.has("reaction") else []
	)


## 175：反应弹字（挨打的那一方面板上），跳转时不弹
func _on_reaction(e: BattleEvent) -> void:
	if _suppress_popups or e.side < 0 or e.side >= _panels.size():
		return
	var colors := reaction_colors(e)
	if impact_motion:
		_panels[e.side].impact_reaction(colors)
	_reaction_label = _panels[e.side].popup_text(reaction_label(e), reaction_color(e), _popup_scale(), colors)
	_sfx(StringName("battle.reaction." + String(e.get_name(&"reaction"))))
	reaction_shown.emit(e.get_name(&"reaction"), e.side)


## 206：战斗音效都走这里。跳转（不弹字）时全不响；倍速 ≥ 4 只放行开场、暴击、反应、倒下、胜负
func _sfx(cue: StringName) -> void:
	if _suppress_popups:
		return
	if speed() >= 4.0 and not fast_cue(cue):
		return
	AudioHub.play(cue)


## 206：收尾那一声：玩家一方（0）赢 win、输 lose；平局不响（空）
static func result_cue(result: BattleResult) -> StringName:
	if result == null or result.is_draw():
		return &""
	return &"battle.win" if result.winner == 0 else &"battle.lose"


## 206：倍速 ≥ 4 时还放行的那几个
static func fast_cue(cue: StringName) -> bool:
	var s := String(cue)
	return s in ["battle.start", "battle.crit", "battle.fall", "battle.win", "battle.lose"] or s.begins_with("battle.reaction.")


## 175：反应名（当前语言；反应表里查不到就写 id）
static func reaction_label(e: BattleEvent) -> String:
	var def := ReactionResolver.by_id(e.get_name(&"reaction"))
	return Names.of(def) if def != null else String(e.get_name(&"reaction"))


## 175：弹字颜色 = 第一种元素的伤害色（339：没有渐变时的单色，也是金牌闪的那一色）
static func reaction_color(e: BattleEvent) -> Color:
	var cs := reaction_colors(e)
	return cs[0] if not cs.is_empty() else UiPalette.CRIT


## 339：反应的两种元素色，顺序按反应表里定义的顺序；表里查不到就按事件上带的 elements；都没有 = 空
static func reaction_colors(e: BattleEvent) -> Array[Color]:
	var els: Array = []
	var def := ReactionResolver.by_id(e.get_name(&"reaction"))
	if def != null and not def.elements.is_empty():
		els = def.elements
	else:
		els = e.payload.get("elements", [])
	var out: Array[Color] = []
	for el in els:
		out.append(UiPalette.damage_color(StringName(String(el))))
	return out


#endregion


#region 界面
func _build() -> void:
	var bg := UiTheme.prepare_root(self, false)     # 091：底色跟设置走 —— 设置由宿主（导演 / 回放浏览器）读过、apply 过，这里不再读盘
	# 战斗背景（白天的沙地场子，铺满裁边）垫在最底层；直接写在它上面的字（顶上一行、战报、播报）按它的深浅取字色，
	# 对阵面板、名牌自带深底，不跟着变
	var pic := UiTheme.dress_backdrop(bg, UiTheme.ART_BATTLE_BG, "BattleBackdrop")
	if bronze and pic != null:
		_cover_top(pic)
	var fall := SkyFall.make(sky, UiMotion.enabled(null))
	if fall != null:
		bg.add_child(fall)     # 在场地图上面，棋盘和名牌底下
	var on_bg := UiTheme.art_tone(UiTheme.ART_BATTLE_BG)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	if bronze:     # 高按内容：场地图跟着内容（名牌、条、棋盘、时间轴）一起长
		root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, BRONZE_PAD)
		root.minimum_size_changed.connect(update_minimum_size)
	root.add_theme_constant_override("separation", 8 if bronze else 12)
	add_child(root)
	_root = root

	var header := UiTheme.hbox(12)
	_header = header
	UiTheme.set_tone(header, on_bg)
	root.add_child(header)
	_clock = UiTheme.make_label(UiText.t("battle.clock") % 0.0, 16, UiPalette.DIM)
	header.add_child(_clock)
	_verdict = UiTheme.make_label("", 16, UiPalette.FG)
	header.add_child(_verdict)

	var arena := UiTheme.hbox(0 if columns else 16)
	root.add_child(arena)
	if columns or board_box != Vector2.ZERO:
		arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i in 2:
		var col := UiTheme.vbox(6 if bronze and not columns else 8)
		if columns:
			col.custom_minimum_size.x = DuelLayout.SIDE_W
		else:
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		arena.add_child(col)
		if columns and i == 0:
			_build_mid(arena)
		var plate_slot := MarginContainer.new()     # 157：名牌（战斗屏给了才有）
		plate_slot.visible = false
		col.add_child(plate_slot)
		_plate_slots.append(plate_slot)
		var p := CombatantPanel.new()
		p.bronze = bronze
		p.label_font = label_font
		p.display_name = _names[i]
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.buff_hovered.connect(_on_buff_hovered.bind(i))
		p.buff_unhovered.connect(_on_buff_unhovered)
		col.add_child(p)
		_panels.append(p)
		# 103 第 7 条：棋盘（缩小）+ 冷却遮罩。没给棋盘就藏着
		var slot := Control.new()
		slot.visible = false
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		if columns or board_box != Vector2.ZERO:     # 棋盘在这一栏里居中
			var seat := CenterContainer.new()
			seat.size_flags_vertical = Control.SIZE_EXPAND_FILL
			seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(seat)
			seat.add_child(slot)
		else:
			col.add_child(slot)
		var board := InventoryView.new()
		board.label_font = label_font
		board.hides_stars = true
		board.scale = Vector2.ONE * BOARD_SCALE
		slot.add_child(board)
		if bronze:
			BoardFrame.around(slot, String(BOARD_FRAMES[i])).visible = false     # 框跟着棋盘：给了才显示
			board.seams = BoardFrame.dark_seams()
		var o := CooldownOverlay.new()
		o.view = board
		o.right_side = i == 1
		board.add_child(o)
		_board_slots.append(slot)
		_boards.append(board)
		_overlays.append(o)
	FoeSignLayer.warm()

	# 272 战记：棋盘下方、控制条上方一栏深底卷栏（铜面板定高 [constant LOG_HEIGHT]；开发工具里撑满剩下的高）
	_log_box = PanelContainer.new()
	# 实底深色（和悬浮窗同一块底）：压在沙地上也读得清。451：上下内边距收窄，栏里多放几行
	UiTheme.panel_margins(_log_box, UiTheme.PANEL_TOOLTIP, UiTheme.TOOLTIP_MARGIN + 4, LOG_PAD_Y, UiTheme.TOOLTIP_MARGIN, LOG_PAD_Y)
	_log_box.clip_contents = true
	if bronze and not columns:
		_log_box.custom_minimum_size = Vector2(0, LOG_HEIGHT)
	else:
		_log_box.custom_minimum_size = Vector2(0, 90)
		_log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(_mid if columns else root).add_child(_log_box)
	_ticker = RichTextLabel.new()
	_ticker.bbcode_enabled = true
	_ticker.scroll_following = true
	_ticker.selection_enabled = false
	_ticker.theme_type_variation = UiTheme.RICH_SMALL     # 451：小字变体不加行距（正文变体行距 8），字号另给
	UiTheme.rich_size(_ticker, LOG_FONT_SIZE)
	_ticker.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiTheme.set_tone(_ticker, UiTheme.TONE_DARK)
	if columns:     # 中间一栏的高会来回变：字的高不能把栏撑住，隔一层不传最小高的
		var well := Control.new()
		well.clip_contents = true
		well.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_log_box.add_child(well)
		well.add_child(_ticker)
		well.resized.connect(_fit_ticker_rows)
	else:
		_log_box.add_child(_ticker)
	if not columns:
		_log_box.resized.connect(_fit_ticker_rows)
	if bronze and not columns and board_box == Vector2.ZERO:
		var spacer := Control.new()     # 157 补充一：剩下的高让给棋盘，控制条压在底下
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(spacer)
		root.move_child(spacer, _log_box.get_index())

	# 157：播放键 · 时间轴（可拖）· 倍速与跳过在杆的右端；播完了在下面出战报。
	# 167：三个键是符石图（[method IconButton.make_art]）；原来那行说明挪进播放键的悬浮窗
	var bar := UiTheme.hbox(8)
	root.add_child(bar)
	_bar = bar
	_play_btn = IconButton.make_art(ART_DIR, "", "", "", toggle_play)     # 图与悬浮窗由 _sync_buttons 按状态给
	bar.add_child(_play_btn)
	_timeline = ReplayTimeline.new()
	_timeline.seek_requested.connect(seek)
	_timeline.scrub_started.connect(_on_scrub_started)
	_timeline.scrub_ended.connect(_on_scrub_ended)
	bar.add_child(_timeline)
	_dial = SunDial.new()
	_dial.name = "SunDial"
	_dial.visible = false
	add_child(_dial)
	_timeline.cursor_moved.connect(_on_dial_time)
	_dial.hovered.connect(func(at: Vector2):
		if _tip != null and _dial.visible:
			_tip.show_status(_dial.tip_parts(), at)
			_tip_id = ""
			_dial_tip = true)
	_dial.unhovered.connect(func():
		_dial_tip = false
		if _tip != null:
			_tip.release())
	resized.connect(_place_dial)
	_speed_btn = IconButton.make_art(ART_DIR, "", "", "", cycle_speed)
	bar.add_child(_speed_btn)
	_skip_btn = IconButton.make_art(ART_DIR, "skip", UiText.t("battle.skip"), UiText.t("battle.skip_tip"), skip_to_end)
	KeyWalk.home(_skip_btn, 1)
	bar.add_child(_skip_btn)
	_log_btn = IconButton.make_art(ART_DIR, _log_art(), UiText.t("battle.log"), UiText.t("battle.log_tip"), toggle_log)     # 272：卷轴定稿（作者 11-04 选 A），开着是摊开的手卷、收起是扎好的一卷
	bar.add_child(_log_btn)
	set_log_open(log_open)
	_report = UiTheme.rich_block(0, UiTheme.RICH_SMALL_SIZE)
	_report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_report.visible = false
	if bronze:
		_build_footer()
	else:
		UiTheme.set_tone(_report, on_bg)
		_report.set_meta(&"exempt_bare_text", "dev")     # 226 守门：非铜面板的战报只在开发工具（回放浏览器）里出
		root.add_child(_report)
	_tip = HoverTip.new()
	add_child(_tip)
	_sync_buttons()


## 三栏的中间一栏：上面伤害统计（[method add_mid]），下面战记
func _build_mid(arena: Container) -> void:
	var room := UiTheme.margins(MarginContainer.new(), MID_PAD, 0, MID_PAD, 0)
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.custom_minimum_size.x = DuelLayout.middle_width(get_viewport_rect().size.x) - 2.0 * BRONZE_PAD
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arena.add_child(room)
	_mid = UiTheme.vbox(8)
	_mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_child(_mid)


var _dial_tip := false


## 回放走到 [param t]：日月盘跟着走，悬浮窗开着就换字（还剩几秒）
func _on_dial_time(t: float) -> void:
	_dial.now = t
	if _dial_tip and _tip != null and _tip.is_showing():
		_tip.update_status(_dial.tip_parts())


## 日月盘：视图顶边正中，盘心压在框顶上
func _place_dial() -> void:
	if _dial == null:
		return
	_dial.position = Vector2((size.x - SunDial.SIZE) * 0.5, DIAL_CENTER_Y - SunDial.SIZE * 0.5)


## 测试看：日月盘
func sun_dial() -> SunDial:
	return _dial


func _get_minimum_size() -> Vector2:
	return _root.get_combined_minimum_size() + Vector2.ONE * BRONZE_PAD * 2 if bronze and _root != null else Vector2.ZERO


## 战报显不显示（铜面板不显示，测试看）
func report_shown() -> bool:
	return _report.visible


## 231：名牌、条、棋盘、时间轴那一整块（开战过场先藏着、沙场显出后再淡进来）
func content() -> Control:
	return _root


## 宿主的控件挂在回放最底下（时间轴、战报之下），压在斗技场图上（铜面板：「继续」那一格，场地图一直铺到底，夹在底栏正中）。进树之后调
func add_footer(c: Control) -> void:
	if _footer != null:
		_footer.add_child(c)
		_footer.move_child(c, 1)
	else:
		_root.add_child(c)


## 铜面板的底栏：正中留给宿主的「继续」，左右两半空着让它居中。作者 19:09：左下的战报不画（战报的字照样算，测试与调试看 [method report]）
func _build_footer() -> void:
	_footer = UiTheme.hbox(12)
	_root.add_child(_footer)
	for i in 2:
		var half := Control.new()
		half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		half.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_footer.add_child(half)
		var box := BattleFactsBox.new()
		if i == 0:
			_facts = box     # P04-4（A9）：左半里贴着「继续」靠右、竖着居中（左下角压着伤害统计窗）
			_facts.fact_pressed.connect(_on_fact)
		else:
			_earth = box     # QA-Earth-Facts：右半里贴着「继续」靠左、竖着居中
			_earth.name = "EarthFacts"
		_frame_facts(half, box, i == 0)
	add_child(_report)     # 不进排版，一直藏着


## P07-L1-15：底栏右半（「继续」右边那一块，宿主摆战后的余额行；没有底栏 = null）
func footer_right() -> Control:
	return _footer.get_child(_footer.get_child_count() - 1) as Control if _footer != null and _footer.get_child_count() >= 2 else null
## QA-Earth-Facts（主 Codex 裁定 A 为主、B 兜底）：一块事实装进本侧的卷框 —— 宽到「继续」边上留 [constant FACTS_GAP]、
## 高到底栏高为止；超出只在本侧竖着卷，点击也只落在卷框里（不压时间轴和播放键）。没有事实整块藏着、不接输入
func _frame_facts(half: Control, box: BattleFactsBox, left: bool) -> void:
	var frame := ScrollContainer.new()
	frame.name = "FactsFrame" if left else "EarthFrame"
	frame.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	frame.clip_contents = true
	frame.visible = false
	half.add_child(frame)
	frame.add_child(box)
	var place := func() -> void:
		frame.visible = box.visible
		var bar := maxf(frame.get_v_scroll_bar().get_combined_minimum_size().x, FACTS_BAR)
		var room := Vector2(maxf(0.0, half.size.x - FACTS_GAP), half.size.y)
		box.wrap_width = maxf(160.0, room.x - 2.0 * UiTheme.TOOLTIP_MARGIN - bar)     # P07-1D：长行折行；留出卷动条的宽
		var r := facts_rect(half.size, box.get_combined_minimum_size(), bar, left)
		frame.size = r.size
		frame.position = Vector2(maxf(0.0, room.x - frame.size.x) if left else r.position.x, floorf((half.size.y - frame.size.y) * 0.5))
	half.resized.connect(place)
	box.minimum_size_changed.connect(place)
	box.visibility_changed.connect(place)


## P04-4（A9）：战后事实离「继续」的空隙
const FACTS_GAP := 24.0
## QA-Earth-Facts：卷动条至少留这么宽
const FACTS_BAR := 8.0


## QA-Earth-Facts：一块事实在本侧的框。[param half]：本侧大小；[param need]：那块要的大小；[param bar]：卷动条宽；
## [param left]：左侧（贴「继续」靠右）还是右侧（贴「继续」靠左）。宽不超过本侧减空隙、高不超过本侧，竖着居中；高出才加卷动条的宽
static func facts_rect(half: Vector2, need: Vector2, bar: float, left: bool) -> Rect2:
	var room := Vector2(maxf(0.0, half.x - FACTS_GAP), half.y)
	var w := minf(need.x + (bar if need.y > room.y else 0.0), room.x)
	var h := minf(need.y, room.y)
	return Rect2(Vector2(maxf(0.0, room.x - w) if left else FACTS_GAP, floorf((half.y - h) * 0.5)), Vector2(w, h))


## P04-4（A9）：战后事实那一块（没有 = null）
func facts_box() -> BattleFactsBox:
	return _facts


## QA-Earth-Facts：大地守护那一块（「继续」右边；没有底栏 = null）
func earth_box() -> BattleFactsBox:
	return _earth


## P04-4（A9）：点了一条事实。宿主接了 [signal fact_pressed] 就交给它（战斗屏开回放簿）；没人接就打开小战记、跳到第一条证据那一刻
func _on_fact(fact: Dictionary) -> void:
	if fact_pressed.get_connections().size() > 0:
		fact_pressed.emit(fact)
		return
	set_log_open(true, true)
	seek(StatMath.to_float(int(fact.get("at", 0))))


## 铜面板：底图 cover、顶对齐（[method UiTheme.dress_backdrop] 是居中裁）—— 宿主变大小时重算
func _cover_top(pic: TextureRect) -> void:
	var host := pic.get_parent() as Control
	host.clip_contents = true
	pic.set_anchors_preset(Control.PRESET_TOP_LEFT)
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	var fit := func():
		var ts := pic.texture.get_size()
		var k := maxf(host.size.x / ts.x, host.size.y / ts.y)
		pic.size = ts * k
		pic.position = Vector2((host.size.x - pic.size.x) * 0.5, 0.0)
	host.resized.connect(fit)
	fit.call()


func _sync_buttons() -> void:
	if _play_btn == null:
		return
	var done := _result != null and _cursor >= _result.log.size()
	var id := "replay" if done else ("pause" if _playing else "play")
	var name_: String = UiText.t("battle." + id)     # battle.replay / battle.pause / battle.play
	if _play_btn.icon_id != id:
		_play_btn.set_art(id, name_, name_ + "\n" + play_hint())
	var x := int(SPEEDS[_speed_idx])
	var numeral := TextTemplate.roman(x)     # 167：罗马数字；设置「数字写法」拨成阿拉伯时换那一套图
	var art := ("speed_%d" if TextTemplate.roman_on else "speed_digit_%d") % x
	if _speed_btn.icon_id != art:
		_speed_btn.set_art(art, numeral, UiText.t("battle.speed_tip") % numeral)
#endregion


## 作者 2026-10-17：计时与「X 获胜」那一行藏不藏（游戏里的战斗屏藏，调试用的回放浏览器留着）
func set_header_visible(v: bool) -> void:
	if _header != null:
		_header.visible = v


func header_visible() -> bool:
	return _header != null and _header.visible


## MAP04-C、MAP05-D 首领规则的战斗飘字
static func _boss_line(e: BattleEvent) -> String:
	match e.get_name(&"effect"):
		MotherRevive.EFFECT:
			return MotherRevive.message(e)
		ColossusWeigh.EFFECT:
			return ColossusWeigh.message(e)
		ElkAntler.EFFECT:
			return ElkAntler.message(e)
		FrostCrown.EFFECT:
			return FrostCrown.message(e)
		HiveSwarm.EFFECT:
			return HiveSwarm.message(e)
	return ""
