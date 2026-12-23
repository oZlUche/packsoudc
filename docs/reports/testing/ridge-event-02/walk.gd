extends SceneTree
## RIDGE-EVENT-02 走一遍：真实开一局雷鸣山径，走进挂着新事件的点，看选项、选一项、看结果。
## 复制到 tools/ 下，用 xvfb-run godot -s 运行；图存在 user://ridge02/
const LS := preload("res://tests/ui/test_live_star_09.gd")
const OUT := "user://ridge02/"


func _initialize() -> void:
	go.call_deferred()


func shot(label: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + label + ".png")


func go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var game = LS._game(root)
	var flow: GameFlow = game.flow
	flow.meta.grant_unlock(&"main:thunder_ridge")     # 前一张主图当作打过
	var ch: ChapterDef = flow.chapters.filter(func(c: ChapterDef) -> bool: return c.id == &"thunder_ridge")[0]
	var seeds := {&"event_ridge_rods": 0, &"event_ridge_hut": 0, &"event_ridge_kite": 0}
	for p_seed in range(1, 30):     # 自然生成的图里找得到它们
		var run := flow.begin(ch, null, p_seed)
		if run == null:
			continue
		for id in run.map.node_ids():
			var eid := StringName(String(run.map.get_node(id).content.get("event", "")))
			if seeds.has(eid) and seeds[eid] == 0:
				seeds[eid] = p_seed
				print("%s：种子 %d 的图上，第 %d 点" % [eid, p_seed, id])
		if seeds.values().all(func(v: int) -> bool: return v > 0):
			break
	for eid: StringName in seeds:
		var run := flow.begin(ch, null, 7)
		if run == null:
			break
		flow.pick_spawn(run.map.entry_ids[0])
		var lv := LevelModule.of(run)
		while lv.pending() > 0:
			lv.pick(0)
		var to: int = run.travel.available_moves()[0]
		var n := run.map.get_node(to)
		n.type = &"event"
		n.content = {"event": String(eid)}
		run.vitality.current = run.vitality.maximum - 1
		flow.step_to(to)
		await shot(String(eid) + "-1")
		for i in 3:
			var st := run.events.option_state(i)
			print("  %d %s %s" % [i, TextTemplate.render(run.events.pending_event().options[i].label, run.events.option_params(i)) if run.events.pending_event() != null else "没有待选事件", "" if st.get("ok", false) else "【灰】" + String(st.get("why", ""))])
		flow.choose_event(0 if eid != &"event_ridge_kite" else 2)
		await shot(String(eid) + "-2")
	quit()
