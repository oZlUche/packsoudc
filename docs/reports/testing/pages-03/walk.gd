extends SceneTree
## PAGES-03 走一遍：没有人的集市走完先看见那页、再是结算；图鉴多出来的几行；四页齐了主界面门口的椅子；坐一下的背影；椅子摆进院子。
## 复制到 tools/_walkp.gd，用 xvfb-run godot -s 运行，参数：输出目录 [en]
const LS := preload("res://tests/ui/test_live_star_09.gd")
var out := ""
var game


func _initialize() -> void:
	go.call_deferred()


func shot(label: String, wait: int = 20) -> void:
	for i in wait:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, UiText.lang, label])
	print("→ ", label)


func go() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	game = LS._game(root)
	UiText.lang = "en" if args.has("en") else "zh"
	game.flow.slots = SaveSlots.new("user://pages03_slots")
	game.flow.slots.remove(1)
	game.flow.use_slot(1)
	var flow: GameFlow = game.flow
	flow.skip_prologue()
	for id: StringName in [&"prologue_done", &"prologue2_done", &"main:frozen_ford"]:
		flow.meta.grant_unlock(id)
	for page: StringName in LogPages.PAGES.values() + LogPages.LATER.values():
		flow.meta.set_flag(page)
	flow.meta.set_flag(LogPages.GIVEN)
	flow.meta.set_flag(LogPages.MENDED)
	flow.meta.core_clears.append(&"frozen_ford")
	flow.begin(flow.chapter_of(&"empty_market"), null, 7)
	flow.run.travel.step_to(flow.run.travel.available_moves()[0])
	flow.run.leave_early(SideAreaDef.HOME)
	flow._flush()
	await shot("1page", 60)
	flow.close_briefing()
	await shot("2result", 40)
	flow.finish_result()
	game._base.open_shelf("codex")
	game._base.show_codex_filter("pages")
	for i in 10:
		await process_frame
	var list: ScrollContainer = root.find_child("LogPages", true, false)
	list.scroll_vertical = 10000
	await shot("3journal")
	for page: StringName in LogPages.SIDE.values():
		flow.meta.set_flag(page, LogPages.READ)
	flow.show_meta()
	flow.to_main_menu()
	await shot("4chair", 90)
	var corner: Node = game.base().yard
	corner.sit()
	for i in 3:
		corner.board.time = 1.5 + 2.0 * i
		await shot("5leaving%d" % i, 2)
	corner.board.stop()
	corner.toggle()
	corner.put(flow.meta.yard.pieces.filter(func(p: Dictionary) -> bool: return p["kind"] == "chair")[0])
	await shot("6yard")
	quit()
