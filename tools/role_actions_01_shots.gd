## ROLE-ACTIONS-01 截图：五名角色从正式入口开局，顶栏「角色操作」一格（马库斯这格不占位置）；点开第一颗键再截一张。
##     xvfb-run -a -s "-screen 0 1600x1000x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/role_actions_01_shots.gd -- <输出目录> <zh|en>
extends CliTool

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")

var _out := "user://role_actions_01"
var _lang := "zh"
var _roles: Array = Card.WANT.keys()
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
	if _frames < 3:
		return false
	if _game == null:
		if _roles.is_empty():
			finish(0)
			return true
		var who: StringName = _roles[0]
		S.cleanup("roleact_shot")
		_game = Setup._game(root, "roleact_shot", false)
		UiText.lang = "zh"
		var why := Card.prepare(TestCase.new(), _game, who)
		if why != "":
			print("prepare ", who, " failed: ", why)
		UiText.lang = _lang
		_game.base().refresh()
		_frames = 0
		_stage = 0
		return false
	if _frames < 8:
		return false
	var id: StringName = _roles[0]
	var size := root.get_visible_rect().size
	var tag := "%s-%s-%dx%d" % [id, _lang, int(size.x), int(size.y)]
	var m: Variant = _game.base()
	if _stage == 0:
		_save(tag + "-bar")
		var box: Node = m.hud_part(&"role_actions")
		var texts := Card._texts(box)
		print("ROLE ", tag, " buttons=", texts)
		if texts.is_empty() or id == &"mechanist":
			_stage = 2
		else:
			Card._press(box, texts[0])
			_stage = 1
		_frames = 0
		return false
	if _stage == 1:
		_save(tag + "-open")
		print("ROLE ", tag, " open=", m.confirm_open())
	_game.free()
	_game = null
	S.cleanup("roleact_shot")
	_roles.pop_front()
	_frames = 0
	return false


func _save(name: String) -> void:
	var img := root.get_texture().get_image()
	var path := "%s/%s.png" % [_out, name]
	img.save_png(path)
	print("saved ", path)
