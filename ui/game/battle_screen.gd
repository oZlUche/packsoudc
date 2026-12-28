## 战斗回放（M6，架构文档 4.8 / 8 节）：叠在地图上。战斗在踩上去那一瞬就算完了，这里只是照日志重演。
## 玩家能做的只有看、倍速、跳过，然后「继续」。日志里只有 uid，名字从双方的战斗单位查（`NodeEvents.last_battle`）。
extends GameScreen

var _view: BattleView
## 作者 2026-10-21 定（战旗 / 纸卷）：「继续」是一条纸卷，回放看完（或拖到头）才出现；回放中这里空着。没看完前是 null
var _next: Button = null
## 纸卷放的那一格（教程「next_button」指它：回放中空着，看完纸卷落在这里）。
## 231：格子比旗矮（[constant SLOT_HEIGHT]），里面的铜章 / 继续旗不进排版、居中摆、上下伸出格子（面板要放进 1000 高）
var _next_slot: Control
const CONTINUE_ART := "res://assets/ui/battle/"
## 回放看完（或跳到底）了没有（作者 2026-10-17：标题不再写胜负，按状态判断）
var _seen_end := false
var _won: bool = false
## 166 补充二：战斗教程（章节 `coaches` 的 `battle`），开着时回放停着
var _coach: CoachOverlay = null
## 220：这一场头一回打出的反应（流程给的；作者 10-24：只有存档还没见过任何反应时才有）；回放放到第一次弹字时停下解释一句，之后整场不再停
var _fresh_reactions: Array[StringName] = []
## 309（E03）：等着讲的反应（这一刻还没放完）；空 = 没在等
var _reaction_wait: StringName = &""
## 铜面板：斗技场图从面板内缩（40）处铺起
const PANEL_MARGIN := 40
## 继续旗的可点区（同战前「开战」旗）
const FLAG_HIT := Rect2(22, 10, 156, 108)
## 231：双剑铜章（回放中在「继续」那一格里随出手对攻，看完分胜负、让位给继续旗）
var _medal: DuelMedal = null
var _result: BattleResult = null
## 231：动效开着没有（设置 ui_fades、测试开关）
var _motion := false
## 231：开战过场还在演（演完才放回放、才放教程）
var _intro_running := false
## 231：开战过场里还垫在底下的战前屏（演完释放）
var _outgoing: Control = null
## 赌徒【临场反押】的键（没有这一手法 = null）
var _flip: GamblerFlipKey = null
## 平衡检测方案 §8.1：观看记录（诊断开着才有；记账在 core 的 [ViewingSession]，这里只把事报给它）
var _viewing: ViewingSession = null
var _was_playing := true
var _was_held := false
## 231 §2.1 开战过场的分镜（秒，一倍速，从按下「开战」算）
const INTRO_OUT := 0.2          # 战前屏：旗收、两列淡掉
const INTRO_ARENA := 0.6        # 框里的斗技场淡进
const INTRO_FRAME := 0.4        # 铜框从战前那块的大小缩到自己的
const INTRO_MEDAL_AT := 0.3     # 铜章开始下移
const INTRO_MEDAL := 0.6
const INTRO_CONTENT_AT := 0.8   # 名牌、条、棋盘淡进
const INTRO_CONTENT := 0.25
## 终局：剑分胜负之后多久继续旗开始展开、铜章淡出多久
const FLAG_AFTER := 0.4
const MEDAL_OUT := 0.25
## 231：「继续」那一格的高（旗 134、铜章 132 上下伸出去；往下多伸一点 —— 旗底有 8 px 留白）。235 补：顶端栏 86 → 100，格子 102 → 88，面板仍放得进 1000 高
const SLOT_HEIGHT := 88.0
const SLOT_DROP := 4.0
## 作者 2026-12-25：开战后铜章缩小，停在底栏正中
const MEDAL_REST := 0.7
## 美术设计 v4.17 补：顶端栏加高后「继续」旗尾尖压进面板内沿；整组旗（旗杆连旗）往上挪到尾尖离内沿 8 px，铜章不动
const FLAG_RAISE := 18.0
## 423: what the opponent says during this replay ([BarkScript.plan]) and the bubble beside its nameplate; empty plan = it never talks
var _barks: Array[Dictionary] = []
var _bark_at := -1
var _bubble: BarkBubble = null
## 435：伤害统计（作者 2026-12-25：摆在中间一栏，战记上面）
var _meter: DamageMeterWindow = null
## 作者 2026-12-25：打完后战报放大盖住两边的棋盘；[constant REPORT_AFTER] 秒后自己展开（设置里能关），控制条右头的键来回切
var _report: DuelReport = null
var _report_btn: Button = null
var _names: Array = [{}, {}]
const REPORT_AFTER := 0.65
## 472：这一场存在本局回放簿里的文件（空 = 没存）与战后的「回放」键
var _replay_path := ""
var _book: IconButton = null


