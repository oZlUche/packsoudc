## P05-7 补测（fix-02 · QA-Process-Coverage-tests r1）· B11 两条实战路线的常驻用例（检验线 2026-12-15-qa-joined 的 dust2 / real / trip 原为临时探针）。
## 全程走正式 [GameFlow]：出征、走步、战前准备、战斗、撤离、结算、入库、再出征；加工走仓库真实服务（尘制、补槽、刷新留旧、转移）。
## 1 空仓尘制：staffcraft 1、未首制，尘制魔法杖 → 补一槽 → 带入战斗 → 撤离 → 入库 → 读档；成品只一件、词条照旧、无临时层、不记真料首制
## 2 自然掉落：普通搜索翻出带词条的盾（P04 同一条自然路线）→ 撤离入库 → 刷新留旧（锁位）→ 同位转入另一面盾的一条 → 重读 →
##   带它再战 → 撤离入库：来源消失、锁位与新词条跨局保持、临时层清空
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Loop := preload("res://tests/run/test_p04_loop.gd")
const Ledger := preload("res://tests/run/p05_ledger.gd")
const PREFIX := "p05_7_routes"


static func _recipe(id: String) -> SmithRecipeDef:
	for rec in SmithRecipeDef.load_all():
		if String(rec.id) == id:
			return rec
	return null


## 局外仓库里 def 相同、词条逐字段相同的那几件
static func _matches(meta: MetaState, def: ItemDef, affix: Dictionary) -> Array:
	return meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def == def and ItemAffixes.of(i) == affix)


## 带着仓库里 [param uid] 出征：打最近一场、不拿战利品、走到免费撤离点撤离、结算、全部入库。返回 {ok, won, run_id, in_uid, block}
static func _trip(t: TestCase, f: GameFlow, c: TestSupport.Content, kit: LoadoutDef, seed_value: int, uid: int, tag: String) -> Dictionary:
	var out := {"ok": false}
	var run := f.begin(c.chapter, kit, seed_value, [uid] as Array[int])
	t.not_null(run, "%s：出征" % tag)
	if run == null:
		return out
	var inside: ItemInstance = null
	for raw in run.board.items() + run.storage.items():
		var it := raw as ItemInstance
		var src: Dictionary = run.item_sources.get(str(it.uid), {})
		if String(src.get("source", "")) == "warehouse" and int(src.get("source_uid", -1)) == uid:
			inside = it
	t.not_null(inside, "%s：局里有从仓库带出的那一件" % tag)
	if inside == null:
		return out
	if run.map.entry_ids.size() > 0 and run.travel.current_id < 0:
		f.pick_spawn(int(run.map.entry_ids[0]))
	if not run.board.has_item(inside.uid) and not InventoryService.transfer_auto(run.storage, inside.uid, run.board):
		Loop._leave_room(t, run, inside.uid)
	t.check(run.board.has_item(inside.uid), "%s：在背包里上场" % tag)
	var block := -1
	if run.board.has_item(inside.uid):
		var spec := run.compile_player()
		block = spec.item_of(inside.uid).stats.total_of(BattleStats.BLOCK) if spec.item_of(inside.uid) != null else -1
	var won0 := int(run.tally["battles_won"])
	var battle := Loop._nearest(run, &"battle")
	t.check(battle >= 0, "%s：有走得到的战斗点 %d" % [tag, battle])
	if battle >= 0:
		Support.walk_to(f, battle, GameFlow.Screen.LOOT)
	if f.screen == GameFlow.Screen.LOOT:
		f.discard_loot()
	Support.settle(f)
	t.eq(int(run.tally["battles_won"]), won0 + 1, "%s：打赢一场" % tag)
	var target := Loop._nearest_free_extract(run)
	t.check(target >= 0, "%s：有走得到的免费撤离点" % tag)
	if target >= 0 and run.travel.current_id != target:
		Support.walk_to(f, target, GameFlow.Screen.EVENT)
	if f.screen == GameFlow.Screen.EVENT and f.run.events.pending_event() != null:
		f.choose_event(0)
		Support.settle(f)
	if f.screen != GameFlow.Screen.RESULT and not run.is_over():
		t.check(f.extract(), "%s：撤离" % tag)
	t.eq(f.screen, GameFlow.Screen.RESULT, "%s：→ 结算" % tag)
	var result: RunResult = f.result
	t.check(result != null and result.is_extracted(), "%s：撤离成功" % tag)
	if result == null:
		return out
	var run_id := run.run_id
	f.finish_result()
	f.store_all()
	return {"ok": true, "won": int(run.tally["battles_won"]) - won0, "run_id": run_id, "in_uid": inside.uid, "block": block}


