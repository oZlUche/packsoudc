## WEATHER-01 截图：出发页名牌上的天候小图标和说明，以及起雾的地图。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/weather_01_shot.gd -- <输出目录> <zh|en>
extends CliTool

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "weather01_shot"
const SKY := {"free_mode": "fog", "clockwork_hourglass": "rain", "thunder_ridge": "herds", "sunken_mine": "fair", "frozen_ford": ""}

var _out := "user://weather_01"
var _lang := "zh"
var _game: Node = null
var _frames := 0
var _stage := 0


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_lang = args[1]
	DirAccess.make_dir_recursive_absolute(_out)


func _shot(tag: String) -> void:
	var path := "%s/%s-%s.png" % [_out, tag, _lang]
	root.get_texture().get_image().save_png(path)
	print("saved ", path)


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames < 14:
		return false
	_frames = 0
	_stage += 1
	match _stage:
		1:
			S.cleanup(PREFIX)
			UiText.lang = _lang
			_game = Setup._game(root, PREFIX, false)
			_game.flow.settings.language = _lang
			UiText.lang = _lang
			_game.flow.meta.weather = SKY.duplicate()
			_game.flow.meta.pace = {}     # 老存档：天候早就露面了
			for id in SKY:
				_game.flow.meta.grant_unlock(StringName("main:" + String(id)))
			_game.flow.show_meta()
			_game.flow.new_run()
		2:
			var screen: Variant = _game.base()
			screen.show_page(screen.PAGE_MAP)
		3:
			for c in root.find_children("*", "CoachOverlay", true, false):
				c.queue_free()
			var mark := root.find_children("WeatherMark", "", true, false)
			print("marks ", mark.size())
			if not mark.is_empty():
				mark[0].asked.emit()
		4:
			_shot("setup")
			_game.free()
			S.cleanup(PREFIX)
			_game = Setup._game(root, PREFIX, false)
			_game.flow.settings.language = _lang
			UiText.lang = _lang
			_game.flow.next_weather = Weather.FOG
			print("开局：", Card.prepare(TestCase.new(), _game, &"marcus"))
		5:
			for c in root.find_children("*", "CoachOverlay", true, false):
				c.queue_free()
			_game.base()._view.fit()
		6:
			_shot("fog")
			_game.free()
			S.cleanup(PREFIX)
			finish(0)
			return true
	return false
