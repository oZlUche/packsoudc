## P04-5 返修（Codex c3d54b121 第 1 条）· A10 正式角色跨局路线：真游戏场景 + 出发页（[code]p04_formal.gd[/code]），默认角色、正式生命、
## 跳过教程领的正式开局装备，不改生命基线、不发物、不改遭遇。每一步按「定义 + 词条 + 棋盘格子」独立算预期格挡（[method expect_block]
## 只读棋盘的格子、包、缺格，不调 [BuildLayers]），和正式编译逐值对上：留空 → 真打一场 → 「全拿」把留出来的空格填上（休眠）→
## 把多出来的搬到地上（恢复）→ 存档退出、换一个游戏场景读回 → 撤离 → 结算入库 → 下一局从出发页带同一件出发。
## 另有两条：带着盾真打到失败（盾在背包里，随局丢失）；奉大地时临时层真的挂上、真的进编译，入库后清除、下一局不带
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Loop := preload("res://tests/run/test_p04_loop.gd")
const Trial := preload("res://core/run/layout_trial.gd")
const PREFIX := "p04formal"
## 正式开局扫种子找到的路线（种子 1–40，test_p04_zz 探针；搜索结果随正式开局的装备、难度而定，非 UI 开局的路线这里不适用）
const ROOM_ROUTE := {"seed": 16, "entry": 7, "node": 16, "searches": 1, "def": "round_shield"}
const EARTH_ROUTE := {"seed": 38, "entry": 4, "node": 13, "searches": 2, "def": "steel_round_shield"}
const BATTLE_TYPES := [&"battle", &"elite", &"core"]


#region 独立预期
## 这件现在整件落在哪只包里（自己按格子数：包的格子集合包含这件的每一格）；不在包里返回 -1
static func _bag_cells(board: GridInventory, inst: ItemInstance) -> Dictionary:
	var mine: Array[Vector2i] = []
	for local in inst.cells():
		mine.append(inst.origin + local)
	for raw in board.items():
		var bag := raw as ItemInstance
		if bag.uid == inst.uid or not board.acts_as_bag(bag.def):
			continue
		var cells := {}
		for local in bag.cells():
			cells[bag.origin + local] = true
		if mine.all(func(c: Vector2i) -> bool: return cells.has(c)):
			var free := 0
			for c in cells:
				if not board.is_blocked(c) and board.cell_uid(c) == GridInventory.EMPTY_UID:
					free += 1
			return {"bag": bag.uid, "free": free}
	return {"bag": -1, "free": 0}


## 这件有没有一格贴着棋盘边界或缺格（四邻出界 / 是缺格）
static func _touches_edge(board: GridInventory, inst: ItemInstance) -> bool:
	for local in inst.cells():
		var c: Vector2i = inst.origin + local
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if not board.in_bounds(n) or board.is_blocked(n):
				return true
	return false


## 分层（P04.md §2 / 419 的规则，自己按格子数一遍）：每格离边界几圈（四邻出界或缺格 = 0 圈，往里一圈 +1）；
## 有一格 0 圈 = 大地；不贴边、有一格在最深那一圈 = 穹顶；其余 = 支柱
static func _role(board: GridInventory, inst: ItemInstance) -> String:
	var depth := {}
	var queue: Array[Vector2i] = []
	for y in board.size.y:
		for x in board.size.x:
			var c := Vector2i(x, y)
			if board.is_blocked(c):
				continue
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not board.in_bounds(c + d) or board.is_blocked(c + d):
					depth[c] = 0
					queue.append(c)
					break
	var i := 0
	while i < queue.size():
		var c := queue[i]
		i += 1
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if board.in_bounds(n) and not board.is_blocked(n) and not depth.has(n):
				depth[n] = int(depth[c]) + 1
				queue.append(n)
	var top := 0
	for c in depth:
		top = maxi(top, int(depth[c]))
	var centre := false
	for local in inst.cells():
		var dv := int(depth.get(inst.origin + local, 0))
		if dv == 0:
			return "ground"
		if top > 0 and dv == top:
			centre = true
	return "dome" if centre else "pillar"


