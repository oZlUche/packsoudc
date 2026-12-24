## ENVOY-01 截图：登场、核对证词、印样、裁决、出征页执照、地图取证与核对、店里打听。
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tools/envoy_01_shot.gd -- <目录> zh|en camp|run
extends SceneTree

const F := preload("res://tests/ui/test_faction_specialty.gd")
const T := preload("res://tests/ui/test_envoy_01.gd")
const M := preload("res://tests/meta/test_envoy_01.gd")
const G := preload("res://tests/meta/test_guild_01.gd")
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go(a[2])


func _shot(name: String, frames := 30) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


## 大字
func _large(flow: GameFlow) -> void:
	UiText.lang = _lang     # 进游戏时按设置改回了中文
	flow.settings.text_size = &"large"
	UiTheme.set_text_size(&"large")


func _go(part: String) -> void:
	await process_frame

	var game
	if part == "camp":
		game = T._game(root, 0)
		_large(game.flow)
		game.flow.show_meta()
		var s = game.base()
		s.show_arrival(M.ENVOY)
		await _shot("1_arrive")
		s.close_arrival(M.ENVOY)
		s.show_tab("commissions")
		await _shot("2_cards")
		s.show_case(M.SEALS)
		await _shot("3_accounts")
		s._close_choice()
		s.show_case(M.PASTE)
		await _shot("4_stamp")
		s._close_choice()
		M._done(game.flow, M.EARLY + [M.SITE, M.WITNESS], 30)
		game.flow.meta.commissions.entries[String(M.SITE)]["pick"] = "relic"
		s._commissions.rebuild()
		s.show_choice(M.NAME)
		await _shot("5_ruling")
	else:
		game = T._game(root, 50, M.EARLY)
		_large(game.flow)
		var setup = F._setup(game)
		setup.open_bar(setup.BAR_SPECIALTY)
		setup.choose_specialty(M.ENVOY)
		await _shot("6_licence")
		var run: RunState = F._depart(TestCase.new(), game, setup)
		var map = game.base()
		run.travel.current_id = int(G._kinds(run, CommissionTracks.RELIC)[0]["node"])
		map._sync_station()
		map._refresh_kit_marks()
		map.use_case()
		await _shot("7_testify", 60)
		map.close_case()
		run.travel.current_id = int(G._kinds(run, CommissionTracks.SITE)[0]["node"])
		map._sync_station()
		map.use_case()
		await _shot("8_verify")
		map.close_case()
		var shops: Array = M.Licence._shops(run.map, run.map.entry_ids[0])
		run.travel.current_id = shops[0]
		run.events._open_shop(run.map.get_node(shops[0]))
		game.flow._flush()
		await _shot("9_shop")
		game.overlay().ask_quote()
		await _shot("9b_asked")
	F._close(game)
	quit()
