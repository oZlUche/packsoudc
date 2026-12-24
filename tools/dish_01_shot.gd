## DISH-01 截图：正饱着一道地方菜，再吃别的先问一声。悬浮窗用 tools/probe_food_tip.gd。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/dish_01_shot.gd -- <输出目录> <zh|en>
extends CliTool

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "dish01_shot"

var _out := "user://dish_01"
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
			print("开局：", Card.prepare(TestCase.new(), _game, &"marcus"))
		2:
			_game.base().toggle_bag()
		3:
			for c in root.find_children("*", "CoachOverlay", true, false):
				c.queue_free()
			var rs: RunState = _game.flow.run
			FoodModule.of(rs).serve(rs.items.get_def(&"spring_toffee"))
			var food := ItemInstance.create(rs.items.get_def(&"cliff_wing"))
			if not rs.board.try_add(food):
				rs.board.remove((rs.board.items()[0] as ItemInstance).uid)
				rs.board.try_add(food)
			for n in root.find_children("*", "", true, false):
				if n.has_method("eat_food"):
					n.eat_food(food)
					break
		4:
			var path := "%s/swap-%s.png" % [_out, _lang]
			root.get_texture().get_image().save_png(path)
			print("saved ", path)
			_game.free()
			S.cleanup(PREFIX)
			finish(0)
			return true
	return false