## 独立预期格挡：本体（物品定义）+ 每条词条按条件（固定照加；比例不加格挡；贴边看格子；留白看包里空格 ≥ 规则的 min_free）
## + 大地守护（挂着、奉大地时：贴边 = 大地 +2；不贴边按 P04.md 记 支柱 +1 / 穹顶 0，本路线只出现贴边）。返回 {value, parts, free}
static func expect_block(board: GridInventory, inst: ItemInstance, earth: bool) -> Dictionary:
	var need := min_free()
	var base := float(BattleCompiler.profile_of(inst.def, false).base_stats.get(&"block", 0.0))
	var parts: Array[String] = ["本体 %s" % base]
	var total := base
	var edge := _touches_edge(board, inst)
	var bag := _bag_cells(board, inst)
	for raw in ItemAffixes.of(inst).get("rolls", []):
		var id := String((raw as Dictionary).get("id", ""))
		var v := int((raw as Dictionary).get("value", 0))
		match id:
			"flat":
				total += v
				parts.append("固定 +%d" % v)
			"edge":
				total += v if edge else 0
				parts.append("贴边 +%d%s" % [v, "" if edge else "（休眠）"])
			"room":
				var ok := int(bag["bag"]) >= 0 and int(bag["free"]) >= need
				total += v if ok else 0
				parts.append("留白 +%d（包里空 %d 格%s）" % [v, int(bag["free"]), "" if ok else "，休眠"])
	if earth and TempLayers.held(inst):
		var role := _role(board, inst)
		var g: int = {"ground": 2, "pillar": 1, "dome": 0}[role]
		total += g
		parts.append("大地守护（%s）+%d" % [{"ground": "大地", "pillar": "支柱", "dome": "穹顶"}[role], g])
	return {"value": total, "parts": parts, "free": int(bag["free"]), "bag": int(bag["bag"]), "edge": edge}


## 留白的门槛：规则表 room 候选的 min_free（读不到 = -1，调用处判失败，不用默认值顶）
static func min_free() -> int:
	var row: Variant = (ItemAffixes.rules().get("candidates", {}) as Dictionary).get("room", {})
	return int((row as Dictionary).get("min_free", -1)) if row is Dictionary else -1


static func compiled_block(run: RunState, uid: int) -> float:
	var it := run.compile_player().item_of(uid)
	return StatMath.to_float(it.stats.total_of(BattleStats.BLOCK)) if it != null else -1.0


## 预期和编译逐值对上；返回预期（记账用）
static func _match(t: TestCase, run: RunState, inst: ItemInstance, step: String, earth := false) -> Dictionary:
	var e := expect_block(run.board, inst, earth)
	var got := compiled_block(run, inst.uid)
	t.eq(got, float(e["value"]), "%s：编译格挡 %s = 独立预期（%s）" % [step, got, " + ".join(e["parts"])])
	return e
#endregion


