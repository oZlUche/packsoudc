## MOD-618：【禁用】次数从局外购买、开局套用、次数计算到禁用键 —— 未购 / 合法购买 / 直接置位 / 直接置位后读档对照，
## 再在同一局里逐步走：普通批（取消、禁用一次、耗尽）→ 初种批 → 回到普通批 → 再开一局。
## 样例同 MOD-604 / 617：老玩家存档（万神院、自然之神、声望 100），开局屏「进攻」，开局质变拿【初种】，走到第一次普通升级。
## 【直接置位】单列：见识补到 2（购买条件）、tech_levels 直接写 1、初种「待选」。真实输入在 tools/mod_618_remove_frames.gd。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_618"
const CHAPTER := &"free_mode"
const SEEDS := 12
const PRESET := "preset_offense"
const GOD := &"nature"
const REP := 100
const MAX_STEPS := 14


## [param mode]：none = 不买；buy = 合法购买（见识【直接置位】补到 2，再走 GameFlow.upgrade_tech）；
## set = 【直接置位】tech_levels 置 1（604 那样，不推算）；set_reload = 置 1 后存档、换一个游戏实例读档。
## [param keep] 真：不清存档（读档用）
static func open(root: Window, mode: String = "buy", keep: bool = false) -> Array:
	var p := Support.paths(PREFIX)
	if not keep:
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
	match mode:
		"buy":
			flow.meta.insight = maxi(flow.meta.insight, 2)     # 【直接置位】见识（攒见识要打几局）；购买本身走正式入口
			flow.upgrade_tech(R.TECH)
		"set", "set_reload":
			flow.meta.tech_levels[String(R.TECH)] = 1     # 【直接置位】只写级数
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




const R := preload("res://core/run/mod_618/mod618_remove_trace.gd")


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






static var _found := {}


static func found(root: Window) -> Dictionary:
	if _found.is_empty():
		_found = search(root)
	return _found


## 禁用键的读数：[可见, 可按, 文字, 删除模式]
static func key_state(map) -> Array:
	var pan: LevelPickPanel = map.level_pick_panel()
	if pan == null:
		return ["窗没开"]
	var b: Button = pan.find_child("Remove", true, false)
	return [b.visible, not b.disabled, b.text, pan.removing]


## 四条路各开一局：局外那半、开局后整条链；再比首个分歧
static func frame_paths(t: TestCase, root: Window) -> void:
	t.begin("MOD-618 · 未购 / 合法购买 / 直接置位 / 直接置位后读档：整条链与首个分歧")
	var chains := {}
	# 未购：买不了的依据
	var got := open(root, "none")
	var flow: GameFlow = got[1]
	var def: TechDef = flow.tech_of(R.TECH)
	var why := R.refuse_why(flow.meta, def, flow.tech_defs)
	t.check(why.has("见识 0 < 2"), "没见识买不了：%s" % str(why))
	t.check(not flow.upgrade_tech(R.TECH), "正式入口也拒")
	t.eq(int(flow.meta.tech_levels.get("level_remove", 0)), 0, "拒了不动级数")
	t.eq(def.requires.size(), 0, "【禁用】没有前置（434）")
	depart(got[0], flow, 1)
	chains["none"] = R.chain(flow)
	got[0].queue_free()
	# 合法购买
	got = open(root, "buy")
	flow = got[1]
	var m0 := R.meta_part(flow)
	t.eq([int(m0["科技级数"]), int(m0["见识"])], [1, 0], "买下 1 级，见识 2 → 0")
	t.check(not flow.facility_open(&"tech"), "发现（只记录）：新档科技设施还没开放（科技页是锁着的说明板），GameFlow.upgrade_tech 照样买成")
	t.eq(str(m0["派生局外 buff"]), str(["tech_level_remove_1"]), "购买当场推出局外 buff")
	t.check(R.refuse_why(flow.meta, def, flow.tech_defs).has("见识 0 < 3"), "2 级还差见识：%s" % str(R.refuse_why(flow.meta, def, flow.tech_defs)))
	depart(got[0], flow, 1)
	chains["buy"] = R.chain(flow)
	got[0].queue_free()
	# 直接置位
	got = open(root, "set")
	flow = got[1]
	depart(got[0], flow, 1)
	chains["set"] = R.chain(flow)
	flow.run = null
	flow.save_meta()
	got[0].queue_free()
	# 直接置位后存档、换实例读档
	got = open(root, "none", true)
	flow = got[1]
	depart(got[0], flow, 1)
	chains["set_reload"] = R.chain(flow)
	got[0].queue_free()
	Support.cleanup(PREFIX)
	t.eq(str(chains["none"]["选牌 总 / 用 / 剩"]), str([0, 0, 0]), "未购：0 次")
	t.eq(str(chains["buy"]["本局次数来源"]), str([["tech_level_remove_1", 1]]), "合法购买：来源 tech_level_remove_1 ×1")
	t.eq(str(chains["buy"]["选牌 总 / 用 / 剩"]), str([1, 0, 1]), "合法购买：1 次")
	t.eq(str(chains["set"]["选牌 总 / 用 / 剩"]), str([0, 0, 0]), "直接置位：0 次（604 看到的）")
	var split := R.first_split(chains["set"], chains["buy"])
	t.eq(String(split["stage"]), "派生局外 buff", "直接置位 vs 合法购买，首个分歧：%s（%s vs %s）" % [split["stage"], str(split["a"]), str(split["b"])])
	t.eq(int(chains["set"]["科技级数"]), 1, "直接置位：级数确实是 1")
	var split2 := R.first_split(chains["set_reload"], chains["buy"])
	t.eq(String(split2["stage"]), "", "直接置位后读档 = 合法购买（读档推算补上了；%s）" % str(split2))


