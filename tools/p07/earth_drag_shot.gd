extends SceneTree
## P07-1U 截图（隔离存档 `user://p07_1u_shot*`，候选开关在本工具里打开，不改设置文件）：1E 正式路线（种子 38，护板 (1,1)、钢圆盾 (3,1)）
## → 1 地图上开背包 → 2 拿起护板悬在 (1,2)（碰穹顶）：拖动提示旁一行 → 3 转成竖的悬在 (1,1)：没有相邻的出战盾
## → 取消（打印本局是否没动）→ 4 拿起钢圆盾悬在不贴护板的空位 → 取消 → 实打一场、辅助布置（P03 试摆）护板回 (1,1)、接受试用
## → 5 接受后再拿护板悬在 (1,2)：按分担算。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_drag_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const U := preload("res://tests/ui/test_p07_1u_earth_drag_ui.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "p07_1u_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _o := {}
var _panel: Control
var _before := ""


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
	var p := "%s/p07_1u_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p, " HINT ", _panel.drag_layer().drop_hint if _panel != null and is_instance_valid(_panel) else "")


func _hover(c: Vector2i) -> void:
	var at := U.at_cell(_panel, c)
	root.warp_mouse(at)
	_panel.drag_layer().update_preview(at)


func _uid(key: String) -> int:
	return (_o[key] as ItemInstance).uid


## 地图教程（日晷那一套）不挡截图：开着就收
func _no_coach() -> void:
	if _o.is_empty() or not is_instance_valid(_o["g"]):
		return
	var map = (_o["g"] as Node).base()
	if map != null and map.has_method("coach") and map.coach() != null:
		map.coach().free()
		map._coach = null


func _process(_d: float) -> bool:
	_f += 1
	_no_coach()
	if _f == 5:
		_o = U.route(root, PREFIX, lang)
		print("RUN ", _o["run"] != null)
		if _o["run"] == null:
			quit(1)
			return true
		_panel = U.open_bag(_o["g"])
	if _f == 25:
		shot("1_bag")
		_before = U.snapshot(_o["run"])     # 开包后几帧里地图自己的延后动作已走完
		U.grab(_panel, _uid("a"))
		_hover(Vector2i(1, 2))
	if _f == 45:
		shot("2_dome")
		_panel.drag_layer().rotate_dragged()
		_hover(Vector2i(1, 1))
	if _f == 65:
		shot("3_upright")
		_panel.drag_layer().cancel()
		var now := U.snapshot(_o["run"])
		print("SAME_AFTER_CANCEL ", now == _before)
		if now != _before:
			print("BEFORE ", _before, "\nNOW    ", now)
		var run: RunState = _o["run"]
		var spot := U._free_spot(run, _uid("b"), Vector2i(3, 1))
		U.grab(_panel, _uid("b"))
		_hover(spot)
	if _f == 85:
		shot("4_receiver")
		_panel.drag_layer().cancel()
		var run: RunState = _o["run"]
		var g: Node = _o["g"]
		var flow: GameFlow = _o["flow"]
		U.close_bag(g)
		var p2 := R._battle(g, flow, run)
		Support.settle(flow)
		P07EarthTrial.on_battle(run, p2.get("earth", []))
		var lv := LevelModule.of(run)
		R._to_normal_pick(lv)
		var w := P07EarthTrial.offer(run)
		print("ACCEPT ", w != "" and P07EarthTrial.answer(run, w, true) == P07EarthDiscovery.REASON_ACCEPTED)
		var map = g.base()
		if map != null and map.has_method("level_pick_open") and map.level_pick_open():
			map.close_level_pick()
		print("TIDY ", U.tidy(run, _uid("a")), " GRANTS ", U.grants(run, _uid("a"), _uid("b")))
	if _f == 110:
		_panel = U.open_bag(_o["g"])
	if _f == 120:
		U.grab(_panel, _uid("a"))
		_hover(Vector2i(1, 2))
	if _f == 140:
		shot("5_shared")
		_panel.drag_layer().cancel()
		R._free(_o["g"])
		quit(0)
	return false
