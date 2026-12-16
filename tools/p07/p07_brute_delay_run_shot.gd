extends SceneTree
## P07-L1-10 截图（隔离存档 `user://test_p07_brute_delay_run_shot_*`，候选开关在本工具里打开，不改设置文件）：安德烈乌斯种子 38，出发页奉蛮神，
## 出生点 7 → 依次打战斗点（生命上限调到 10000 只为连打几场）到一场写了压怒线索 → 1 战斗屏停在那一刻（战记那一句）→
## 2 普通选牌下面附的「压怒」（复述那一笔、立即少几层与何时回来）→ 跳过 → 3 同一时机重开：不再附 → 下次接受 → 4 接受后的选牌（不再附）→
## 打下一场（A2 压怒生效）→ 5 战记压下那一刻 → 6 暂存的生效那一刻 → 7 万神院「已发现【压怒】」一行（账号发现为测试控制）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_brute_delay_run_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Flow := preload("res://tests/ui/test_p07_brute_delay_run_flow.gd")
const PREFIX := "p07_brute_delay_run_shot"
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _map
var _at := 0.0
var _live: BattleResult = null
var _pan = null
## QA-Brute-Delay：按事件取帧没对上的次数（有就非零退出）
var _missed := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String) -> void:
	var p := "%s/p07_brute_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		_flow.settings.earth_trial = true
		Formal.open_temple(_flow, &"brute")
		for k in ["god_pick", "level_pick"]:
			if not _flow.meta.coach_seen.has(k):
				_flow.meta.coach_seen.append(k)
		_run = Formal.depart(_g, int(Route.ROUTE["seed"]), &"", -1, &"brute")
		UiText.lang = lang
		_map = _g.base()
		_flow.pick_spawn(int(Route.ROUTE["entry"]))
		# 正式出发在出发页选出生点，地图不会说「挑一个出生点」；这里直接在流程上定了出生点，收掉那条提示
		if _map != null and _map.has_method("notice_layer"):
			_map.notice_layer().clear()
		var tough := _run.player_baseline.duplicate() as CombatantBaseline
		tough.base_stats = tough.base_stats.duplicate()
		tough.base_stats["max_hp"] = 10000.0
		_run.player_baseline = tough
		var clue := {}
		var n := 0
		while clue.is_empty() and n < 4:
			n += 1
			var p := Flow._battle(_g, _flow, _run)
			if p.is_empty():
				break
			var res: BattleResult = p.get("result", null)
			clue = P07BruteDelayRun.clue_in(res)
			if clue.is_empty():
				Support.settle(_flow)
			else:
				for raw in res.log:
					var e := raw as BattleEvent
					if e.name == BattleEvent.EFFECT_RESOLVED and P07BruteDelayRunText.handles(e.payload):
						_at = StatMath.to_float(e.time)
		print("CLUE ", n, " ", clue)
		_seek(_at + 0.05)
	if _f == 15:
		_scroll_log(P07BruteDelayRunText.tx("src_hit"))
	if _f == 25:
		shot("1_battle")
		Support.settle(_flow)
		Flow._to_normal_pick(LevelModule.of(_run))
		_map.refresh()
		_map.show_level_pick()
		print("BOX ", _map.brute_delay_run_box() != null, " ", _run.brute_delay_run.get("clue", {}))
	if _f == 45:
		shot("2_offer")
		var box = _map.brute_delay_run_box()
		if box != null:
			box.answer(false)
		_map.close_level_pick()
		_map.show_level_pick()
	if _f == 65:
		shot("3_reopen")
		_map.level_pick_panel().choose(0)
		_map.close_level_pick()
		Flow._to_normal_pick(LevelModule.of(_run))
		_map.show_level_pick()
		var box = _map.brute_delay_run_box()
		if box != null:
			box.answer(true)
		print("ACTIVE ", P07BruteDelayRun.active(_run))
	if _f == 85:
		shot("4_accepted")
		_map.level_pick_panel().choose(0)
		_map.close_level_pick()
		Support.settle(_flow)
		var p := Flow._battle(_g, _flow, _run)
		_live = p.get("result", null)
		print("LIVE ", P07BruteDelayRun.account(_live), " LAST ", _run.brute_delay_run.get("last", {}))
		_seek(_time_of("split") + 0.05)
	if _f == 95:
		_scroll_exact("split")
	if _f == 105:
		shot("5_split")
		_seek(_time_of("enter") + 0.05)
	if _f == 115:
		_scroll_exact("enter")
	if _f == 125:
		shot("6_enter")
		Support.settle(_flow)
		if _map.level_pick_open():
			_map.close_level_pick()
		# 测试控制：账号当作已发现（实局发现要靠按层增伤的牌，起手没有；发现的来路在核心测试里），只为看万神院那一行
		_flow.meta.brute_share = {"discovered": true, "prefer": true}
		_pan = PantheonPanelScript.new()
		_pan.setup(_flow, PantheonPanelScript.VIEW)
		root.add_child(_pan)
	if _f == 145:
		shot("7_pantheon")
		_pan.free()
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(1 if _missed > 0 else 0)
	return false


