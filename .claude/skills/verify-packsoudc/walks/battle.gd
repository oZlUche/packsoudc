## 专项：战前准备 → 开战 → 看完战斗。见 features/battle.md
## 玩家生命调到 10000，保证这一场能打完、打赢（验证的是流程，不是数值）。
extends "res://.claude/skills/verify-packsoudc/walks/_base.gd"


func exercise() -> void:
	var found := await boot_run(&"battle", 10000.0)
	if found.is_empty():
		return
	var map = game.base()
	if not expect(map.step(int(found["next"])), "走上战斗点"):
		return
	for i in 300:
		if overlay_screen() == GameFlow.Screen.PREBATTLE:
			break
		await process_frame
	if not expect(overlay_screen() == GameFlow.Screen.PREBATTLE, "战前准备屏叠上来"):
		return
	var pre = game.overlay()
	if not expect(pre.enemy_view() != null and pre.enemy_view().inventory != null, "画着对手的棋盘"):
		return
	await capture("01-prebattle")
	if not expect(pre.start_battle(), "点开战"):
		return
	await settle()
	if not expect(overlay_screen() == GameFlow.Screen.BATTLE, "战斗回放叠上来"):
		return
	var screen = game.overlay()
	var view: BattleView = screen.view()
	view.release(BattleView.HOLD_INTRO)
	view.release(BattleView.HOLD_COACH)
	await settle(90)
	await capture("02-battle-mid")
	view.skip_to_end()
	await settle(30)
	await capture("03-battle-end")
	if not expect(screen.verdict_shown(), "战斗结束，结果牌出现"):
		return
	screen.proceed()
	await settle()
	print("VERIFY_INFO 战斗后叠层屏 = ", overlay_screen(), "（", GameFlow.Screen.LOOT, " = 战利品）")
	if not expect(not flow.run.is_over(), "这一局没有结束（打赢了）"):
		return
	done()
