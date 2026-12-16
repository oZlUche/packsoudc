extends SceneTree
## P07-1S 截图（隔离存档 `user://p07_1s_shot*`，候选开关在本工具里打开，不改设置文件）：沿 tests/ui/test_p07_1s_earth_run.gd 的连续路线
## （种子 38，开局用背包试摆、借盾试摆后接受、首次发现）走到休息点神坛 → 1 「查看改信」预览（写本趟分担停止、发现与偏好保留）
## → 2 确认改奉蛮神后的补选（不附试用、不给试摆）→ 3 撤离、开偏好、再奉大地的普通选牌（只给「选用」提议，旁边能借盾试摆）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_run_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const T := preload("res://tests/ui/test_p07_1s_earth_run.gd")
const A := preload("res://tests/ui/test_p07_altar_preview.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "p07_1s_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _o := {}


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
	var p := "%s/p07_1s_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_o = T.to_altar(root, PREFIX, lang)
		print("STOP [", _o["stop"], "]")
		if _o["stop"] != "":
			quit(1)
			return true
		var screen = _o["screen"]
		A._select(screen, &"brute")
		A._key(screen).pressed.emit()
	if _f == 25:
		shot("1_preview")
		var screen = _o["screen"]
		var p: P07AltarPreview = screen.altar_preview()
		print("CONFIRM [", p.confirm() if p != null else "none", "]")
		screen.queue_free()
		var map = _o["map"]
		if map.level_pick_open():
			map.close_level_pick()
		map.show_level_pick()
		print("REPICK box ", map.earth_trial_box() != null, " entry ", map.level_pick_panel()._layout_row.visible if map.level_pick_panel() != null else false)
	if _f == 45:
		shot("2_repick")
		var flow: GameFlow = _o["flow"]
		var map = _o["map"]
		if map.level_pick_open():
			map.close_level_pick()
		_o["run"].force_extract()
		flow.resume()
		flow.earth_memory_prefer(true)
		var r2 := Formal.depart(_o["g"], 52, &"", -1, TempLayers.EARTH)
		R._to_normal_pick(LevelModule.of(r2))
		var map2 = _o["g"].base()
		map2.show_level_pick()
		print("AGAIN box ", map2.earth_trial_box() != null, " active ", P07EarthTrial.active(r2))
	if _f == 65:
		shot("3_again")
		R._free(_o["g"])
		Support.cleanup(PREFIX)
		quit(0)
	return false
