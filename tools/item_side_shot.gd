## 指着一边的道具（[ItemSide]）截图：纸符、瓶罐、矿灯、灯钩朝四个方向，小箭头跟着转
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/item_side_shot.gd -- <输出目录> <zh|en>
extends "res://tools/bag_pack_04_shot.gd"


func _go() -> void:
	await process_frame
	var game: Node = Ui.open_game(root, {})
	UiText.lang = _lang
	var f: GameFlow = game.flow
	NodeTrial.enter(f, {"kind": "battle", "id": "raider", "items": "knife", "seed": 3})
	var o := Vector2i.ZERO
	_lay(f.run, [[&"bag_leather", o], [&"bag_leather", Vector2i(4, 0)], [&"charm_seal", o], [&"round_shield", Vector2i(0, 1)],
		[&"acid_vial", Vector2i(2, 2), 3], [&"miners_lamp", Vector2i(2, 0), 2], [&"charm_haste", Vector2i(4, 1), 3], [&"knife", Vector2i(5, 1)], [&"acid_vial", Vector2i(6, 1), 3]])
	await _shot("prep", 60)
	for view: InventoryView in root.find_children("*", "InventoryView", true, false):
		if view.inventory == f.run.board and view.is_visible_in_tree():
			root.warp_mouse(view.get_global_transform_with_canvas() * (Vector2(4.5, 1.5) * view.cell_px))
	await _shot("tip", 60)
	quit()
