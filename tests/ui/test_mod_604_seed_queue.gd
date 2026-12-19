## MOD-604：初种「继续培育 / 采摘」与普通升级同时欠着、共用选牌窗时的交接（方法调用这一半；真实输入在 tools/mod_604_seed_frames.gd）。
## 老玩家存档：万神院到了、自然之神的神殿解锁并选中、声望够出重选与跳过、局外科技【禁用】1 级（都是局外的，不碰这一局）。
## 自然路线：开局屏挑「进攻」那套 + 自然之神出发，开局质变里有【初种】就拿；往深走到第一次普通升级弹窗 = 样例。
## 初种自然长到待选要一场攒够 100 层新生，这套出装攒不出来（每场 0）—— 所以「待选」这一下是【直接置位】（阶段 1 + 待选标记，
## 和战后 [method NatureCyclePerk._seed_grow] 长到幼芽写的一样），单列；其余（弹窗、收起、重开、点牌、次数、信号、赠物、下一战）都走正式流程。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_604"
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




const Q := preload("res://core/run/mod_604/mod604_seed_queue.gd")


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


## 已抽：普通选牌弹出 → Esc 收起 →【直接置位】初种待选 → 等级栏重开 → 先摆普通那批 → 点普通 → 接着摆初种 → 收起重开 → 点 keep/pick
static func frame_cached(t: TestCase, root: Window) -> void:
	for choice in ["keep", "pick"]:
		_cached(t, root, choice)


static func _cached(t: TestCase, root: Window, choice: String) -> void:
	t.begin("MOD-604 · 普通已抽、初种后到：%s" % choice)
	var s := search(root)
	if (s["found"] as Dictionary).is_empty():
		t.check(false, "找到自然样例（%s）" % str(s["tried"]))
		return
	var got := replay(root, s["found"])
	var game = got[0]
	var flow: GameFlow = got[1]
	var map = got[2]
	var run := flow.run
	var lv := LevelModule.of(run)
	t.check(is_sample(flow, map), "重走到普通选牌弹出")
	var seen: Array[String] = []
	lv.picked.connect(func(x: StringName) -> void: seen.append(String(x)))
	var s0 := Q.snap(lv)
	t.check(map.escape() and not map.level_pick_open(), "Esc 收起")
	make_due(lv)
	t.eq(lv.pending(), int(s0["pending"]) + 1, "【直接置位】后多欠一次")
	t.check(map.show_level_pick(), "等级栏重开")
	t.eq(str(lv.offer_ids), str(s0["offer"]), "先摆的还是收起前那批普通牌")
	t.eq(String(Q.snap(lv)["current"]), "normal", "current_pick = 普通")
	var panel: LevelPickPanel = map.level_pick_panel()
	panel.choose(0)
	var s1 := Q.snap(lv)
	t.eq(int(s1["picks_done"]), int(s0["picks_done"]) + 1, "普通选牌次数 +1")
	t.check(Q.is_seed_batch(lv.offer_ids) and map.level_pick_open(), "同一个窗接着摆初种两张（%s）" % str(lv.offer_ids))
	t.check(panel._reroll.disabled and panel._skip.disabled and panel._remove.disabled, "初种这批：重选 / 跳过 / 禁用键都按不了")
	t.check(not lv.reroll() and not lv.skip() and not lv.remove(0), "模块那头也拒")
	t.eq(str(Q.diff(s1, Q.snap(lv)).keys()), "[]", "拒了之后什么都没动")
	map.escape()
	t.check(map.show_level_pick() and Q.is_seed_batch(lv.offer_ids), "收起重开：还是初种两张")
	var items0 := Q.items(run)
	panel = map.level_pick_panel()
	panel.choose(0 if choice == "keep" else 1)
	var s2 := Q.snap(lv)
	t.eq(int(s2["picks_done"]), int(s1["picks_done"]), "初种不占普通次数")
	t.eq(int(s2["pending"]), int(s0["pending"]) - 1, "初种这次销掉，剩下的还欠 %d（样例这一步升了不止一级）" % (int(s0["pending"]) - 1))
	t.eq(map.level_pick_open(), int(s2["pending"]) > 0, "还欠就接着开窗，不欠就关")
	var gift := Q.gained(items0, Q.items(run))
	if choice == "keep":
		t.eq([int(s2["stage"]), bool(s2["due"])], [1, false], "继续培育：还在幼芽，不再待选")
		t.eq(gift.size(), 0, "继续培育不给东西")
	else:
		t.eq(int(s2["stage"]), -1, "采摘：初种放回池子")
		t.eq(gift.size(), 1, "采摘给一件（%s）" % str(gift))
		t.check(String(s2["seed_last"]) != "", "seed_last 记了 %s" % s2["seed_last"])
	t.eq(str(seen), str([String(s0["offer"][0]), Q.KEEP if choice == "keep" else Q.PICK]), "picked 信号：先普通、后初种")
	game.queue_free()
	Support.cleanup(PREFIX)


