extends SceneTree
## P07-1N 截图（隔离存档 `user://test_p07_1n_formal_*`，开发试用开关在本工具里打开，不改设置文件）：
## 正式出征（tests/ui/test_p07_altar_preview.gd 的 formal：万神院开大地、蛮神，声望到改信；奉大地出发，升两级，走到最近的休息点进神坛）
## → 1 改信行写「查看改信」→ 2 预览 → 3 状态变了要重看 → 重看、确认 → 4 改完回到神坛屏。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/altar_preview.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const T := preload("res://tests/ui/test_p07_altar_preview.gd")
const Support := preload("res://tests/run/flow_support.gd")
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _r := {}
var _p: P07AltarPreview = null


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
	var p := "%s/p07_1n_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	var screen = _r.get("screen", null)
	if _f == 5:
		UiText.lang = lang
		_r = T.formal(root, 21, lang)
		print("REST ", _r.get("rest", -1), " SCREEN ", _r.get("screen", null) != null)
		if _r.get("screen", null) == null:
			quit(1)
			return true
		T._select(_r["screen"], &"brute")
	if _f == 20:
		shot("1_row")
		T._key(screen).pressed.emit()
		_p = screen.altar_preview()
		print("LINES ", _p.lines() if _p != null else [])
	if _f == 40:
		shot("2_preview")
		LevelModule.of(_r["run"]).gain(1.0, &"tool")
		print("STALE ", _p.confirm() == "", " ", _p.reason)
	if _f == 60:
		shot("3_stale")
		_p.look()
		print("CONFIRM ", _p.confirm())
	if _f == 80:
		shot("4_done")
		T.R_free(_r["g"])
		Support.cleanup(T.PREFIX_FORMAL)
		quit(0)
	return false
