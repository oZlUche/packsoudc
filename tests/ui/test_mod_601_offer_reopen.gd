## MOD-601：地图屏普通升级选牌，收起后经背包把最后一件武器移走（双击丢到地上），从等级栏重开再点原候选。
## 这里走界面的方法调用（地图屏、背包面板、选牌面板的公开入口，不是引擎输入）；真实输入与界面截图在 tools/mod_601_offer_frames.gd。
## 自然升级：默认出装出发、往深走，升级弹出的普通选牌里有要武器的牌就是样例。对照：只挪位置、留第二件、放回去。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const C := preload("res://core/run/mod_601/mod601_offer_check.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_601"
const CHAPTER := &"free_mode"
const SEEDS := 8
const PRESET := "preset_offense"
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
			setup.choose_preset(k)     # 玩家在开局屏挑「进攻」那套（免费、带武器）；默认「不带」棋盘上没有武器
	if not Support.depart(setup) or flow.run == null:
		return null
	var map = game.base()
	if flow.run.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(flow.run.map.entry_ids[0])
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


## 这一刻是不是样例：地图上开着普通选牌（不是质变、不是专用），里面有要武器的牌，棋盘上有武器
static func is_sample(flow: GameFlow, map) -> bool:
	var lv := LevelModule.of(flow.run)
	if map._level_pick == null or lv == null or lv.offer_qual or lv.seed_offer() or EarthHeavenPerk.select_offer(lv):
		return false
	return C.weapon_card(lv) >= 0 and not C.weapons(flow.run).is_empty()


## 一局往深走，每次弹普通选牌先看是不是样例，不是就选第一张接着走。{seed, path, picks（停之前选过几次）, ok}
static func walk(game, flow: GameFlow, run_seed: int) -> Dictionary:
	var out := {"seed": run_seed, "path": [] as Array[int], "ok": false, "why": ""}
	var map = depart(game, flow, run_seed)
	if map == null:
		out["why"] = "没开成"
		return out
	(out["path"] as Array[int]).append(flow.run.travel.current_id)
	for i in MAX_STEPS:
		var run := flow.run
		if run == null or run.is_over() or flow.screen != GameFlow.Screen.MAP:
			out["why"] += "不在地图上（第 %d 步，%s，选牌 %s）" % [i, ("局结束 %s" % RunState.Phase.find_key(run.phase)) if run == null or run.is_over() else String(GameFlow.Screen.find_key(flow.screen)), map._level_pick != null]
			return out
		var to := next_move(run)
		if to < 0:
			out["why"] = "没有新点"
			return out
		if not map.step(to):
			out["why"] = "没走成"
			return out
		(out["path"] as Array[int]).append(to)
		back_to_map(game, flow, map)
		if is_sample(flow, map):
			out["ok"] = true
			return out
		var lvw := LevelModule.of(flow.run)
		if map._level_pick != null and lvw != null:
			var note := " L%d%s%s w%d" % [lvw.level(), "Q" if lvw.offer_qual else "", str(lvw.offer_ids), C.weapons(flow.run).size()]
			out["why"] = String(out["why"]) + note
		choose_all(map)
		back_to_map(game, flow, map)
	out["why"] += " 走满 %d 步" % MAX_STEPS
	return out


