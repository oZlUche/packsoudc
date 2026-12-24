## TAMER-03 截图：六张新牌的选牌页（带着两只宠物 / 没带宠物）、两只新幼崽的说明。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 \
##         --script res://tools/tamer_03_shot.gd -- <输出目录> <zh|en>
extends CliTool

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "tamer03_shot"
const OFFERS := [["guard", "gnaw", "trail"], ["share", "romp", "swap"]]

var _out := "user://tamer_03"
var _lang := "zh"
var _game: Node = null
var _panel: LevelPickPanel = null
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
	if _frames < 40:
		return false
	_frames = 0
	_stage += 1
	if _stage == 1:
		S.cleanup(PREFIX)
		_game = Setup._game(root, PREFIX, false)
		_game.flow.meta.chapter_extractions["free_mode"] = 1
		var why := Card.prepare(TestCase.new(), _game, &"tamer")
		if why != "":
			print("开局：", why)
		_game.flow.meta.coach_seen.append("level_pick")
		UiText.lang = _lang
		return false
	var run_: RunState = _game.flow.run if is_instance_valid(_game) else null
	match _stage:
		2:
			_lay(run_, [&"pet_echo_chick", &"pet_ram_lamb"])
			_offer(run_, OFFERS[0])
		3:
			_save("pick-1")
			_offer(run_, OFFERS[1])
		4:
			_save("pick-2")
			_lay(run_, [])
			_offer(run_, OFFERS[0])
		5:
			_save("pick-no-pet")
			_panel.free()
			_game.free()
			_tips()
		6:
			_save("cubs")
			S.cleanup(PREFIX)
			finish(0)
			return true
	return false


func _lay(run_: RunState, ids: Array) -> void:
	run_.board = GridInventory.new(Vector2i(8, 6), 1, false)
	for id: StringName in ids:
		run_.board.try_add(ItemInstance.create(run_.items.get_def(id)))


func _offer(run_: RunState, keys: Array) -> void:
	var lv := LevelModule.of(run_)
	if lv.pending() <= 0:
		lv.gain(5000.0, &"test")
	if is_instance_valid(_panel):
		_panel.free()
	lv.offer_qual = false
	lv.offer_ids.assign(keys.map(func(k: String) -> String: return "card_tamer_" + k))
	_panel = LevelPickPanel.new(lv)
	root.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _tips() -> void:
	var x := 40.0
	for id: String in ["pet_echo_chick", "pet_rope_ratling"]:
		var def := load("res://data/items/%s.tres" % id) as ItemDef
		var host := HoverTip.new()
		host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(host)
		host.show_item(ItemTooltip.describe_full(ItemInstance.create(def)), Vector2(x, 40), Rect2(), def)
		host.set_process(false)
		x += 520


func _save(name_: String) -> void:
	for c in root.find_children("*", "CoachOverlay", true, false):
		c.free()
	RenderingServer.force_draw()
	var path := "%s/%s-%s.png" % [_out, name_, _lang]
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
