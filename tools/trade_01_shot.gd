## TRADE-01 截图：行商站在店旁边（地图上的标记）、走进那家店（想要什么、按行情收的价）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/trade_01_shot.gd -- <输出目录> <zh|en>
extends CliTool

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "trade01_shot"

var _out := "user://trade_01"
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
		_game.flow.meta.chapter_extractions["free_mode"] = 1     # 【构造】行商已解锁
		var why := Card.prepare(TestCase.new(), _game, &"merchant")
		if why != "":
			print("开局：", why)
		UiText.lang = _lang
		return false
	var rs: RunState = _game.flow.run
	var map: Variant = _game.base()
	match _stage:
		2:
			var id: int = rs.map.neighbors(rs.travel.current_id)[0]
			rs.map.get_node(id).type = &"shop"     # 【构造】旁边就是一家店
			rs.map.get_node(id).content = {"shop_stock": ["leather_armor", "crude_bow", "bread"]}
			MerchantMarket.shop_of(rs, id)["wants"] = ["weapon", "trinket"]
			MerchantMarket.look(rs, rs.travel.current_id)
			for item in [&"shortsword", &"knife"]:
				rs.board.try_add(ItemInstance.create(rs.items.get_def(item)), true)
			map._sync_station()
			if map._gift_popup != null and is_instance_valid(map._gift_popup):
				map._gift_popup.queue_free()
			map._gift_queue.clear()
			map.refresh()
			_quiet()
		4:
			_save("map")
			rs.events._open_shop(rs.map.get_node(rs.map.neighbors(rs.travel.current_id)[0]))
			_game.flow.resume()
		6:
			_quiet()
			var shop: Node = root.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.has_method("scale_widget"))[0]
			for v in rs.board.items():
				if (v as ItemInstance).def.id == &"shortsword":
					shop.offer((v as ItemInstance).uid)
					break
		8:
			_quiet()
			_save("shop")
			_game.free()
			S.cleanup(PREFIX)
			finish(0)
			return true
	return false


func _quiet() -> void:
	for c in root.find_children("*", "CoachOverlay", true, false):
		c.queue_free()


func _save(name_: String) -> void:
	var path := "%s/%s-%s.png" % [_out, name_, _lang]
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