func open(payload: Dictionary) -> void:
	# 铜面板三屏（UI替换美术 bronze3，作者 2026-10-21 16:15）：铜面板，斗技场图铺满面板里面；高按内容（103 第 7 条：放得下双方棋盘）
	var panel := _bronze_panel(Vector2(0, 0), PANEL_MARGIN)
	overlay_frame().use_wide_bronze()
	var col := _vbox(8)
	panel.add_child(col)
	var result: BattleResult = payload.get("result", null)
	_result = result
	_motion = UiMotion.enabled(flow.settings)
	_won = bool(payload.get("won", false))
	_replay_path = String(payload.get("replay_path", ""))
	for id in payload.get("new_reactions", []):
		_fresh_reactions.append(StringName(String(id)))
	var enemy_name := _enemy_name(payload.get("enemy_content", {}))
	# 作者 2026-10-17：顶端的「战斗　X —— 赢了」和计时行都不给玩家看（胜负看地图日志与结算屏）；看完没看完记在 _seen_end

	_view = BattleView.new()
	_view.impact_motion = _motion
	_view.bronze = true
	_view.columns = true     # 作者 2026-12-25：同战前屏的三栏，伤害统计和战记在中间
	if flow.run != null and InventoryPanelScript.Exhibit.is_collector(flow.run):
		_view.board_room -= DuelLayout.EXHIBIT_H
	_view.sky = Weather.now(flow.run)     # RAIN-SNOW-01
	_view.log_open = flow.settings == null or flow.settings.battle_log_open     # 272：战记开合跨局继承
	_view.label_font = font
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_view)
	_view.set_header_visible(false)
	_view.finished.connect(_on_finished)
	notice_layer().hold_while(self)     # NOTICE-01：战斗里只出战斗自己的字，别的等打完
	_view.fact_pressed.connect(open_fact)     # P04-4（A9）
	# 109（作者定）：倍速跨局继承 —— 开场按设置里的，切了就写回去
	if flow.settings != null:
		_view.set_speed(flow.settings.battle_speed)
	_view.speed_changed.connect(_on_speed_changed)
	_view.reaction_shown.connect(_on_reaction_shown)
	_view.moment_held.connect(_on_moment_held)
	_view.seeked.connect(func(_t: float): _reaction_wait = &"")     # 309：拖了时间轴，等着的讲解作废
	_view.log_toggled.connect(_on_log_toggled)

	_next_slot = Control.new()
	_next_slot.custom_minimum_size = Vector2(_continue_size(_won).x, minf(SLOT_HEIGHT, _continue_size(_won).y))     # 先按图留好位置，看完才放按钮（面板不跳）
	_next_slot.resized.connect(_center_slot)
	_view.add_footer(_next_slot)     # UI替换美术 18:16：「继续」纸卷压在场地上，场地图铺满面板里面（没有和铜面的硬边）
	_view.add_coach_target(&"next_button", _next_slot)
	_medal = DuelMedal.new()
	_medal.rate = _view.speed()
	_medal.scale = Vector2.ONE * MEDAL_REST
	_next_slot.add_child(_medal)
	_center_slot.call_deferred()     # 没有过场时也要居中
	_view.event_applied.connect(_on_event)
	# 作者 10-22：开打前两把剑先拉开 —— 有开战过场就等它演完再拉（_end_intro），没有就开场拉
	if _motion:
		_spread_unless_intro.call_deferred()
	else:
		_medal.spread(false)

	for ev in payload.get("earth", []):     # P07-1D
		var earth_fact := P07EarthEvents.fact_of(ev)
		earth_fact["block"] = P07EarthBlock.battle_detail(payload.get("player", null), result, ev)     # P07-L1-02：点开看格挡层变化与实际抵挡
		_view.earth_facts.append(earth_fact)
	if bool(payload.get("earth_found", false)):     # P07-1E
		_view.earth_facts.append(P07EarthEvents.fact_of({"found": true}))
	if result != null:
		for hit in StarHint.formed(flow.run) if flow.run != null and flow.run.star_core != null else [] as Array[Dictionary]:
			if hit["id"] in ["AA", "ABA"]:
				_view.opening_stars.append_array(hit["uids"])
		_view.play(result, [_my_name(), enemy_name])     # 272：战记里我方写角色名
		# 157：名牌和战前准备屏同一份控件、同一个位置（面板顶上）
		var my_plate := _player_plate().centred()
		my_plate.sub_label.visible = false
		_view.set_nameplate(0, my_plate)
		var foe_plate := _enemy_plate(payload.get("enemy_content", {})).centred()
		_view.set_nameplate(1, foe_plate)
		_setup_barks(payload, foe_plate)
		for side in 2:
			_names[side] = CombatantSpec.item_names(payload.get("player" if side == 0 else "enemy", null), flow.items)
			_view.set_item_names(side, _names[side])
		for side in 2:
			_view.set_loads(side, CombatantSpec.loads_of(payload.get("player" if side == 0 else "enemy", null)))
		# 087 / 103：双方上过身的 buff（图标 + 悬浮说明）在 result.buffs 里，play 已经接上
		# 103 第 7 条：双方棋盘 + 冷却遮罩（编译时的那张棋盘，uid 和日志一致）
		for side in 2:
			var spec: CombatantSpec = payload.get("player" if side == 0 else "enemy", null)
			if spec != null and spec.board != null:
				_view.set_board(side, spec.board, spec.terrain)
				if _motion:
					_view.overlay(side).open_duel()
	var bet: Dictionary = payload.get("bet", {})
	if result != null and not bet.is_empty():
		_flip = GamblerFlipKey.new(flow, _view, bet, result.duration_sec())
		_view.add_beside_timeline(_flip)
	_fit_duel_panel()     # 作者 10-21：和战前那块一样大
	if result != null:
		_add_meter()
	if result != null and BattleDiagnostics.on():
		_viewing = ViewingSession.new()
		_viewing.start(String(payload.get("battle_id", "")), result.duration_sec(), _view.speed(), Time.get_ticks_msec(), _view.is_playing(),
			payload.get("before", {}))
		_was_playing = _view.is_playing()
		_view.skipped.connect(func() -> void: _note(ViewingSession.SKIP))
		_view.seeked.connect(func(t: float) -> void: _note(ViewingSession.SEEK, {"to": t}))
	if coach_due():
		_view.hold()     # 166 补充二：教程要放 —— 一开场就停住，一帧都不偷跑
		_maybe_coach.call_deferred()


