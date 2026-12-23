## FACTION-02 截图：出征页专精栏（三张新卡）、封好的种袋悬浮窗、第一座神坛「留」、第二座「领」。
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/faction_02_shot.gd -- <目录> zh|en
extends SceneTree

const T := preload("res://tests/ui/test_faction_specialty_2.gd")
const F := preload("res://tests/ui/test_faction_specialty.gd")
const Formal := preload("res://tests/run/p04_formal.gd")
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
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _go() -> void:
	await process_frame
	var t := TestCase.new()
	var game = F._game(root, {"growers": 25, "society": 10, "pantheon": 75, "legion": 25, "cartographers": 25, "greylamp": 25})
	var flow: GameFlow = game.flow
	UiText.lang = _lang
	for id in ["base_tour", "god_pick", "level_pick"]:
		flow.meta.coach_seen.append(id)
	flow.meta.commissions.grants[String(Canteen.ID)] = true
	Formal.open_temple(flow, &"brute")
	Pantheon.choose(flow.meta, &"brute")
	var setup = F._setup(game)
	setup.show_page(0)
	setup.open_bar(setup.BAR_SPECIALTY)
	setup.choose_specialty(&"growers")
	await _shot("setup", 80)
	setup.choose_specialty(&"pantheon")
	var run: RunState = F._depart(t, game, setup)
	var rests := T._rests(run)
	var pick := T._put(run, T._blessable(run), "search")
	T._visit(run, rests[0])
	flow._flush()
	await _shot("altar_keep", 80)
	AltarModule.of(run).special(T._pilgrim_perks(run)[0], null, StringName(str(pick.uid)))
	flow.close_altar()
	T._visit(run, rests[1])
	flow._flush()
	await _shot("altar_claim", 80)
	flow.close_altar()
	await _shot("map", 80)
	F._close(game)
	quit()
