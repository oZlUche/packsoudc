## 专项：新游戏 → 教程询问 → 出征准备三页（角色、装备、地图）。见 features/setup.md
extends "res://.claude/skills/verify-packsoudc/walks/_base.gd"


func exercise() -> void:
	boot()
	flow.start_new_game()
	flow.choose_event(0)
	await capture("01-tutorial-ask")
	if not expect(game.base().tutorial_ask_open(), "新游戏后弹出教程询问"):
		return
	game.base().decline_tutorial()
	flow.new_run()
	var setup = game.base()
	await capture("02-character")
	if not expect(setup.next_page(), "角色页 → 装备页"):
		return
	await capture("03-kit")
	if not expect(setup.next_page(), "装备页 → 地图页"):
		return
	await capture("04-map")
	done()