## 435（作者 12-05）：伤害统计 —— 默认展开，收起与否跟着设置走
func _add_meter() -> void:
	_meter = DamageMeterWindow.new()
	_meter.item_names = _names[0]
	_meter.buff_defs = _result.buffs
	_meter.open = flow.settings == null or flow.settings.damage_meter_open
	_view.add_mid(_meter)
	_meter.attach(_view)
	_meter.refresh()
	_meter.toggled.connect(func(is_open: bool) -> void:
		if flow.settings != null:
			flow.settings.damage_meter_open = is_open
			flow.save_settings())


## 435：伤害统计（测试、截图用）
func damage_meter() -> DamageMeterWindow:
	return _meter


## 「继续」用哪张图（作者 19:09：沿用战前的旗 —— 赢了一面完整的红旗 `continue_win`，输了一面破口的旧旗 `continue_lose`）。
## 英文有 `_en` 版就换
static func continue_art(won: bool) -> String:
	var name_ := "continue_win" if won else "continue_lose"
	if UiText.lang != "zh" and ResourceLoader.exists(CONTINUE_ART + name_ + "_en.png"):
		name_ += "_en"
	return name_


static func _continue_size(won: bool) -> Vector2:
	var path := CONTINUE_ART + continue_art(won) + ".png"
	var tex := EventImage.load_texture(path) if ResourceLoader.exists(path) else null
	return tex.get_size() if tex != null else Vector2.ZERO


