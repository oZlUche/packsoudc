extends SceneTree
## QA-Action-Ledger#ten-write 截图（隔离存档 `user://qa_ten_write_shot_*`，候选开关在本工具里打开，不改设置文件）：
## 安德烈乌斯种子 38，出生点 7，十牌用构造的无信记录直接持有 → 挪到目标旁边，先存一次，再挡住写档 →
## 1 探头选「付 2」确认：写档没成功，地图重建，探头块写「保存失败……」→ 撤去挡写走进目标，偷中、拿走、回原页，存一次再挡写 →
## 2 按「趁乱脱身」：写档没成功，原页不动，动作区写同一句、键可再按。最后撤去挡写。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/qa_ten_write_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const TT := preload("res://tests/run/test_p07_andreus_ten.gd")
const PREFIX := "qa_ten_write_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _tid := -1
var _pre
var _tmp := ""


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
	var p := "%s/qa_ten_write_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _seen(ids: Array) -> void:
	for id in ids:
		if String(id) != "" and not _flow.meta.coach_seen.has(String(id)):
			_flow.meta.coach_seen.append(String(id))


func _block() -> void:
	_tmp = ProjectSettings.globalize_path(AtomicFile.tmp_path(_flow.save_path))
	print("BLOCK ", DirAccess.make_dir_recursive_absolute(_tmp))


func _unblock() -> void:
	if _tmp != "" and DirAccess.dir_exists_absolute(_tmp):
		print("UNBLOCK ", DirAccess.remove_absolute(_tmp))


## 只为截图：开场欠着的升级选牌（地图重建后会再弹）和出发留下的「挑一个出生点」告示收起来
func _quiet() -> void:
	var map = _g.base()
	if map == null or not map.has_method("notice_layer"):
		return
	map._drop_level_pick()
	map.notice_layer().clear()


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
		TT._hold(_run, ["01P4", "01S3", "01S5"])
		var tri := TT._triple(_run)
		_tid = (tri[2] as MapNode).id
		TT._put_at(_flow, tri[1])
		_g.base().refresh()
	if _f in [12, 18, 22, 26]:
		_quiet()
	if _f == 15:
		print("SAVE ", _flow.save())
		_block()
		var box: P07AndreusTenProbe = _g.base().probe_box()
		print("CHOOSE ", box.choose(_tid, 2) if box != null else {})
		print("CONFIRM ", box.confirm(_tid) if box != null else "no box")
	if _f == 30:
		shot("1_probe_failed")
		_unblock()
		print("WALK ", _tid, " ", Support.walk_to(_flow, _tid, GameFlow.Screen.PREBATTLE))
		_pre = _g.overlay()
	if _f == 45:
		print("STEAL ", _pre.steal_try())
	if _f == 55:
		var pick: P07TheftSettlementPick = _pre.steal_pick()
		if pick != null and not pick.tiles().is_empty():
			pick.tiles()[0].pressed.emit()
		_flow.take_all_loot()
		_pre = _g.overlay()
	if _f == 65:
		print("SAVE ", _flow.save())
		_block()
		print("CHAOS ", _pre.chaos_try())
	if _f == 80:
		shot("2_chaos_failed")
		_unblock()
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	return false
