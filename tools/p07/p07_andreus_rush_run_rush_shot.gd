extends SceneTree
## P07-L1-08 A2 截图（隔离存档 `user://test_p07_andreus_rush_run_shot_*`）：正式场景，安德烈乌斯种子 38 出生点 7，候选开关开，出发页点「无信者」。
## 6 级位拿暗记 → 1 12 级质变位：谈判、抢先一步、讨个价 + 原通用回退 → 点抢先一步 → 走 16、15（26 两记；测试控制：生命上限 10000）→
## 右包换上棍棒 → 2 26 战前屏：偷袭键旁「抢先一步」+ 暗记一行 → 3 选武器窗：抢先削 30%、提前 1.5 秒，不抢先削 40%，选棍棒 →
## 抢先偷袭 → 4 战斗屏 0.92 秒：战记开场「抢先一步：棍棒第一次出手从 2.4 秒提前到 0.9 秒」、棍棒已出手。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_andreus_rush_run_rush_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const L4 := preload("res://tests/ui/test_p07_faithless_run_flow.gd")
const Flow := preload("res://tests/ui/test_p07_andreus_rush_run_flow.gd")
const Rush := preload("res://tests/ui/test_p07_andreus_rush_run_rush_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _map
var _club: ItemInstance = null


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
	var p := "%s/p07_rush_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


## 地图教程（日晷那一套）不挡截图：开着就收
func _no_coach() -> void:
	if _g == null or not is_instance_valid(_g):
		return
	var map = _g.base()
	if map != null and map.has_method("coach") and map.coach() != null:
		map.coach().free()
		map._coach = null


func _process(_d: float) -> bool:
	_f += 1
	_no_coach()
	if _f == 5:
		_g = Formal.game(root, Flow.PREFIX + "_shot")
		UiText.lang = lang
		var flow: GameFlow = _g.flow
		flow.settings.earth_trial = true
		var fac := Pantheon.faction()
		if fac != null:
			flow.meta.commissions.arrived[String(fac.id)] = 1
		for id in [&"god_pick", &"level_pick", &"prebattle", &"battle", &"first_battle", &"map", &"search", &"event"]:
			flow.meta.coach_seen.append(String(id))
		flow.new_run()
		print("PICK ", _g.base().choose_god(&""))
		Formal.depart(_g, Flow.SEED)
		flow.pick_spawn(Flow.ENTRY)
		# QA-Faithless-Scout: a real departure picks the spawn on the setup page, so the map never says "Pick a starting
		# point". Here the run left without one and the spawn was set straight on the flow, so that notice was left
		# scrolling over the next shots. Clear it as the map would never have said it
		var map_now = _g.base()
		if map_now != null and map_now.has_method("notice_layer"):
			map_now.notice_layer().clear()
		Rush._tough(flow.run)
		_map = _g.base()
		Support.walk_to(flow, 17)
		_take(6, "01P4")
		L4._to_level(LevelModule.of(flow.run), 12)
		_map.show_level_pick()
		L4._past_normals(_map.level_pick_panel())
	elif _f == 25:
		shot("1_slot12")
		_take(12, "01S1")
		for id in [16, 15]:
			Support.walk_to(_g.flow, id)
		_g.flow.settings.earth_trial = false     # 地图下方的大地试摆提示不挡图
		_club = Rush._club(_g.flow.run)
		print("CLUB ", _club != null, " MARKS ", P07AndreusRushRun.view(_g.flow.run))
		print("WALK ", Support.walk_to(_g.flow, Flow.BERSERKER, GameFlow.Screen.PREBATTLE))
	elif _f == 45:
		shot("2_prebattle")
		var pick: P07AndreusRushRunPick = _g.overlay().open_rush_pick()
		if pick != null and _club != null:
			pick.select(_club.uid)
	elif _f == 65:
		shot("3_pick")
		_g.overlay().rush_pick().confirm()
		print("LAST ", _g.flow.run.andreus_rush.get("last", {}))
	elif _f == 85:
		var scr = _g.overlay()
		if scr != null and scr.has_method("view") and scr.view() != null:
			scr.view().seek(0.92)
			if scr.view().is_playing():
				scr.view().toggle_play()
	elif _f == 100:
		shot("4_battle")
		L4._free(_g)
		return true
	return false


## [param level] 级位点 [param cid]（已经在那一位的选牌窗上就直接点）
func _take(level: int, cid: String) -> void:
	L4._to_level(LevelModule.of(_g.flow.run), level)
	if not _map.level_pick_open():
		_map.show_level_pick()
		L4._past_normals(_map.level_pick_panel())
	var panel: LevelPickPanel = _map.level_pick_panel()
	var card := panel.find_child("Own_" + cid, true, false) as Button if panel != null else null
	if card != null:
		card.pressed.emit()
	if _map.level_pick_open():
		_map.close_level_pick()
