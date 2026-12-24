## NOTE-04 走查：五张新委托在委托页上的卡。复制到 tools/_walkn.gd 再跑：
##     xvfb-run -a -s "-screen 0 1280x720x24" godot --path . -s res://tools/_walkn.gd -- <输出目录> [en] [large]
extends SceneTree

const Star := preload("res://tests/ui/test_live_star_09.gd")
const N4 := preload("res://tests/run/test_note_04.gd")
var _args := OS.get_cmdline_user_args()


func _initialize() -> void:
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false
	_go.call_deferred()


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _go() -> void:
	var game: Node = Star._game(root)
	var flow: GameFlow = game.flow
	UiText.lang = "en" if _args.has("en") else "zh"
	flow.settings.language = UiText.lang
	if _args.has("large"):
		flow.settings.set("text_size", "large")
	var nav := root.get_node_or_null("DevNav")
	if nav != null:
		nav.set("visible", false)
	var book := flow.meta.commissions
	for d in Commissions.defs():
		if Commissions.is_story(d) and not N4.ALL.has(d.id) and d.id != N4.ROAD:
			book.entries[String(d.id)] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 1, "pick": "", "seq": 0}
	for f in Commissions.factions():
		book.rep[String(f.id)] = 25
		book.arrived[String(f.id)] = 1
	N4._find_places(flow)
	flow.sync_commissions()
	flow.show_meta()
	await _wait(10)
	var meta: Node = game.base()
	meta.show_tab("commissions")
	for _i in 8:     # 营地里弹的介绍都点掉
		await _wait(6)
		for b in root.find_children("*", "BaseButton", true, false):
			if b.is_visible_in_tree() and "text" in b and String(b.text) in ["知道了", "Got it", "OK"]:
				b.pressed.emit()
				break
	await _wait(20)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_args[0], "_".join(_args.slice(1)) if _args.size() > 1 else "zh"], 0.9)
	print("→ 委托页")
	quit()
