## MOD-617：初种「继续培育 / 采摘」之后同一个窗接着摆下一批牌，旧的一下点击会不会落到下一批上（方法调用这一半 + 副本隔离；
## 真实引擎输入、命中位置、时间线与截图在 tools/mod_617_click_frames.gd）。
## 样例与 MOD-604 相同：老玩家存档（万神院、自然之神、声望 100、【禁用】1 级），开局屏「进攻」那套，开局质变拿【初种】，
## 往深走到第一次普通升级。初种「待选」这一下是【直接置位】（这套出装每场新生 0 层，自然长不到），单列；其余走正式流程。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_617"
const CHAPTER := &"free_mode"
const SEEDS := 12
const PRESET := "preset_offense"
const GOD := &"nature"
const REP := 100
const MAX_STEPS := 14


static func open(root: Window) -> Array:
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = String(p["run"])
	game.meta_path = String(p["meta"])
	game.settings_path = String(p["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	Support.pass_tutorials(flow)
	flow.meta.commissions.arrived[String(Pantheon.FACTION)] = 0     # 老玩家：万神院到了
	flow.meta.commissions.rep[String(Pantheon.FACTION)] = REP     # 声望够出【重选】【跳过】
	Pantheon.unlock(flow.meta, GOD)
	flow.choose_god(GOD)
	flow.meta.tech_levels["level_remove"] = 1     # 局外科技【禁用】1 级
	var dir := DirAccess.open(CoachOverlay.DIR)
	if dir != null:
		for f in dir.get_files():
			if f.ends_with(".json") and not flow.meta.coach_seen.has(f.get_basename()):
				flow.meta.coach_seen.append(f.get_basename())     # 老玩家：讲解都看过（讲解层会挡点击）
	GameDirector.fades_allowed = false
	if flow.settings != null:
		flow.settings.ui_fades = false
		flow.settings.leave_ground_warn = false
	return [game, flow]


static func depart(game, flow: GameFlow, run_seed: int):
	flow.next_run_seed = run_seed
	flow.new_run()
	var setup = game.base()
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == CHAPTER:
			setup.choose_chapter(gi)
	var sets: Array = setup._preset_list()
	for k in sets.size():
		if String((sets[k] as LoadoutDef).id) == PRESET:
			setup.choose_preset(k)
	setup.select_faith(&"nature")     # 玩家在开局屏挑「进攻」那套（免费、带武器）；默认「不带」棋盘上没有武器
	if not Support.depart(setup) or flow.run == null:
		return null
	var map = game.base()
	if flow.run.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(flow.run.map.entry_ids[0])
	var lv := LevelModule.of(flow.run)
	if map._level_pick_panel != null and lv != null:
		var si := lv.offer_ids.find(String(NatureCyclePerk.SEED))
		map._level_pick_panel.choose(maxi(si, 0))     # 开局质变：有【初种】就拿
	choose_all(map)
	return map


static func choose_all(map) -> int:
	var n := 0
	while map._level_pick_panel != null and n < 12:
		n += 1
		map._level_pick_panel.choose(0)
	return n


static func next_move(run: RunState) -> int:
	var best := -1
	var best_key := -99999
	for id in run.travel.available_moves():
		var nd := run.map.get_node(id)
		var ty := NodeEvents.effective_type(nd)
		if nd.is_visited() or ty == &"extract":
			continue     # 撤离点不进：事件第一项就是撤离，局就完了
		var fight := 2 if ty in [&"elite", &"core"] else (1 if ty == &"battle" else 0)
		var key := -fight * 100 + nd.tier     # 默认出装打不过精英：先挑不打的、再挑往深的（往深给经验）
		if best < 0 or key > best_key or (key == best_key and id < best):
			best = id
			best_key = key
	return best


static func settle(flow: GameFlow) -> void:
	var guard := 0
	while GameFlow.is_overlay(flow.screen) and guard < 30:
		guard += 1
		if flow.screen == GameFlow.Screen.EVENT and flow.run != null and flow.run.events.pending_event() != null:
			var done := false
			for i in 6:
				if flow.choose_event(i):
					done = true
					break
			if not done:
				flow.resume()
		else:
			Support.settle_one(flow)


## 走完一步回到地图：界面看完；选牌开着（或回地图该弹）就看要不要停
static func back_to_map(game, flow: GameFlow, map) -> void:
	game._try_release()
	settle(flow)
	game._try_release()
	if map._level_pick == null:
		map._maybe_level_pick()




const Q := preload("res://core/run/mod_617/mod617_click_through.gd")
const G := preload("res://tools/mod_617_guarded_panel.gd")


## 样例这一刻：地图上开着普通选牌（不是质变、不是初种那两张），手里有【初种】
static func is_sample(flow: GameFlow, map) -> bool:
	var lv := LevelModule.of(flow.run)
	if map._level_pick == null or lv == null or lv.offer_qual or lv.seed_offer() or lv.offer_ids.is_empty():
		return false
	return lv.count_of(NatureCyclePerk.SEED) > 0


static func walk(game, flow: GameFlow, run_seed: int) -> Dictionary:
	var out := {"seed": run_seed, "path": [] as Array[int], "ok": false, "why": ""}
	var map = depart(game, flow, run_seed)
	if map == null:
		out["why"] = "没开成"
		return out
	if LevelModule.of(flow.run).count_of(NatureCyclePerk.SEED) <= 0:
		out["why"] = "开局质变没有初种"
		return out
	(out["path"] as Array[int]).append(flow.run.travel.current_id)
	for i in MAX_STEPS:
		var run := flow.run
		if run == null or run.is_over() or flow.screen != GameFlow.Screen.MAP:
			out["why"] = "第 %d 步不在地图上" % i
			return out
		var to := next_move(run)
		if to < 0 or not map.step(to):
			out["why"] = "走不动"
			return out
		(out["path"] as Array[int]).append(to)
		back_to_map(game, flow, map)
		if is_sample(flow, map):
			out["ok"] = true
			return out
		choose_all(map)
		back_to_map(game, flow, map)
	out["why"] = "走满"
	return out


static func search(root: Window) -> Dictionary:
	var got := open(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	var tried: Array = []
	for s in range(1, SEEDS + 1):
		var r := walk(game, flow, s)
		tried.append("%d:%s" % [s, r["why"]])
		if bool(r["ok"]):
			game.queue_free()
			return {"found": r, "tried": tried}
	game.queue_free()
	return {"found": {}, "tried": tried}


## 重走样例。last = false：停在最后一步之前（普通选牌还没抽）。返回 [game, flow, map]
static func replay(root: Window, sample: Dictionary, last: bool = true) -> Array:
	var got := open(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	var map = depart(game, flow, int(sample["seed"]))
	if map == null:
		return [game, flow, null]
	var path: Array = sample["path"]
	var end := path.size() if last else path.size() - 1
	for i in range(1, end):
		map.step(int(path[i]))
		back_to_map(game, flow, map)
		if i < path.size() - 1:
			choose_all(map)
			back_to_map(game, flow, map)
	return [game, flow, map]


## 【直接置位】初种长到幼芽、等着选（和战后长到一阶写的一样）
static func make_due(lv: LevelModule) -> void:
	lv.god_state[NatureCyclePerk.SEED_STAGE] = 1
	lv.god_state[NatureCyclePerk.SEED_PTS] = 0
	lv.god_state[NatureCyclePerk.SEED_CHOICE] = true
	lv.level_changed.emit()


## 下一步先挑普通战斗点（看初种在下一战长不长），没有就照常
static func battle_move(run: RunState) -> int:
	for id in run.travel.available_moves():
		var nd := run.map.get_node(id)
		if not nd.is_visited() and NodeEvents.effective_type(nd) == &"battle":
			return id
	return next_move(run)


## 往下走几步，记初种点数（看下一战还长不长）
static func next_battles(game, flow: GameFlow, map, steps: int) -> Array:
	var lv := LevelModule.of(flow.run)
	var rows := []
	for i in steps:
		var run := flow.run
		if run == null or run.is_over() or flow.screen != GameFlow.Screen.MAP:
			break
		var to := battle_move(run)
		if to < 0 or not map.step(to):
			break
		var fought := String(NodeEvents.effective_type(run.map.get_node(to)))
		back_to_map(game, flow, map)
		choose_all(map)
		back_to_map(game, flow, map)
		rows.append([to, fought, NatureCyclePerk.seed_stage(lv), int(lv.god_state.get(NatureCyclePerk.SEED_PTS, 0))])
	return rows




## 方法调用对照：初种那批连发两次 choose（= 按钮发两次 pressed），第二次落在随后现抽的普通批上
static func frame_method_control(t: TestCase, root: Window) -> void:
	var s := found(root)
	if (s["found"] as Dictionary).is_empty():
		t.begin("MOD-617 · 找样例")
		t.check(false, "找到自然样例（%s）" % str(s["tried"]))
		return
	for choice in ["keep", "pick"]:
		t.begin("MOD-617 · 方法调用对照：%s 后紧跟一次 choose（普通未抽）" % choice)
		var got := replay(root, s["found"], false)
		var game = got[0]
		var flow: GameFlow = got[1]
		var map = got[2]
		var lv := LevelModule.of(flow.run)
		var seen: Array[String] = []
		lv.picked.connect(func(x: StringName) -> void: seen.append(String(x)))
		make_due(lv)
		map.step(int((s["found"]["path"] as Array)[-1]))
		back_to_map(game, flow, map)
		t.check(Q.is_seed_batch(lv.offer_ids), "先摆初种两张（%s）" % str(lv.offer_ids))
		var s0 := Q.snap(lv)
		var items0 := Q.items(flow.run)
		var panel: LevelPickPanel = map.level_pick_panel()
		var i := 0 if choice == "keep" else 1
		panel.choose(i)
		var next := lv.offer_ids.duplicate()
		t.check(not Q.is_seed_batch(next) and next.size() == 3, "接着现抽普通三张（%s）" % str(next))
		panel.choose(i)
		var s1 := Q.snap(lv)
		t.eq(int(s1["picks_done"]), int(s0["picks_done"]) + 1, "第二次落在普通批第 %d 张（%s）：普通 +1，玩家没看见这批" % [i + 1, next[i]])
		t.eq(str(seen), str([Q.KEEP if choice == "keep" else Q.PICK, String(next[i])]), "picked 信号：初种、普通")
		t.eq(Q.gained(items0, Q.items(flow.run)).size(), 0 if choice == "keep" else 1, "赠物件数")
		game.queue_free()
		Support.cleanup(PREFIX)


## 副本隔离：把地图屏的面板换成 Guarded（假时钟），初种点「继续培育」后 50 ms 再点 → 不算；400 ms 再点 → 生效一次
static func frame_guard(t: TestCase, root: Window) -> void:
	var s := found(root)
	if (s["found"] as Dictionary).is_empty():
		return
	for choice in ["keep", "pick"]:
		t.begin("MOD-617 · 副本隔离旧输入：%s 后 50 ms 的一下不算，400 ms 的主动点击照常" % choice)
		var got := replay(root, s["found"], false)
		var game = got[0]
		var flow: GameFlow = got[1]
		var map = got[2]
		var lv := LevelModule.of(flow.run)
		var seen: Array[String] = []
		lv.picked.connect(func(x: StringName) -> void: seen.append(String(x)))
		make_due(lv)
		map.step(int((s["found"]["path"] as Array)[-1]))
		back_to_map(game, flow, map)
		var now := [1000]
		var g := G.swap_in(map)
		g.clock = func() -> int: return int(now[0])
		t.check(g != null and map.level_pick_panel() == g, "地图屏的面板换成副本")
		t.check(Q.is_seed_batch(lv.offer_ids), "副本摆的还是初种两张")
		var s0 := Q.snap(lv)
		var i := 0 if choice == "keep" else 1
		g.press(i)
		t.eq(g.accepted.size(), 1, "这一批原来就摆着：第一下照常生效")
		var next := lv.offer_ids.duplicate()
		now[0] = 1050
		g.press(i)
		t.eq(g.refused.size(), 1, "换批后 50 ms 的一下被拦（%s）" % str(g.refused))
		t.eq(lv.picks_done, int(s0["picks_done"]), "普通次数没动")
		t.eq(str(lv.offer_ids), str(next), "这一批没变")
		t.eq(str(seen), str([Q.KEEP if choice == "keep" else Q.PICK]), "picked 信号只有初种那一次")
		now[0] = 1400
		g.press(2)
		t.eq(lv.picks_done, int(s0["picks_done"]) + 1, "400 ms 后的主动点击生效（第 3 张 %s）" % next[2])
		t.eq(seen.size(), 2, "picked 信号多一次")
		t.eq(g.accepted.size(), 2, "副本收下两次")
		var pend := lv.pending()
		t.eq(map.level_pick_open(), pend > 0, "还欠就开着、不欠就关（欠 %d）" % pend)
		game.queue_free()
		Support.cleanup(PREFIX)


## 假时钟下的单元对照：按下在上一批也不算（按下后换批再松开）
static func frame_guard_unit(t: TestCase, root: Window) -> void:
	t.begin("MOD-617 · 副本规则【构造】：按下记在上一批、松开时已换批 → 不算")
	var s := found(root)
	if (s["found"] as Dictionary).is_empty():
		return
	var got := replay(root, s["found"], false)
	var game = got[0]
	var flow: GameFlow = got[1]
	var map = got[2]
	var lv := LevelModule.of(flow.run)
	make_due(lv)
	map.step(int((s["found"]["path"] as Array)[-1]))
	back_to_map(game, flow, map)
	var now := [5000]
	var g := G.swap_in(map)
	g.clock = func() -> int: return int(now[0])
	g._on_down()     # 在初种那批上按下
	now[0] = 5600
	g.press(0)     # 别处换了批（这里用一次正常点击换批）
	var picks := lv.picks_done
	g._on_down()
	g._batch = "旧批"     # 构造：按下记在旧批上
	g._down_batch = "更旧的批"
	g.choose(0)
	t.eq(String(g.refused[-1]["why"]), "按下在上一批", "原因：按下在上一批")
	t.eq(lv.picks_done, picks, "没选")
	game.queue_free()
	Support.cleanup(PREFIX)


static var _found := {}


## 样例找一次就够（各段共用）
static func found(root: Window) -> Dictionary:
	if _found.is_empty():
		_found = search(root)
	return _found

