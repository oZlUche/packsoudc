extends SceneTree
## PUZZLE-01 走一遍：翻开小题册、摆错、摆对、做完一组拿东西、打赢首领后翻开后两组、二十道做完木桩戴帽。
## 复制到 tools/ 下，用 xvfb-run godot -s 运行，参数：图存的目录 [en] [large]
const B := preload("res://tests/ui/test_array_bench_ui.gd")
const F := preload("res://tests/ui/test_faction_specialty.gd")
var out := ""
var tail := ""


func _initialize() -> void:
	go.call_deferred()


func shot(label: String, wait: int = 30) -> void:
	for i in wait:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false):
			c.visible = false
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out + "/" + label + tail + ".jpg", 0.85)
	print("图：", label)


func solve(p, id: String, key: String = "answer") -> void:
	p.choose(id)
	p._deal(BenchPuzzles.find(id)[key])
	p.go()


func go() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	tail = "-en" if args.has("en") else ""
	root.size = Vector2i(1280, 720)
	var game = B._game(root)
	UiText.lang = "en" if tail != "" else "zh"
	UiTheme.set_text_size(&"large" if args.has("large") else &"normal")
	var flow: GameFlow = game.flow
	flow._go(GameFlow.Screen.META)
	await process_frame
	var meta = game.base()
	meta.show_tab("puzzles")
	var p = meta.puzzle_panel()
	await shot("1-open")
	solve(p, "near_1", "trap")
	await shot("2-lost")
	solve(p, "near_1")
	await shot("3-won")
	for one: Dictionary in BenchPuzzles.in_group("near"):
		solve(p, one["id"])
	await shot("4-gift")
	meta.close_camp_gift()
	flow.meta.core_kills = {"desert": {"butcher": 1}}
	p.choose("timing_1")
	p.resync()
	p.choose("hold_5")
	await shot("5-hold")
	solve(p, "hold_5", "trap")
	p.open_replay()
	await shot("6-replay", 80)
	for c in root.find_children("*", "ReplayBookScreen", true, false):
		c.close()
	for one: Dictionary in BenchPuzzles.all():
		solve(p, one["id"])
	meta.close_camp_gift()
	await shot("7-hat")
	meta.show_tab("bench")
	await shot("8-bench")
	game.queue_free()
	quit()
