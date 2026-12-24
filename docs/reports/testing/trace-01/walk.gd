extends SceneTree
## TRACE-01 走一遍：坏着的那处、交一半、交齐；六张图修好以后的样子；陈列室的木牌。大字档。
## 复制到 tools/ 下，用 xvfb-run godot -s 运行，参数：图存的目录 [en]
const F := preload("res://tests/ui/test_faction_specialty.gd")
const T := preload("res://tests/run/test_trace_01.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const FS := preload("res://tests/run/flow_support.gd")
var out := ""
var tail := ""


func _initialize() -> void:
	go.call_deferred()


func shot(label: String, wait: int = 40) -> void:
	for i in wait:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false):
			c.visible = false
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out + "/" + label + tail + ".jpg", 0.85)
	print("图：", label)


## 开一局，站上出生点，清掉升级牌
func begin(game, id: StringName, s: int = 7) -> RunState:
	var flow: GameFlow = game.flow
	flow.meta.mark_rules_seen(id)
	flow._go(GameFlow.Screen.META, {})
	await process_frame
	var run := flow.begin(flow.chapter_of(id), null, s)
	await process_frame
	var map = game.base()
	if run.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(run.map.entry_ids[0])
	map._drop_level_pick() if map.has_method("_drop_level_pick") else null
	await process_frame
	return run


func go() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	tail = "-en" if args.size() > 1 else ""
	root.size = Vector2i(1280, 720)
	var game = F._game(root, {})
	UiText.lang = "en" if tail != "" else "zh"
	UiTheme.set_text_size(&"large")
	var flow: GameFlow = game.flow
	flow.settings.legend_open = true
	for id: StringName in MendedPlaces.PLACES:
		flow.meta.grant_unlock(StringName("main:%s" % id))
	flow.meta.chapter_extractions["sunken_mine"] = 1
	var run: RunState = await begin(game, &"sunken_mine")
	T._stand(flow, run)
	T._give(run, &"copper_ingot", 2)
	flow._go(GameFlow.Screen.EVENT, {"node": run.events.pending_node(), "def": run.events.pending_event()})
	await shot("1-broken")
	flow.choose_event(0)
	await shot("2-handed-in")
	T._stand(flow, run)
	T._give(run, &"hardwood_plank", 2)
	flow._go(GameFlow.Screen.EVENT, {"node": run.events.pending_node(), "def": run.events.pending_event()})
	await shot("3-last")
	flow.choose_event(0)
	flow.resume()
	await shot("4-mended")
	flow.meta.chapter_extractions["tangled_wood"] = 1     # 最长的一行：几种木料加一只铁钉桶
	run = await begin(game, &"tangled_wood")
	T._stand(flow, run)
	for id: StringName in [&"hardwood_plank", &"slowburn_wood", &"hardwood_plank"]:
		T._give(run, id, 1)
	flow._go(GameFlow.Screen.EVENT, {"node": run.events.pending_node(), "def": run.events.pending_event()})
	await shot("4b-longest")
	for id: StringName in MendedPlaces.PLACES:
		T._finish(flow.meta, id)
	var i := 5
	for id: StringName in MendedPlaces.PLACES:
		run = await begin(game, id, 8 if id == &"tangled_wood" else 7)
		if id == &"thunder_ridge":
			for e in run.map.edges_of(run.travel.current_id):
				if e.directed:
					game.base().step(e.to_id)
					break
			while flow.screen != GameFlow.Screen.MAP and flow.screen == GameFlow.Screen.EVENT:
				flow.choose_event(run.events.pending_event().options.size() - 1) if run.events.pending_event() != null else flow.resume()
			await shot("%d-%s-before" % [i, id])
			game.base().drop_ladder()
			i += 1
		await shot("%d-%s" % [i, id])
		i += 1
	F._close(game)
	var f: GameFlow = W178._flow()
	for id: StringName in MendedPlaces.PLACES:
		T._finish(f.meta, id)
	f.chapters = GameFlow.load_chapters()
	var camp: Control = W178._screen(f, root)
	UiText.lang = "en" if tail != "" else "zh"
	camp.show_tab("gallery")
	camp.gallery_panel().refresh()
	await shot("%d-plaque" % i)
	quit()
