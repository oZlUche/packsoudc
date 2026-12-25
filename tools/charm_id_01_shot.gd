## CHARM-ID-01 截图：蒙尘的护符和鉴定好的护符的悬浮窗、开出来的那张、集市左列的鉴定摊、付钱前后
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/charm_id_01_shot.gd -- <输出目录> <zh|en>
extends "res://tools/bag_pack_04_shot.gd"

const Camp := preload("res://tests/ui/test_camp_tidy_01.gd")


func _point(f: GameFlow, at: Vector2) -> void:
	for view: InventoryView in root.find_children("*", "InventoryView", true, false):
		if view.inventory == f.run.board and view.is_visible_in_tree():
			root.warp_mouse(view.get_global_transform_with_canvas() * (at * view.cell_px))


func _go() -> void:
	await process_frame
	var game: Node = Ui.open_game(root, {})
	UiText.lang = _lang
	var f: GameFlow = game.flow
	NodeTrial.enter(f, {"kind": "battle", "id": "raider", "items": "knife", "seed": 3})
	_lay(f.run, [[&"bag_leather", Vector2i.ZERO], [&"bag_leather", Vector2i(3, 0)], [&"dusty_charm_2", Vector2i(1, 0)], [&"knife", Vector2i.ZERO],
		[&"old_charm_3", Vector2i(4, 0)], [&"knife", Vector2i(3, 0)]])
	var found := f.run.board.get_item(f.run.board.cell_uid(Vector2i(4, 0)))
	found.state[OldCharm.KEY] = {"shape": 0, "rolls": [{"id": "damage", "step": 2, "side": 3}, {"id": "block", "step": 1, "side": 1}, {"id": "hp", "step": 0, "side": 0}]}
	await _shot("prep", 30)
	_point(f, Vector2(1.5, 0.5))
	await _shot("tip_dusty", 60)
	root.warp_mouse(Vector2(800, 20))
	await _shot("prep", 20)
	_point(f, Vector2(4.5, 0.5))
	await _shot("tip_found", 60)
	root.warp_mouse(Vector2(800, 20))
	var dusty := f.run.board.get_item(f.run.board.cell_uid(Vector2i(1, 0)))
	OldCharm.identify(f.run.board, dusty, OldCharm.result(dusty, OldCharm.ATTACK, OldCharm.ATTACK), f.items)
	f._go(GameFlow.Screen.MAP)
	f.run.change_news.append({"inst": dusty, "was": f.items.get_def(&"dusty_charm_2"), "gifts": [] as Array[ItemInstance], "title": UiText.t("old_charm.title")})
	f.run.item_changed.emit()
	await _shot("popup", 60)
	Camp.open_up(f)
	f.run = null
	f.meta.funds = 300
	for old: ItemInstance in f.meta.warehouse.items():
		ItemInstance.reserve_uid_above(old.uid)
	for i in 4:
		var it := ItemInstance.create(f.items.get_def(OldCharm.DUSTY[[0, 1, 1, 2][i]]))
		OldCharm.seed_it(it, 1000 + i * 77, true)
		f.meta.warehouse.admit(it)
	f.show_meta("market")
	await _shot("market", 60)
	var stall: CharmStallModal = game.base()._market.open_charms()
	await _shot("stall", 40)
	stall.pay_keys[2].pressed.emit()
	await _shot("offers", 40)
	stall.keep_keys[0].pressed.emit()
	await _shot("after", 40)
	quit()
