## P04-5 · A10 正式闭环：普通废墟里实际搜索取得带词条的清单盾 → 背包试摆（P03）留空重排并确认 → 真打一场 → 存档退出再继续 →
## 走到免费撤离点撤离 → 结算入库 → 下一局从仓库带同一件出发。另跑放弃留空和失败两条分支。
## 全程走正式的 [GameFlow]：出生、走步、事件屏选「搜索」、搜索、战利品、战前准备、撤离、结算、入库、出征；不发物、不改遭遇曲线。
## 打出来的种子、路线、物品标识、两次远征编号和账目是提测记录的依据
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Trial := preload("res://core/run/layout_trial.gd")
const PREFIX := "p04loop"


static func _listed_shield(inst: ItemInstance) -> bool:
	return inst != null and inst.def.tags.has(&"shield") and ItemAffixes.stat_of(inst.def) == &"block" and not ItemAffixes.of(inst).is_empty()


## 找一条自然路线：出生点旁边的普通搜索点，事件屏选「搜索」再搜几次（不遇敌）就翻出带词条的清单盾。
## 用和正式路线同一个 [GameFlow] 开局（同样的开局装备、角色、难度），逐个试；返回 {seed, entry, node, searches, def}；找不到空表
static func find_route(c: TestSupport.Content, kit: LoadoutDef, from_seed: int = 1, to_seed: int = 120) -> Dictionary:
	var f := Support.flow(c, PREFIX + "_find")
	f.event_defs = c.events
	var out := {}
	for seed_value in range(from_seed, to_seed):
		var probe := f.begin(c.chapter, kit, seed_value)
		if probe == null:
			continue
		var tries: Array = []
		for entry in probe.map.entry_ids:
			for nid in probe.map.neighbors(entry):
				var n := probe.map.get_node(nid)
				if n.type == &"search" and not ResourceNodes.is_resource(n):
					tries.append([entry, nid])
		for pair in tries:
			var s := f.begin(c.chapter, kit, seed_value)
			f.pick_spawn(int(pair[0]))
			f.step_to(int(pair[1]))
			if s.events.pending_event() == null or not f.choose_event(0):
				continue
			var session := s.events.current_search
			var got := {}
			var k := 1
			while session != null and session.active:
				for raw in session.last_new:
					if _listed_shield(raw as ItemInstance):
						got = {"seed": seed_value, "entry": int(pair[0]), "node": int(pair[1]), "searches": k, "def": (raw as ItemInstance).def.id}
				if not got.is_empty() or k >= 6 or not session.can_search():
					break
				session.search()
				k += 1
			if not got.is_empty() and session != null and session.encounter.is_empty():
				out = got
				break
		if not out.is_empty():
			break
	f.to_main_menu()
	Support.cleanup(PREFIX + "_find")
	return out


## 开一局，按路线走到搜索点、搜到盾、把战利品收下。返回 {flow, run, shield}；不成返回空表
## [param hp] ≤ 0 = 不改玩家基线（正式数值）
static func _start_with_shield(t: TestCase, c: TestSupport.Content, kit: LoadoutDef, route: Dictionary, keep := false, hp := 10000.0) -> Dictionary:
	var f := Support.flow(c, PREFIX, hp, null, keep)
	f.event_defs = c.events
	var run := f.begin(c.chapter, kit, int(route["seed"]))
	if run == null:
		t.check(false, "开不了局")
		return {}
	t.check(run.build_sample, "构筑小样新局（free_mode 新版）")
	f.pick_spawn(int(route["entry"]))
	t.check(f.step_to(int(route["node"])), "走上普通搜索点 %d" % int(route["node"]))
	t.eq(f.screen, GameFlow.Screen.EVENT, "停在事件屏")
	t.check(f.choose_event(0), "选「搜索」")
	var session := run.events.current_search
	var shield: ItemInstance = null
	var k := 1
	while session != null and session.active:
		for raw in session.last_new:
			f.seen_loot[(raw as ItemInstance).uid] = true     # 搜索屏的揭示动画放完 = 亮过（走开时亮过的落到地上）
			if _listed_shield(raw as ItemInstance):
				shield = raw as ItemInstance
		if shield != null or k >= int(route["searches"]):
			break
		session.search()
		k += 1
	t.not_null(shield, "第 %d 次搜索翻出带词条的 %s" % [k, String(route["def"])])
	if session != null and session.active:
		session.leave()
	Support.settle(f)
	if shield == null:
		return {}
	t.check(run.board.has_item(shield.uid) or run.storage.has_item(shield.uid), "收下了：在背包或地上")
	t.eq(String(run.item_sources.get(str(shield.uid), {}).get("source", "")), "search", "来源记为普通搜索")
	return {"flow": f, "run": run, "shield": shield}


