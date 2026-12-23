## FACTION-04 截图：出生点小签、两份底图、食堂公灶、问路钮、休息点吃公灶的饭。
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 --script res://tools/faction_04_shot.gd -- <目录> zh|en camp|legend|run|rest
extends SceneTree

const F := preload("res://tests/ui/test_faction_specialty.gd")
const T := preload("res://tests/ui/test_faction_04.gd")
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go()


func _shot(name: String, frames := 25) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _go() -> void:
	await process_frame
	var t := TestCase.new()
	var game = F._game(root, {"cartographers": 100, "greylamp": 100})
	var flow: GameFlow = game.flow
	UiText.lang = _lang
	for id in ["base_tour", "god_pick", "level_pick"]:
		flow.meta.coach_seen.append(id)
	flow.meta.commissions.grants[String(Canteen.ID)] = true
	T._pot(flow, &"black_bean", 2)
	flow.shelf_put()
	T._back(flow.meta)
	T._pot(flow, &"sour_wheat", 2)
	var part := OS.get_cmdline_user_args()[2]
	if part == "camp":
		flow.show_meta()
		game.base().show_tab("canteen")
		await _shot("canteen")
	flow.shelf_put()
	var setup = F._setup(game)
	setup.show_page(2)
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	setup.choose_atlas(true)
	if part == "camp":
		await process_frame
		await process_frame
		setup._show_side_tip(setup._map_list.find_child("AtlasRow", true, false), setup.atlas_note(false))
		await _shot("atlas")
	if part == "legend":
		setup._show_hint(setup._preview.entry_ids()[0])
		await _shot("legend")
	if part in ["camp", "legend"]:
		F._close(game)
		quit()
		return
	var run: RunState = F._depart(t, game, setup)
	if part == "run":
		await _shot("sketch", 40)
		var mod := RoadSketchModule.of(run)
		mod.kinds.assign(["battle", "rest"])
		mod.updated.emit()
		game.base().ask_way()
		await _shot("sketch_done", 20)
		F._close(game)
		quit()
		return
	var node := run.map.get_node(T._rests(run)[0])
	node.content["event"] = "rest_default"
	run.travel.current_id = node.id
	run.events.handle(node)
	flow._flush()
	await _shot("rest", 40)
	F._close(game)
	quit()
