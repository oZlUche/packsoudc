## MERCHANT-02 截图：行商从正式入口开局，拿【挑终点】【两头跑】【拆包】，地图左下角的小账：没挑终点 / 挑完两单。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/merchant_02_shot.gd -- <输出目录> <zh|en>
extends CliTool

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "merchant02_shot"

var _out := "user://merchant_02"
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
	if _frames < 10:
		return false
	_frames = 0
	_stage += 1
	if _stage == 1:
		S.cleanup(PREFIX)
		_game = Setup._game(root, PREFIX, false)
		_game.flow.meta.chapter_extractions["free_mode"] = 1     # 【构造】行商已解锁
		var why := Card.prepare(TestCase.new(), _game, &"merchant")
		if why != "":
			print("开局：", why)
		UiText.lang = _lang
		return false
	var run_: RunState = _game.flow.run
	var map: Variant = _game.base()
	match _stage:
		2:
			for k in ["choice", "double", "split"]:
				LevelModule.of(run_).taken["card_merchant_" + k] = 1
			MerchantRoute.on_picked(run_)
			map._sync_station()
			if map._gift_popup != null and is_instance_valid(map._gift_popup):
				map._gift_popup.queue_free()
			map._gift_queue.clear()
			map.refresh()
			for c in map.find_children("*", "CoachOverlay", true, false):
				c.queue_free()
		4:
			_save("ledger-pick")
			for o in MerchantRoute.open_orders(run_):
				map.merchant_ledger().pick(int(o["n"]), int(o["n"]) == 2)
		5:
			_save("ledger-two")
		6:
			_game.free()
			S.cleanup(PREFIX)
			finish(0)
			return true
	return false


func _save(name_: String) -> void:
	var path := "%s/%s-%s.png" % [_out, name_, _lang]
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
