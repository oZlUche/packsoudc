extends SceneTree
## P07-1F 截图（隔离存档 `user://test_p07_1f_shot_*`，候选开关在本工具里打开，不改设置文件）：
## 账号已记「分担防护」（工具直接写入，实战发现见 tests/ui/test_p07_1f_memory_flow.gd）→ 1 万神院页「已发现」一行（默认不加入）
## → 点开关 → 2 开着 → 奉大地出发（1E 路线种子 38，护板 (1,1)、钢圆盾 (3,1)）→ 3 普通选牌下面的「选用」。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_memory_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const PREFIX := "p07_1f_shot"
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
	var p := "%s/p07_1f_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _pantheon() -> Node:
	return _g.base()._pantheon if _g.base() != null and "_pantheon" in _g.base() else null


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		UiText.lang = lang
		_flow = _g.flow
		_flow.settings.earth_trial = true
		Formal.open_temple(_flow, TempLayers.EARTH)
		_flow.meta.earth_share = {"discovered": true, "prefer": false}
		_flow.show_meta()
		_g.base().show_tab("pantheon")
		print("ROW ", _pantheon() != null and _pantheon().memory_open())
	if _f == 25:
		shot("1_pantheon")
		var chip = _pantheon().find_child("Join", true, false) if _pantheon() != null else null
		if chip != null:
			chip.pressed.emit()
		print("PREFER ", _flow.meta.earth_share)
	if _f == 40:
		shot("2_pantheon_on")
		_run = Formal.depart(_g, int(Route.ROUTE["seed"]), &"", -1, TempLayers.EARTH)
		_map = _g.base()
		_flow.pick_spawn(int(Route.ROUTE["entry"]))
		_flow.step_to(int(Route.ROUTE["source_node"]))
		var a: ItemInstance = Route._search_for(_flow, _run, String(Route.ROUTE["source"]))["item"]
		if a != null:
			Route._place(_run, a.uid, Route.ROUTE["source_at"], [Vector2i(1, 1), Vector2i(2, 1)])
		Support.walk_to(_flow, int(Route.ROUTE["receiver_node"]), GameFlow.Screen.EVENT)
		var b: ItemInstance = Route._search_for(_flow, _run, String(Route.ROUTE["receiver"]))["item"]
		var at: Vector2i = Route.ROUTE["receiver_at"]
		if b != null:
			Route._place(_run, b.uid, at, [at, at + Vector2i(1, 0), at + Vector2i(0, 1), at + Vector2i(1, 1)])
		Route._to_normal_pick(LevelModule.of(_run))
		if not _flow.meta.coach_seen.has("level_pick"):
			_flow.meta.coach_seen.append("level_pick")
		_map.refresh()
		_map.show_level_pick()
		print("BOX ", _map.earth_trial_box() != null)
	if _f == 60:
		shot("3_again")
		Route._free(_g)
		Support.cleanup(PREFIX)
		quit(0)
	return false
