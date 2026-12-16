extends SceneTree
## P07-L1-12 截图（隔离存档 `user://p07_skill_yield_run_shot_*`，候选开关在本工具里打开，不改设置文件）：安德烈乌斯种子 38，出发页奉技巧，
## 出生点 7 → 依次打战斗点到一场记下让手线索 → 1 普通选牌下面附的「让手」（复述两件与连击）→ 跳过 → 2 同一时机重开：不再附 →
## 下次接受 → 3 接受后的选牌（不再附）→ 4 下一场战前屏多「让手」键 → 5 弹窗：列格位、出手顺序、耗耐力与冷却 →
## 6 同一件：拒绝并写原因 → 7 合法的一对 → 定下 → 8 战前屏键上写「X 让给 Y」。
## 测试控制：生命上限调到 10000（为连打几场），出手、耐力、连击都不碰。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_skill_yield_run_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Flow := preload("res://tests/ui/test_p07_skill_yield_run_flow.gd")
const PREFIX := "p07_skill_yield_run_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _map
var _pre
var _pick: P07SkillYieldRunPick = null
var _a := 0
var _b := 0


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
	var p := "%s/p07_yield_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		_flow.settings.earth_trial = true
		Formal.open_temple(_flow, Flow.SKILL)
		for k in ["god_pick", "level_pick", "free_mode_map"]:
			if not _flow.meta.coach_seen.has(k):
				_flow.meta.coach_seen.append(k)
		_run = Formal.depart(_g, int(Route.ROUTE["seed"]), &"", -1, Flow.SKILL)
		UiText.lang = lang
		_map = _g.base()
		_flow.pick_spawn(int(Route.ROUTE["entry"]))
		if _map != null and _map.has_method("notice_layer"):
			_map.notice_layer().clear()
		var tough := _run.player_baseline.duplicate() as CombatantBaseline
		tough.base_stats = tough.base_stats.duplicate()
		tough.base_stats["max_hp"] = 10000.0
		_run.player_baseline = tough
		var n := 0
		while (_run.skill_yield_run.get("clue", {}) as Dictionary).is_empty() and n < 4 and not _run.is_over():
			n += 1
			var p := Flow._battle(_g, _flow, _run)
			if p.is_empty():
				break
			Support.settle(_flow)
		print("CLUE ", n, " ", _run.skill_yield_run.get("clue", {}))
		Flow._to_normal_pick(LevelModule.of(_run))
		_map.refresh()
		_map.show_level_pick()
		print("BOX ", _map.skill_yield_run_box() != null)
	if _f == 25:
		shot("1_offer")
		var box = _map.skill_yield_run_box()
		if box != null:
			box.answer(false)
		_map.close_level_pick()
		_map.show_level_pick()
	if _f == 45:
		shot("2_reopen")
		_map.level_pick_panel().choose(0)
		_map.close_level_pick()
		Flow._to_normal_pick(LevelModule.of(_run))
		_map.show_level_pick()
		var box = _map.skill_yield_run_box()
		if box != null:
			box.answer(true)
		print("ACTIVE ", P07SkillYieldRun.active(_run))
	if _f == 65:
		shot("3_accepted")
		_map.level_pick_panel().choose(0)
		_map.close_level_pick()
		_pre = Flow.walk_to_prebattle(_g, _flow)
		print("PRE ", _pre != null)
	if _f == 85:
		shot("4_key")
		_pick = _pre.open_yield_pick() if _pre != null else null
		var rows := P07SkillYieldRun.rows(_run)
		if rows.size() >= 2:
			_a = int(rows[0]["uid"])
			_b = int(rows[1]["uid"])
		print("ROWS ", rows)
	if _f == 105:
		shot("5_pick")
		if _pick != null:
			_pick.pick_from(_a)
			_pick.pick_to(_a)
	if _f == 125:
		shot("6_refuse")
		if _pick != null:
			_pick.pick_to(_b)
	if _f == 145:
		shot("7_pair")
		if _pick != null:
			(_pick.find_child("YieldConfirm", true, false) as Button).pressed.emit()
		print("PLAN ", P07SkillYieldRun.plan_now(_run))
	if _f == 165:
		shot("8_set")
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	return false