## 正式开局的两只包是满的（出发页把仓库里的开局装备全拖进包），要给盾留空就得先挪东西：
## 在试摆（P03）里把某只包里的几件「挪到地上」（park），再把盾放进那只包，挑「挪走件数最少、放下后包里空格最多」的方案，确认。
## 挪走的在地上，仍归玩家。返回 {free, parked, bag}；找不到空表
## [param edge] 真 = 只挑放下后贴边的位置（大地分层、贴边词条要的就是贴边）
static func leave_room(t: TestCase, run: RunState, uid: int, edge := false) -> Dictionary:
	var best := {}
	for raw in run.board.bags():
		var bag := raw as ItemInstance
		var inside: Array[int] = run.board.contents_of(bag.uid).filter(func(u: int) -> bool: return u != uid)
		inside.sort_custom(func(a: int, b: int) -> bool: return run.board.get_item(a).def.cell_count() > run.board.get_item(b).def.cell_count() or (run.board.get_item(a).def.cell_count() == run.board.get_item(b).def.cell_count() and a < b))
		for k in inside.size() + 1:
			if not best.is_empty() and k > int((best["parked"] as Array).size()):
				break
			var trial := Trial.new(run)
			var ok := true
			for i in k:
				var p := run.board.get_item(inside[i])
				ok = ok and trial.move(inside[i], p.origin, p.rotation, [] as Array[int], true)
			if not ok:
				continue
			var count := trial.board.item_count()
			for local in bag.cells():
				for rot in 2:
					var next := trial.preview(uid, bag.origin + local, rot)
					if next == null or next.item_count() != count + (0 if trial.board.has_item(uid) else 1) or next.bag_of(uid) != bag.uid:
						continue
					var free := BuildLayers.free_cells(next, bag.uid)
					if edge and not _touches_edge(next, next.get_item(uid)):
						continue
					if (edge or free >= min_free()) and (best.is_empty() or k < (best["parked"] as Array).size() or (k == (best["parked"] as Array).size() and free > int(best["free"]))):
						best = {"bag": bag.uid, "parked": inside.slice(0, k), "at": bag.origin + local, "rot": rot, "free": free}
	t.check(not best.is_empty(), "试摆：挪 %d 件到地上后，盾放进包 %d、包里空 %d 格" % [(best.get("parked", []) as Array).size(), int(best.get("bag", -1)), int(best.get("free", -1))])
	if best.is_empty():
		return {}
	var tri := Trial.new(run)
	for u in best["parked"]:
		var p := run.board.get_item(int(u))
		t.check(tri.move(int(u), p.origin, p.rotation, [] as Array[int], true), "试摆：%s 挪到地上" % p.def.id)
	t.check(tri.move(uid, best["at"], best["rot"]), "试摆：盾放进包")
	t.check(tri.confirm(), "确认摆放")
	t.check(run.board.has_item(uid) and (best["parked"] as Array).all(func(u) -> bool: return run.storage.has_item(int(u))), "盾在包里，挪走的在地上")
	return best


## 这一场打完玩家还剩多少生命（战斗结果的终局快照 hp [当前, 上限]）
static func watch_hp(run: RunState, sink: Array) -> void:
	run.events.battle_finished.connect(func(n: MapNode, res: BattleResult, won: bool):
		var hp: Array = ((res.final.get("sides", [{}])[0] as Dictionary).get("resources", {}) as Dictionary).get("hp", [-1, -1])
		sink.append({"node": n.id, "type": String(n.type), "won": won, "hp": hp, "sec": res.duration_sec()}))


## 体力（局内的命数，[member RunState.vitality]），不是战斗生命：战斗生命每场重置，看 [method watch_hp] 记的终局快照
static func _vitality(run: RunState) -> String:
	return "%d/%d" % [run.vitality.current, run.vitality.maximum] if run.vitality != null else "?"


## 走到出生点、走上搜索点、事件屏选「搜索」、搜到第 searches 次；翻出来的都按揭示过记（走开时落到地上）。返回那面盾
static func _search_shield(t: TestCase, flow: GameFlow, run: RunState, route: Dictionary) -> ItemInstance:
	t.check(flow.pick_spawn(int(route["entry"])), "选出生点 %d" % int(route["entry"]))
	t.check(flow.step_to(int(route["node"])), "走上普通搜索点 %d" % int(route["node"]))
	t.eq(flow.screen, GameFlow.Screen.EVENT, "停在事件屏")
	t.check(flow.choose_event(0), "选「搜索」")
	var session := run.events.current_search
	var shield: ItemInstance = null
	var k := 1
	while session != null and session.active:
		for raw in session.last_new:
			flow.seen_loot[(raw as ItemInstance).uid] = true     # 搜索屏揭示放完 = 亮过
			if Loop._listed_shield(raw as ItemInstance):
				shield = raw as ItemInstance
		if shield != null or k >= int(route["searches"]):
			break
		session.search()
		k += 1
	t.not_null(shield, "第 %d 次搜索翻出带词条的 %s" % [k, String(route["def"])])
	if session != null and session.active:
		session.leave()
	Support.settle(flow)
	if shield != null:
		t.check(run.storage.has_item(shield.uid), "走开后落在地上（没自动进包）")
		t.eq(String(run.item_sources.get(str(shield.uid), {}).get("source", "")), "search", "来源记为普通搜索")
	return shield


