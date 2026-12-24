## NIGHT-01 截图：出发页的「夜里出发」、夜里的地图、关着门的店、夜市、天亮的结算页。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/night_01_shot.gd -- <输出目录> <zh|en>
extends CliTool

const Card := preload("res://tests/ui/test_role_actions_01.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "night01_shot"

var _out := "user://night_01"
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
	var path := "%s/%s-%s.png" % [_out, tag, _lang]
	root.get_texture().get_image().save_png(path)
	print("saved ", path)


func _no_coach() -> void:
	for c in root.find_children("*", "CoachOverlay", true, false):
		c.queue_free()


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames < (120 if _stage == 8 else 16):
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
			_game.flow.show_meta()
			_game.flow.new_run()
		2:
			var screen: Variant = _game.base()
			screen.show_page(screen.PAGE_MAP)
		3:
			_no_coach()
			_shot("setup-day")
			_game.base().choose_scale(&"medium")
			_game.base().choose_night(true)
		4:
			_no_coach()
			_shot("setup-night")
			_game.free()
			S.cleanup(PREFIX)
			_game = Setup._game(root, PREFIX, false)
			UiText.lang = _lang
			_game.flow.next_night = true
			print("开局：", Card.prepare(TestCase.new(), _game, &"marcus"), " 夜里：", Night.now(_game.flow.run))
		5:
			_no_coach()
			_game.base()._view.fit()
		6:
			_no_coach()
			_shot("map")
			var rs: RunState = _game.flow.run
			print("sight ", Weather.sight(rs), " lamp ", Night.lamp_on(rs.board) != null)
			var node: MapNode = rs.current_node()
			node.content["event"] = String(Night.MARKET_EVENT)
			var stalls: Array[Dictionary] = []
			for goods in Night.market_goods(rs, 0.5, RandomNumberGenerator.new()):
				stalls.append({ShopSession.FIXED_KEY: goods, ShopSession.PRICE_KEY: Night.MARKET_PRICE})
			node.content[Night.STALLS] = stalls
			rs.events.handle(node)
			_game.flow._flush()
		7:
			_no_coach()
			_shot("market")
			print("看摊：", _game.flow.choose_event(0), " 屏 ", _game.flow.screen)
		8:
			_no_coach()
			_shot("stall")
			_game.flow.run.events.current_shop.leave()
			print("离摊后的屏（7 = 事件）：", _game.flow.screen)
			_game.flow.choose_event(3)
			_game.flow._flush()
			print("走了以后（2 = 地图）：", _game.flow.screen)
			var rs: RunState = _game.flow.run
			rs.events.boss_defeated.emit(rs.map.get_node(rs.map.goal_ids[0]))
			rs.events.extract_reached.emit(rs.map.get_node(rs.map.goal_ids[0]), 0)
			rs._set_phase(RunState.Phase.EXTRACTED, &"extracted")
			_game.flow._flush()
			print("结算（8）：", _game.flow.screen)
		9:
			_no_coach()
			_shot("dawn")
			_game.free()
			S.cleanup(PREFIX)
			finish(0)
			return true
	return false
