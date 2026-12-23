extends SceneTree
## P07-L1-11 截图（隔离存档 `user://test_p07_nature_graft_run_shot_*`，候选开关在本工具里打开，不改设置文件）：安德烈乌斯种子 38，出发页奉自然，
## 出生点 7 → 依次打战斗点到一场写了接枝线索 → 1 战斗屏停在那一刻（战记那一句）→
## 2 普通选牌下面附的「接枝」（复述那一笔、自留几层与让出几层）→ 跳过 → 3 同一时机重开：不再附 → 下次接受 → 4 接受后的选牌（不再附）
## → 5 之后第一场接枝转出那一刻（战记那一句）→ 6 万神院「已发现【接枝】」一行（账号发现为测试控制）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_nature_graft_run_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Flow := preload("res://tests/ui/test_p07_nature_graft_run_flow.gd")
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")
const PREFIX := "p07_nature_graft_run_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _map
var _at := 0.0
var _head := ""
var _live: BattleResult = null
var _pan: Control = null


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
	var p := "%s/p07_graft_%s_%s_%s.png" % [out, lang, tier, n]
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
		Formal.open_temple(_flow, &"nature")
		for k in ["god_pick", "level_pick", "free_mode_map"]:
			if not _flow.meta.coach_seen.has(k):
				_flow.meta.coach_seen.append(k)
		_run = Formal.depart(_g, int(Route.ROUTE["seed"]), &"", -1, &"nature")
		UiText.lang = lang
		_map = _g.base()
		_flow.pick_spawn(int(Route.ROUTE["entry"]))
		# 正式出发在出发页选出生点，地图不会说「挑一个出生点」；这里直接在流程上定了出生点，收掉那条提示
		if _map != null and _map.has_method("notice_layer"):
			_map.notice_layer().clear()
		var clue := {}
		var n := 0
		while clue.is_empty() and n < 6 and not _run.is_over():
			n += 1
			var p := Flow._battle(_g, _flow, _run)
			if p.is_empty():
				break
			var res: BattleResult = p.get("result", null)
			clue = P07NatureGraftRun.clue_in(res)
			if clue.is_empty():
				Support.settle(_flow)
			else:
				for raw in res.log:
					var e := raw as BattleEvent
					if e.name == BattleEvent.EFFECT_RESOLVED and P07NatureGraftRunText.handles(e.payload):
						_at = StatMath.to_float(e.time)
						_head = P07NatureGraftRunText.log_text(e.payload)
		print("CLUE ", n, " ", clue)
		_seek(_at + 0.05)
	if _f == 15:
		_scroll_log(_head)
	if _f == 25:
		shot("1_battle")
		Support.settle(_flow)
		Flow._to_normal_pick(LevelModule.of(_run))
		_map.refresh()
		_map.show_level_pick()
		print("BOX ", _map.nature_graft_run_box() != null, " ", _run.nature_graft_run.get("clue", {}))
	if _f == 45:
		shot("2_offer")
		var box = _map.nature_graft_run_box()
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
		var box = _map.nature_graft_run_box()
		if box != null:
			box.answer(true)
		print("ACTIVE ", P07NatureGraftRun.active(_run))
	if _f == 85:
		shot("4_accepted")
		_map.level_pick_panel().choose(0)
		_map.close_level_pick()
		Support.settle(_flow)
		var acc := {}
		var n := 0
		while int(acc.get("move", 0)) <= 0 and n < 4 and not _run.is_over():
			n += 1
			if n > 1:
				Support.settle(_flow)
			var p := Flow._battle(_g, _flow, _run)
			if p.is_empty():
				break
			_live = p.get("result", null)
			acc = P07NatureGraftRun.account(_live)
		print("LIVE ", n, " ", acc, " LAST ", _run.nature_graft_run.get("last", {}))
		_seek(_graft_at() + 0.05)
	if _f == 95:
		_scroll_log(P07NatureGraftRunText.tx("graft").split("%d")[0])
	if _f == 105:
		shot("5_graft")
		Support.settle(_flow)
		if _map.level_pick_open():
			_map.close_level_pick()
		# 测试控制：账号当作已发现（实局发现的来路在流程测试与核心测试里），只为看万神院那一行
		_flow.meta.nature_share = {"discovered": true, "prefer": true}
		_pan = PantheonPanelScript.new()
		_pan.setup(_flow, PantheonPanelScript.VIEW)
		root.add_child(_pan)
	if _f == 125:
		shot("6_pantheon")
		_pan.free()
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	return false


## 这一场接枝转出那一刻（秒）
func _graft_at() -> float:
	for row in P07NatureGraft.lines_of(_live.log if _live != null else []):
		if String(row["act"]) == "graft":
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
