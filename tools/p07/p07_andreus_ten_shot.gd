extends SceneTree
## P07-L1-18 A1 截图（隔离存档 `user://p07_andreus_ten_shot_*`，候选开关在本工具里打开，不改设置文件）：安德烈乌斯种子 38，
## 出生点 7，十牌用构造的无信记录直接持有（暗记、探头、趁乱脱身），目标的一处暗记也是构造的 →
## 挪到目标旁边：1 地图底部「探头」选「付 2」看代价 → 确认 → 2「已探 2」→ 走进目标：
## 3 战前屏侦察两行（洞察 3/5、暗记预告首件）、「趁乱脱身」灰 → 偷中：4「拿走哪一件」→ 拿走收进背包 →
## 5 回原页「趁乱脱身 N%」可按 → 按下：6 留点回地图或开战。
## A2（第三个参数 a2）：另持先手准备、躲藏、假退、抢先一步 → 1 探头代价行带敌方首击秒数、3 战前屏闪避一行与
## 「假退迎战」「抢先一步」两键 → 按「假退迎战」：4 开打后的战斗屏。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_andreus_ten_shot.gd -- <outdir> [zh|en] [a2]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const TT := preload("res://tests/run/test_p07_andreus_ten.gd")
const PREFIX := "p07_andreus_ten_shot"
var out := ""
var lang := "zh"
var a2 := false
var know := false     # ANDREUS-02：另持眼力与识货（第三个参数 know）
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _tgt: MapNode
var _pre


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	if args.size() > 2:
		a2 = args[2] in ["a2", "know"]
		know = args[2] == "know"
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String) -> void:
	var p := "%s/p07_l118%s_%s_%s_%s.png" % [out, "a2" if a2 else "", lang, tier, n]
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
		var tough := _run.player_baseline.duplicate() as CombatantBaseline
		tough.base_stats = tough.base_stats.duplicate()
		tough.base_stats["max_hp"] = 10000.0
		_run.player_baseline = tough
		TT._hold(_run, ["01P4", "01S3", "01S5", "01P1", "01P3", "01S4", "01S1"] if a2 else ["01P4", "01S3", "01S5"])
		if know:
			TT._hold(_run, ["01P4", "01P5", "01P6", "01S3", "01S5"])
		var tri := TT._triple(_run)
		_tgt = tri[2]
		P07AndreusTen._foe_for(_run, _tgt)["marks"] = [(tri[1] as MapNode).id]     # 构造：一处暗记
		TT._put_at(_flow, tri[1])
		_g.base().refresh()
	if _f == 12:
		var lp = _g.base().level_pick_panel()     # 只为截图：开场的升级选牌先收起来
		if lp != null:
			lp.queue_free()
	if _f == 15:
		var box: P07AndreusTenProbe = _g.base().probe_box()
		print("CHOOSE ", box.choose(_tgt.id, 2) if box != null else {})
	if _f == 25:
		shot("1_probe_cost")
		var box: P07AndreusTenProbe = _g.base().probe_box()
		print("CONFIRM ", box.confirm(_tgt.id) if box != null else "no box")
	if _f == 35:
		shot("2_probe_done")
		print("WALK ", _tgt.id, " ", Support.walk_to(_flow, _tgt.id, GameFlow.Screen.PREBATTLE))
		_pre = _g.overlay()
	if _f == 55:
		shot("3_prebattle")
		if a2:
			print("FEINT ", _pre.feint_try())
		else:
			print("STEAL ", _pre.steal_try())
	if a2 and _f == 95:
		shot("4_feint_battle")
	if a2 and _f == 96:
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	if a2:
		return false
	if _f == 75:
		shot("4_pick")
		var pick: P07TheftSettlementPick = _pre.steal_pick()
		if pick != null and not pick.tiles().is_empty():
			pick.tiles()[0].pressed.emit()
		_flow.take_all_loot()
		_pre = _g.overlay()
	if _f == 95:
		shot("5_chaos")
		print("CHAOS ", _pre.chaos_try())
	if _f == 125:
		shot("6_after")
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	return false