## 277 第 1 条：空格 = 播 / 停；Enter = 没看完先跳到结尾，看完了（「继续」旗出来了）再按 = 继续。开战过场里吃掉不做事
func confirm_key(space: bool) -> bool:
	if intro_running() or _view == null or _view.is_held():
		return true
	if _next != null and _next.is_visible_in_tree() and not _next.disabled:
		proceed()
	elif space:
		_view.toggle_play()
	elif not _seen_end:
		_view.skip_to_end()
	return true


## 看完了（或不想看了）：回到流程
func proceed() -> void:
	HudHost.release_in(get_tree())     # 231 补充二：兜底（没看完就走了）
	_close_viewing()
	flow.resume()


## 记一件观看的事（没开诊断时什么也不做）
func _note(kind: String, data: Dictionary = {}) -> void:
	if _viewing != null and _view != null:
		_viewing.note(kind, _view.now(), Time.get_ticks_msec(), data)


## 停没停、教程停住没有：回放自己切，这里每帧看一眼
func _process(delta: float) -> void:
	_bark_tick(delta)
	if _viewing == null or _view == null:
		return
	if _view.is_held() != _was_held:
		_was_held = _view.is_held()
		_note(ViewingSession.HOLD if _was_held else ViewingSession.RELEASE)
	if _view.is_playing() != _was_playing:
		_was_playing = _view.is_playing()
		_note(ViewingSession.PLAY if _was_playing else ViewingSession.PAUSE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_note(ViewingSession.FOCUS_OUT)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_note(ViewingSession.FOCUS_IN)


## 离开回放屏：记下战后的体力 / 钱 / 件数 / 步数，写盘（只写一次；掉落还没捡、求饶还没定）
func _close_viewing() -> void:
	if _viewing == null:
		return
	_note(ViewingSession.LEAVE)
	if flow != null and flow.run != null and flow.run.events != null:
		_viewing.after = flow.run.events.state_brief()
	var rec := ExperimentManifest.stamp(_viewing.to_dict(), CalibrationRecorder.current_source())
	BattleDiagnostics.write_viewing(rec, BattleDiagnostics.stem_of({"battle_id": _viewing.battle_id}))
	_viewing = null


func _on_finished() -> void:
	_note(ViewingSession.REVEAL)
	HudHost.release_in(get_tree())     # 231 补充二：回放看完（或跳到底）顶栏才变，和「继续」旗同一刻
	if _next == null and _next_slot != null:
		_next = IconButton.make_art(CONTINUE_ART, continue_art(_won), UiText.t("battle.continue"), "", proceed)
		KeyWalk.home(_next)
		_next.hit_rect = FLAG_HIT     # 旗：挂绳与旗尾点不着
		_next_slot.add_child(_next)
		_center_slot()
		_settle_medal()
	_add_book_button()
	_add_report()
	_add_receipt()
	_seen_end = true     # 157：拖时间轴拖到头会再「看完」一次


## P07-L1-15：打赢了、后面没有战利品页（无物可搜）：看完在「继续」右边写余额与本战 +N（有战利品页就留给它写）
var _receipt: P07BattleReceiptRow = null


func _add_receipt() -> void:
	if _receipt != null or not _won or flow.run == null or not P07BattleReceipt.mine(flow.run) or flow.queued(GameFlow.Screen.LOOT):
		return
	var right := _view.footer_right()
	if right == null:
		return
	_receipt = P07BattleReceiptRow.make(flow.run, P07BattleReceipt.page_id(flow.run))
	right.add_child(_receipt)
	var place := func() -> void:
		_receipt.size = Vector2(maxf(0.0, right.size.x - BattleView.FACTS_GAP), P07BattleReceiptRow.H)
		_receipt.position = Vector2(BattleView.FACTS_GAP, floorf((right.size.y - P07BattleReceiptRow.H) * 0.5))
	right.resized.connect(place)
	place.call()


func receipt_row() -> P07BattleReceiptRow:
	return _receipt


## 打完了：建好战报，控制条右头出【战报 / 棋盘】键；头一次看完自己展开
func _add_report() -> void:
	if _report != null or _result == null:
		return
	_report = DuelReport.make(_view, _result, _names, _meter, flow.settings == null or flow.settings.battle_verdict)
	_report_btn = UiTheme.make_stone_button(UiText.t("report.show"), toggle_report, false, Vector2(84, 40), 17)
	_report_btn.name = "ReportKey"
	_view.add_bar_button(_report_btn)
	_report.toggled.connect(func(on: bool) -> void: _report_btn.text = UiText.t("report.hide" if on else "report.show"))
	if flow.settings != null and not flow.settings.battle_report_grow:
		return
	if not _motion:
		_report.open.call_deferred(false)
		return
	var tw := create_tween()
	tw.tween_interval(REPORT_AFTER)
	tw.tween_callback(func() -> void:
		if _view.at_end():     # 这一会儿里又往回拖了：不弹
			_report.open(true))


## 来回切：战报、棋盘（回放停在半路时先跳到末尾）
func toggle_report() -> void:
	if _report.is_open:
		_report.close()
		return
	if not _view.at_end():
		_view.skip_to_end()
	_report.open(_motion)


func report() -> DuelReport:
	return _report


## 472（作者 12-12）：打完了，控制条右头出一颗「回放」—— 按了开本局回放簿、选中这一场（不自动弹）
func _add_book_button() -> void:
	if _book != null or _replay_path == "" or not ReplayBookScreen.opener.is_valid():
		return
	_book = IconButton.make("replay_book", UiText.t("replays.open"), UiText.t("replays.title"), UiText.t("replays.open_tip"), open_book)     # 同顶端栏入口那枚图标
	_view.add_bar_button(_book)


## 472：开回放簿，这一场的回放停住，关了再接着放
func open_book() -> void:
	if not ReplayBookScreen.opener.is_valid():
		return
	_view.hold(&"replays")
	ReplayBookScreen.opener.call(_replay_path)
	var book = ReplayBookScreen.current
	if book != null:
		book.tree_exited.connect(func() -> void:
			if is_instance_valid(self) and _view != null:
				_view.release(&"replays"))


## P04-4（A9）：点了一条战后事实 —— 开本局回放簿、选中这一场，战记筛到那件、跳到第一条证据；回放簿开不了就在小战记里跳过去
func open_fact(fact: Dictionary) -> void:
	if _replay_path != "" and ReplayBookScreen.opener.is_valid():
		open_book()
		var book = ReplayBookScreen.current
		if book != null:
			book.focus_fact(fact)
			return
	_view.set_log_open(true, true)
	_view.seek(StatMath.to_float(int(fact.get("at", 0))))


## 472：战后的「回放」键（测试看；没出来 null）
func book_button() -> IconButton:
	return _book


## 231：格子里的东西（铜章、继续旗）按自己的大小居中摆、略往下
func _center_slot() -> void:
	for c in _next_slot.get_children():
		if c is Control:
			(c as Control).position = _slot_spot(c)


func _slot_spot(c: Control) -> Vector2:
	var sz := c.get_combined_minimum_size().max(c.size)
	var drop := SLOT_DROP - FLAG_RAISE if c == _next else 0.0
	return ((_next_slot.size - sz) * 0.5 + Vector2(0, drop)).floor()


## 231：看完了 —— 铜章里输的剑垂下、赢的剑举起（一倍速 0.4 s），再淡掉，继续旗在同一格展开；跳过 / 拖到头 / 动效关着直接终态
func _settle_medal() -> void:
	var winner := -1 if _result == null or _result.is_draw() else _result.winner
	var animate := _motion and not _view.ended_by_jump and _medal != null and _medal.is_visible_in_tree()
	if _medal != null:
		_medal.set_final(winner, animate)
	if not animate:
		if _medal != null:
			_medal.visible = false
		return
	UiMotion.furl(_next, false)     # 先藏着（裁到 0），点不着
	_next.disabled = true
	var tw := create_tween()
	tw.tween_interval(FLAG_AFTER)
	tw.tween_callback(func():
		_next.disabled = false
		UiMotion.unfurl(_next, true))
	tw.tween_property(_medal, "modulate:a", 0.0, MEDAL_OUT)
	tw.tween_callback(func(): _medal.visible = false)


## 231：回放里一条事件播到了 —— 铜章跟着：出手那方的剑劈一下、挨打那方的剑后仰（大伤迸火星）、反应晕一圈
func _on_event(e: BattleEvent) -> void:
	if _medal == null or not _motion:
		return
	match e.name:
		BattleEvent.ITEM_FIRED:
			_medal.strike(e.side)
		BattleEvent.DAMAGE:
			var amount := StatMath.to_int(e.get_int(&"amount"))
			if amount > 0 and _view.panel(e.side) != null:
				var top := _view.panel(e.side).resource_max("hp")
				_medal.hit(e.side, top > 0 and amount >= top * 0.15)
		BattleEvent.EFFECT_RESOLVED:
			if String(e.payload.get("effect", "")) == ReactionResolver.EFFECT:
				_medal.react(BattleView.reaction_color(e))


## 铜章（测试看）
func _spread_unless_intro() -> void:
	if _medal != null and not _intro_running:
		_medal.spread(true)


func medal() -> DuelMedal:
	return _medal


func intro_running() -> bool:
	return _intro_running


## 231 §2.1 开战一镜到底（导演在战前 → 战斗换屏、动效开着时调；战前屏还垫在底下）：
## 0–0.2 战前屏旗收、两列淡掉 → 0.2 整块换成本屏（铜框先是战前那块的大小，0.4 s 缩到自己的），0.2–0.8 框里斗技场淡进 → 0.3–0.9 铜章从战前中缝正中下移到「继续」那一格 →
## 0.8–1.05 名牌、条、棋盘淡进 → 回放开始。全程不碰回放的结果与时序（回放 hold 着，演完 release）
func intro_from(prev: Control) -> void:
	_outgoing = prev
	_intro_running = true
	var pf = prev.call("overlay_frame") if prev.has_method("overlay_frame") else null
	_fit_duel_panel(pf as Control)     # 两块铜框撑齐：过场里不用缩放
	_view.hold(BattleView.HOLD_INTRO)
	var from := Rect2()
	if prev.has_method("outro"):
		from = prev.call("outro", true, INTRO_OUT)
	# 战前屏的两列先淡掉（铜框留着、是实的）；本屏先藏着，0.2 s 时整块换上来：
	# 铜框先撑成战前那块的大小（看不出换了），再缩到自己的大小；框里的斗技场从素铜面上淡出来（复测 v3.84：框不透明、不跳尺寸）
	_hide_parts(true)
	var swap := create_tween()
	swap.tween_interval(INTRO_OUT)
	swap.tween_callback(_swap_in.bind(prev))
	_view.modulate.a = 0.0
	create_tween().tween_property(_view, "modulate:a", 1.0, INTRO_ARENA).set_delay(INTRO_OUT)
	for c in _view.content().get_children():
		if c is CanvasItem and not (c as Node).is_ancestor_of(_next_slot) and c != _next_slot:
			(c as CanvasItem).modulate.a = 0.0
			create_tween().tween_property(c, "modulate:a", 1.0, INTRO_CONTENT).set_delay(INTRO_CONTENT_AT)
	# 铜章：先摘出来挂在本屏上（不跟着面板一起透明），从战前的位置飞到格子正中，再放回格子
	if from.size != Vector2.ZERO and _medal != null:
		_next_slot.remove_child(_medal)
		add_child(_medal)     # 本屏铺满全屏，放最上面；位置按屏幕坐标给
		_medal.scale = from.size / _medal.size     # 战前那枚大一些，飞过来的路上一直缩到停下时的大小
		_medal.position = from.get_center() - _medal.size * 0.5
		var fly := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		fly.tween_interval(INTRO_MEDAL_AT)
		fly.tween_method(_fly_medal.bind(_medal.position, _medal.scale), 0.0, 1.0, INTRO_MEDAL)
		fly.tween_callback(_land_medal)
	var done := create_tween()
	done.tween_interval(INTRO_CONTENT_AT + INTRO_CONTENT)
	done.tween_callback(_end_intro)


## 本屏除了铜章的东西（压暗底、铜框）藏着 / 亮出来（铜章一直亮着：它就是战前中缝那一枚）
func _hide_parts(p_hide: bool) -> void:
	for c in get_children():
		if c is CanvasItem and c != _medal:
			(c as CanvasItem).modulate.a = 0.0 if p_hide else 1.0


## 0.2 s：战前屏藏掉、本屏亮出来；铜框从战前那块的大小缩到自己的（绕中心，[constant INTRO_FRAME] 秒）
func _swap_in(prev: Control) -> void:
	var from_size := Vector2.ZERO
	if is_instance_valid(prev):
		var pf = prev.call("overlay_frame") if prev.has_method("overlay_frame") else null
		if pf is Control:
			from_size = (pf as Control).size
		prev.visible = false
	_hide_parts(false)
	var frame := overlay_frame()
	if frame == null or from_size == Vector2.ZERO or frame.size.x <= 0.0 or frame.size.y <= 0.0:
		return
	frame.pivot_offset = frame.size * 0.5
	frame.scale = from_size / frame.size
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT).tween_property(frame, "scale", Vector2.ONE, INTRO_FRAME)


