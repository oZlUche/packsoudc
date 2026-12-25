## 升级选牌窗截图（作者 12-25 大数字式排版）：真的走到地图上开窗。每名角色拍开局摊开的质变牌，再拍几组三选一（字少、字多、神的牌）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 \
##         --script res://tools/card_face_shot.gd -- <输出目录> <zh|en> [角色 id]
extends CliTool

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "card_face_shot"
## 三选一：字少 / 字多 / 神的牌
const TRIOS := [
	["card_tamer_guard", "card_marcus_steady", "card_gardener_light"],
	["card_collector_handbook", "card_marcus_array", "card_gardener_sides"],
	["god_brute_haste", "god_nature_cycle", "god_sun_dawnlight"],
	["card_scavenger_retain", "card_tamer_cage", "card_brutus_last"],
	["card_mechanist_expand_driven", "card_brutus_recover", "card_scavenger_guard"],
]

var _out := "user://card_face"
var _lang := "zh"
var _role := &"astrologer"
var _game: Node = null
var _frames := 0
var _stage := 0


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_lang = args[1]
	if args.size() > 2:
		_role = StringName(args[2])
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
		var why := Card.prepare(TestCase.new(), _game, _role)
		if why != "":
			print("开局：", why)
		_game.flow.meta.coach_seen.append("level_pick")
		UiText.lang = _lang
		return false
	var lv := LevelModule.of(_game.flow.run)
	if _stage == 2:
		lv.qual_done = 0
		_open(lv, [], false)
		return false
	if _stage == 3:
		_save("open-%s" % _role)
	else:
		_save("trio-%d" % (_stage - 3))
	if _stage - 3 >= TRIOS.size():
		S.cleanup(PREFIX)
		finish(0)
		return true
	_open(lv, TRIOS[_stage - 3], false)
	return false


## [param ids] 空 = 按规则发
func _open(lv: LevelModule, ids: Array, qual: bool) -> void:
	var map: Node = _game.base()
	if map.level_pick_open():
		map._drop_level_pick()
	if lv.pending() <= 0 or not ids.is_empty() and lv.level() < 4:
		lv.gain(float(lv.rules().total_for(4)), &"test")
	lv.offer_ids.clear()
	if not ids.is_empty():
		lv.offer_qual = qual
		lv.offer_ids.assign(ids)
	map.show_level_pick()


func _save(name_: String) -> void:
	for c in root.find_children("*", "CoachOverlay", true, false):
		c.free()
	RenderingServer.force_draw()
	var path := "%s/%s-%s.png" % [_out, name_, _lang]
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
