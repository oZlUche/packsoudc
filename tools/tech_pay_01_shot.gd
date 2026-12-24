## TECH-PAY-01 截图：科技页的兽材那一行 —— 手里有原来那种、只有别种
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/tech_pay_01_shot.gd -- <输出目录> <zh|en>
extends "res://tools/bag_pack_04_shot.gd"

const Camp := preload("res://tests/ui/test_camp_tidy_01.gd")


func _go() -> void:
	await process_frame
	var game: Node = Ui.open_game(root, {})
	UiText.lang = _lang
	var f: GameFlow = game.flow
	Camp.open_up(f)
	f.meta.funds = 3000
	f.meta.tech_levels.merge({"endurance": 1, "hauling": 2}, true)
	for id: StringName in [&"molten_scale", &"bonesplit_claw", &"tanned_leather", &"tanned_leather", &"hardwood_plank"]:
		f.meta.warehouse.admit(ItemInstance.create(f.items.get_def(id), 0))
	f.show_meta("tech")
	for i in 60:
		await process_frame
	var panel: Control = game.base().tech_panel()
	panel.select(&"hauling")
	await _shot("other", 30)
	for i in 2:
		f.meta.warehouse.admit(ItemInstance.create(f.items.get_def(&"thunder_plume"), 0))
	f.meta.changed.emit()
	await _shot("same", 30)
	quit()
