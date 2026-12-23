extends SceneTree
## EVENT-MORE-01 走一遍：三张图各开一局，把六则事件逐个挂到第一步能走到的点，走进去截图、选一项。
## 复制到 tools/ 下，用 xvfb-run godot -s 运行；图存在 user://eventmore/
const TF := preload("res://tests/ui/test_live_star_09.gd")
const OUT := "user://eventmore/"
const ROWS := [["clockwork_hourglass", "event_clock_choir", 0], ["clockwork_hourglass", "event_clock_ledger", 1],
	["sunken_mine", "event_mine_lunch", 0], ["sunken_mine", "event_mine_bell", 1],
	["frozen_ford", "event_ford_sled", 0], ["frozen_ford", "event_ford_mark", 1]]
var game


func _initialize() -> void:
	go.call_deferred()


func shot(label: String, wait: int = 14) -> void:
	for i in wait:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + label + ".png")
	print("图：", label)


func calm() -> void:
	var b = game._base
	if b.has_method("_drop_level_pick"):
		b._drop_level_pick()
	if b.has_method("notice_layer"):
		b.notice_layer().visible = false
	for c in root.find_children("*", "CoachOverlay", true, false):
		for i in 6:
			if is_instance_valid(c) and not c.is_queued_for_deletion():
				c.next()


func go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = TF._game(root)
	var flow: GameFlow = game.flow
	for row in ROWS:
		flow.meta.grant_unlock(StringName("main:" + String(row[0])))
		var run := flow.begin(flow.chapter_of(StringName(row[0])), null, 7)
		flow.pick_spawn(run.map.entry_ids[0])
		var lv := LevelModule.of(run)
		while lv.pending() > 0:
			lv.pick(0)
		var to: int = run.travel.available_moves()[0]
		run.map.get_node(to).type = &"event"
		run.map.get_node(to).content = {"event": row[1]}
		var before := [run.wallet.balance, run.vitality.current, run.travel.clock.total]
		flow.step_to(to)
		await shot(row[1], 70)
		flow.choose_event(row[2])
		await shot(String(row[1]) + "-after", 50)
		print(row[1], "：选 ", int(row[2]) + 1, "，钱 / 体力 / 倒计时 ", before, " → ", [run.wallet.balance, run.vitality.current, run.travel.clock.total], "，地上 ", run.storage.items().map(func(x: ItemInstance) -> String: return Names.of(x.def)))
		if row[1] == "event_clock_ledger":
			while flow.screen == GameFlow.Screen.EVENT and run.events.pending_event() != null:
				flow.choose_event(0)
			flow.resume()
			calm()
			await shot("ledger-slate", 50)
		run.fail(&"defeat")
		flow._flush()
		flow.finish_result()
	quit()