## 留空重排：在试摆里把盾放进一只包，挑放下后包里空格最多的位置（留白要 ≥ 2），确认
static func _leave_room(t: TestCase, run: RunState, uid: int) -> int:
	var trial := Trial.new(run)
	var best := {}
	var best_free := -1
	for y in run.board.size.y:
		for x in run.board.size.x:
			for rot in 2:
				var next := trial.preview(uid, Vector2i(x, y), rot)
				if next == null or not next.has_item(uid):
					continue
				var bag := next.bag_of(uid)
				if bag == GridInventory.EMPTY_UID or next.item_count() != run.board.item_count() + (0 if run.board.has_item(uid) else 1):
					continue     # 不挤掉别的东西
				var free := BuildLayers.free_cells(next, bag)
				if free > best_free:
					best_free = free
					best = {"at": Vector2i(x, y), "rot": rot}
	t.check(not best.is_empty(), "试摆里找到一只包能放下（放下后包里空 %d 格）" % best_free)
	if best.is_empty():
		return -1
	t.check(trial.move(uid, best["at"], best["rot"]), "试摆：移进包里")
	t.check(trial.confirm(), "确认摆放")
	t.check(run.board.has_item(uid), "盾在背包里")
	return best_free


static func run_formal_loop(t: TestCase) -> void:
	t.begin("P04-5 · A10 正式闭环：搜到带词条的盾 → 留空重排 → 战斗 → 存档退出再继续 → 撤离 → 入库 → 下局带同一件出发")
	var c := NodeScreens._route_content()
	var kit := NodeScreens._kit(c)
	var route := find_route(c, kit)
	t.check(not route.is_empty(), "找到自然路线：%s" % [route])
	if route.is_empty():
		return
	var got := _start_with_shield(t, c, kit, route)
	if got.is_empty():
		Support.cleanup(PREFIX)
		return
	var f: GameFlow = got["flow"]
	var run: RunState = got["run"]
	var shield: ItemInstance = got["shield"]
	var uid := shield.uid
	var affix := ItemAffixes.of(shield).duplicate(true)
	var run_id := run.run_id
	var free := _leave_room(t, run, uid)
	var block_after := run.compile_player().item_of(uid).stats.total_of(BattleStats.BLOCK) if run.board.has_item(uid) else -1
	var base_block := StatMath.from_float(float(BattleCompiler.profile_of(shield.def, false).base_stats.get(&"block", 0.0)))
	t.check(block_after >= base_block, "编译格挡 %s ≥ 本体 %s（词条按条件生效）" % [StatMath.to_float(block_after), StatMath.to_float(base_block)])
	# 真打一场：走到最近的战斗点
	var won0 := int(run.tally["battles_won"])
	var battle := _nearest(run, &"battle")
	t.check(battle >= 0, "有走得到的战斗点 %d" % battle)
	if battle >= 0:
		Support.walk_to(f, battle, GameFlow.Screen.LOOT)
	# 战利品屏：玩家不拿（「全拿」会先往背包里塞，把留出来的空格填掉，留白词条随即休眠 —— 见 development.md 的观察）
	if f.screen == GameFlow.Screen.LOOT:
		f.discard_loot()
	Support.settle(f)
	t.eq(run.compile_player().item_of(uid).stats.total_of(BattleStats.BLOCK) if run.board.has_item(uid) else -1, block_after, "战后（没拿战利品）编译格挡不变")
	t.eq(int(run.tally["battles_won"]), won0 + 1, "打赢了一场")
	t.check(run.board.has_item(uid), "战后盾还在背包里")
	t.eq(ItemAffixes.of(shield), affix, "战后词条不变")
	# 存档退出再继续
	t.check(f.save_and_quit(), "存档退出")
	var f2 := Support.flow(c, PREFIX, 10000.0, null, true)
	f2.event_defs = c.events
	t.check(f2.continue_run(), "继续")
	var run2 := f2.run
	t.eq(run2.run_id, run_id, "同一次远征")
	var back := run2.board.get_item(uid)
	t.not_null(back, "读回来盾还在背包里（编号 %d）" % uid)
	if back == null:
		Support.cleanup(PREFIX)
		return
	t.eq(ItemAffixes.of(back), affix, "读回来词条逐字段相同")
	t.eq(run2.compile_player().item_of(uid).stats.total_of(BattleStats.BLOCK), block_after, "读回来编译格挡相同")
	# 撤离
	var target := _nearest_free_extract(run2)
	t.check(target >= 0, "有走得到的免费撤离点 %d" % target)
	if target >= 0 and run2.travel.current_id != target:
		Support.walk_to(f2, target, GameFlow.Screen.EVENT)
	if f2.screen == GameFlow.Screen.EVENT and f2.run.events.pending_event() != null:
		f2.choose_event(0)
		Support.settle(f2)
	if f2.screen != GameFlow.Screen.RESULT and not run2.is_over():
		t.check(f2.extract(), "撤离")
	t.eq(f2.screen, GameFlow.Screen.RESULT, "→ 结算")
	var result: RunResult = f2.result
	t.check(result != null and result.is_extracted(), "撤离成功")
	if result == null:
		Support.cleanup(PREFIX)
		return
	# 撤离那一刻带出的东西按棋盘顺序重排编号（1..N），按「同一种 + 词条逐字段相同」认
	var carried := result.carried.filter(func(i: ItemInstance) -> bool: return i.def == shield.def and ItemAffixes.of(i) == affix)
	t.eq(carried.size(), 1, "背出去的里有这面盾")
	var funds0 := f2.meta.funds
	f2.finish_result()
	var moved: Dictionary = f2.store_all()
	var stored: ItemInstance = null
	for raw in f2.meta.warehouse.items():
		var it := raw as ItemInstance
		if it.def == shield.def and ItemAffixes.of(it) == affix:
			stored = it
	t.not_null(stored, "仓库里有这面盾，词条相同")
	if stored == null:
		Support.cleanup(PREFIX)
		return
	t.check(TempLayers.of(stored).is_empty(), "入库后没有临时层")
	var meta_back := MetaSave.read(c.items, f2.meta_path)
	var persisted := meta_back.warehouse.get_item(stored.uid) if meta_back != null else null
	t.check(persisted != null and ItemAffixes.of(persisted) == affix, "局外存档读回来：同一件（仓库编号 %d），词条相同" % stored.uid)
	# 下一局从仓库带出发
	var seed2 := int(route["seed"]) + 1000
	var run3 := f2.begin(c.chapter, kit, seed2, [stored.uid] as Array[int])
	t.not_null(run3, "下一局出征")
	if run3 == null:
		Support.cleanup(PREFIX)
		return
	t.check(run3.run_id != run_id, "另一次远征（%s → %s）" % [run_id, run3.run_id])
	var carried_in: ItemInstance = null
	for raw in run3.board.items() + run3.storage.items():
		var it := raw as ItemInstance
		var src: Dictionary = run3.item_sources.get(str(it.uid), {})
		if String(src.get("source", "")) == "warehouse" and int(src.get("source_uid", -1)) == stored.uid:
			carried_in = it
	t.not_null(carried_in, "下局里有从仓库带出的那一件（承接：仓库 %d → 局内 %d）" % [stored.uid, carried_in.uid if carried_in != null else -1])
	if carried_in != null:
		t.eq(ItemAffixes.of(carried_in), affix, "下局词条照旧（首次的永久值）")
		t.check(TempLayers.of(carried_in).is_empty(), "临时层不带出")
		t.eq(String(run3.item_sources.get(str(carried_in.uid), {}).get("source", "")), "warehouse", "来源记为仓库")
	print("[p04-loop] 种子 %d · 出生 %d → 搜索点 %d（第 %d 次搜到 %s，局内编号 %d）· 词条 %s · 留空后包里空 %d 格 · 格挡 %s · 战斗点 %d · 撤离点 %d · 远征 %s → %s · 仓库编号 %d → 下局编号 %d · 结算价值 %d、余额 %d、入库 %s、局外资金 %d" % [
		int(route["seed"]), int(route["entry"]), int(route["node"]), int(route["searches"]), String(route["def"]), uid, JSON.stringify(affix.get("rolls", [])),
		free, StatMath.to_float(block_after), battle, target, run_id, run3.run_id, stored.uid, carried_in.uid if carried_in != null else -1,
		result.value, result.balance, str(moved), funds0])
	f2.to_main_menu()
	Support.cleanup(PREFIX)


