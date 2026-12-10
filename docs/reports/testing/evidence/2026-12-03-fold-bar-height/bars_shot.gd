extends SceneTree
## 出征第一屏折叠横条加高前后对比（作者 2026-12-03）。参数 <outdir> <前缀> <one|three>
## one：只有角色横条；three：角色 + 食物 + 信仰都折叠，再展开角色那条
const D383 := preload("res://tests/ui/test_departure_383.gd")
const Support := preload("res://tests/run/flow_support.gd")
const C355 := preload("res://tests/meta/test_canteen_355.gd")
var out := ""
var tag := ""
var mode := ""
var _game: Node
var _f := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	tag = a[1]
	mode = a[2]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1600, 900)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 2:
		_game = D383._game(root)
		var flow: GameFlow = _game.flow
		if mode == "three":
			C355._open(flow)
			flow.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
		flow.new_run()
	if _f == 10:
		_save("1-一条" if mode == "one" else "2-三条折叠")
		if mode == "one":
			_end()
		else:
			var s = _game.base()
			s.open_bar(s.BAR_CHARACTER)
	if _f == 18:
		_save("3-三条展开角色")
		_end()
	return false


func _save(n: String) -> void:
	root.get_texture().get_image().save_png("%s/%s-%s.png" % [out, tag, n])


func _end() -> void:
	Support.cleanup("char")
	quit()