## 铜章飞到一半：目标每一步重算（排版可能还在变）
func _fly_medal(t: float, start: Vector2, big: Vector2) -> void:
	_medal.position = start.lerp(_next_slot.global_position - global_position + _slot_spot(_medal), t)
	_medal.scale = big.lerp(Vector2.ONE * MEDAL_REST, t)


func _land_medal() -> void:
	if _medal == null or _medal.get_parent() == _next_slot:
		return
	remove_child(_medal)
	_medal.scale = Vector2.ONE * MEDAL_REST
	_next_slot.add_child(_medal)
	_next_slot.move_child(_medal, 0)
	_center_slot()


## 423: plan the opponent's lines from the finished log; the flow passes `speaker` (425: any enemy with lines) and how talkative it is
func _setup_barks(payload: Dictionary, plate: Control) -> void:
	var def := BarkDef.get_def(StringName(String(payload.get("speaker", ""))))
	if def == null or _result == null:
		return
	var memory: Dictionary = payload.get("bark_memory", {})
	_barks = BarkScript.plan(_result.log, def, _result.buffs, memory, hash(String(payload.get("battle_id", ""))),
		int(payload.get("bark_mid", BarkScript.MAX_MID)))
	if _barks.is_empty():
		return
	_bubble = BarkBubble.new()
	add_child(_bubble)
	_bubble.attach(plate)


