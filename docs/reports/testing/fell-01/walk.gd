extends SceneTree
## FELL-01 走一遍：出生点看得见「上回」；打输的、行动钟走完的、那种敌人这局没有的各一则；坐一会儿以后升级多一张牌。大字档。
## 复制到 tools/ 下，用 xvfb-run godot -s 运行，参数：图存的目录 [en]
const F := preload("res://tests/ui/test_faction_specialty.gd")
const T := preload("res://tests/run/test_fell_01.gd")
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


## 和出征页一样：先挑好出生点再出发
func begin(game, id: StringName, s: int = 7) -> RunState:
	var flow: GameFlow = game.flow
	flow.meta.mark_rules_seen(id)
	flow._go(GameFlow.Screen.META, {})
	await process_frame
	var c := flow.chapter_of(id)
	var run := flow.begin(c, null, s, [] as Array[int], null, [], null, &"", 0, c.map_source.resolve(s, &"").entry_ids[0])
	await process_frame
	var map = game.base()
	map._drop_level_pick() if map.has_method("_drop_level_pick") else null
	while LevelModule.of(run).pending() > 0:
		LevelModule.of(run).pick(0)     # 开局那次先选掉
	await process_frame
	return run


## 把地图拖到有「上回」的那个点
func look(game, run: RunState) -> void:
	game.base().map_view().focus(T._marked(run)[0])


func stand(flow: GameFlow, run: RunState) -> void:
	T._stand(run)
	print(FellMark.words(run)["fell_line"])
	flow._go(GameFlow.Screen.EVENT, {"node": run.events.pending_node(), "def": run.events.pending_event()})


func go() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	tail = "-en" if args.size() > 1 else ""
	root.size = Vector2i(1280, 720)
	var game = F._game(root, {})
	UiText.lang = "en" if tail != "" else "zh"
	UiTheme.set_text_size(&"large")
	var flow: GameFlow = game.flow
	for id: StringName in [&"thunder_ridge", &"sunken_mine"]:
		flow.meta.grant_unlock(StringName("main:%s" % id))
	var run: RunState = await begin(game, &"free_mode")
	T._lose(run, &"core", 2)
	flow._show_result()
	await shot("0-result")
	print("真打输的这一场：", flow.meta.fell)
	run = await begin(game, &"free_mode", 8)
	look(game, run)
	await shot("1-map")
	stand(flow, run)
	await shot("2-foe")
	flow.choose_event(0)
	await shot("3-remember")
	flow.resume()
	await shot("4-back-on-map")
	flow.meta.fell["sunken_mine"] = {"why": "time_out", "char": "collector", "depth": 0.6}
	run = await begin(game, &"sunken_mine")
	look(game, run)
	await shot("5-mine-map")
	stand(flow, run)
	await shot("6-late")
	flow.choose_event(2)
	await shot("7-sit")
	flow.resume()
	flow.choose_event(run.events.pending_event().options.size() - 1)     # 这个点自己的事，不搜，走开
	while flow.screen != GameFlow.Screen.MAP:
		flow.resume()
	LevelModule.of(run).gain(60, &"test")
	game.base().show_level_pick()
	await shot("8-one-more-card")
	flow.meta.fell["thunder_ridge"] = {"why": "boss_lost", "char": "marcus", "depth": 0.5, "fight": {"enemy": "warden", "type": "core", "sec": 38, "how": "time"}}
	run = await begin(game, &"thunder_ridge")
	look(game, run)
	await shot("9-ridge-map")
	stand(flow, run)
	await shot("10-plain")
	F._close(game)
	quit()
