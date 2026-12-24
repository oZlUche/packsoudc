extends SceneTree
## CHAIN-01 走一遍：缰绳 → 地图上的「蹄印」→ 找到驴 → 「货袋上的地址」→ 卸货。大字档；固定地图 four_events_line。
## 复制到 tools/ 下，用 xvfb-run godot -s 运行，参数：图存的目录 [en]
const F := preload("res://tests/ui/test_faction_specialty.gd")
var out := ""
var tail := ""
var game


func _initialize() -> void:
	go.call_deferred()


func shot(label: String, wait: int = 40) -> void:
	for i in wait:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out + "/" + label + tail + ".jpg", 0.85)
	print("图：", label)


func calm() -> void:
	var b = game._base
	if b.has_method("_drop_level_pick"):
		b._drop_level_pick()
	if b.has_method("notice_layer"):
		b.notice_layer().visible = false
	for c in root.find_children("*", "CoachOverlay", true, false):
		c.visible = false


func levels(run: RunState) -> void:
	var lv := LevelModule.of(run)
	while lv.pending() > 0:
		lv.pick(0)


func to_map(flow: GameFlow) -> void:
	while flow.screen == GameFlow.Screen.EVENT and flow.run.events.pending_event() != null:
		flow.choose_event(flow.run.events.pending_event().options.size() - 1)
	flow.resume()
	calm()


func go_marked(flow: GameFlow) -> void:
	var run := flow.run
	var to := int(run.event_chain["node"])
	while run.travel.current_id != to:
		flow.step_to(run.travel.current_id + signi(to - run.travel.current_id))
		levels(run)
		if run.travel.current_id != to:
			if run.events.current_search != null:
				run.events.current_search.leave()
			to_map(flow)


func go() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	tail = "-en" if args.size() > 1 else ""
	root.size = Vector2i(1280, 720)
	game = F._game(root, {})
	UiText.lang = "en" if tail != "" else "zh"
	UiTheme.set_text_size(&"large")
	var flow: GameFlow = game.flow
	var chapter := TestSupport.on_map(flow.chapter_of(&"free_mode"), "four_events_line")
	var run := flow.begin(chapter, null, 5)
	if run.travel.current_id < 0:
		flow.pick_spawn(run.map.entry_ids[0])
	levels(run)
	run.map.get_node(2).content = {"event": "event_donkey_rope"}
	flow.step_to(2)
	levels(run)
	await shot("1-rope", 70)
	flow.choose_event(0)
	print("标在 ", run.event_chain)
	to_map(flow)
	for i in 40:
		await process_frame
	calm()
	await shot("2-map", 60)
	go_marked(flow)
	await shot("3-found", 70)
	flow.choose_event(0)
	print("标在 ", run.event_chain)
	to_map(flow)
	await shot("4-map", 60)
	go_marked(flow)
	await shot("5-home", 70)
	var gold := run.wallet.balance
	flow.choose_event(0)
	print("金币 +", run.wallet.balance - gold)
	await shot("6-paid")
	F._close(game)
	quit()
