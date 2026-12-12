## 专项：营地（局外）—— 新游戏跳过教程后进营地，逐个点左侧页签。见 features/camp.md
extends "res://.claude/skills/verify-packsoudc/walks/_base.gd"


func exercise() -> void:
	GameDirector.fades_allowed = false
	boot()
	flow.start_new_game()
	flow.choose_event(0)
	await settle()
	if not expect(game.base().tutorial_ask_open(), "新游戏后弹出教程询问"):
		return
	game.base().decline_tutorial()
	flow.show_meta()
	await settle(20)
	var camp = game.base()
	if not expect(camp.screen == GameFlow.Screen.META, "进了营地"):
		return
	await capture("00-camp-" + camp.tab())
	var n := 1
	for key in camp._tab_btns:
		var b: Button = camp._tab_btns[key]
		if not b.is_visible_in_tree() or b.disabled:
			print("VERIFY_INFO 页签 ", key, " 现在点不了（未解锁或隐藏）")
			continue
		await click(b)
		await capture("%02d-camp-%s" % [n, key])
		n += 1
		if not expect(camp.tab() == key or camp.page() == key, "点【%s】后切到这一页（现在 %s）" % [key, camp.tab()]):
			return
	done()