static func search(root: Window) -> Dictionary:
	var got := open(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	var tried: Array[Dictionary] = []
	for s in range(1, SEEDS + 1):
		var r := walk(game, flow, s)
		tried.append(r)
		if bool(r["ok"]):
			game.queue_free()
			return {"found": r, "tried": tried}
	game.queue_free()
	return {"found": {}, "tried": tried}


## 按样例重走到选牌弹出那一刻（同样的收尾）。返回 [game, flow, map]（没到 = map 为 null）
static func replay(root: Window, sample: Dictionary) -> Array:
	var got := open(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	var map = depart(game, flow, int(sample["seed"]))
	if map == null:
		return [game, flow, null]
	var path: Array = sample["path"]
	for i in range(1, path.size()):
		map.step(int(path[i]))
		back_to_map(game, flow, map)
		if i < path.size() - 1:
			choose_all(map)
			back_to_map(game, flow, map)
	return [game, flow, map if is_sample(flow, map) else null]


## 双击（方法调用）：棋盘上这件进地上
static func drop_weapon(game, uid: int) -> bool:
	var panel = game.base().bag_panel()
	return panel != null and panel.quick_move(panel.board_view, uid)


static func frame_flow(t: TestCase, root: Window) -> void:
	t.begin("MOD-601 · 方法调用走一遍：收起 → 背包双击丢最后一件武器 → 关包 → 等级栏重开 → 点原候选；再捡回武器看效果")
	var s := search(root)
	if (s["found"] as Dictionary).is_empty():
		t.check(false, "种子 1–%d 里找到自然样例（%s）" % [SEEDS, str((s["tried"] as Array).map(func(r): return r["why"]))])
		return
	var got := replay(root, s["found"])
	var game = got[0]
	var flow: GameFlow = got[1]
	var map = got[2]
	t.check(map != null, "重走到同一刻")
	if map == null:
		game.queue_free()
		return
	var run := flow.run
	var lv := LevelModule.of(run)
	var i := C.weapon_card(lv)
	var cid := lv.offer_ids[i]
	var ws := C.weapons(run)
	t.check(ws.size() >= 1, "棋盘上有武器（「进攻」那套 %d 件）" % ws.size())
	var before := C.snap(run, lv)
	var stats0 := C.weapon_stats(run)
	t.check(map.escape(), "Esc 收起选牌")
	t.check(not map.level_pick_open(), "收起了")
	map.toggle_bag()
	t.check(game.base().bag_panel() != null, "背包开着")
	for uid in ws:
		t.check(drop_weapon(game, uid), "双击 %d 丢到地上（最后一件是 %d）" % [uid, ws[-1]])
	t.eq(C.weapons(run).size(), 0, "棋盘上没有武器了")
	t.eq(C.ground_weapons(run), ws, "武器在脚下地上")
	map.toggle_bag()
	t.check(map.show_level_pick(), "等级栏重开")
	t.eq(str(lv.offer_ids), str(before["offer"]), "还是这一批")
	t.check(not lv.eligible(StringName(cid)), "%s 现在不合格" % cid)
	var j := C.judge(run, lv, i)
	t.check(not bool(j["accept"]) and String(j["kind"]) in [C.SWAP, C.RECOVER], "复核：拒绝，可换牌或可恢复（%s，同批合格 %s）" % [j["kind"], j["others"]])
	var seen: Array[String] = []
	lv.picked.connect(func(x: StringName) -> void: seen.append(String(x)))
	map.level_pick_panel().choose(i)
	t.eq(lv.count_of(StringName(cid)), 1, "照样拿到 %s" % cid)
	t.eq(str(seen), str([cid]), "picked 信号带这张")
	t.eq(lv.picks_done, int(before["picks_done"]) + 1, "普通选牌次数 +1")
	t.eq(C.weapon_stats(run).size(), 0, "空手：没有武器吃这张牌")
	map.toggle_bag()
	var pan = game.base().bag_panel()
	t.check(pan != null and pan.ground != null, "背包再开，地上那层接着")
	for uid in ws:
		pan.ground.item_double_clicked.emit(pan.ground, uid)     # 地上那层双击发的就是这个信号
		t.check(run.board.get_item(uid) != null, "地上双击捡回 %d" % uid)
	map.toggle_bag()
	var stats1 := C.weapon_stats(run)
	for uid in ws:
		t.check(stats1.has(uid), "再装备：%d 回到编译结果" % uid)
		t.check(str(stats1.get(uid)) != str(stats0.get(uid)), "再装备后 %d 数值和选牌前不同：%s → %s" % [uid, stats0.get(uid), stats1.get(uid)])
	game.queue_free()
	Support.cleanup(PREFIX)


## 棋盘里挪到别处（方法调用，底下就是拖动松手走的 [method InventoryService.move]）。返回挪到哪（没挪成 = (-1,-1)）
static func shift_in_board(run: RunState, uid: int) -> Vector2i:
	var inst := run.board.get_item(uid)
	for y in run.board.size.y:
		for x in run.board.size.x:
			var at := Vector2i(x, y)
			if at != inst.origin and InventoryService.move(run.board, uid, run.board, at, inst.rotation):
				return at
	return Vector2i(-1, -1)


## 对照：同一个自然样例重走三遍 —— A 只挪位置；B 只丢一件、留第二件；C 全丢后放回去再点
static func frame_controls(t: TestCase, root: Window) -> void:
	t.begin("MOD-601 · 对照：只挪位置 / 留第二件武器 / 放回去")
	var s := search(root)
	if (s["found"] as Dictionary).is_empty():
		t.check(false, "找到自然样例")
		return
	for mode in ["move", "keep", "back"]:
		var got := replay(root, s["found"])
		var game = got[0]
		var flow: GameFlow = got[1]
		var map = got[2]
		t.check(map != null, "%s：重走到同一刻" % mode)
		if map == null:
			game.queue_free()
			continue
		var run := flow.run
		var lv := LevelModule.of(run)
		var i := C.weapon_card(lv)
		var cid := StringName(lv.offer_ids[i])
		var ws := C.weapons(run)
		var stats0 := C.weapon_stats(run)
		var picks0 := lv.picks_done
		map.escape()
		map.toggle_bag()
		match mode:
			"move":
				var at := shift_in_board(run, ws[-1])
				t.check(at.x >= 0, "move：%d 挪到 %s" % [ws[-1], at])
			"keep":
				if ws.size() < 2:
					t.check(false, "keep：要两件武器（只有 %d）" % ws.size())
				else:
					t.check(drop_weapon(game, ws[0]), "keep：只丢 %d，留 %d" % [ws[0], ws[1]])
			"back":
				for uid in ws:
					drop_weapon(game, uid)
				t.eq(C.weapons(run).size(), 0, "back：全丢了")
				var pan = game.base().bag_panel()
				for uid in ws:
					pan.ground.item_double_clicked.emit(pan.ground, uid)
				t.eq(C.weapons(run), ws, "back：确认前全放回")
		map.toggle_bag()
		t.check(map.show_level_pick(), "%s：等级栏重开" % mode)
		t.check(lv.eligible(cid), "%s：%s 还合格" % [mode, cid])
		var j := C.judge(run, lv, i)
		t.eq(String(j["kind"]), C.OK, "%s：复核合格" % mode)
		map.level_pick_panel().choose(i)
		t.eq(lv.picks_done, picks0 + 1, "%s：普通选牌次数 +1" % mode)
		var stats1 := C.weapon_stats(run)
		var left := C.weapons(run)
		t.check(not left.is_empty(), "%s：手上还有武器" % mode)
		for uid in left:
			t.check(str(stats1.get(uid)) != str(stats0.get(uid)), "%s：%d 吃到这张牌（%s → %s）" % [mode, uid, stats0.get(uid), stats1.get(uid)])
		game.queue_free()
	Support.cleanup(PREFIX)


## 【注入】只为把四档分类各走一遍：自然样例重走到选牌弹出，空手后把这一批换成只剩要武器的牌、再把地上的武器拿走。
## 不当可达性证据（卡里写明：不能拿换候选、直接改棋盘证明玩家走得到）
static func frame_forced(t: TestCase, root: Window) -> void:
	t.begin("MOD-601 · 【注入】四档分类")
	var s := search(root)
	if (s["found"] as Dictionary).is_empty():
		t.check(false, "找到自然样例")
		return
	var got := replay(root, s["found"])
	var game = got[0]
	var flow: GameFlow = got[1]
	var run := flow.run
	var lv := LevelModule.of(run)
	var i := C.weapon_card(lv)
	t.eq(String(C.judge(run, lv, i)["kind"]), C.OK, "带着武器：合格")
	for uid in C.weapons(run):
		InventoryService.transfer_auto(run.board, uid, run.storage)
	var weapon_ids: Array[String] = []
	for cid in lv.rules().card_ids():
		if String(lv.rules().card(StringName(cid)).get("requires", "")) == String(LevelRules.REQ_WEAPON):
			weapon_ids.append(String(cid))
	t.check(weapon_ids.size() >= 2, "规则里要武器的牌 ≥ 2（%d）" % weapon_ids.size())
	lv.offer_ids.assign(weapon_ids.slice(0, 3))     # 【注入】换候选
	var j := C.judge(run, lv, 0)
	t.eq(String(j["kind"]), C.RECOVER, "【注入】同批全不合格、地上有武器：可恢复（%s）" % j["why"])
	run.storage.clear()     # 【注入】地上的武器拿走
	var stuck := C.judge(run, lv, 0)
	var charges := lv.skips_left() + lv.rerolls_left() + lv.removals_left()
	t.eq(String(stuck["kind"]), C.STUCK if charges <= 0 else C.RECOVER, "【注入】地上也没有：次数 %d → %s" % [charges, stuck["kind"]])
	game.queue_free()
	Support.cleanup(PREFIX)
