## GAMBLER-05 截图：六张新牌的选牌页；有底牌的猜大小；现钱不到 30 金的一注；赌输退钱的结果。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 \
##         --script res://tools/gambler_05_shot.gd -- <输出目录> <zh|en>
extends CliTool

const Cards := preload("res://tests/ui/test_gambler_cards_ui.gd")
const Old := preload("res://tests/run/test_gambler_table.gd")
const S := preload("res://tests/run/flow_support.gd")
const T := preload("res://core/run/roles/gambler_table.gd")
const OFFERS := [["lucky", "owed", "change"], ["quit", "lining", "eye"]]

var _out := "user://gambler_05"
var _lang := "zh"
var _game: Node = null
var _pick: LevelPickPanel = null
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
		_game = Cards._open(root, [])
		_game.flow.meta.coach_seen.append("level_pick")
		UiText.lang = _lang
		return false
	var rs: RunState = _game.flow.run
	match _stage:
		2:
			_offer(rs, OFFERS[0])
		3:
			_save("pick-1")
			_offer(rs, OFFERS[1])
		4:
			_save("pick-2")
			_pick.free()
			LevelModule.of(rs).taken.merge({"card_gambler_eye": 1, "card_gambler_lining": 2, "card_gambler_lucky": 1})
			_bet(20)
		5:
			_save("bet-eye")
			rs.wallet.balance = 25
			_bet(5)
			_panel().pick_game(T.FIGHT)
		6:
			_save("bet-poor")
			_panel().set_stake(20)
			_panel().confirm()
			Old._fight(rs, 1, 0)
			_game.flow.resume()
		7:
			_save("result")
			print(GamblerPanel.result_line(rs))
			_game.free()
			S.cleanup(Cards.PREFIX)
			finish(0)
			return true
	return false


func _offer(rs: RunState, keys: Array) -> void:
	var lv := LevelModule.of(rs)
	if lv.pending() <= 0:
		lv.gain(5000.0, &"test")
	if is_instance_valid(_pick):
		_pick.free()
	lv.offer_qual = false
	lv.offer_ids.assign(keys.map(func(k: String) -> String: return "card_gambler_" + k))
	_pick = LevelPickPanel.new(lv)
	root.add_child(_pick)
	_pick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _bet(stake: int) -> void:
	var map: Variant = _game.call("base")
	map.cancel_extract()
	if not map.show_bet():
		print("下注窗没开")
		return
	_panel().set_stake(stake)


func _panel() -> GamblerPanel:
	return Cards.Bet._panel(_game)


func _save(name_: String) -> void:
	for c in root.find_children("*", "CoachOverlay", true, false):
		c.free()
	RenderingServer.force_draw()
	var path := "%s/%s-%s.png" % [_out, name_, _lang]
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