func barks() -> Array[Dictionary]:
	return _barks


func bark_bubble() -> BarkBubble:
	return _bubble


## Follow the replay clock: the line due is the last one at or before now. Seeking or skipping lands on whatever is due there;
## a line whose moment is long past (dragged far ahead) is not said late.
func _bark_tick(delta: float) -> void:
	if _bubble == null or _view == null or _intro_running:
		return
	var now := _view.now()
	var due := -1
	for i in _barks.size():
		if float(_barks[i]["time"]) <= now:
			due = i
	if due != _bark_at:
		_bark_at = due
		if due >= 0 and (due == _barks.size() - 1 or now - float(_barks[due]["time"]) < BarkScript.GAP):
			_bubble.say((_barks[due]["line"] as BarkLine).said())
		else:
			_bubble.hush()
	# the last word stays up once the replay is over, until the player moves on
	var last_word := _seen_end and due == _barks.size() - 1
	_bubble.tick(delta, _view.is_playing() and not last_word)


func _end_intro() -> void:
	if not _intro_running:
		return
	_intro_running = false
	_land_medal()
	if _medal != null:
		_medal.spread(true)     # 作者 10-22：开打前两把剑先拉开
	if _outgoing != null and is_instance_valid(_outgoing):
		_outgoing.queue_free()
	_outgoing = null
	if _coach == null and coach_due():
		show_coach()     # 166 补充二：教程接着停住回放，一帧都不偷跑
	_view.release(BattleView.HOLD_INTRO)     # 统一教程 C：过场只放开自己那一份；教程、反应讲解压着的还停着


