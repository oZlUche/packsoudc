extends SceneTree
## P07-L1-09 A1 截图（隔离存档 `user://test_p07_andreus_feint_run_shot_*`）：正式场景，安德烈乌斯种子 38 出生点 7，候选开关开，出发页点「无信者」。
## 1 六级质变位：先手准备、谈判、讨个价 + 原通用回退 → 点先手准备 → 走到 26（狂战士）战前屏开战 →
## 2 原配（测试控制：生命上限 10000）战斗屏 1.05 秒：战记三句「第 1、2、3 次命中多 3、6、9」+「先手准备用完」；
## 3 只留一把短剑（不抬生命）战斗屏 1.25 秒：「第 1 次命中多 3」+「先手准备中断：受到攻击，失去 11 生命」。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_andreus_feint_run_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const L4 := preload("res://tests/ui/test_p07_faithless_run_flow.gd")
const Flow := preload("res://tests/ui/test_p07_andreus_feint_run_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _map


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
	var p := "%s/p07_prep_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


## 地图教程不挡截图：开着就收
func _no_coach() -> void:
	if _g == null or not is_instance_valid(_g):
		return
	var map = _g.base()
	if map != null and map.has_method("coach") and map.coach() != null:
		map.coach().free()
		map._coach = null


## 开一局走到 6 级位（[param tough] = 抬生命上限）
func _begin(tough: bool) -> void:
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
	if tough:
		Flow._tough(flow.run)
	_map = _g.base()
	L4._to_level(LevelModule.of(flow.run), 6)
	_map.show_level_pick()
	L4._past_normals(_map.level_pick_panel())


## 点先手准备，走到 26 开战（[param lean] = 只留一把短剑）
func _go(lean: bool) -> void:
	var card := _map.level_pick_panel().find_child("Own_01P1", true, false) as Button
	if card != null:
		card.pressed.emit()
	if _map.level_pick_open():
		_map.close_level_pick()
	var run: RunState = _g.flow.run
	if lean:
		var kept := 0
		for it in run.board.items():
			var inst := it as ItemInstance
			if inst != null and inst.def != null and inst.def.tags.has(&"weapon"):
				if kept == 0 and inst.def.id == &"shortsword":
					kept = inst.uid
				else:
					run.board.remove(inst.uid)
	print("WALK ", Support.walk_to(_g.flow, Flow.BERSERKER, GameFlow.Screen.PREBATTLE))
	print("FIGHT ", _g.overlay().start_battle())


func _seek(sec: float) -> void:
	var scr = _g.overlay()
	if scr != null and scr.has_method("view") and scr.view() != null:
		scr.view().seek(sec)
		if scr.view().is_playing():
			scr.view().toggle_play()


func _process(_d: float) -> bool:
	_f += 1
	_no_coach()
	if _f == 5:
		_begin(true)
	elif _f == 25:
		shot("1_slot6")
		_go(false)
	elif _f == 45:
		_seek(1.05)
	elif _f == 60:
		shot("2_three")
		L4._free(_g)
		_g = null
	elif _f == 70:
		_begin(false)
	elif _f == 90:
		_go(true)
	elif _f == 110:
		_seek(1.25)
	elif _f == 125:
		shot("3_cut")
		L4._free(_g)
		return true
	return false
