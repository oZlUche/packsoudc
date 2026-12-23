extends SceneTree
## P07-L1-02 截图（隔离存档 `user://p07_l1_02_shot*`，候选开关在本工具里打开，不改设置文件）：1E 正式路线（种子 38，护板 (1,1)、钢圆盾 (3,1)）
## → 1 地图背包拿起护板悬在 (1,2)（碰穹顶）：拖动提示一行末尾补有效格挡 → 取消、关包、实打一场
## → 2 战后事实：大地守护那一行点开【明细】（格挡层变化、本场实际挡下 / 未触发）→ 结算、到普通选牌
## → 3 试用提议：当前有效格挡 → 采用后，点开【为什么】→ 4「先试摆」借用双盾窗：两面钢圆盾贴着放、说明栏拉到底（原规则 → 试用）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_earth_block_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const U := preload("res://tests/ui/test_p07_1u_earth_drag_ui.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "p07_l1_02_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _o := {}
var _panel: Control
var _box: EarthTrialBox = null
var _try: P07EarthDemoWindow = null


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
	var p := "%s/p07_l1_02_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _uid(key: String) -> int:
	return (_o[key] as ItemInstance).uid


## 地图教程不挡截图：开着就收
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
		U.grab(_panel, _uid("a"))
		var at := U.at_cell(_panel, Vector2i(1, 2))
		root.warp_mouse(at)
		_panel.drag_layer().update_preview(at)
	if _f == 45:
		shot("1_drag")
		print("HINT ", _panel.drag_layer().drop_hint)
		_panel.drag_layer().cancel()
		U.close_bag(_o["g"])
		var p := R._battle(_o["g"], _o["flow"], _o["run"])
		print("EARTH ", (p.get("earth", []) as Array).size())
	if _f == 60:
		var screen = (_o["g"] as Node).overlay()
		var box: BattleFactsBox = screen.view().facts_box() if screen != null and screen.view() != null else null
		var key := box.find_child("BlockDetailKey", true, false) as Button if box != null else null
		print("DETAIL_KEY ", key != null)
		if key != null:
			key.pressed.emit()
	if _f == 75:
		shot("2_after_battle")
		var flow: GameFlow = _o["flow"]
		Support.settle(flow)
		R._to_normal_pick(LevelModule.of(_o["run"]))
		if not flow.meta.coach_seen.has("level_pick"):
			flow.meta.coach_seen.append("level_pick")
		var map = (_o["g"] as Node).base()
		map.show_level_pick()
		_box = map.earth_trial_box()
		print("BOX ", _box != null)
	if _f == 85 and _box != null:
		var key := _box.find_child("TrialWhyKey", true, false) as Button
		if key != null:
			key.pressed.emit()
	if _f == 100:
		shot("3_invite")
		if _box != null:
			_try = _box.open_try()
	if _f == 110 and _try != null:
		var trial = _try.current()
		var a := P07EarthDemo.guard_uid(trial)
		var b := P07EarthDemo.other_uid(trial)
		print("MOVE ", trial.move(a, Vector2i(1, 1), 0), " ", trial.move(b, Vector2i(3, 1), 0))
		_try._refresh()
	if _f == 118 and _try != null:
		for sc in _try.find_children("*", "ScrollContainer", true, false):     # 说明栏拉到「有效格挡」那几行
			(sc as ScrollContainer).scroll_vertical = 100000
	if _f == 125:
		shot("4_try")
		R._free(_o["g"])
		quit(0)
	return false
