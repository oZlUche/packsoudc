extends SceneTree
## Codex be0f3937b（P04 第三次验收）：计时工具正常运行时偶尔报 heart_break.gd:153/166「Invalid polygon data, triangulation failed」。
## 这个脚本稳定复现并对照几种节奏（不依赖 P04 的测试文件，main 上也能跑）：真游戏场景、新档跳过序章、魔法废墟进阶 12、种子 21
## （正式开局装备打第一场必输，test_p04_a1 实测），走到最近的战斗点真打一场输掉，再按场景处理战斗回放和回到地图后的劈心动画：
##   watch  看完战斗回放（停 1 秒再点继续），回地图后等劈心放完（玩家什么都不做）
##   skipreplay  战斗回放一出来就点继续，回地图后等劈心放完
##   click  回地图、劈心放到一半时点一下鼠标跳过（[method HeartBreak._gui_input]）
##   leave  回地图、劈心放到 1.0 秒（正在飞回体力条）时直接回主菜单（地图和体力条被释放），再等它放完 —— 计时工具那种推着流程走
##   step  回地图、劈心刚开始就直接往下一个点走（不等、不点），一路走下去 —— 也是计时工具那种
##   watch_scan / leave_scan  同 watch / leave，但不靠帧时机碰运气：停掉动画自己的计时，把进度从结尾前 0.06 秒到结尾按 0.0005 秒一帧一帧画
##     （120 帧）。心缩到不到 1 像素的那几帧只在落点没了的时候出现，这两组把「落点还在」和「落点没了」分开
## 每个场景前后打标记行「HBR <场景> BEGIN / END …」，引擎自己的 ERROR 打在两行之间；数报错用同目录的 heart_break_repro.sh。
## godot --path . --rendering-driver opengl3 --script res://tools/p04/heart_break_repro.gd -- watch,skipreplay,click,leave,step（xvfb-run 下）
const FlowSupport := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "hbrepro"
const SEED := 21
const LEVEL := &"ascension_12"
var g: Node = null
var flow: GameFlow = null


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	_main.call_deferred()


