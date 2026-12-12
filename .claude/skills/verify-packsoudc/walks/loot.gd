## 专项：战利品 —— 打完一场后快速搜索、全部拿走、背包里真的多了东西、回地图。见 features/loot.md
extends "res://.claude/skills/verify-packsoudc/walks/_base.gd"


func exercise() -> void:
	var found := await boot_run(&"battle", 10000.0)
	if found.is_empty():
		return
	game.base().step(int(found["next"]))
	for i in 300:
		if overlay_screen() == GameFlow.Screen.PREBATTLE:
			break
		await process_frame
	if not expect(overlay_screen() == GameFlow.Screen.PREBATTLE and game.overlay().start_battle(), "进战斗"):
		return
	await settle()
	var screen = game.overlay()
	screen.view().skip_to_end()
	await settle(30)
	screen.proceed()
	await settle()
	if not expect(overlay_screen() == GameFlow.Screen.LOOT, "战斗后是战利品屏"):
		return
	var loot = game.overlay()
	await capture("01-loot-silhouettes")
	if not expect(loot.loot_view().unrevealed_count() > 0, "一开始是剪影（还没搜）"):
		return
	loot.skip_reveal()
	await settle()
	if not expect(loot.loot_view().unrevealed_count() == 0, "快速搜索后全亮"):
		return
	await capture("02-loot-revealed")
	var before := _bag_count()
	loot.take_all()
	await settle()
	var after := _bag_count()
	print("VERIFY_INFO 背包物品 ", before, " → ", after)
	await capture("03-loot-taken")
	if not expect(after > before, "全部拿走后背包里的东西变多"):
		return
	loot.to_map()
	await settle()
	if not expect(game.overlay() == null and game.base().screen == GameFlow.Screen.MAP, "关掉战利品回到地图"):
		return
	await capture("04-back-to-map")
	done()


func _bag_count() -> int:
	var run: RunState = flow.run
	return run.board.item_count() + (run.storage.items().size() if run.storage != null else 0)
