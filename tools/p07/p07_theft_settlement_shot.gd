extends SceneTree
## P07-L1-17 截图（隔离存档 `user://test_p07_theft_settlement_shot_*`，候选开关在本工具里打开，不改设置文件）：安德烈乌斯种子 38，
## 出生点 7 → 走到最近的普通战斗点 → 1 战前屏多一枚「偷取 100%」→ 按下偷中 → 2「拿走哪一件」→ 拿走 → 3 战利品屏只有这一件 →
## 收进背包 → 4 回到同一敌人的战前屏：「偷取 70%」、「溜走 100%」、偷袭灰。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_theft_settlement_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Flow := preload("res://tests/ui/test_p07_encounter_actions_flow.gd")
const PREFIX := "p07_theft_settlement_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _pre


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
	var p := "%s/p07_l117_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _seen(ids: Array) -> void:
	for id in ids:
		if String(id) != "" and not _flow.meta.coach_seen.has(String(id)):
			_flow.meta.coach_seen.append(String(id))


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		_flow.settings.earth_trial = true
		_flow.settings.p07_faith_runs = true
		_flow.settings.p07_battle_coins = true
		_flow.settings.p07_encounter = true
		_seen(["god_pick", "level_pick", "free_mode_map"])
		_run = Formal.depart(_g, int(Route.ROUTE["seed"]))
		_seen([_run.chapter.coach_for(&"prebattle"), _run.chapter.coach_for(&"battle"), _run.chapter.coach_for(&"map"), _run.chapter.coach_for(&"loot")])
		UiText.lang = lang
		_flow.pick_spawn(int(Route.ROUTE["entry"]))
		var target := Flow._nearest(_run)
		print("WALK ", target, " ", Support.walk_to(_flow, target, GameFlow.Screen.PREBATTLE))
		_pre = _g.overlay()
	if _f == 25:
		shot("1_prebattle")
		print("STEAL ", _pre.steal_try())
	if _f == 45:
		shot("2_pick")
		var pick: P07TheftSettlementPick = _pre.steal_pick()
		if pick != null and not pick.tiles().is_empty():
			pick.tiles()[0].pressed.emit()
	if _f == 65:
		shot("3_loot")
		_flow.take_all_loot()
		_pre = _g.overlay()
	if _f == 85:
		shot("4_back")
		print("CHANCES ", P07EncounterActions.chances(_run))
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	return false