static func _store_and_find(flow: GameFlow, def: ItemDef, affix: Dictionary) -> ItemInstance:
	flow.finish_result()
	flow.store_all()
	for raw in flow.meta.warehouse.items():
		var it := raw as ItemInstance
		if it.def == def and ItemAffixes.of(it) == affix:
			return it
	return null


## 走到最近的免费撤离点撤离。返回 {target, wallet, funds}：wallet / funds = 按下撤离那一刻（结算之前）的局内钱包和局外资金
static func _walk_extract(flow: GameFlow, run: RunState) -> Dictionary:
	var target := Loop._nearest_free_extract(run)
	if target >= 0 and run.travel.current_id != target:
		Support.walk_to(flow, target, GameFlow.Screen.EVENT)
	var out := {"target": target, "wallet": run.wallet.balance if run.wallet != null else 0, "funds": flow.meta.funds}
	if flow.screen == GameFlow.Screen.EVENT and run.events.pending_event() != null:
		flow.choose_event(0)
		Support.settle(flow)
	if flow.screen != GameFlow.Screen.RESULT and not run.is_over():
		out["wallet"] = run.wallet.balance if run.wallet != null else 0
		out["funds"] = flow.meta.funds
		flow.extract()
	return out


static func frame_room_route(t: TestCase, root: Window) -> void:
	t.begin("P04-5 返修 · A10 正式角色跨局：留空 → 真打 → 全拿填满（休眠）→ 搬出恢复 → 换场景读档 → 撤离 → 入库 → 下局出发页带同一件")
	var ledger: Array[String] = []
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	var run := Formal.depart(g, int(ROOM_ROUTE["seed"]))
	t.not_null(run, "出发页出发")
	if run == null:
		g.free()
		Support.cleanup(PREFIX)
		return
	var who := Formal.identity(run)
	t.eq(String(who["character"]), "andreus", "默认角色")
	t.eq(int(who["max_hp"]), Formal.config_max_hp(who["character"]), "正式生命上限 = 角色配置里的 %d（没改基线）" % Formal.config_max_hp(who["character"]))
	t.eq(String(who["difficulty"]), String(Formal.default_difficulty(flow)), "难度是出发页默认的第一档（%s）" % who["difficulty"])
	t.eq(run.vitality.current, run.vitality.maximum, "体力满格出发")
	t.check(run.build_sample, "构筑小样新局")
	var run_id := run.run_id
	ledger.append("出发 %s：%s 难度 %s 战斗生命上限 %d 体力 %s 负重上限 %d 开局 %s" % [run_id, who["character"], who["difficulty"], int(who["max_hp"]), _vitality(run), int(who["carry_cap"]), who["board"]])
	var shield := _search_shield(t, flow, run, ROOM_ROUTE)
	if shield == null:
		g.free()
		Support.cleanup(PREFIX)
		return
	var uid := shield.uid
	var affix := ItemAffixes.of(shield).duplicate(true)
	t.check(JSON.stringify(affix.get("rolls", [])).contains("room"), "这面带留白词条：%s" % JSON.stringify(affix.get("rolls", [])))
	ledger.append("搜索点 %d 第 %d 次搜到 %s（局内 %d）词条 %s" % [int(ROOM_ROUTE["node"]), int(ROOM_ROUTE["searches"]), shield.def.id, uid, JSON.stringify(affix.get("rolls", []))])
	# ① 留空：试摆里挪进包，挑放下后包里空格最多的位置，确认
	var fights: Array = []
	watch_hp(run, fights)
	var room := leave_room(t, run, uid)
	var free := int(room.get("free", -1))
	var e1 := _match(t, run, shield, "① 留空后")
	var need := min_free()
	t.check(need > 0, "规则表里留白的门槛 min_free = %d" % need)
	t.check(int(e1["free"]) >= need, "包里空 %d 格（≥ 门槛 %d，留白生效）" % [int(e1["free"]), need])
	ledger.append("① 留空：挪 %s 到地上，盾进包 %d，空 %d 格 · 格挡 %s（%s）" % [(room.get("parked", []) as Array).map(func(u) -> String: return String(run.storage.get_item(int(u)).def.id)), int(e1["bag"]), free, e1["value"], " + ".join(e1["parts"])])
	# ② 真打一场：最近的战斗点，正式生命
	var battle := Loop._nearest(run, &"battle")
	t.check(battle >= 0, "有走得到的战斗点 %d" % battle)
	var won0 := int(run.tally["battles_won"])
	if battle >= 0:
		Support.walk_to(flow, battle, GameFlow.Screen.LOOT)
	t.eq(flow.screen, GameFlow.Screen.LOOT, "打完停在战利品屏")
	t.eq(int(run.tally["battles_won"]), won0 + 1, "打赢了（正式生命）")
	var last: Dictionary = fights.back() if not fights.is_empty() else {}
	var hp: Array = last.get("hp", [-1, -1])
	t.eq(int(hp[1]), int(who["max_hp"]), "战斗里生命上限是正式的 %d" % int(who["max_hp"]))
	t.check(int(hp[0]) > 0, "活着打完：剩 %d/%d" % [int(hp[0]), int(hp[1])])
	_match(t, run, shield, "② 战后、拿战利品前")
	ledger.append("② 战斗点 %d 胜（%.1f 秒），战斗生命剩 %d/%d，体力（命数）%s" % [battle, float(last.get("sec", 0.0)), int(hp[0]), int(hp[1]), _vitality(run)])
	# ③ 全拿：先往背包里塞（作者答复：保持背包优先），留出来的空格被填，留白休眠；悬浮窗写休眠
	var board_before := run.board.items().map(func(i: ItemInstance) -> int: return i.uid)
	var took := flow.take_all_loot()
	Support.settle(flow)
	var came: Array[int] = []
	for raw in run.board.items():
		if not board_before.has((raw as ItemInstance).uid):
			came.append((raw as ItemInstance).uid)
	var e3 := _match(t, run, shield, "③ 全拿后")
	var room_rows := BuildTip.rows(shield, run.board).filter(func(r: Dictionary) -> bool: return String(r.get("affix", "")) == "room")
	t.eq(room_rows.size(), 1, "悬浮窗里按词条 id 找到留白那一行")
	var room_row: Dictionary = room_rows[0] if room_rows.size() == 1 else {}
	var filled := int(e3["free"]) < need
	ledger.append("③ 全拿 %d 件（进背包 %s）· 包里空 %d 格 · 格挡 %s（%s）" % [took, came, int(e3["free"]), e3["value"], " + ".join(e3["parts"])])
	# 这条路线必须真的跨过门槛（全拿挤进盾那只包）：没跨过就是路线失效，直接判失败，不跳过
	t.check(filled, "全拿挤进盾那只包，跨过门槛：空 %d 格 < %d" % [int(e3["free"]), need])
	if filled:
		t.check(float(e3["value"]) < float(e1["value"]), "全拿填满了留出的空格：格挡 %s → %s（留白休眠）" % [e1["value"], e3["value"]])
		t.check(not room_row.is_empty() and room_row["ok"] == false, "留白那一行写休眠：%s" % BuildTip.line_of(room_row) if not room_row.is_empty() else "（没找到留白行）")
		# ④ 搬出：把挤进盾那只包的新东西一件件挪到地上，直到空格回到 ≥ 2
		var moved: Array[int] = []
		for u in came:
			if int(expect_block(run.board, shield, false)["free"]) >= need:
				break
			if run.board.bag_of(u) == int(e3["bag"]) and InventoryService.transfer_auto(run.board, u, run.storage):
				moved.append(u)
		var e4 := _match(t, run, shield, "④ 搬出后")
		t.check(not moved.is_empty(), "真的搬出了东西（%d 件）" % moved.size())
		t.check(int(e4["free"]) >= need, "搬出后空格回到门槛以上（%d ≥ %d）" % [int(e4["free"]), need])
		t.eq(float(e4["value"]), float(e1["value"]), "搬出 %s 后格挡回到 %s" % [moved, e1["value"]])
		var back_rows := BuildTip.rows(shield, run.board).filter(func(r: Dictionary) -> bool: return String(r.get("affix", "")) == "room")
		t.check(back_rows.size() == 1 and back_rows[0]["ok"] == true, "留白那一行回到生效")
		t.check(moved.all(func(u: int) -> bool: return run.storage.has_item(u)), "搬出的在地上，仍归玩家")
		ledger.append("④ 搬出 %s 到地上 · 包里空 %d 格 · 格挡 %s" % [moved, int(e4["free"]), e4["value"]])
	var block_now := compiled_block(run, uid)
	# ⑤ 存档退出，换一个游戏场景读回（磁盘上的存档）
	t.check(flow.save_and_quit(), "存档退出")
	g.free()
	var g2 := Formal.game(root, PREFIX, true)
	var flow2: GameFlow = g2.flow
	t.check(flow2.continue_run(), "新场景里继续")
	var run2 := flow2.run
	t.eq(run2.run_id, run_id, "同一次远征")
	var back := run2.board.get_item(uid)
	t.not_null(back, "读回来盾还在背包里")
	if back == null:
		g2.free()
		Support.cleanup(PREFIX)
		return
	t.eq(ItemAffixes.of(back), affix, "词条逐字段相同")
	var e5 := _match(t, run2, back, "⑤ 读档后")
	t.eq(float(e5["value"]), block_now, "读档前后格挡相同")
	t.eq(_vitality(run2), _vitality(run) if run.vitality != null else "", "读回来体力相同")
	ledger.append("⑤ 读档：格挡 %s 体力 %s" % [e5["value"], _vitality(run2)])
	# ⑥ 撤离、入库
	var went := _walk_extract(flow2, run2)
	var target := int(went["target"])
	t.eq(flow2.screen, GameFlow.Screen.RESULT, "→ 结算")
	var result: RunResult = flow2.result
	t.check(result != null and result.is_extracted(), "撤离成功")
	if result == null:
		g2.free()
		Support.cleanup(PREFIX)
		return
	t.eq(result.carried.filter(func(i: ItemInstance) -> bool: return i.def == shield.def and ItemAffixes.of(i) == affix).size(), 1, "背出去的里有这面盾")
	# 资金：起点取在按下撤离之前（结算前），应得 = 起点 + 撤离那一刻钱包里的钱（免费撤离点不收费；撤离按 [method MetaState.absorb] 把钱包余额并进局外）
	var funds0 := int(went["funds"])
	var expect_funds := funds0 + int(went["wallet"]) + (result.star_funds if result != null else 0)
	t.eq(result.star_funds, 0, "这一局没有【众星】之类不论胜负的额外资金")
	t.eq(result.balance, int(went["wallet"]), "结算余额 = 撤离那一刻的钱包 %d" % int(went["wallet"]))
	var stored := _store_and_find(flow2, shield.def, affix)
	t.eq(flow2.meta.funds, expect_funds, "局外资金 %d → %d（= 起点 + 钱包 %d）" % [funds0, flow2.meta.funds, int(went["wallet"])])
	t.not_null(stored, "仓库里有这面盾，词条相同")
	if stored == null:
		g2.free()
		Support.cleanup(PREFIX)
		return
	var persisted := MetaSave.read(flow2.items, flow2.meta_path)
	t.check(persisted != null and persisted.warehouse.get_item(stored.uid) != null and ItemAffixes.of(persisted.warehouse.get_item(stored.uid)) == affix, "局外存档读回来同一件")
	ledger.append("⑥ 撤离点 %d：结算价值 %d 余额 %d · 局外资金 %d → %d · 仓库编号 %d" % [target, result.value, result.balance, funds0, flow2.meta.funds, stored.uid])
	# ⑦ 下一局：出发页把仓库里的装备拖进包（同一面盾），出发
	var run3 := Formal.depart(g2, int(ROOM_ROUTE["seed"]) + 1)
	t.not_null(run3, "下一局出发")
	if run3 != null:
		t.check(run3.run_id != run_id, "另一次远征（%s → %s）" % [run_id, run3.run_id])
		t.eq(int(Formal.identity(run3)["max_hp"]), Formal.config_max_hp(who["character"]), "下一局还是正式生命（角色配置）")
		var carried_in: ItemInstance = null
		for raw in run3.board.items():
			var it := raw as ItemInstance
			var src: Dictionary = run3.item_sources.get(str(it.uid), {})
			if String(src.get("source", "")) == "warehouse" and int(src.get("source_uid", -1)) == stored.uid:
				carried_in = it
		t.not_null(carried_in, "出发页带进包的里有那一件（仓库 %d）" % stored.uid)
		if carried_in != null:
			t.eq(ItemAffixes.of(carried_in), affix, "词条照旧")
			_match(t, run3, carried_in, "⑦ 下一局开局")
			ledger.append("⑦ 下一局 %s：仓库 %d → 局内 %d · 格挡 %s" % [run3.run_id, stored.uid, carried_in.uid, compiled_block(run3, carried_in.uid)])
	for line in ledger:
		print("[p04-formal] " + line)
	g2.free()
	Support.cleanup(PREFIX)


