extends SceneTree
## PAGES-01 走一遍：图上走进一页日志、收起来；图鉴的日志页；五页齐了回营收到挎包；带上挎包看地图左上的提示；弄丢后重做的键。
## 复制到 tools/ 下，用 xvfb-run godot -s 运行；图存在 user://pages01/
const LS := preload("res://tests/ui/test_live_star_09.gd")
const OUT := "user://pages01/"
var game


func _initialize() -> void:
	go.call_deferred()


func shot(label: String, wait: int = 14) -> void:
	for i in wait:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + label + ".png")
	print("图：", label)


func spawn(run: RunState) -> void:
	game.flow.pick_spawn(run.map.entry_ids[0])
	var lv := LevelModule.of(run)
	while lv.pending() > 0:
		lv.pick(0)


func go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = LS._game(root)
	var flow: GameFlow = game.flow
	var ch: ChapterDef = flow.chapter_of(&"free_mode")
	for p_seed in range(1, 40):     # 自然开局里第一次出现
		var probe := flow.begin(ch, null, p_seed)
		var at: Array = probe.map.node_ids().filter(func(id: int) -> bool: return String(probe.map.get_node(id).content.get("event", "")) == "event_page_ruins")
		if not at.is_empty():
			print("种子 %d：第 %d 点有这一页" % [p_seed, at[0]])
			break
	var run := flow.begin(ch, null, 7)
	spawn(run)
	var to: int = run.travel.available_moves()[0]
	run.map.get_node(to).type = &"event"
	run.map.get_node(to).content = {"event": "event_page_ruins"}
	flow.step_to(to)
	await shot("page", 60)
	flow.choose_event(0)
	print("收起来：", LogPages.found(flow.meta, &"free_mode"))
	run.fail(&"defeat")
	flow._flush()
	flow.finish_result()
	await shot("camp")
	game._base.open_shelf("codex")
	game._base.show_codex_filter("pages")
	await shot("journal-one")
	for id in LogPages.PAGES:
		flow.meta.set_flag(LogPages.PAGES[id])
	flow.show_meta()
	await shot("home", 40)
	flow.close_briefing()
	await shot("gift")
	game._base.close_camp_gift()
	run = flow.begin(ch, null, 7)
	spawn(run)
	run.board.clear()
	run.board.place(ItemInstance.create(flow.items.get_def(LogPages.SATCHEL), 0), Vector2i.ZERO, 0)
	game._base._drop_level_pick()
	game._base.notice_layer().visible = false
	game._base._refresh_hud()
	await shot("map-4", 40)
	run.travel.new_places = 3
	game._base._after_move()
	await shot("map-next", 40)
	run.board.clear()
	run.fail(&"defeat")
	flow._flush()
	flow.finish_result()
	for inst in flow.meta.rack.items():
		if inst.def.id == LogPages.SATCHEL:
			flow.meta.rack.remove(inst.uid)
	flow.meta.funds = 100
	game._base.show_tab("warehouse")
	game._base.refresh()
	await shot("remake")
	print("能重做：", LogPages.lost(flow.meta, flow.items))
	quit()