static func run_dust_to_battle(t: TestCase) -> void:
	t.begin("P05-7 · B11 路线 1：空仓尘制魔法杖 → 补一槽 → 带入战斗 → 撤离 → 入库 → 读档；只一件、词条照旧、无临时层、不记真料首制、账对得上")
	var c := NodeScreens._route_content()
	var kit := NodeScreens._kit(c)
	var rec := _recipe("smith_magic_staff")
	t.not_null(rec, "魔法杖配方在")
	if rec == null:
		return
	var f := Support.flow(c, PREFIX)
	f.event_defs = c.events
	f.meta.tech_levels["staffcraft"] = 1
	f.meta.funds = 1000
	f.meta.dust = 1000
	f.save_meta()
	t.eq(f.meta.warehouse.item_count(), 0, "空仓")
	t.check(not f.meta.has_forged(rec.id), "未首制")
	var made := StandardCraft.craft(f.meta, rec, StandardCraft.MODE_DUST, f.items)
	f.save_meta()
	t.not_null(made, "尘制成品")
	if made == null:
		Support.cleanup(PREFIX)
		return
	t.check(ItemAffixes.of(made).is_empty(), "尘制标准版没有随机词条")
	var p := AffixFill.plan(f.meta, made.uid, f.items)
	t.eq(String(p["why"]), "", "能补一槽")
	t.eq(String(f.fill_affix(made.uid, String(p["key"]))["why"]), "", "补槽成交")
	var affix := ItemAffixes.of(made).duplicate(true)
	t.eq((affix.get("rolls", []) as Array).size(), 1, "补上一条")
	var before := Ledger.snapshot(f.meta)
	var trip := _trip(t, f, c, kit, 1005, made.uid, "尘制魔法杖")
	if not bool(trip["ok"]):
		Support.cleanup(PREFIX)
		return
	var stored := _matches(f.meta, made.def, affix)
	t.eq(stored.size(), 1, "入库：同一定义、词条逐字段相同的只有一件")
	t.eq(f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def == made.def).size(), 1, "仓库里这把杖总共一把（没有复制）")
	if stored.size() == 1:
		var s := stored[0] as ItemInstance
		t.check(TempLayers.of(s).is_empty(), "入库后没有临时层")
		var back := MetaSave.read(c.items, f.meta_path)
		var persisted := back.warehouse.get_item(s.uid) if back != null else null
		t.check(persisted != null and ItemAffixes.of(persisted) == affix, "局外存档读回：同一件，词条相同")
	t.check(not f.meta.has_forged(rec.id), "尘制不记真料首制（出征回来也一样）")
	var after := Ledger.snapshot(f.meta)
	t.eq(int(after["dust"]), int(before["dust"]), "出征撤离不动尘")
	print("[p05-7-route-1] 种子 1005 · 远征 %s · 仓库编号 %d → 局内 %d · 编译格挡 %d · 胜 %d · 账 %s" % [trip["run_id"], made.uid, int(trip["in_uid"]), int(trip["block"]), int(trip["won"]), Ledger.describe(Ledger.diff(before, after))])
	f.to_main_menu()
	Support.cleanup(PREFIX)


## 一面同定义的掉落盾，词条照 [param rolls] 手写（来源 loot）
static func _shield(def: ItemDef, rolls: Array) -> ItemInstance:
	var inst := ItemInstance.create(def, 0)
	var rs: Array = []
	for pair in rolls:
		rs.append({"id": String(pair[0]), "value": int(pair[1])})
	inst.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "src": ItemAffixes.SRC_LOOT, "slots": rolls.size(), "rolls": rs}
	return inst


