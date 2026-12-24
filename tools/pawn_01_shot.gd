## PAWN-01 截图：店里的押台（空着、押了两件、赎不起压暗）、撤离框里的提醒。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/pawn_01_shot.gd -- <输出目录> <zh|en>
extends CliTool

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "pawn01_shot"

var _out := "user://pawn_01"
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
		var why := Card.prepare(TestCase.new(), _game, &"scavenger")
		if why != "":
			print("开局：", why)
		UiText.lang = _lang
		return false
	var rs: RunState = _game.flow.run
	var map: Variant = _game.base()
	match _stage:
		2:
			for item in [&"knife", &"whetstone"]:
				rs.board.try_add(ItemInstance.create(rs.items.get_def(item)), true)
			if map._gift_popup != null and is_instance_valid(map._gift_popup):
				map._gift_popup.queue_free()
			map._gift_queue.clear()
			var id: int = rs.map.neighbors(rs.travel.current_id)[0]
			rs.map.get_node(id).type = &"shop"     # 【构造】旁边就是一家店
			rs.events._open_shop(rs.map.get_node(id))
			_game.flow.resume()
		4:
			_quiet()
			_save("empty")
			for v in rs.board.items().duplicate():
				if (v as ItemInstance).def.id in [&"knife", &"whetstone"]:
					_shop().pawn((v as ItemInstance).uid)
		6:
			_quiet()
			_save("pawned")
			rs.wallet.spend(rs.wallet.balance, &"test")
		8:
			_quiet()
			_save("poor")
			_shop().leave()
			_game.flow.resume()
		10:
			_quiet()
			rs.current_node().type = &"extract"     # 【构造】脚下就是撤离点
			rs.current_node().content = {}
			_game.base()._open_confirm(rs.current_node())
		12:
			_quiet()
			_save("extract")
			_game.free()
			S.cleanup(PREFIX)
			finish(0)
			return true
	return false


func _shop() -> Node:
	return root.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.has_method("pawn_view"))[0]


func _quiet() -> void:
	for c in root.find_children("*", "CoachOverlay", true, false):
		c.queue_free()


func _save(name_: String) -> void:
	var path := "%s/%s-%s.png" % [_out, name_, _lang]
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
