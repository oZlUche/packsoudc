extends SceneTree
## 430：结算屏第二页（置入仓库）按钮行截图。参数 <outdir>（同 228 的测试搭法：撤离结算，翻到第二页）
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Steps177 := preload("res://tests/ui/test_result_steps_177.gd")
var out := ""
var _f := 0
var _screen: Control


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameDirector.fades_allowed = false


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		var c = NodeScreens._content()
		var f := Support.flow(c, "shot430", 10000.0)
		var r := Steps177._extracted_result(Steps177._defs(c)[0])
		f.last_absorbed = {"lit": 0}
		_screen = load("res://ui/game/result_screen.gd").new()
		_screen.flow = f
		_screen.font = UiPalette.cjk_font()
		_screen.screen = GameFlow.Screen.RESULT
		_screen.size = Vector2(1600, 1000)
		root.add_child(_screen)
		_screen.open({"result": r})
		_screen.ledger().reveal_all()
		_screen.to_step(2)
	if _f == 40:
		root.get_texture().get_image().save_png("%s/ts430_05_result_page2.png" % out)
		Support.cleanup("shot430")
		quit(0)
		return true
	return false