static func frame_natural_failure(t: TestCase, root: Window) -> void:
	t.begin("P04-5 返修 · A10 失败分支：盾留空进包、放下武器，正式生命一路打下去直到这一局真的失败；盾随局丢失、不进仓库")
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	var run := Formal.depart(g, int(ROOM_ROUTE["seed"]))
	if run == null:
		t.check(false, "出发不了")
		g.free()
		return
	var shield := _search_shield(t, flow, run, ROOM_ROUTE)
	if shield == null:
		g.free()
		Support.cleanup(PREFIX)
		return
	var affix := ItemAffixes.of(shield).duplicate(true)
	leave_room(t, run, shield.uid)
	# 把武器都放到地上再打：不靠某一个敌人恰好抽到多强的配装才输得了
	for raw in run.board.items():
		var it := raw as ItemInstance
		if it.def.tags.has(&"weapon"):
			t.check(InventoryService.transfer_auto(run.board, it.uid, run.storage), "放下武器 %s" % it.def.id)
	var seen_fights: Array = []
	watch_hp(run, seen_fights)
	var fights: Array[String] = []
	var guard := 0
	while not run.is_over() and guard < 40:
		guard += 1
		var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
		var best := -1
		for id in run.map.node_ids():
			var n := run.map.get_node(id)
			if BATTLE_TYPES.has(n.type) and not n.is_visited() and dist.has(id) and (best < 0 or int(dist[id]) < int(dist[best])):
				best = id
		if best < 0:
			break
		var had := run.board.has_item(shield.uid)
		Support.walk_to(flow, best, GameFlow.Screen.LOOT)
		var hp: Array = (seen_fights.back() as Dictionary).get("hp", [-1, -1]) if not seen_fights.is_empty() else [-1, -1]
		fights.append("%d:%s:%s 生命 %d/%d 体力 %s%s" % [best, run.map.get_node(best).type, "胜" if not seen_fights.is_empty() and bool(seen_fights.back()["won"]) else "负", int(hp[0]), int(hp[1]), _vitality(run), "" if had else "(盾不在包)"])
		if flow.screen == GameFlow.Screen.LOOT:
			flow.discard_loot()
		Support.settle(flow)
	t.check(run.is_over() and run.phase == RunState.Phase.DEFEATED, "这一局真的失败了（%s）" % ", ".join(fights))
	t.check(run.board.has_item(shield.uid), "失败那一刻盾在背包里")
	t.check(int(run.tally["battles_lost"]) >= 1, "输在战斗里（打了 %d 场，输 %d 场，体力 %s）" % [fights.size(), int(run.tally["battles_lost"]), _vitality(run)])
	Support.settle(flow)
	t.eq(flow.screen, GameFlow.Screen.RESULT, "→ 结算")
	if flow.result != null:
		t.check(not flow.result.is_extracted(), "结局：失败")
		t.eq(flow.result.carried.filter(func(i: ItemInstance) -> bool: return i.def == shield.def and ItemAffixes.of(i) == affix).size(), 0, "盾没被带出")
	var stored := _store_and_find(flow, shield.def, affix)
	t.check(stored == null, "仓库里没有这面盾")
	print("[p04-formal] 失败分支 种子 %d：%s；结局 %s" % [int(ROOM_ROUTE["seed"]), ", ".join(fights), String(flow.result.outcome) if flow.result != null else "?"])
	g.free()
	Support.cleanup(PREFIX)


