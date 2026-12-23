extends SceneTree
## P06-4 r2 地图上的遗失包裹截图（隔离存档 `user://test_shotp064r2_*`，试验开关在本工具里打开，不改设置文件）：
## 局外先放一包（三件）→ 新局出生 → 1 默认静默 → 2 地图协会调查（大致范围）→ 3 结案（落点标记 + 悬停附近）
## → 站到落点 → 4 确认框 → 5 开启后的本局容器。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p06/parcel_trip_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")
const SafeTests := preload("res://tests/run/test_safe.gd")
const PREFIX := "shotp064r2"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _game: Node
var _flow: GameFlow
var _map: Node
var _run: RunState
var _c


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
	var p := "%s/p06_trip_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_c = NodeScreens._content()
		Support.cleanup(PREFIX)
		_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
		_game.save_path = String(Support.paths(PREFIX)["run"])
		_game.meta_path = String(Support.paths(PREFIX)["meta"])
		_game.settings_path = String(Support.paths(PREFIX)["settings"])
		root.add_child(_game)
		UiText.lang = lang
		_flow = _game.flow
		_flow.settings.p06_entrust = true
		_flow.chapters = [_c.chapter] as Array[ChapterDef]
		_flow.player_baseline = CombatantBaseline.with_hp(10000.0)
		_flow.meta.coach_seen.append(String(_c.chapter.coach_for(&"map")))
		var r := RunResult.new()
		r.outcome = &"defeated"
		r.run_id = "run-10-1"
		var used: Array = []
		for i in 3:
			var d: ItemDef = Protect._small(_c, used)
			used.append(d.id)
			var inst := ItemInstance.create(d)
			r.lost_items.append(inst)
			r.destinations[inst.uid] = {"source": "found", "target": "lost"}
		P06MapParcels.commit(_flow.meta, P06MapParcels.plan(r, _flow.meta, _c.items, _c.chapter.id))
		_run = _flow.begin(_c.chapter, NodeScreens._kit(_c), 1)
		_map = _game.base()
		if _map.rules_open():
			_map.close_rules()
		if _run.phase == RunState.Phase.PICK_SPAWN:
			_map.pick_spawn(_run.map.entry_ids[0])
	if _f == 12:
		var lp = _map.level_pick_panel()
		if lp != null:
			lp.choose(0)
		var co = _map.coach()
		if co != null:
			co.queue_free()
	if _f == 20:
		_map.close_gifts()
		print("NODE ", P06ParcelTrip.node_of(_run), " PHASE ", _run.phase, " CLUE ", _flow.parcel_clue())
		_map._refresh_parcel_clue()
	if _f == 30:
		shot("1_silent")
		_flow.meta.commissions.rep["cartographers"] = Commissions.INQUIRY_REP
		_map._refresh_parcel_clue()
	if _f == 40:
		print("CLUE ", _flow.parcel_clue())
		shot("2_survey")
		_flow.meta.commissions.rep["cartographers"] = Commissions.FINALE_REP
		_map._refresh_parcel_clue()
		_map._on_node_hovered(P06ParcelTrip.node_of(_run))
	if _f == 50:
		print("CLUE ", _flow.parcel_clue(), " TIP ", _map.parcel_tip(P06ParcelTrip.node_of(_run)).replace("\n", " | "))
		shot("3_case")
		_map._on_node_hovered(-1)
		var node := _run.map.get_node(P06ParcelTrip.node_of(_run))
		SafeTests.stand_on(_run, node)
		node.state = MapNode.State.VISITED
		_map.refresh()
		print("ACTIONS ", _map.parcel_actions(), " ASK ", _map.parcel_ask_open())
	if _f == 60:
		shot("4_ask")
		_map.parcel_yes()
	if _f == 75:
		print("SCREEN ", _flow.screen, " BOX ", _run.parcel_box.item_count() if _run.parcel_box != null else -1)
		shot("5_box")
		Support.cleanup(PREFIX)
		quit(0)
	return false
