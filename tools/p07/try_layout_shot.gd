extends SceneTree
## P07-1P 截图（隔离存档 `user://p07_1p_shot*`，候选开关在本工具里打开，不改设置文件）：1E 正式路线（种子 38）走到附试用的普通选牌
## → 1 选牌框里的「先试摆」→ 2 借用双盾窗（只有免费试摆）→ 3 借用的盾挪到 (1,2)、打开「试用：分担守护」
## → 4 退出键关窗，回到同一批牌（本局没动；打印快照是否一致）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/try_layout_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const T := preload("res://tests/ui/test_p07_1p_try_layout.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "p07_1p_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _o := {}
var _box: EarthTrialBox
var _w: P07EarthDemoWindow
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
	var p := "%s/p07_1p_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _at(c: Vector2i) -> Vector2:
	return _w.grid.global_position + (Vector2(c) + Vector2(0.5, 0.5)) * _w.grid.cell_px


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_o = T.to_offer(root, PREFIX, lang)
		_box = _o["box"]
		print("BOX ", _box != null)
		if _box == null:
			quit(1)
			return true
	if _f == 25:
		shot("1_offer")
		_before = T.snapshot(_o["run"])     # 按键前这一刻（选牌框开出来后的几帧里地图自己的延后动作已走完）
		_box.try_key.pressed.emit()
		_w = _box.try_window
		print("WINDOW ", _w != null)
	if _f == 45:
		shot("2_window")
		var bd := _w.current()
		var a := P07EarthDemo.guard_uid(bd)
		_w._begin(a, Vector2i.ZERO, [] as Array[int])
		_w._hover(_at(Vector2i(1, 2)))
		_w._drop(_at(Vector2i(1, 2)))
		_w.rule_key.pressed.emit()
	if _f == 65:
		shot("3_moved")
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		_w._handle(ev)
	if _f == 85:
		shot("4_back")
		var now := T.snapshot(_o["run"])
		if now != _before:
			print("BEFORE ", _before, "\nNOW    ", now)
		print("SAME ", now == _before, " BOX ", _o["map"].earth_trial_box() == _box)
		R._free(_o["g"])
		Support.cleanup(PREFIX)
		quit(0)
	return false
