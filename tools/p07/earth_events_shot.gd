extends SceneTree
## P07-1D 战后关键反馈截图（隔离存档 `user://test_shotp071d_*`，大地试用开关在本工具里打开，不改设置文件）：
## 正式开局奉大地 → 7×7 草稿上甲（挂大地守护）在支柱 (1,1)、乙在 (3,1)（两面钢圆盾）→ 打一场真实战斗 → 跳到结尾截战斗屏。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_events_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "shotp071d"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _screen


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
	var p := "%s/p07_1d_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		UiText.lang = lang
		_flow = _g.flow
		_flow.settings.earth_trial = true
		_flow.settings.damage_meter_open = false
		Formal.open_temple(_flow, TempLayers.EARTH)
		var run := Formal.depart(_g, 38, &"", -1, TempLayers.EARTH)
		if run.phase == RunState.Phase.PICK_SPAWN:
			_flow.pick_spawn(run.map.entry_ids[0])
		var board := GridInventory.new(Vector2i(7, 7), RunState.BOARD_ID, false)
		var a := ItemInstance.create(run.items.get_def(&"steel_round_shield"))
		var b := ItemInstance.create(run.items.get_def(&"steel_round_shield"))
		board.place(a, Vector2i(1, 1))
		board.place(b, Vector2i(3, 1))
		a.state[TempLayers.MARK_KEY] = {"kind": String(TempLayers.EARTH_GUARD), "faith": "earth"}
		run.board = board
		var node: MapNode = null
		for id in run.map.node_ids():
			var n := run.map.get_node(id)
			if node == null and n.type == &"battle" and EnemyKit.has_enemy(n.content):
				node = n
		Support.settle(_flow)
		run.events.fight_content(node, &"battle", node.content)
		_flow._flush()
	if _f == 15:
		_screen = _g.overlay()
		if _screen != null and _screen.view() != null:
			_screen.view().skip_to_end()
	if _f == 30:
		var rows: Array = _screen.view().facts_box().find_children("EarthFact", "Label", true, false).map(func(l: Label) -> String: return l.text) if _screen != null else []
		print("EARTH ", rows, " LEDGER ", _flow.run.earth_events.size())
		shot("battle_end")
		Support.cleanup(PREFIX)
		quit(0)
	return false
