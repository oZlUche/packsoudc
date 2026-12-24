extends SceneTree
## LETTER-01 走一遍：营地来信、打开、回信、下一封头一句、图鉴重看、第六封换成花。大字档。
## 复制到 tools/ 下，用 xvfb-run godot -s 运行，参数：图存的目录 [en]
const F := preload("res://tests/ui/test_faction_specialty.gd")
var out := ""


func _initialize() -> void:
	go.call_deferred()


func shot(label: String, wait: int = 20) -> void:
	for i in wait:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out + "/" + label + ".jpg", 0.85)
	print("图：", label)


func go() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	var en := args.size() > 1
	var tail := "-en" if en else ""
	root.size = Vector2i(1280, 720)
	var game = F._game(root, {})
	UiText.lang = "en" if en else "zh"
	UiTheme.set_text_size(&"large")
	var flow: GameFlow = game.flow
	var m := flow.meta
	m.extractions = 3
	var n := 0
	while WatchLetters.waiting(m) < 0:
		n += 1
		WatchLetters.after_run(m, "walk-%d" % n)
	print("出征 %d 次后来了第一封" % n)
	flow.show_meta()
	var home = game.base()
	home.close_guide()
	home.show_tab("expedition")
	await shot("1-camp" + tail, 60)
	home.show_letter()
	await shot("2-first" + tail)
	home.reply_letter(0)
	print("麦酒 %d 件" % m.warehouse.items().filter(func(i): return i.def.id == &"ale").size())
	await shot("3-gift" + tail)
	home.close_camp_gift()
	m.letters = {"came": 2, "said": [0]}
	home.show_letter()
	await shot("4-second" + tail)
	home.close_letter()
	m.letters = {"came": 5, "said": [0, 1, 0, 1]}
	home.show_letter()
	await shot("5-fifth" + tail)
	var funds := m.funds
	home.reply_letter(0)
	print("金币 +%d" % (m.funds - funds))
	await shot("6-gold" + tail)
	home.close_camp_gift()
	m.letters = {"came": 6, "said": [0, 1, 0, 1, 0]}
	home.show_letter()
	home.reply_letter(1)
	await shot("7-flower" + tail)
	home.close_camp_gift()
	await shot("8-camp-flower" + tail)
	home.open_shelf("codex")
	home.show_codex_filter("letters")
	await shot("9-codex" + tail)
	F._close(game)
	quit()
