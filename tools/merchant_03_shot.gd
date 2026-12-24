## MERCHANT-03 截图：六张普通牌的选牌页（三张一屏），带着【样品】【留一手】在店里成交一次。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/merchant_03_shot.gd -- <输出目录> <zh|en>
extends CliTool

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "merchant03_shot"

var _out := "user://merchant_03"
var _lang := "zh"
var _game: Node = null
var _frames := 0
var _stage := 0
var _second := false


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
			var lv := LevelModule.of(run_)
			lv.offer_ids.assign((["weigh", "hug", "keep"] if not _second else ["sample", "rush", "fed"]).map(func(k: String) -> StringName: return StringName("card_merchant_" + k)))
			if map._gift_popup != null and is_instance_valid(map._gift_popup):
				map._gift_popup.queue_free()
			map._gift_queue.clear()
			if not _second:
				lv.gain(20.0, &"shot", "1")
			map._drop_level_pick()
			map.show_level_pick()
			for c in map.find_children("*", "CoachOverlay", true, false):
				c.queue_free()
		5:
			_save("cards-b" if _second else "cards-a")
			if not _second:
				_second = true
				_stage = 1
				return false
			while LevelModule.of(run_).pending() > 0:
				LevelModule.of(run_).pick(0)
			map.close_level_pick()
			LevelModule.of(run_).taken["card_merchant_sample"] = 3
			LevelModule.of(run_).taken["card_merchant_keep"] = 2
			for id in run_.map.node_ids():
				if run_.map.get_node(id).type == &"shop":
					run_.relocate(MoveIntent.teleport(run_.travel.current_id, id, 0))
					break
			while LevelModule.of(run_).pending() > 0:
				LevelModule.of(run_).pick(0)
			_game.flow.resume()
		8:
			var shop := run_.events.current_shop
			if shop != null:
				shop.board.try_add(ItemInstance.create(run_.items.get_def(&"bandage"), 90001))
				print("成交：", shop.deal(), shop.notes)
		10:
			for c in map.find_children("*", "CoachOverlay", true, false) + root.find_children("*", "CoachOverlay", true, false):
				c.hide()
		11:
			_save("shop")
			_game.free()
			S.cleanup(PREFIX)
			finish(0)
			return true
	return false


func _save(name_: String) -> void:
	var path := "%s/%s-%s.png" % [_out, name_, _lang]
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
