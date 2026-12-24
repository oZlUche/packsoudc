## COMM-02 截图：站在林海休息点上、带着口粮和委托时，地图底下那颗键。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/comm_02_shot.gd -- <输出目录> <zh|en>
extends CliTool

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "comm02_shot"

var _out := "user://comm_02"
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
	if _frames < 12:
		return false
	_frames = 0
	_stage += 1
	if _stage == 1:
		S.cleanup(PREFIX)
		_game = Setup._game(root, PREFIX, false)
		var why := Card.prepare(TestCase.new(), _game, &"marcus")
		if why != "":
			print("开局：", why)
		UiText.lang = _lang
		return false
	var rs: RunState = _game.flow.run
	var map: Variant = _game.base()
	match _stage:
		2:
			CommissionModule.of(rs).tracked = [{"id": "greylamp_still_there", "stage": 0, "pick": "", "done": 0}] as Array[Dictionary]     # 【构造】带着这张委托
			rs.map.get_node(rs.travel.current_id).type = &"rest"     # 【构造】脚下是休息点
			rs.storage.insert(ItemInstance.create(rs.items.get_def(&"ration")), -1)
			map._init_leave()
			map.refresh()
			for c in root.find_children("*", "CoachOverlay", true, false):
				c.queue_free()
		4:
			var path := "%s/leave-%s.png" % [_out, _lang]
			root.get_texture().get_image().save_png(path)
			print("saved ", path)
			_game.free()
			S.cleanup(PREFIX)
			finish(0)
			return true
	return false
