## JOINT-05 截图：出征页第二页、店里的晶货鉴样、腺体分离、试阵台上借刻印。
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/joint_05_shot.gd -- <目录> zh|en setup|assay|gland|bench
extends SceneTree

const F := preload("res://tests/ui/test_faction_specialty.gd")
const T := preload("res://tests/ui/test_joint_05.gd")
const E1 := preload("res://tests/meta/test_envoy_01.gd")
const B := preload("res://tests/ui/test_array_bench_ui.gd")
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go(a[2])


func _shot(name: String, frames := 25) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _go(part: String) -> void:
	await process_frame
	var game
	if part == "bench":
		game = B._game(root)
		var f: GameFlow = game.flow
		UiText.lang = _lang
		for id in ["legion", "pantheon", "society"]:
			f.meta.commissions.rep[id] = 100
		f.meta.commissions.arrived["pantheon"] = 1
		f.meta.gods_worshipped.append_array([&"brute", &"sun"])
		for id in ["legion", "pantheon", "society", "hunters", "envoy"]:
			f.meta.commissions.arrived[id] = 1
			f.meta.set_flag(StringName("arrival_seen_" + id))
		f._go(GameFlow.Screen.META)
		game.base().show_tab("bench")
		var p = game.base().bench_panel()
		p.choose_sample(T.M._both(p.bench))
		p.choose_god(1, &"sun")
		p.choose_god(0, &"brute")
		for i in 2:
			B._on(p, i, p.bench.SAMPLE_UID)
		p.go()
	elif part == "setup":
		game = T.U1._game(root, 100)
		UiText.lang = _lang
		for id in ["society", "pantheon", "greylamp", "legion", "cartographers", "growers", "hunters"]:
			game.flow.meta.commissions.rep[id] = 100
		var setup = F._setup(game)
		setup.choose_joint(JointServices.ASSAY)
		setup.show_page(0)
		setup.open_bar(setup.BAR_SPECIALTY)
		setup.show_joint_page(true)
	else:
		var got := T.stand(root, JointServices.ASSAY if part == "assay" else JointServices.GLAND)
		game = got[0]
		var run: RunState = got[1]
		UiText.lang = _lang
		if part == "assay":
			var mine := E1._give(run, &"fire_crystal_low")
			T.to_shop(game, run, T.M.SHOPS[1])
			game.overlay().leave()
			T.to_shop(game, run, T.M.SHOPS[0])
			await _shot("assay_shop")
			game.overlay().use_joint()
			var panel: JointPanel = game.overlay().joint_panel()
			panel.pick_offering(mine.uid)
			panel.pick_want(JointTrade.offers(run, mine, 3)[-1]["id"])
		else:
			var gland := E1._give(run, &"viper_gland", "loot")
			run.travel.current_id = T.M.RESTS[0]
			run.map.get_node(T.M.RESTS[0]).state = MapNode.State.VISITED
			await _shot("gland_map")
			game.base().use_joint()
			var panel: JointPanel = game.base().joint_panel()
			panel.pick_offering(gland.uid)
			panel.pick_want(&"frost_gland")
	await _shot(part)
	F._close(game)
	quit()