func _exit_tree() -> void:
	_close_viewing()     # 没按「继续」就被换走了（读档、退出）：也落一份
	if _outgoing != null and is_instance_valid(_outgoing):
		_outgoing.queue_free()     # 过场没演完就被换走了：垫着的战前屏也一起走
	_outgoing = null
	UiTheme.release_art(UiTheme.ART_BATTLE_BG)     # 236 第五项：启动预热读进来的斗技场底图，打完放掉（下一场再读）


## 回放看完（或跳到底）了没有 —— 084：胜负（只给调试看的那一行）此后才写
func verdict_shown() -> bool:
	return _seen_end


#region 166 补充二：战斗教程
## 这一章的战斗教程 id（没有 = 空）
func coach_id() -> StringName:
	return flow.run.chapter.coach_for(&"battle") if flow.run != null and flow.run.chapter != null else &""


## 这一场该不该放：章节写了、这个存档位没看过
func coach_due() -> bool:
	var id := coach_id()
	if id == &"" or CoachOverlay.load_steps(id).is_empty():
		return false
	return flow.meta == null or not flow.meta.coach_seen.has(String(id))


## 叠层淡入（157）完了再放；还在淡就稍后再看
func _maybe_coach() -> void:
	if _coach != null or not is_inside_tree():
		return
	if modulate.a < 1.0 or _intro_running:     # 231：开战过场演完再放
		get_tree().create_timer(0.05).timeout.connect(_maybe_coach)
		return
	show_coach()


