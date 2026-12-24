extends SceneTree
## EVENT-ROLE-01 走一遍：十一名角色各站上自己那则事件截图、选专属那一项；最后换个人站上同一则。大字档。
## 复制到 tools/ 下，用 xvfb-run godot -s 运行，参数：图存的目录 [en]
const F := preload("res://tests/ui/test_faction_specialty.gd")
const R := preload("res://tests/run/test_event_role_01.gd")
var out := ""
var tail := ""


func _initialize() -> void:
	go.call_deferred()


func shot(label: String, wait: int = 45) -> void:
	for i in wait:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false):
			c.visible = false
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out + "/" + label + tail + ".jpg", 0.85)
	print("图：", label)


func go() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	tail = "-en" if args.size() > 1 else ""
	root.size = Vector2i(1280, 720)
	var game = F._game(root, {})
	UiText.lang = "en" if tail != "" else "zh"
	UiTheme.set_text_size(&"large")
	var flow: GameFlow = game.flow
	for row in R.ROWS:
		print(row[2], " ", R._enter(flow, row))
		flow._go(GameFlow.Screen.EVENT, flow.last_payload) if flow.screen != GameFlow.Screen.EVENT else null
		await shot(String(row[2]))
		flow.choose_event(R._mine(flow))
		if row[2] in ["brutus", "gambler", "tamer"]:
			await shot(String(row[2]) + "-after")
	R._enter(flow, ["event_stuck_cart", "free_mode", "marcus"])
	await shot("other")
	F._close(game)
	quit()
