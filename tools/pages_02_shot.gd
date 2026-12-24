## PAGES-02 截图：林海那一页、回营那一则、图鉴七行、带着挎包的地图。字号用最大一档
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tools/pages_02_shot.gd -- <目录> zh|en
extends SceneTree

const LS := preload("res://tests/ui/test_live_star_09.gd")
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go.call_deferred()


func _shot(name: String) -> void:
	for i in 60:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _begin(flow: GameFlow, chapter: StringName) -> RunState:
	var run := flow.begin(flow.chapter_of(chapter), null, 7)
	flow.pick_spawn(run.map.entry_ids[0])
	var lv := LevelModule.of(run)
	while lv != null and lv.pending() > 0:
		lv.pick(0)
	return run


func _go() -> void:
	var game = LS._game(root)
	var flow: GameFlow = game.flow
	UiText.lang = _lang
	UiTheme.set_text_size(&"large")
	for id in LogPages.PAGES:
		flow.meta.set_flag(LogPages.PAGES[id])
	flow.meta.set_flag(LogPages.GIVEN)
	flow.meta.grant_unlock(&"main:tangled_wood")
	var run := _begin(flow, &"tangled_wood")
	var to: int = run.travel.available_moves()[0]
	run.map.get_node(to).type = &"event"
	run.map.get_node(to).content = {"event": "event_page_wood"}
	flow.step_to(to)
	await _shot("page")
	flow.choose_event(0)
	run.fail(&"defeat")
	flow._flush()
	flow.finish_result()
	game._base.open_shelf("codex")
	game._base.show_codex_filter("pages")
	await _shot("journal")
	flow.meta.set_flag(&"event_page_hulk")
	flow.show_meta()
	await _shot("home")
	flow.close_briefing()
	run = _begin(flow, &"free_mode")
	run.board.clear()
	run.board.place(ItemInstance.create(flow.items.get_def(LogPages.SATCHEL), 0), Vector2i.ZERO, 0)
	game._base._drop_level_pick()
	game._base._refresh_hud()
	await _shot("map")
	quit()
