## 465 探针：马库斯开一局，打开背包窗（含试做的身体棋盘），截全屏。
##     xvfb-run -a godot --rendering-driver opengl3 --script res://tools/probe_body_panel.gd -- <输出.png> [角色 id]
extends CliTool
const CS := preload("res://tests/run/test_character_skills.gd")
var _f := 0
var _out := ""

func run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	var who: StringName = StringName(a[1]) if a.size() > 1 else &"marcus"
	UiTheme.install()
	GameDirector.fades_allowed = false
	var bg := ColorRect.new()
	bg.color = Color("2e2a24")
	bg.size = Vector2(1600, 1000)
	root.add_child(bg)
	var c := CS._content()
	var r := CS._start(c, CS._character(c, who))
	var win := BagWindow.new()
	bg.add_child(win)
	win.setup_bag(r, UiPalette.cjk_font(), func(): pass)

func tick(_d: float) -> bool:
	_f += 1
	if _f == 12:
		root.get_viewport().get_texture().get_image().save_png(_out)
		finish(0)
		return true
	return false
