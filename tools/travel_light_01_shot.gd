## TRAVEL-LIGHT-01 截图：战前那排签的负重 —— 学了扛重没过线、过了线、没学
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/travel_light_01_shot.gd -- <输出目录> <zh|en>
extends "res://tools/bag_pack_04_shot.gd"


func _go() -> void:
	await process_frame
	var game: Node = Ui.open_game(root, {})
	UiText.lang = _lang
	var f: GameFlow = game.flow
	NodeTrial.enter(f, {"kind": "battle", "id": "raider", "items": "knife", "seed": 3})
	await _shot("plain", 60)
	f.run.meta_buffs.append(&"tech_hauling_2")
	f.run.refresh_encumbrance()
	f.run.board.touch()
	f._go(f.screen, f._prebattle_payload())
	await _shot("light")
	var who := f.run.character.duplicate() as CharacterDef
	who.weight_capacity = 2
	f.run.set_character(who)
	f._go(f.screen, f._prebattle_payload())
	await _shot("over")
	quit()
