## CHARM-01 截图：开战前纸符贴给谁、悬浮窗、战斗里贴上、铁匠铺写符
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/charm_01_shot.gd -- <输出目录> <zh|en>
extends "res://tools/bag_pack_04_shot.gd"

const Camp := preload("res://tests/ui/test_camp_tidy_01.gd")


func _go() -> void:
	await process_frame
	var game: Node = Ui.open_game(root, {})
	UiText.lang = _lang
	var f: GameFlow = game.flow
	NodeTrial.enter(f, {"kind": "battle", "id": "raider", "items": "knife", "seed": 3})
	var o := Vector2i.ZERO
	_lay(f.run, [[&"bag_leather", o], [&"bag_leather", Vector2i(4, 0)], [&"charm_haste", o], [&"charm_guard", Vector2i(1, 0)], [&"salve", Vector2i(1, 1)],
		[&"charm_blank", Vector2i(2, 0)], [&"knife", Vector2i(2, 1)], [&"charm_seal", Vector2i(4, 0)], [&"round_shield", Vector2i(4, 1)], [&"charm_double", Vector2i(6, 0)]])
	await _shot("prep", 60)
	for view: InventoryView in root.find_children("*", "InventoryView", true, false):
		if view.inventory == f.run.board and view.is_visible_in_tree():
			root.warp_mouse(view.get_global_transform_with_canvas() * (Vector2(2.5, 0.5) * view.cell_px))
	await _shot("tip", 60)
	root.warp_mouse(Vector2(800, 20))
	f.start_battle()
	await _shot("battle", 130)
	Camp.open_up(f)
	f.meta.funds = 3000
	for id: StringName in [&"crystal_shards", &"linen_bolt", &"crystal_shards"]:
		f.meta.warehouse.admit(ItemInstance.create(f.items.get_def(id), 0))
	f.run = null
	f.show_meta("smithy")
	for i in 30:
		await process_frame
	var panel: Control = game.base()._smithy
	panel.show_group("charm")
	panel.open_recipe(&"smith_charm_haste")
	await _shot("smithy", 60)
	quit()
