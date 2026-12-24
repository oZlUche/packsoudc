## NIGHT-02 截图：站在搜索点上，提灯右上角亮着记号；点开是「熄灯搜一搜」；吹灭以后的地图；战前写着对手趁黑。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/night_02_shot.gd -- <输出目录> <zh|en>
extends CliTool

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "night02_shot"

var _out := "user://night_02"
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
	for c in root.find_children("*", "CoachOverlay", true, false):
		c.queue_free()
	var path := "%s/%s-%s.png" % [_out, tag, _lang]
	root.get_texture().get_image().save_png(path)
	print("saved ", path)


## 背包那块棋盘（画着提灯的那一块）
func _board() -> InventoryView:
	for v: InventoryView in root.find_children("*", "InventoryView", true, false):
		if v.is_visible_in_tree() and v.inventory == _game.flow.run.board:
			return v
	return null


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames < 20:
		return false
	_frames = 0
	_stage += 1
	match _stage:
		1:
			S.cleanup(PREFIX)
			_game = Setup._game(root, PREFIX, false)
			UiText.lang = _lang
			for ch: ChapterDef in _game.flow.chapters:
				_game.flow.meta.grant_unlock(StringName("main:" + String(ch.id)))
				_game.flow.meta.core_clears.append(ch.id)
			_game.flow.next_night = true
			print("开局：", Card.prepare(TestCase.new(), _game, &"marcus"), " 夜里：", Night.now(_game.flow.run))
		2:
			var rs: RunState = _game.flow.run
			for id in rs.map.node_ids():
				if rs.map.get_node(id).type == &"search":
					rs.travel.start_at(id)
					rs.events.handle(rs.map.get_node(id))
					break
			_game.flow._flush()
			print("能吹灭：", Night.can_snuff(rs), " 屏 ", _game.flow.screen)
		3:
			_shot("search")
			(_game.overlay() if _game.has_method("overlay") else root.find_children("*", "EventScreen", true, false)[0]).toggle_bag()
		4:
			var view := _board()
			var uid := Night.lamp_on(_game.flow.run.board).uid
			root.warp_mouse(view.get_global_transform() * view.bag_mark_rect(uid).get_center())
			print("有记号：", view._bag_mark_uids().has(uid))
			view.bag_mark_pressed.emit(view, uid)
		5:
			_shot("lamp")
			Night.snuff(_game.flow.run)
		6:
			_shot("out")
			var rs: RunState = _game.flow.run
			for id in rs.map.node_ids():
				var n := rs.map.get_node(id)
				if n.type == &"battle" and EnemyKit.has_enemy(n.content):
					rs.events.pending = {}
					rs.events.pause_before_battle = true
					rs.travel.start_at(id)
					rs.events.handle(n)
					break
			_game.flow._flush()
			print("屏 ", _game.flow.screen)
		7:
			_shot("prebattle")
			_game.free()
			S.cleanup(PREFIX)
			finish(0)
			return true
	return false
