extends SceneTree
## P07-1E 截图（隔离存档 `user://test_p07_1e_shot_*`，候选开关在本工具里打开，不改设置文件）：正式背包路线（种子 38，铆接护板横放 (1,1)、钢圆盾 (3,1)）
## → 普通传递一场 → 1 普通选牌下面附的试用 → 接受、选牌 → 再打一场 → 2 战后反馈（护板 +0、钢圆盾 +2，首次一行）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_trial_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const PREFIX := "p07_1e_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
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
	var p := "%s/p07_1e_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		UiText.lang = lang
		_flow = _g.flow
		_flow.settings.earth_trial = true
		Formal.open_temple(_flow, TempLayers.EARTH)
		_run = Formal.depart(_g, int(Route.ROUTE["seed"]), &"", -1, TempLayers.EARTH)
		_map = _g.base()
		_flow.pick_spawn(int(Route.ROUTE["entry"]))
		_flow.step_to(int(Route.ROUTE["source_node"]))
		var a: ItemInstance = Route._search_for(_flow, _run, String(Route.ROUTE["source"]))["item"]
		print("A ", (String(a.def.id) if a != null else "none"), " placed ", Route._place(_run, a.uid, Route.ROUTE["source_at"], [Vector2i(1, 1), Vector2i(2, 1)]))
		Support.walk_to(_flow, int(Route.ROUTE["receiver_node"]), GameFlow.Screen.EVENT)
		var b: ItemInstance = Route._search_for(_flow, _run, String(Route.ROUTE["receiver"]))["item"]
		var at: Vector2i = Route.ROUTE["receiver_at"]
		print("B ", (String(b.def.id) if b != null else "none"), " placed ", Route._place(_run, b.uid, at, [at, at + Vector2i(1, 0), at + Vector2i(0, 1), at + Vector2i(1, 1)]))
		print("EARTH ", Route._battle(_g, _flow, _run).get("earth", []).size())
		Support.settle(_flow)
		Route._to_normal_pick(LevelModule.of(_run))
		if not _flow.meta.coach_seen.has("level_pick"):
			_flow.meta.coach_seen.append("level_pick")     # 第一次升级的讲解另有截图，这里不叠
		_map.refresh()
		_map.show_level_pick()
		print("BOX ", _map.earth_trial_box() != null)
	if _f == 25:
		shot("1_offer")
		var box = _map.earth_trial_box()
		if box != null:
			box.answer(true)
		_map.level_pick_panel().choose(0)
		_map.close_level_pick()
		var p := Route._battle(_g, _flow, _run)
		print("FOUND ", p.get("earth_found", false))
	if _f == 45:
		shot("2_facts")
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	return false