static func frame_earth_layer(t: TestCase, root: Window) -> void:
	t.begin("P04-5 返修 · 大地守护正式路径：出发页万神院选大地 → 搜到清单盾 → 试摆入包时挂上 → 编译真加格挡 → 撤离入库后摘掉，下一局不带")
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	t.check(Formal.open_temple(flow, TempLayers.EARTH), "老玩家存档前置：万神院已到、大地神殿已开")
	var run := Formal.depart(g, int(EARTH_ROUTE["seed"]), &"", -1, TempLayers.EARTH)
	t.not_null(run, "出发页选大地、出发")
	if run == null:
		g.free()
		Support.cleanup(PREFIX)
		return
	t.eq(run.active_faith_id(), TempLayers.EARTH, "这一局有效奉大地")
	var who := Formal.identity(run)
	t.eq(int(who["max_hp"]), Formal.config_max_hp(who["character"]), "正式生命 = 角色配置 %d" % Formal.config_max_hp(who["character"]))
	var shield := _search_shield(t, flow, run, EARTH_ROUTE)
	if shield == null:
		g.free()
		Support.cleanup(PREFIX)
		return
	var affix := ItemAffixes.of(shield).duplicate(true)
	t.check(not TempLayers.held(shield), "在地上时还没挂")
	leave_room(t, run, shield.uid, true)
	t.check(TempLayers.held(shield), "正式入包时挂上大地守护")
	t.check(run.temp_issued.has(String(TempLayers.EARTH_GUARD)), "这次远征记了一次")
	var e := _match(t, run, shield, "入包后（含大地守护）", true)
	var without := expect_block(run.board, shield, false)
	t.check(float(e["value"]) > float(without["value"]), "临时层真进了编译：%s > 不算临时层的 %s" % [e["value"], without["value"]])
	var rows := BuildTip.rows(shield, run.board, [] as Array[int], run.active_faith_id())
	t.check(rows.any(func(r: Dictionary) -> bool: return r["ok"] == true and String(r["layer"]) != "perm"), "悬浮窗有一行生效的临时层")
	_walk_extract(flow, run)
	t.check(flow.result != null and flow.result.is_extracted(), "撤离成功")
	var stored := _store_and_find(flow, shield.def, affix)
	t.not_null(stored, "仓库里有这面盾")
	if stored != null:
		t.check(not TempLayers.held(stored), "入库后临时层摘掉")
		var persisted := MetaSave.read(flow.items, flow.meta_path)
		var p := persisted.warehouse.get_item(stored.uid) if persisted != null else null
		t.check(p != null and not TempLayers.held(p), "局外存档里也没有")
		var run2 := Formal.depart(g, int(EARTH_ROUTE["seed"]) + 1, &"", -1, TempLayers.EARTH)
		var again: ItemInstance = null
		if run2 != null:
			for raw in run2.board.items():
				var src: Dictionary = run2.item_sources.get(str((raw as ItemInstance).uid), {})
				if int(src.get("source_uid", -1)) == stored.uid:
					again = raw
		t.not_null(again, "下一局（还奉大地）带着它出发")
		if again != null:
			t.check(not TempLayers.held(again), "仓库带出的不再挂（只认普通搜索、正常战利品）")
			_match(t, run2, again, "下一局开局", true)
	print("[p04-formal] 大地 种子 %d：%s 词条 %s · 入包格挡 %s（%s）" % [int(EARTH_ROUTE["seed"]), shield.def.id, JSON.stringify(affix.get("rolls", [])), e["value"], " + ".join(e["parts"])])
	g.free()
	Support.cleanup(PREFIX)
