extends SceneTree
## ACH-02 走一遍：成就页里新的九项，一项达成、三项攒到一半、其余没开始。大字档。
## 复制到 tools/ 下，用 xvfb-run godot -s 运行，参数：图存的目录 [en]
const F := preload("res://tests/ui/test_faction_specialty.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")


func _initialize() -> void:
	go.call_deferred()


func go() -> void:
	var args := OS.get_cmdline_user_args()
	var en := args.size() > 1
	root.size = Vector2i(1280, 720)
	F._close(F._game(root, {}))     # 套上界面主题
	UiText.lang = "en" if en else "zh"
	UiTheme.set_text_size(&"large")
	var f: GameFlow = W178._flow()
	f.chapters = GameFlow.load_chapters()
	f.achievement_defs = GameFlow.load_achievements()
	f.meta.feats[String(Feats.LAST_CART)] = 1
	f.meta.feat_marks = {"weathers": ["fog", "rain"], "chests": ["bell_chest"], "dishes": ["a", "b", "c"]}
	f.check_achievements()
	var camp: Control = W178._screen(f, root)
	UiText.lang = "en" if en else "zh"
	camp.show_tab("achievements")
	for s in 2:
		for i in 40:
			await process_frame
			for sc in root.find_children("*", "ScrollContainer", true, false):
				if (sc as Control).is_visible_in_tree():
					sc.scroll_vertical = 100000 if s == 1 else int(sc.get_v_scroll_bar().max_value) - 1150
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%d-achievements%s.jpg" % [args[0], s + 1, "-en" if en else ""], 0.85)
	quit()
