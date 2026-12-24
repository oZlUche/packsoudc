## JOINT-02 截图：出征页第二页、行路图挑点与标上以后、一锅两吃的小纸片。
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/joint_02_shot.gd -- <目录> zh|en setup|route|pot
extends SceneTree

const F := preload("res://tests/ui/test_faction_specialty.gd")
const T := preload("res://tests/ui/test_joint_02.gd")
const T4 := preload("res://tests/ui/test_faction_04.gd")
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
	var game = F._game(root, T._reps(100))
	var flow: GameFlow = game.flow
	UiText.lang = _lang
	for id in ["base_tour", "god_pick", "level_pick"]:
		flow.meta.coach_seen.append(id)
	var setup = F._setup(game)
	setup.choose_specialty(&"legion")
	setup.choose_joint(JointServices.HOTPOT if part == "pot" else JointServices.WAYBILL)
	if part == "setup":
		setup.show_page(0)
		setup.open_bar(setup.BAR_SPECIALTY)
		setup.show_joint_page(true)
		await _shot("setup")
	else:
		var run: RunState = F._depart(t, game, setup)
		var map = game.base()
		var mod := JointModule.of(run)
		if part == "route":
			map.use_joint()
			var picks: Array = map.joint_panel().numbers.keys()
			map.joint_panel().toggle(picks[0])
			await _shot("route", 40)
			map.joint_panel().toggle(picks[1])
			map.joint_panel()._mark()
			map.map_view().focus(picks[0])
			await _shot("route_done", 30)
		else:
			run.travel.current_id = T4._rests(run)[0]
			for id in [&"black_bean", &"sour_wheat", &"turnip"]:
				T._give(flow, run, id)
			map._sync_station()
			map.use_joint()
			map.joint_panel().toggle(mod.ingredients()[0].uid)
			map.joint_panel().toggle(mod.ingredients()[1].uid)
			map.joint_panel().pick_dish(&"ration")
			await _shot("pot", 40)
	F._close(game)
	quit()