## 未抽：最后一步之前【直接置位】初种待选，再走那一步升级 → 先摆初种 → 收起重开 → 点继续 → 再抽普通 → 点普通
static func frame_undrawn(t: TestCase, root: Window) -> void:
	t.begin("MOD-604 · 初种先到、普通还没抽")
	var s := search(root)
	if (s["found"] as Dictionary).is_empty():
		t.check(false, "找到自然样例")
		return
	var got := replay(root, s["found"], false)
	var game = got[0]
	var flow: GameFlow = got[1]
	var map = got[2]
	var run := flow.run
	var lv := LevelModule.of(run)
	t.eq(lv.offer_ids.size(), 0, "最后一步前：没有抽着的牌")
	make_due(lv)
	var path: Array = s["found"]["path"]
	map.step(int(path[-1]))
	back_to_map(game, flow, map)
	var s0 := Q.snap(lv)
	t.check(map.level_pick_open() and Q.is_seed_batch(lv.offer_ids), "升级后先摆初种两张（%s）" % str(lv.offer_ids))
	t.check(int(s0["pending"]) >= 2, "欠 %d 次：初种 + 普通" % int(s0["pending"]))
	map.escape()
	t.check(map.show_level_pick() and Q.is_seed_batch(lv.offer_ids), "收起重开：还是初种")
	var draws0 := lv.draws
	map.level_pick_panel().choose(0)
	var s1 := Q.snap(lv)
	t.check(map.level_pick_open() and not Q.is_seed_batch(lv.offer_ids) and lv.offer_ids.size() == 3, "接着现抽普通三张（%s）" % str(lv.offer_ids))
	t.eq(lv.draws, draws0 + 1, "抽了一次")
	t.eq(int(s1["picks_done"]), int(s0["picks_done"]), "初种不占普通次数")
	map.level_pick_panel().choose(0)
	t.eq(lv.picks_done, int(s0["picks_done"]) + 1, "普通 +1")
	t.eq(lv.pending(), int(s0["pending"]) - 2, "初种、普通各销一次")
	game.queue_free()
	Support.cleanup(PREFIX)


## 重复点击：初种那批点「采摘」紧跟着同一位置再点一下（方法调用 = 按钮发两次 pressed）
static func frame_double(t: TestCase, root: Window) -> void:
	t.begin("MOD-604 · 初种窗连点两下")
	var s := search(root)
	if (s["found"] as Dictionary).is_empty():
		t.check(false, "找到自然样例")
		return
	var got := replay(root, s["found"], false)
	var game = got[0]
	var flow: GameFlow = got[1]
	var map = got[2]
	var run := flow.run
	var lv := LevelModule.of(run)
	make_due(lv)
	var path: Array = s["found"]["path"]
	map.step(int(path[-1]))
	back_to_map(game, flow, map)
	var s0 := Q.snap(lv)
	var items0 := Q.items(run)
	var panel: LevelPickPanel = map.level_pick_panel()
	panel.choose(1)
	var second := lv.offer_ids.duplicate()
	panel.choose(1)
	var gift := Q.gained(items0, Q.items(run))
	var s1 := Q.snap(lv)
	t.eq(gift.size(), 1, "采摘只给一件（%s）" % str(gift))
	t.eq(int(s1["picks_done"]), int(s0["picks_done"]) + 1, "第二下落在随后现抽的普通批上：拿了 %s（普通 +1，玩家没看见这批）" % (second[1] if second.size() > 1 else "?"))
	game.queue_free()
	Support.cleanup(PREFIX)
