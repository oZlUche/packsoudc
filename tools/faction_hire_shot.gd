## FACTION-HIRE 截图：出征页雇三项、雇满、第三页的摘要、地图状态、结算。
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/faction_hire_shot.gd -- <目录> zh|en
extends SceneTree

const T := preload("res://tests/ui/test_faction_specialty_2.gd")
const F := preload("res://tests/ui/test_faction_specialty.gd")
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go()


func _shot(name: String, frames := 40) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false) + root.find_children("FirstMet*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _go() -> void:
	await process_frame
	var t := TestCase.new()
	var game = F._game(root, {"growers": 25, "society": 25, "pantheon": 75, "legion": 25, "cartographers": 25, "greylamp": 10, "envoy": 25, "hunters": 25})
	var flow: GameFlow = game.flow
	UiText.lang = _lang
	for id in ["base_tour", "god_pick", "level_pick", "faction_specialties"]:
		flow.meta.coach_seen.append(id)
	flow.meta.commissions.last_hires.assign([{"faction": "legion", "pick": ""}, {"faction": "growers", "pick": ""}])
	var setup = F._setup(game)
	setup.show_page(0)
	setup.open_bar(setup.BAR_SPECIALTY)
	await _shot("hire_none", 60)
	for id: StringName in [&"legion", &"society", &"growers"]:
		setup.hire(id)
	await _shot("hire_three")
	setup.set_carry_funds(50)
	flow.next_run_seed = 5
	setup.show_page(2)
	setup.pick_spawn(setup._preview.entry_ids()[0])
	await _shot("hire_depart", 60)
	var run: RunState = F._depart(t, game, setup)
	T._put(run, &"cabbage", "search")
	T._put(run, &"fire_crystal_low", "search", false)
	T._put(run, &"iron_ore", "search", false)
	SpecialtyModule.of(run).updated.emit()
	await _shot("hire_map", 90)
	F._end(t, game, true)
	await _shot("hire_result", 120)
	F._close(game)
	quit()
