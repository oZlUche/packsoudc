## NIGHT-EVENT-01 截图：六则事件的那一屏，和摆桶接雨（空着、摆了三只、全接住）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/night_event_01_shot.gd -- <输出目录> <zh|en>
extends CliTool

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "night_event_shot"

var _out := "user://night_event_01"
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


## 在脚下弹出这一则
func _meet(event: StringName) -> void:
	var rs: RunState = _game.flow.run
	var node := rs.current_node()
	rs.events.pending = {}
	node.content.erase("rewards")
	node.content["event"] = String(event)
	rs.events.set_pending(node, rs.events.def_by_id(event), &"event")
	_game.flow._flush()


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames < 20:
		return false
	_frames = 0
	_stage += 1
	var events := SkyEvents.ALL
	if _stage == 1:
		S.cleanup(PREFIX)
		_game = Setup._game(root, PREFIX, false)
		UiText.lang = _lang
		for ch: ChapterDef in _game.flow.chapters:
			_game.flow.meta.grant_unlock(StringName("main:" + String(ch.id)))
		_game.flow.next_night = true
		print("开局：", Card.prepare(TestCase.new(), _game, &"marcus"))
		_game.flow.run.travel.start_at(_game.flow.run.map.entry_ids[0])
	elif _stage <= 1 + events.size() * 2:
		var i := _stage - 2
		@warning_ignore("integer_division")
		var event := events[i / 2]
		if i % 2 == 0:
			_game.flow._go(GameFlow.Screen.MAP)
			_meet(event)
		else:
			_shot(String(event))
	else:
		match _stage - 1 - events.size() * 2:
			1:
				_game.flow._go(GameFlow.Screen.MAP)
				_meet(SkyEvents.RAIN)
				_game.flow.choose_event(0)
			2:
				_shot("buckets")
				_fill(3)
			3:
				_shot("buckets-some")
				_fill(4)
			4:
				_shot("buckets-all")
				_game.free()
				S.cleanup(PREFIX)
				finish(0)
				return true
	return false


## 照备好的摆法摆 [param n] 只
func _fill(n: int) -> void:
	var screen: BucketsScreen = root.find_children("*", "BucketsScreen", true, false)[0]
	var want := RainBuckets.solved(screen.node).items()
	for i in n:
		if screen.rack.item_count() > RainBuckets.BUCKETS - i - 1:
			var one: ItemInstance = screen.rack.items()[0]
			screen.rack.remove(one.uid)
			screen.ground.place(one, (want[i] as ItemInstance).origin, (want[i] as ItemInstance).rotation)
