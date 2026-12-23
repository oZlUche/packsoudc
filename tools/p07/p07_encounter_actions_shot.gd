extends SceneTree
## P07-L1-16 A1 截图（隔离存档 `user://test_p07_encounter_actions_shot_*`，候选开关在本工具里打开，不改设置文件）：安德烈乌斯种子 38，
## 出生点 7 → 走到最近的普通战斗点 → 1 战前屏：左下「逃跑 100%」与「随机应变 3/3」→ 按下 → 2 地图：人留在原点，
## 4 普通选牌：牌下「角色牌 ▶ · 7」收着 → 展开 → 5「留一手」2/3 → 3/4 与六张闪避牌（A2：只给预览）→ 拿「留一手」→ 6 下一次选牌（3/4 → 4/5）。
## 4 普通选牌：牌下「角色牌 ▶ · 1」收着 → 展开 → 5「留一手」2/3 → 3/4 → 拿它 → 6 下一次选牌（3/4 → 4/5）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_encounter_actions_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large。A2：第三个参数 narrow = 窗口 1280×1000（窄版面：偷袭收进「行动」）
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Flow := preload("res://tests/ui/test_p07_encounter_actions_flow.gd")
const PREFIX := "p07_encounter_actions_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var narrow_win := false
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _map
var _pre


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	if args.size() > 2: narrow_win = args[2] == "narrow"
	DirAccess.make_dir_recursive_absolute(out)
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String) -> void:
	var p := "%s/p07_l116_%s_%s%s_%s.png" % [out, lang, tier, "_narrow" if narrow_win else "", n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _seen(ids: Array) -> void:
	for id in ids:
		if String(id) != "" and not _flow.meta.coach_seen.has(String(id)):
			_flow.meta.coach_seen.append(String(id))


func _level_up() -> void:
	var lv := LevelModule.of(_run)
	lv.gain(float(lv.rules().total_for(lv.level() + 1)) - lv.xp + 0.001, &"test")
	_map = _g.base()
	_map.refresh()
	_map.show_level_pick()


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		# QA-Action-Menu：建场时窗口按设置重设（图形环境 1600×900）—— 建好再定窗口，取帧用的才是 1600 / 1280 × 1000
		root.size = Vector2i(1280 if narrow_win else 1600, 1000)
		print("VIEW ", root.get_visible_rect().size, " EFFECTIVE ", root.get_visible_rect().size.x / UiTheme.text_scale)
		_flow = _g.flow
		_flow.settings.earth_trial = true
		_flow.settings.p07_faith_runs = true
		_flow.settings.p07_battle_coins = true
		_flow.settings.p07_encounter = true
		_seen(["god_pick", "level_pick", "free_mode_map"])
		UiText.lang = lang     # 出发建图前定语言（之后才切会留下建图时的中文，如左下「图例」）
		_run = Formal.depart(_g, int(Route.ROUTE["seed"]))
		_seen([_run.chapter.coach_for(&"prebattle"), _run.chapter.coach_for(&"battle"), _run.chapter.coach_for(&"map")])
		_flow.pick_spawn(int(Route.ROUTE["entry"]))
		if _g.base() != null and _g.base().has_method("notice_layer"):
			_g.base().notice_layer().clear()     # 正式出发在出发页选出生点，地图不会说「挑一个出生点」
		var tough := _run.player_baseline.duplicate() as CombatantBaseline
		tough.base_stats = tough.base_stats.duplicate()
		tough.base_stats["max_hp"] = 10000.0
		_run.player_baseline = tough
		var target := Flow._nearest(_run)
		print("WALK ", target, " ", Support.walk_to(_flow, target, GameFlow.Screen.PREBATTLE))
		_pre = _g.overlay()
		print("NARROW ", _pre.get_viewport_rect().size, " ", _pre.narrow())
	if _f == 25:
		shot("1_prebattle")
		print("ESCAPE ", _pre.escape_try())
	if _f == 45:
		_map = _g.base()
		print("STAY ", _map.stay_box() != null)
		shot("2_stay")
		var owed: LevelPickPanel = _map.level_pick_panel()
		if owed != null:
			owed.choose(0)     # 走来时升的那一级（开在偷袭之前，不给「留一手」）：照常拿一张普通牌
			_map.close_level_pick()
		var stay = _map.stay_box()
		if stay != null:
			print("AGAIN ", stay.again())
		_pre = _g.overlay()
	if _f == 55 and _pre != null and _pre.actions_menu() != null:
		_pre.actions_menu().toggle()     # A2：大字号时偷袭收在「行动」里：展开拍
	if _f == 65:
		shot("3_again")
		print("AMBUSH ", _pre.ambush())
		Support.settle(_flow)
		_level_up()
	if _f == 85:
		shot("4_folded")
		var panel: LevelPickPanel = _map.level_pick_panel()
		if panel != null:
			panel.role_box.toggle()
	if _f == 105:
		shot("5_keep")
		var panel: LevelPickPanel = _map.level_pick_panel()
		if panel != null:
			panel.choose_role("keep")
		print("CHANCES ", P07EncounterActions.chances(_run))
		_map.close_level_pick()
		_level_up()
		panel = _map.level_pick_panel()
		if panel != null:
			panel.role_box.toggle()
	if _f == 125:
		shot("6_next")
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	return false
