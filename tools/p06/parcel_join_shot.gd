extends SceneTree
## P06-4 接 4B 的提示截图（隔离存档 `user://test_shotp064j_*`，试验开关在本工具里打开，不改设置文件）：
## 局外先放一包 → 新局出生 → 站到落点、普通搜索开着又收起 → 1 点当前点：「开启遗失包裹」+「继续搜索」
## → 2 确认框开着时局外那一包被换掉、按「开启」→「包裹状态已变化，请重新查看。」
## → 换回原包、再弹确认框时包里两条成了同一个键（待核）→ 3「正在核对包裹，暂时无法开启。」
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p06/parcel_join_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")
const SafeTests := preload("res://tests/run/test_safe.gd")
const PREFIX := "shotp064j"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _game: Node
var _flow: GameFlow
var _map: Node
var _run: RunState
var _c
var _event := ""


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
	var p := "%s/p06_join_%s_%s_%s.png" % [out, lang, tier, n]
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
		var at := P06ParcelTrip.node_of(_run)
		var from := -1
		for n in _run.map.neighbors(at):
			if _run.map.get_node(n).type != &"battle" and _run.map.get_node(n).type != &"elite":
				from = n
		SafeTests.stand_on(_run, _run.map.get_node(from))
		_run.map.get_node(from).state = MapNode.State.VISITED
		print("STEP ", _flow.step_to(at), " SCREEN ", _flow.screen)     # 从隔壁走到落点：普通搜索开着
		var g := 0
		while _flow.screen == GameFlow.Screen.EVENT and g < 4:
			g += 1
			var ev = _run.events.pending_event()
			print("EVENT ", ev.id if ev != null else "none")
			if ev != null:
				_flow.choose_event(0)
			else:
				_flow.resume()
		print("NOW ", _flow.screen)
		_flow.hide_overlay()
		_map.refresh()
		print("SEARCH ", _run.events.current_search != null, " ACTIONS ", _map.parcel_actions(), " MENU ", _map.parcel_actions_open())
	if _f == 30:
		shot("1_actions")
		_map.cancel_extract()
		_map.open_parcel_ask()
		_event = String(_flow.meta.map_parcels[String(_c.chapter.id)]["event"])
		_flow.meta.map_parcels[String(_c.chapter.id)]["event"] = "run-newer"     # 确认框开着时这张图换成了新的一包
		_map.parcel_yes()
	if _f == 40:
		print("STALE ", _flow.last_parcel_decision)
		shot("2_stale")
		var p: Dictionary = _flow.meta.map_parcels[String(_c.chapter.id)]
		p["event"] = _event
		_map.open_parcel_ask()
		p["items"][1]["key"] = p["items"][0]["key"]     # 确认框开着时包里两条成了同一个键：待核
		_map.parcel_yes()
	if _f == 50:
		print("HOLD ", _flow.last_parcel_decision.get("reason"), " BOX ", _run.parcel_box != null)
		shot("3_checking")
		Support.cleanup(PREFIX)
		quit(0)
	return false