static func run_natural_process_battle(t: TestCase) -> void:
	t.begin("P05-7 · B11 路线 2：自然掉落的盾 → 撤离入库 → 刷新留旧（锁位）→ 同位转入另一面盾的一条 → 重读 → 带它再战 → 撤离入库；来源消失，锁位与新词条跨局保持，无临时层")
	var c := NodeScreens._route_content()
	var kit := NodeScreens._kit(c)
	var route := Loop.find_route(c, kit)
	t.check(not route.is_empty(), "找到自然路线：%s" % [route])
	if route.is_empty():
		return
	var got := Loop._start_with_shield(t, c, kit, route)
	if got.is_empty():
		Support.cleanup(Loop.PREFIX)
		return
	var f: GameFlow = got["flow"]
	var run: RunState = got["run"]
	var shield: ItemInstance = got["shield"]
	var affix0 := ItemAffixes.of(shield).duplicate(true)
	if not run.board.has_item(shield.uid):
		Loop._leave_room(t, run, shield.uid)
	var target := Loop._nearest_free_extract(run)
	if target >= 0 and run.travel.current_id != target:
		Support.walk_to(f, target, GameFlow.Screen.EVENT)
	if f.screen == GameFlow.Screen.EVENT and f.run.events.pending_event() != null:
		f.choose_event(0)
		Support.settle(f)
	if f.screen != GameFlow.Screen.RESULT and not run.is_over():
		t.check(f.extract(), "第一趟撤离")
	t.check(f.result != null and f.result.is_extracted(), "第一趟撤离成功")
	f.finish_result()
	f.store_all()
	var home := _matches(f.meta, shield.def, affix0)
	t.eq(home.size(), 1, "自然掉落的盾入库一件")
	if home.size() != 1:
		Support.cleanup(Loop.PREFIX)
		return
	var u := (home[0] as ItemInstance).uid
	f.meta.funds = maxi(f.meta.funds, 1000)
	f.meta.dust = maxi(f.meta.dust, 1000)
	f.save_meta()
	# 刷新：挑第一条有别的结果可换的，付费后留旧：词条不变、这一条锁成加工位
	var at := -1
	var rp := {}
	for i in (affix0["rolls"] as Array).size():
		rp = AffixRefresh.plan(f.meta, u, i, f.items)
		if String(rp["why"]) == "":
			at = i
			break
	t.check(at >= 0, "有一条能刷新（%s %s）" % [String(shield.def.id), JSON.stringify(affix0)])
	if at < 0:
		Support.cleanup(Loop.PREFIX)
		return
	t.eq(f.refresh_affix(u, at, String(rp["key"])), "", "刷新第 %d 条付费" % (at + 1))
	t.eq(f.choose_refresh(f.meta.process_ops, false), "", "留旧")
	var kept := f.meta.warehouse.get_item(u)
	t.eq((ItemAffixes.of(kept)["rolls"] as Array), (affix0["rolls"] as Array), "留旧：各条原样")
	t.eq(AffixRefresh.lock_of(kept), at, "第 %d 条锁成加工位" % (at + 1))
	# 同位转移：另一面同定义的掉落盾，挑一条能转进锁位、值或种类不同的
	var old_roll: Dictionary = (ItemAffixes.of(kept)["rolls"] as Array)[at]
	var source: ItemInstance = null
	for cand in [["edge", 1], ["room", 2], ["flat", 1], ["pct", 5], ["room", 1], ["edge", 2], ["flat", 2], ["pct", 3]]:
		if String(cand[0]) == String(old_roll["id"]) and int(cand[1]) == int(old_roll["value"]):
			continue
		var s := _shield(shield.def, [cand])
		s.uid = f.meta.allocate_uid()
		f.meta.warehouse.try_add(s, true)
		if String(AffixTransfer.plan(f.meta, u, at, s.uid, 0, f.items)["why"]) == "":
			source = s
			break
		f.meta.warehouse.remove(s.uid)
	t.not_null(source, "找到一面能同位转入的来源盾")
	if source == null:
		Support.cleanup(Loop.PREFIX)
		return
	f.save_meta()
	var new_roll: Dictionary = (ItemAffixes.of(source)["rolls"] as Array)[0]
	var tp := AffixTransfer.plan(f.meta, u, at, source.uid, 0, f.items)
	t.eq(String(f.transfer_affix(u, at, source.uid, 0, String(tp["key"]))["why"]), "", "同位转移成交")
	var after := ItemAffixes.of(f.meta.warehouse.get_item(u)).duplicate(true)
	t.eq(((after["rolls"] as Array)[at] as Dictionary)["id"], new_roll["id"], "锁位换成来源那一条")
	t.check(not f.meta.warehouse.has_item(source.uid), "来源整件消耗")
	# 重读：磁盘上来源没了、锁位还在
	var back := MetaSave.read(c.items, f.meta_path)
	t.check(back != null and not back.warehouse.has_item(source.uid), "重读：来源不在仓库")
	var bt := back.warehouse.get_item(u) if back != null else null
	t.eq([AffixRefresh.canon(ItemAffixes.of(bt)) if bt != null else "", AffixRefresh.lock_of(bt) if bt != null else -9], [AffixRefresh.canon(after), at], "重读：词条与锁位相同")
	# 带它再战一趟
	var trip := _trip(t, f, c, kit, int(route["seed"]) + 1000, u, "加工后的盾")
	if not bool(trip["ok"]):
		Support.cleanup(Loop.PREFIX)
		return
	var base_block := StatMath.from_float(float(BattleCompiler.profile_of(shield.def, false).base_stats.get(&"block", 0.0)))
	t.check(int(trip["block"]) >= base_block, "上场编译格挡 %s ≥ 本体 %s" % [StatMath.to_float(int(trip["block"])), StatMath.to_float(base_block)])
	var final := _matches(f.meta, shield.def, after)
	t.eq(final.size(), 1, "第二趟回来：入库一件，词条与加工后相同")
	if final.size() == 1:
		var s := final[0] as ItemInstance
		t.eq(AffixRefresh.lock_of(s), at, "锁位跨局保持")
		t.check(TempLayers.of(s).is_empty(), "无临时层")
	t.eq(f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return ItemAffixes.of(i) == ItemAffixes.of(source) and i.def == shield.def).size(), 0, "来源那面盾没有回来")
	print("[p05-7-route-2] 种子 %d → %d · 盾 %s · 原词条 %s → %s · 编译格挡 %s · 远征 %s" % [int(route["seed"]), int(route["seed"]) + 1000, String(shield.def.id),
		JSON.stringify(affix0.get("rolls", [])), JSON.stringify(after.get("rolls", [])), StatMath.to_float(int(trip["block"])), trip["run_id"]])
	f.to_main_menu()
	Support.cleanup(Loop.PREFIX)