static func run_skip_and_fail(t: TestCase) -> void:
	t.begin("P04-5 · A10 分支：放弃留空（盾留在地上）撤离不带走；失败分支盾随局丢失；两条都不进仓库")
	var c := NodeScreens._route_content()
	var kit := NodeScreens._kit(c)
	var route := find_route(c, kit)
	if route.is_empty():
		t.check(false, "找不到路线")
		return
	for branch in ["skip", "fail"]:
		var got := _start_with_shield(t, c, kit, route)
		if got.is_empty():
			continue
		var f: GameFlow = got["flow"]
		var run: RunState = got["run"]
		var shield: ItemInstance = got["shield"]
		var affix := ItemAffixes.of(shield).duplicate(true)
		if run.board.has_item(shield.uid):
			run.board.remove(shield.uid)
			run.storage.admit(shield)     # 放弃留空：这面盾不进包，留在地上
		t.check(run.storage.has_item(shield.uid), "%s：盾在地上" % branch)
		var before := f.meta.warehouse.item_count()
		if branch == "skip":
			var target := _nearest_free_extract(run)
			if target >= 0 and run.travel.current_id != target:
				Support.walk_to(f, target, GameFlow.Screen.EVENT)
			if f.screen == GameFlow.Screen.EVENT and f.run.events.pending_event() != null:
				f.choose_event(0)
				Support.settle(f)
			if f.screen != GameFlow.Screen.RESULT and not run.is_over():
				f.extract()
			t.check(f.result != null and f.result.is_extracted(), "skip：撤离成功")
		else:
			run.fail(&"time_out")
			f.resume()
			t.check(f.result != null and not f.result.is_extracted(), "fail：这一局失败")
		t.eq(f.screen, GameFlow.Screen.RESULT, "%s：→ 结算" % branch)
		if f.result != null:
			# 结算时带出的东西换成仓库编号，不能按局内编号比：按「同一种 + 词条逐字段相同」认
			t.eq(f.result.carried.filter(func(i: ItemInstance) -> bool: return i.def == shield.def and ItemAffixes.of(i) == affix).size(), 0, "%s：盾没被带出" % branch)
		f.finish_result()
		f.store_all()
		var found := 0
		for raw in f.meta.warehouse.items():
			if (raw as ItemInstance).def == shield.def and ItemAffixes.of(raw as ItemInstance) == affix:
				found += 1
		t.eq(found, 0, "%s：仓库里没有这面盾（仓库 %d → %d 件）" % [branch, before, f.meta.warehouse.item_count()])
		f.to_main_menu()
		Support.cleanup(PREFIX)


static func _nearest(run: RunState, type: StringName) -> int:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == type and not n.is_visited() and dist.has(id) and (best < 0 or int(dist[id]) < int(dist[best])):
			best = id
	return best


static func _nearest_free_extract(run: RunState) -> int:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"extract" and PaidExtracts.fee_of(n) == 0 and dist.has(id) and (best < 0 or int(dist[id]) < int(dist[best])):
			best = id
	return best

