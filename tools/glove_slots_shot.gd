## 手套、断弦的增益槽截图：点中画出四周的格位，真吃到效果的那格亮着，旁边是说明
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --fixed-fps 60 --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/glove_slots_shot.gd -- <输出目录> <zh|en>
extends "res://tools/bag_pack_04_shot.gd"


func _go() -> void:
	await process_frame
	var game: Node = Ui.open_game(root, {})
	UiText.lang = _lang
	var f: GameFlow = game.flow
	NodeTrial.enter(f, {"kind": "battle", "id": "raider", "items": "knife", "seed": 3})
	await _quiet(90)     # 等开场转到战前屏
	var o := Vector2i.ZERO
	for id: StringName in [&"rope_gloves", &"falconer_glove", &"echo_gloves", &"snapped_string"]:
		_lay(f.run, [[&"bag_leather", o], [&"bag_leather", Vector2i(3, 0)], [&"knife", o], [id, Vector2i(1, 0)], [&"knife", Vector2i(3, 0)],
			[&"pet_ember_pup", Vector2i(1, 2)] if id != &"snapped_string" else [&"knife", Vector2i(2, 0)]])
		await _quiet(20)
		for hover in [false, true]:     # 先只看格位，再看说明
			for view: InventoryView in root.find_children("*", "InventoryView", true, false):
				if view.inventory == f.run.board and view.is_visible_in_tree():
					root.warp_mouse(view.get_global_transform_with_canvas() * (Vector2(1.5, 0.5) * view.cell_px) if hover else Vector2(800, 880))
					await _quiet(50)
					view.focused = Ui.of_board(f.run.board, id)
					view.queue_redraw()
			await _shot(String(id) + ("_tip" if hover else "_slots"), 4)
	quit()


## 等几帧不画（省时间，要配 --fixed-fps 60；游戏里用上 GPU 粒子就得拿掉）
func _quiet(frames: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in frames:
		await process_frame
	RenderingServer.render_loop_enabled = true
