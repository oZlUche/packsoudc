## 454：开局屏第三页、难度拨到 [Ⅵ] 和最高档各截一张（看难度纸顶上的词缀）。非 headless：
##     xvfb-run godot --path . --script res://tools/ascension_affix_shot.gd -- <输出目录>
extends SceneTree

const SetupTests := preload("res://tests/ui/test_setup_180.gd")

var _frames := 0
var _game: Node = null
var _out := "user://"
var _shots: Array[int] = [6, 12]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	root.size = Vector2i(1920, 1080)
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 1:
		_game = SetupTests._game(root, "affix454")
	elif _frames == 3:
		var setup = _game.base()
		setup.show_page(2)
	elif _frames > 5 and _frames % 6 == 0:
		if _shots.is_empty():
			quit(0)
			return true
		var setup = _game.base()
		var lv: int = _shots[0]
		while setup.difficulty_index < lv and setup.difficulty_index < setup.flow.available_difficulties().size() - 1:
			setup.step_difficulty(1)
		setup._diff_block.finish()
	elif _frames > 5 and _frames % 6 == 4 and not _shots.is_empty():
		var img := root.get_texture().get_image()
		img.save_png("%s/affix_%d.png" % [_out, _shots[0]])
		_shots.pop_front()
	return false