func _wait_sec(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## 开真游戏场景（新档、跳过剩余序章），出发页选魔法废墟、进阶 12、种子 21，把仓库里的装备拖进包，出发
func _depart() -> RunState:
	var p := FlowSupport.paths(PREFIX)
	FlowSupport.cleanup(PREFIX)
	g = (load(GAME) as PackedScene).instantiate()
	g.save_path = p["run"]
	g.meta_path = p["meta"]
	g.settings_path = p["settings"]
	root.add_child(g)
	flow = g.flow
	flow.skip_remaining_tutorials()
	for d in flow.difficulties:
		if d.id == LEVEL and d.requires_unlock != &"":
			flow.meta.grant_unlock(d.requires_unlock)
	flow.new_run()
	await _frames(3)
	var setup = g.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	setup.choose_scale(&"")
	var avail := flow.available_difficulties()
	for i in avail.size():
		if avail[i].id == LEVEL:
			setup.choose_difficulty(i)
	setup.set_run_seed(SEED)
	var stock: Array = flow.meta.warehouse.items().duplicate()
	stock.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	for raw in stock:
		var inst := raw as ItemInstance
		if not inst.def.is_bag and not inst.def.is_bullion():
			setup.carry_in(inst.uid)
	if not FlowSupport.depart(setup) or flow.run == null:
		return null
	await _wait_sec(2.0)     # 入局转场
	var map = g.base()
	if map.has_method("rules_open") and map.rules_open():
		map.close_rules()
	FlowSupport.skip_opening_pick(map, flow.run)
	flow.pick_spawn(flow.run.map.entry_ids[0])
	await _frames(5)
	return flow.run


func _nearest_battle(run: RunState) -> int:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"battle" and not n.is_visited() and dist.has(id) and (best < 0 or int(dist[id]) < int(dist[best])):
			best = id
	return best


## 一步一步走到最近的战斗点，停在战斗回放屏（每步之间让界面走几帧）。返回打的是哪个点；没打成 -1
func _walk_into_battle(run: RunState) -> int:
	var target := _nearest_battle(run)
	if target < 0:
		return -1
	var guard := 0
	while run.travel.current_id != target and guard < 20:
		guard += 1
		var dist := MapNavigator.distance_map(run.map, target)
		var best := -1
		for n in run.travel.available_moves():
			if dist.has(n) and (best < 0 or int(dist[n]) < int(dist[best])):
				best = n
		if best < 0 or not flow.step_to(best):
			return -1
		await _frames(10)
		var g2 := 0
		while GameFlow.is_overlay(flow.screen) and flow.screen != GameFlow.Screen.BATTLE and g2 < 20:
			g2 += 1
			FlowSupport.settle_one(flow)
			await _frames(5)
	return target if flow.screen == GameFlow.Screen.BATTLE else -1


func _heart() -> HeartBreak:
	var hb = g.get("_heart_break")
	return hb if hb != null and is_instance_valid(hb) else null


func _scenario(name: String) -> void:
	print("HBR %s BEGIN" % name)
	var run := await _depart()
	if run == null:
		print("HBR %s END skipped=出发失败" % name)
		return
	var lives0 := run.vitality.current
	var node := await _walk_into_battle(run)
	if node < 0:
		print("HBR %s END skipped=没打成" % name)
		g.free()
		return
	if name == "skipreplay":
		await _frames(1)
	else:
		await _wait_sec(1.0)     # 看一会儿回放
	# 回放看完：继续，一路把叠层看完回到地图（付钱选不付、事件选第一项）
	var guard := 0
	while GameFlow.is_overlay(flow.screen) and guard < 20:
		guard += 1
		FlowSupport.settle_one(flow)
		await _frames(5)
	var lost := run.vitality.current < lives0
	var hb := _heart()
	var started := hb != null
	var t0 := Time.get_ticks_msec()
	match name:
		"click":
			await _wait_sec(0.6)
			if _heart() != null:
				var mb := InputEventMouseButton.new()
				mb.button_index = MOUSE_BUTTON_LEFT
				mb.pressed = true
				_heart()._gui_input(mb)
		"leave":
			await _wait_sec(1.0)
			flow.to_main_menu()
		"watch_scan", "leave_scan":
			await _wait_sec(0.3)
			if name == "leave_scan":
				flow.to_main_menu()
				await _frames(2)
			var h := _heart()
			if h != null:
				if h._tween != null:
					h._tween.kill()
				var widget_ok := is_instance_valid(h._widget)
				var goal := h._target()
				var v := HeartBreak.total_sec() - 0.06
				while v <= HeartBreak.total_sec() and is_instance_valid(h) and not h.is_queued_for_deletion():
					h._set_t(v)
					await process_frame
					v += 0.0005
				print("HBR %s SCAN widget_valid=%s goal_size=%s" % [name, widget_ok, goal.size])
				if is_instance_valid(h):
					h.skip()
			else:
				print("HBR %s SCAN no_heart" % name)
		"step":
			await _frames(2)
			var target := _nearest_battle(run) if not run.is_over() else -1
			if target >= 0:
				FlowSupport.walk_to(flow, target)
	await _wait_sec(HeartBreak.total_sec() + 1.0)
	print("HBR %s END node=%d lost=%s lives=%d→%d heart_started=%s heart_left=%s ms=%d screen=%s" % [name, node, lost, lives0,
		run.vitality.current if is_instance_valid(run) else -1, started, _heart() != null, Time.get_ticks_msec() - t0, GameFlow.Screen.keys()[flow.screen]])
	g.free()
	g = null
	await _frames(3)


func _main() -> void:
	var a := OS.get_cmdline_user_args()
	var names: PackedStringArray = (a[0] if a.size() > 0 else "watch,skipreplay,click,leave,step").split(",")
	for n in names:
		await _scenario(n)
	FlowSupport.cleanup(PREFIX)
	print("HBR DONE")
	quit(0)