func show_coach() -> bool:
	var steps := CoachOverlay.load_steps(coach_id())
	if steps.is_empty() or _coach != null:
		_view.release()
		return false
	_view.hold()
	_note(ViewingSession.HINT, {"id": "coach:%s" % coach_id()})
	_coach = CoachOverlay.new()
	_coach.font = font
	_coach.target_rect = _view.control_rect
	_coach.flow = flow
	add_child(_coach)
	_coach.closed.connect(_on_coach_closed)
	_coach.finished.connect(_on_coach_finished)
	_coach.start(steps)
	return true


## 统一教程 C：看完或收起都放开教程压着的那一份
func _on_coach_closed() -> void:
	_note(ViewingSession.HINT_END)
	_coach = null
	_view.release()


func _on_coach_finished() -> void:
	var id := String(coach_id())
	if flow.meta != null and not flow.meta.coach_seen.has(id):
		flow.meta.coach_seen.append(id)
		flow.save_meta()


func coach() -> CoachOverlay:
	return _coach


## 220：回放弹了一次反应字 —— 这一场头一回见的，等这一刻放完停住（309），一步纸条指着反应弹字，点了接着放
func _on_reaction_shown(id: StringName, side: int) -> void:
	if not _fresh_reactions.has(id) or _coach != null or _reaction_wait != &"":
		return
	if ReactionResolver.by_id(id) == null:
		return
	_fresh_reactions.clear()     # 作者 10-24：讲一次机制就够 —— 同一场打出的别种反应也不再停
	# 309（v5.85 体验 E03）：不当场停 —— 这一刻后面还有事件（状态增减、伤害），等这一刻放完再停再讲（[signal BattleView.moment_held]）
	_reaction_wait = id
	_view.hold_after_moment(side)


## 309（E03）：反应那一刻放完、回放停住了 —— 讲解指反应弹字（状态可能已被反应吃掉）；弹字没了退回那一方的状态行
func _on_moment_held(side: int) -> void:
	var id := _reaction_wait
	_reaction_wait = &""
	var def := ReactionResolver.by_id(id)
	if _coach != null:
		_view.release(BattleView.HOLD_REACTION)     # 别的教程正开着、压着回放：这一份先放开，它收掉时才接着放
		return
	if def == null:
		_view.release(BattleView.HOLD_REACTION)
		return
	var target := "reaction_popup" if _view.control_rect(&"reaction_popup").has_area() else ("buffs_mine" if side == 0 else "buffs_enemy")
	_note(ViewingSession.HINT, {"id": "reaction:%s" % id})
	_coach = CoachOverlay.new()
	_coach.font = font
	_coach.target_rect = _view.control_rect
	add_child(_coach)
	_coach.closed.connect(func():
		_note(ViewingSession.HINT_END)
		_coach = null
		_view.release(BattleView.HOLD_REACTION))
	_coach.start([{"target": target, "text": Encyclopedia.reaction_intro(def)}])


func flip_key() -> GamblerFlipKey:
	return _flip


func view() -> BattleView:
	return _view
#endregion


## 272：我方在回放里叫什么 —— 这一局的角色名，没有角色写「我」
func _my_name() -> String:
	var ch := flow.run.character if flow.run != null else null
	return Names.of(ch) if ch != null else UiText.t("battle.me")


## 272：玩家收起 / 展开了战记 → 面板按新内容重排、记进设置
func _on_log_toggled(is_open: bool) -> void:
	_fit_duel_panel()
	if flow.settings == null:
		return
	flow.settings.battle_log_open = is_open
	flow.save_settings()


## 109：玩家在回放里切了倍速 → 记进设置并存盘（和「拿走最后一件自动关闭」同一个写法）
func _on_speed_changed(speed: float) -> void:
	_note(ViewingSession.SPEED, {"speed": speed})
	if _medal != null:
		_medal.rate = speed     # 231：铜章的动作跟着倍速
	if flow.settings == null:
		return
	flow.settings.battle_speed = speed
	flow.save_settings()
