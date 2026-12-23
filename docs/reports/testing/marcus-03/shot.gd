## MARCUS-03 截图：真实开局的马库斯背包面板，拿了旗手、手上拖着刀时授勋位描金框。
## 复制到 tools/_walk_m03.gd 后 `xvfb-run -a godot -s res://tools/_walk_m03.gd -- <输出.png>`
extends SceneTree

const M := preload("res://tests/run/test_marcus_award.gd")
const C256 := preload("res://tests/run/test_characters_256.gd")
const Panel_ := preload("res://ui/game/inventory_panel.gd")


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var c: TestSupport.Content = C256._content()
	var f: GameFlow = M._board(c, "m03shot")
	var run := f.run
	M._take(run, M.BANNER)
	M._put(c, run, &"knife", Vector2i(3, 0))
	var panel = Panel_.new()
	panel.setup(run, ThemeDB.fallback_font)
	root.add_child(panel)
	for i in 5:
		await process_frame
	var knife := c.items.get_def(&"knife")
	panel.board_view.set_preview(knife.cells_rotated(0), Vector2i(6, 2), true)
	for i in 5:
		await process_frame
	print("授勋位 ", panel.board_view.award_cell(), " 截图 ", root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]))
	quit()
