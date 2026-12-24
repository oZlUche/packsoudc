## JOINT-03 截图：出征页第二页、神坛屏上的晶石献仪与灯下施食。
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/joint_03_shot.gd -- <目录> zh|en setup|rite|lamp
extends SceneTree

const F := preload("res://tests/ui/test_faction_specialty.gd")
const T := preload("res://tests/ui/test_joint_03.gd")
const T4 := preload("res://tests/ui/test_faction_04.gd")
const Formal := preload("res://tests/run/p04_formal.gd")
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
	var t := TestCase.new()
	var game = F._game(root, {"society": 100, "pantheon": 100, "greylamp": 100, "legion": 100, "cartographers": 100, "growers": 100})
	var flow: GameFlow = game.flow
	UiText.lang = _lang
	for id in ["base_tour", "god_pick", "level_pick"]:
		flow.meta.coach_seen.append(id)
	var setup = F._setup(game)
	Formal.open_temple(flow, &"brute")
	Pantheon.choose(flow.meta, &"brute")
	setup.choose_joint(JointServices.LAMP if part == "lamp" else JointServices.RITE)
	if part == "setup":
		setup.show_page(0)
		setup.open_bar(setup.BAR_SPECIALTY)
		setup.show_joint_page(true)
		await _shot("setup")
	else:
		var run: RunState = F._depart(t, game, setup)
		T._clear(run)
		for id: StringName in [&"flame_fang", &"fire_crystal_low", &"ice_crystal_low", &"ration", &"vegetable_soup"]:
			T._put(run, id)
		for id: StringName in [&"flame_bonesteel_broadsword", &"flame_composite_bow", &"frost_fang", &"storm_maul"]:
			T._drop(run, id)
		FoodModule.of(run).serve(run.items.get_def(&"ration"))
		FoodModule.of(run).serve(run.items.get_def(&"vegetable_soup"))
		T._visit(run, T4._rests(run)[0])
		flow._flush()
		await _shot(part + "_altar")
		var screen = game.overlay()
		screen.use_joint()
		var panel: JointPanel = screen.joint_panel()
		if part == "rite":
			panel.pick_offering(JointAltar.crystals(run)[0].uid)
			panel.pick_target(JointAltar.rite_options(run, JointAltar.crystals(run)[0], 3)[&"fire"][0].uid)
		else:
			panel.pick_offering(JointAltar.foods(run)[0].uid)
			panel.toggle(0)
			panel.toggle(1)
		await _shot(part)
	F._close(game)
	quit()