## 同一局逐步：普通批（取消、禁用一次、耗尽）→ 初种批 → 回到普通批 → 再开一局
static func frame_steps(t: TestCase, root: Window) -> void:
	var s := found(root)
	t.begin("MOD-618 · 合法购买的一局：普通批 → 初种批 → 普通批 → 再开局")
	if (s["found"] as Dictionary).is_empty():
		t.check(false, "找到自然样例（%s）" % str(s["tried"]))
		return
	var got := replay(root, s["found"])
	var game = got[0]
	var flow: GameFlow = got[1]
	var map = got[2]
	var lv := LevelModule.of(flow.run)
	t.check(is_sample(flow, map), "普通选牌弹出")
	t.eq(str(R.chain(flow)["选牌 总 / 用 / 剩"]), str([1, 0, 1]), "开局 1 次")
	var k := key_state(map)
	t.check(bool(k[0]) and bool(k[1]), "禁用键可见、可按（%s）" % str(k))
	var pan: LevelPickPanel = map.level_pick_panel()
	var offer0 := lv.offer_ids.duplicate()
	pan.toggle_remove()
	t.check(pan.removing, "按禁用键：进删除模式")
	pan.toggle_remove()
	t.check(not pan.removing and lv.removals_used == 0 and str(lv.offer_ids) == str(offer0), "再按一下取消：没扣、这批没变")
	var pend := lv.pending()
	pan.toggle_remove()
	pan.choose(0)
	t.eq([lv.removals_used, lv.removals_left()], [1, 0], "禁用一张：用 1、剩 0")
	t.check(lv.removed.has(String(offer0[0])) and not lv.offer_ids.has(offer0[0]), "%s 进了本局禁用表，补了一张（%s）" % [offer0[0], str(lv.offer_ids)])
	t.eq(lv.pending(), pend, "禁用不算选：还欠 %d" % pend)
	k = key_state(map)
	t.check(bool(k[0]) and not bool(k[1]), "耗尽：禁用键还摆着但按不了（%s）" % str(k))
	pan.toggle_remove()
	t.check(not pan.removing, "耗尽后按禁用键不进删除模式")
	t.check(not lv.remove(0), "模块那头也拒")
	# 初种批：【直接置位】待选，点普通第 1 张后接着摆初种
	make_due(lv)
	pan.choose(0)
	var seed_shown := lv.seed_offer()
	t.check(seed_shown, "接着摆初种两张（%s）" % str(lv.offer_ids))
	if seed_shown:
		k = key_state(map)
		t.check(not bool(k[1]), "初种批：禁用键按不了（%s）" % str(k))
		map.level_pick_panel().choose(0)
	if map.level_pick_open():
		k = key_state(map)
		t.check(not bool(k[1]) and lv.removals_left() == 0, "回到普通批：还是 0 次（%s）" % str(k))
	t.eq(str(R.chain(flow)["选牌 总 / 用 / 剩"]), str([1, 1, 0]), "这一局末了：总 1、用 1、剩 0")
	# 再开一局：新等级模块从 0 用起
	depart(game, flow, 2)
	t.eq(str(R.chain(flow)["选牌 总 / 用 / 剩"]), str([1, 0, 1]), "再开一局：又是 1 次")
	t.eq(int(flow.meta.tech_levels.get("level_remove", 0)), 1, "科技级数没变（次数不是从局外扣的）")
	game.queue_free()
	Support.cleanup(PREFIX)