## 这一场压怒那条 [param act] 的时刻（秒）
func _time_of(act: String) -> float:
	for row in P07BruteDelay.lines_of(_live.log if _live != null else []):
		if String(row["act"]) == act:
			return StatMath.to_float(int(row["t"]))
	return 0.0


func _seek(at: float) -> void:
	var screen = _g.overlay()
	if screen != null and screen.screen == GameFlow.Screen.BATTLE and screen.view() != null:
		screen.view().seek(at)


## 战记栏滚到写着 [param head] 的那一行
func _scroll_log(head: String) -> void:
	var screen = _g.overlay()
	var box: Control = screen.view().log_box() if screen != null and screen.screen == GameFlow.Screen.BATTLE and screen.view() != null else null
	if box == null or head == "":
		return
	for l in box.find_children("*", "RichTextLabel", true, false):
		var rtl := l as RichTextLabel
		var rows := rtl.get_parsed_text().split("\n")
		for i in rows.size():
			if rows[i].contains(head):
				print("LOGLINE ", i, " ", rows[i])
				rtl.scroll_to_line(i)
				for sc in box.find_children("*", "ScrollContainer", true, false):
					(sc as ScrollContainer).scroll_vertical = int(rtl.get_line_offset(i))
				return


## QA-Brute-Delay（L1-10 英文取帧）：这一场压怒那条 [param act] 的整行 —— 时刻（战记的「%.1fs」）加整句。
## 英文的「生效」以数字开头，按句子开头找只剩一个数字，会先撞上前面别的行；这里整行对上才算，没对上或对上不止一行就记失败
func _scroll_exact(act: String) -> void:
	var row := {}
	for r in P07BruteDelay.lines_of(_live.log if _live != null else []):
		if String(r["act"]) == act and row.is_empty():
			row = r
	var screen = _g.overlay()
	var box: Control = screen.view().log_box() if screen != null and screen.screen == GameFlow.Screen.BATTLE and screen.view() != null else null
	if row.is_empty() or box == null:
		_miss(act, "no %s event or no battle log" % act)
		return
	var whole := (UiText.t("log.time") % StatMath.to_float(int(row["t"]))) + "  " + P07BruteDelayRunText.log_text(row, func(_i: int) -> String: return "")
	var hits: Array = []
	for l in box.find_children("*", "RichTextLabel", true, false):
		var label := l as RichTextLabel
		var rows := label.get_parsed_text().split("\n")
		for i in rows.size():
			if rows[i].strip_edges() == whole:
				hits.append([label, i])
	if hits.size() != 1:
		_miss(act, "%d rows read \"%s\"" % [hits.size(), whole])
		return
	var rtl: RichTextLabel = hits[0][0]
	var at: int = hits[0][1]
	print("LOGLINE ", at, " ", rtl.get_parsed_text().split("\n")[at])
	rtl.scroll_to_line(at)
	for sc in box.find_children("*", "ScrollContainer", true, false):
		(sc as ScrollContainer).scroll_vertical = int(rtl.get_line_offset(at))


func _miss(act: String, why: String) -> void:
	_missed += 1
	print("LOGLINE MISS ", act, ": ", why)
