extends SceneTree
## P07-L1-07 A1 截图（隔离存档 `user://test_p07_andreus_scout_run_shot_*`）：正式场景，安德烈乌斯种子 38，候选开关开，出发页点「无信者」。
## 1 6 级质变位：原通用回退 + 谈判、藏身、讨个价 → 点藏身 → 走到最近的战斗点（测试控制：生命上限 10000）→
## 2 战前屏起手：自己那列底下写「没有哪只包留着 2×2」→ 丢绷带、小刀横放 → 3 写「开战时这样摆就生效」→
## 3b 聚焦那一行：棋盘上角标出那一块 → 3c 小刀也拿走：仍只标一块，多一行「任一块即可」（QA-Faithless-Scout）→
## 开战 → 4 战斗屏停在 1.5 秒、战记展开：开场那句、抵消那句。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_andreus_scout_run_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const L4 := preload("res://tests/ui/test_p07_faithless_run_flow.gd")
const Flow := preload("res://tests/ui/test_p07_andreus_scout_run_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _map
var _knife: ItemInstance = null
var _knife_at := Vector2i.ZERO
var _knife_rot := 0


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
	var p := "%s/p07_hide_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, Flow.PREFIX + "_shot")
		UiText.lang = lang
		var flow: GameFlow = _g.flow
		flow.settings.earth_trial = true
		var fac := Pantheon.faction()
		if fac != null:
			flow.meta.commissions.arrived[String(fac.id)] = 1
		for id in [&"god_pick", &"level_pick", &"prebattle", &"battle", &"first_battle"]:
			flow.meta.coach_seen.append(String(id))
		flow.new_run()
		print("PICK ", _g.base().choose_god(&""))
		Formal.depart(_g, Flow.SEED)
		flow.pick_spawn(Flow.ENTRY)
		_map = _g.base()
		# QA-Faithless-Scout: a real departure picks the spawn on the setup page, so the map never says "Pick a starting
		# point". Here the run left without one and the spawn was set straight on the flow, so that notice was left
		# scrolling over the next shots (level pick, pre-battle). Clear it as the map would never have said it
		if _map != null and _map.has_method("notice_layer"):
			_map.notice_layer().clear()
		L4._to_level(LevelModule.of(flow.run), 6)
		_map.show_level_pick()
		L4._past_normals(_map.level_pick_panel())
	elif _f == 25:
		shot("1_slot6")
		var card := _map.level_pick_panel().find_child("Own_01P3", true, false) as Button
		if card != null:
			card.pressed.emit()
		if _map.level_pick_open():
			_map.close_level_pick()
		var run: RunState = _g.flow.run
		var tough := run.player_baseline.duplicate() as CombatantBaseline
		tough.base_stats = tough.base_stats.duplicate()
		tough.base_stats["max_hp"] = 10000.0
		run.player_baseline = tough
		print("WALK ", Support.walk_to(_g.flow, Flow._node(run), GameFlow.Screen.PREBATTLE))
	elif _f == 45:
		shot("2_prebattle_none")
		var t := TestCase.new()
		Flow._clear_block(t, _g.flow.run, "shot")
	elif _f == 60:
		shot("3_prebattle_ready")
		var note: P07AndreusScoutRunNote = _g.overlay().hide_note()
		if note != null:
			note.grab_focus()     # QA-Faithless-Scout: focused, the line marks the 2x2 the fight would use
			print("MARKED ", note.marked())
	elif _f == 70:
		shot("3b_prebattle_marks")
		var pre = _g.overlay()
		var note: P07AndreusScoutRunNote = pre.hide_note()
		_knife = Flow._at(_g.flow.run, Flow.KNIFE_AT)
		if _knife != null:
			_knife_at = _knife.origin
			_knife_rot = _knife.rotation
			_g.flow.run.board.remove(_knife.uid)     # two blocks now: still one mark, plus the "any one will do" line
			print("MARKED MANY ", note.marked() if note != null else {}, " ", note.many.visible if note != null else false)
	elif _f == 78:
		shot("3c_prebattle_many")
		var note: P07AndreusScoutRunNote = _g.overlay().hide_note()
		if note != null:
			note.release_focus()
		if _knife != null:
			print("KNIFE BACK ", _g.flow.run.board.place(_knife, _knife_at, _knife_rot))     # the fight as in shot 3
		_g.overlay().start_battle()
	elif _f == 98:
		var scr = _g.overlay()
		if scr != null and scr.has_method("view") and scr.view() != null:
			scr.view().seek(1.5)
			if scr.view().is_playing():
				scr.view().toggle_play()
			scr.view().set_log_open(true)
	elif _f == 118:
		shot("4_battle_log")
		L4._free(_g)
		return true
	return false
