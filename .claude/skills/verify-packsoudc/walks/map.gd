## 专项：地图屏 —— 出生点、背包开合、沿路线走一步。见 features/map.md
extends "res://.claude/skills/verify-packsoudc/walks/_base.gd"


func exercise() -> void:
	var found := await boot_run(&"battle")
	if found.is_empty():
		return
	var map = game.base()
	if not expect(map.screen == GameFlow.Screen.MAP, "开局后在地图屏"):
		return
	await capture("01-map-spawn")
	map.toggle_bag()
	await settle()
	if not expect(map.bag_open(), "背包叠在地图上"):
		return
	await capture("02-bag-open")
	map.toggle_bag()
	await settle()
	if not expect(not map.bag_open(), "背包收起"):
		return
	var run: RunState = flow.run
	var from := run.travel.current_id
	var to := -1
	for n in run.travel.available_moves():     # 挑一个不是战斗的邻点，战斗归 battle.gd
		if run.map.get_node(n).type != &"battle":
			to = n
			break
	if to < 0:
		to = int(found["next"])
	print("VERIFY_INFO 从 ", from, " 走到 ", to, "（", run.map.get_node(to).type, "）")
	if not expect(map.step(to), "点邻点开始走"):
		return
	await capture("03-walking")
	for i in 300:     # 一步 0.6–1.6 秒，最多等 5 秒
		if game.overlay() != null or run.travel.current_id == to:
			break
		await process_frame
	await capture("04-arrived")
	if not expect(run.travel.current_id == to, "棋子到了目标点"):
		return
	print("VERIFY_INFO 到达后叠层屏 = ", overlay_screen())
	done()
