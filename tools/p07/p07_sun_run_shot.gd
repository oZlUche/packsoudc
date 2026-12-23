extends SceneTree
## P07-L1-05 截图（隔离存档 `user://test_p07_sun_run_shot_*`，候选开关在本工具里打开，不改设置文件）：安德烈乌斯种子 38，出发页奉日神，
## 出生点 7 → 先打精英点（生命上限调到 10000 只为打进黑夜）到一场写了昼夜线索 → 1 战斗屏停在那一刻（战记那一句）→
## 2 普通选牌下面附的「借明」→ 跳过 → 下次接受 → 3 下一处战斗点的战前屏（「借明」键）→ 4 弹选择 → 确认 → 5 已定 →
## 开战 → 6 战记：让出、夜里取回、目标多损失 → 走到短战点 27 → 7 选择（写上一场的账）→ 确认 → 开战（白昼就打完）→ 8 战记：让出、作废。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_sun_run_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Flow := preload("res://tests/ui/test_p07_sun_run_flow.gd")
const PREFIX := "p07_sun_run_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _map
var _pre
var _at := 0.0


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
	var p := "%s/p07_sun_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		_flow.settings.earth_trial = true
		_flow.settings.p07_faith_runs = true
		_flow.settings.p07_battle_coins = true
		_flow.settings.p07_encounter = true
		Formal.open_temple(_flow, &"sun")
		for k in ["god_pick", "level_pick"]:
			if not _flow.meta.coach_seen.has(k):
				_flow.meta.coach_seen.append(k)
		_run = Formal.depart(_g, int(Route.ROUTE["seed"]), &"", -1, &"sun")
		UiText.lang = lang
		_map = _g.base()
		_flow.pick_spawn(int(Route.ROUTE["entry"]))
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
			clue = Flow._clue_of(p.get("result", null))
			if clue.is_empty():
				Support.settle(_flow)
			else:
				_at = StatMath.to_float(int(clue["night_t"]))
		print("CLUE ", n, " ", clue)
		_seek(_at + 0.05)
	if _f == 15:
		_scroll_log(_head("clue_log"))
	if _f == 25:
		shot("1_battle")
		Support.settle(_flow)
		Flow._to_normal_pick(LevelModule.of(_run))
		_map.refresh()
		_map.show_level_pick()
		print("BOX ", _map.sun_run_box() != null)
	if _f == 45:
		shot("2_offer")
		var box = _map.sun_run_box()
		if box != null:
			box.answer(false)
		_map.level_pick_panel().choose(0)
		_map.close_level_pick()
		Flow._to_normal_pick(LevelModule.of(_run))
		_map.show_level_pick()
		box = _map.sun_run_box()
		if box != null:
			box.answer(true)
		_map.level_pick_panel().choose(0)
		_map.close_level_pick()
		Support.settle(_flow)
		print("ACTIVE ", P07SunRun.active(_run))
		var target := Flow._next_battle(_run)
		print("WALK ", target, " ", Support.walk_to(_flow, target, GameFlow.Screen.PREBATTLE))
		_pre = _g.overlay()
	if _f == 65:
		shot("3_prebattle")
		if _pre != null and _pre.has_method("open_sun_pick"):
			_pre.open_sun_pick()
	if _f == 85:
		shot("4_pick")
		var pick: P07SunRunPick = _pre.sun_pick() if _pre != null else null
		if pick != null:
			pick.confirm()
	if _f == 105:
		shot("5_set")
		_pre.close_sun_pick()
		_at = _fight_at("cash")
	if _f == 115:
		_scroll_log(_head("l_cash"))
	if _f == 125:
		shot("6_cash_log")
		Support.settle(_flow)
		print("WALK SHORT ", Flow.SHORT_NODE, " ", Support.walk_to(_flow, Flow.SHORT_NODE, GameFlow.Screen.PREBATTLE))
		_pre = _g.overlay()
		if _pre != null and _pre.has_method("open_sun_pick"):
			_pre.open_sun_pick()
	if _f == 145:
		shot("7_pick_last")
		var pick: P07SunRunPick = _pre.sun_pick() if _pre != null else null
		if pick != null:
			pick.confirm()
		_pre.close_sun_pick()
		_at = _fight_at("lapse")
	if _f == 155:
		_scroll_log(_head("l_lapse_end"))
	if _f == 165:
		shot("8_lapse_log")
		print("DISCOVERED ", _run.sun_run.get("discovered", false), " LAST ", _run.sun_run.get("last", {}))
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	return false


## 战前屏开战，停在第一条 [param act] 借明战记之后那一刻
func _fight_at(act: String) -> float:
	var got: Array = [null]
	var grab := func(_n: MapNode, r: BattleResult, _w: bool) -> void: got[0] = r
	_run.events.battle_finished.connect(grab)
	if _pre != null and _pre.has_method("start_battle"):
		_pre.start_battle()
	_run.events.battle_finished.disconnect(grab)
	var at := 0.0
	var res: BattleResult = got[0]
	if res != null:
		for row in P07SunCarry.lines_of(res.log):
			if String(row["act"]) == act:
				at = StatMath.to_float(int(row["t"]))
				break
		print("FIGHT ", act, " at ", at, " ", P07SunCarry.account(P07SunCarry.lines_of(res.log)))
	_seek(at + 0.1)
	return at


func _seek(at: float) -> void:
	var screen = _g.overlay()
	if screen != null and screen.screen == GameFlow.Screen.BATTLE and screen.view() != null:
		screen.view().seek(at)


## 战记那一句里第一段不空的字（找行用）
static func _head(key: String) -> String:
	for part in P07SunRunText.tx(key).split("%s"):
		if part.strip_edges().length() >= 3:
			return part.strip_edges()
	return ""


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
