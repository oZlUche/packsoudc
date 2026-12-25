## 改星、观星、三解、换命在地图上选点，和取货窗的小地图：各截一张。
##     xvfb-run -a -s "-screen 0 1600x1000x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/map_pick_shot.gd -- <输出目录>
extends CliTool

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const WAIT := 40     # 镜头和星光走完

var _out := "user://map_pick"
var _game: Node = null
var _frames := 0
var _step := 0


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)


func _start(who: StringName) -> void:
	S.cleanup("map_pick_shot")
	_game = Setup._game(root, "map_pick_shot", false)
	var why := Card.prepare(TestCase.new(), _game, who)
	if why != "":
		print("prepare failed: ", why)


func _pad(code: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = code
		e.pressed = down
		Input.parse_input_event(e)


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames < WAIT:
		return false
	_frames = 0
	var m: Variant = _game.base() if _game != null else null
	if m != null and m.coach() != null:
		m.coach().dismiss()
		_frames = WAIT - 2
		return false
	var taken: Dictionary = LevelModule.of(_game.flow.run).taken if m != null else {}
	if _step in [5, 6, 10, 13, 14] and not (m._confirm is MapPick):
		print("failed: no pick at step ", _step)
		finish(1)
		return true
	match _step:
		0:
			_start(&"astrologer")
		1:
			_save("0-before")
			m._role_menu()
		2:
			_save("1-star")
			_pad(JOY_BUTTON_DPAD_RIGHT)
		3:
			print("pad hover ", m._view.hovered(), " lit ", m._confirm.lit)
			_pad(JOY_BUTTON_DPAD_LEFT)
		4:
			print("pad hover ", m._view.hovered())
			_pad(JOY_BUTTON_A)
		5:
			print("pad A chosen ", m._confirm.chosen)
			_save("2-star-chosen-pad")
			_pad(JOY_BUTTON_B)
		6:
			print("pad B chosen ", m._confirm.chosen, " open ", m.confirm_open())
			_pad(JOY_BUTTON_B)
		7:
			print("pad B again open ", m.confirm_open())
			taken["card_astrologer_oracle"] = 1
			m._role_menu()
		8:
			_save("3-oracle")
			m._confirm._gui_input(_drag(true))
			m._view.pan += Vector2(900, 0)
			m._confirm._gui_input(_drag(false))
		9:
			_save("4-offscreen")
			m.cancel_extract()
			m._view.focus(m._view.current_id)
			taken["card_astrologer_triad"] = 1
			m._role_menu()
		10:
			_save("5-oracle-triad")
			var id: int = m._confirm.lit[0]
			m._confirm.press(id)
			m._confirm.press(id)
		11:
			_save("6-triad")
			for b in m._confirm.find_children("*", "Button", true, false):
				if b.get_meta("pick", -1) == 0:
					b.pressed.emit()
					break
			_frames = WAIT - 4
		12:
			_save("7-burst")
			taken["card_astrologer_swap"] = 1
			m._swap_menu()
		13:
			_save("8-swap-first")
			m._confirm.press(m._confirm.lit[0])
		14:
			_save("9-swap-second")
			m._confirm.press(m._confirm.lit[-1])
		15:
			_save("10-swap-confirm")
			_game.free()
			_start(&"brutus")
		16:
			m._haul_menu()
		17:
			_save("11-haul")
			_game.free()
			_game = null
			S.cleanup("map_pick_shot")
			finish(0)
			return true
	_step += 1
	return false


func _drag(down: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_MIDDLE
	e.pressed = down
	return e


func _save(name: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("saved ", name)
