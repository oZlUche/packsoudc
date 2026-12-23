extends SceneTree
## KIT-02 走一遍：真实开局 → 走路攒步 → 测距 → 打赢野兽后拓印 → 夹牌重选 → 借经尺分光。
## 复制到 tools/ 下，用 xvfb-run godot -s 运行；图存在 user://kit02/
const K2 := preload("res://tests/run/test_kit_02.gd")
const K1 := preload("res://tests/run/test_kit_01.gd")
const LS := preload("res://tests/ui/test_live_star_09.gd")
const Support := preload("res://tests/run/flow_support.gd")
const OUT := "user://kit02/"


func _initialize() -> void:
	go.call_deferred()


## 收掉和本卡无关的提示、教练层、欠着的选牌
func tidy(game, run: RunState, map) -> void:
	if not game.flow.meta.coach_seen.has("level_pick"):
		game.flow.meta.coach_seen.append("level_pick")
	var lv := LevelModule.of(run)
	for i in 30:
		if lv.pending() > 0:
			lv.pick(0)
	map._drop_level_pick()
	if map.coach() != null:
		map.coach().queue_free()
	map.notice_layer().visible = false


func shot(label: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + label + ".png")
	print("shot ", label)


## 从背包面板的按钮里点一项（和玩家点的是同一条路）
func press(map, inst: ItemInstance, prefix: String) -> String:
	if map.bag_panel() == null:
		map.toggle_bag()
	for a in map.bag_panel().board_actions(inst.uid):
		if String(a.id).begins_with(prefix):
			if a.reason != "" and not a.enabled:
				return "灰：%s" % a.reason
			a.run.call()
			return "点了「%s」" % a.label
	return "没有这一项"


func bags(run: RunState) -> void:
	for raw in run.board.items().duplicate():
		run.board.remove(raw.uid)
	for i in 3:
		run.board.try_add(ItemInstance.create(run.items.get_def(&"bag_leather")), true)


func close_bag(map) -> void:
	if map.bag_panel() != null:
		map.toggle_bag()


func go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var game = LS._game(root)
	var flow: GameFlow = game.flow
	var ch: ChapterDef = flow.chapters.filter(func(c: ChapterDef) -> bool: return c.id == &"free_mode")[0]
	var run := flow.begin(ch, null, 11)
	flow.pick_spawn(run.map.entry_ids[0])
	var map = game.base()
	bags(run)
	var tools := KitModule.of(run).tools
	var wheel := K1._put(run, &"survey_wheel_4")
	var plate := K1._put(run, &"track_plate_3")
	print("测距轮一开始：", press(map, wheel, "wheel"))
	close_bag(map)
	# 只为走得动：路上的点先清空，随机点和野兽点留着
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"random" and tools.beast_at(n) == &"" and n.type != &"extract":
			n.type = &"junction"
			n.content = {}
	var steps := 0
	while steps < 40 and tools.wheel_why() != "":
		var next := -1
		for id: int in run.travel.available_moves():
			var n := run.map.get_node(id)
			if n.type == &"junction" and not run.travel.arrivals.has(id):
				next = id
				break
		if next < 0:     # 走进死角：把相邻的一个没走过的点也清空
			for id: int in run.travel.available_moves():
				if not run.travel.arrivals.has(id) and run.map.get_node(id).type != &"extract":
					next = id
					run.map.get_node(id).type = &"junction"
					run.map.get_node(id).content = {}
					break
		if next < 0 or not flow.step_to(next):
			print("走不动了 ", next)
			break
		steps += 1
	print("走了 %d 步，攒了 %d，%s" % [steps, tools.wheel_steps, tools.wheel_why()])
	map = game.base()
	tidy(game, run, map)
	print("测距：", press(map, wheel, "wheel"), " ", tools.marks())
	# 拓印：脚下当成刚打赢野兽的点（真打一场由 test_kit_02 和战斗测试覆盖）
	var here := run.current_node()
	here.type = &"battle"
	here.content["enemy"] = "flame_wolf"
	run.events.battle_finished.emit(here, BattleResult.new(), true)
	print("拓印：", press(map, plate, "plate"), " ", tools.marks())
	print("再拓：", press(map, plate, "plate"))
	close_bag(map)
	tidy(game, run, map)
	map._refresh_hud()
	await shot("map-marks")
	# 夹牌重选
	var folder := K1._put(run, &"scripture_folder_4")
	run.faith_rerolls = 2
	var lv := LevelModule.of(run)
	lv.gain(float(lv.rules().total_for(3)), LevelModule.SRC_BATTLE)
	while lv.current_pick().get("qual", false):     # 先把欠的质变选掉，摆出普通选牌
		lv.pick(0)
	if not map.level_pick_open():
		map.show_level_pick()
	var pick: LevelPickPanel = map.level_pick_panel()
	print("选牌窗 ", pick != null)
	pick.rebuild()
	print("夹之前 ", lv.offer_ids, " 抄经夹键 ", pick._folder.visible, " ", folder != null)
	pick._folder.pressed.emit()
	pick.choose(1)
	await shot("folder-held")
	pick._reroll.pressed.emit()
	print("重选后 ", lv.offer_ids, " 剩重选 ", lv.rerolls_left())
	await shot("folder-after")
	# 分光镜：背包里摆上经尺、磨刀石、火晶、金档分光镜
	map._drop_level_pick()
	run.board.clear()
	var ruler := ItemInstance.create(run.items.get_def(&"bag_star_ruler"))
	ruler.state["star_loan"] = true
	run.board.place(ruler, Vector2i.ZERO)
	ruler.set_pinned(true, true)
	run.star_core.borrow(ruler.uid)
	var stone := ItemInstance.create(run.items.get_def(&"whetstone"))
	var fire := ItemInstance.create(run.items.get_def(&"fire_crystal"))
	print("摆上 ", run.board.place(stone, Vector2i(0, 0)), run.board.place(fire, Vector2i(1, 0)))
	var prism := K1._put(run, &"split_prism_4", Vector2i.ZERO, "found", fire)
	print("分光镜挨着火晶 ", prism != null)
	close_bag(map)
	print("分光：", press(map, fire, "prism_A"), " ", tools.tip_line(fire))
	run.board.remove(prism.uid)
	print("拿开：", tools.tip_line(fire))
	quit()
