## P04-5 返修（Codex c3d54b121 第 2 条）· A6 存读与经济、A12 可靠性的补证。全走真游戏场景和出发页（[code]p04_formal.gd[/code]）：
## - A6 仓满待收：带永久词条、身上挂着真实大地守护的盾撤离，仓库满了收不下 → 留在结算棋盘上待收（词条在、临时层清零、只在一处），
##   卖掉一件腾位再收 → 进仓库，下一局带得出
## - A6 + A12 托付：同一面盾在免费撤离点托付；确认前存档重启、确认后存档失败重启两个断点，最后只交出一次、只入库一次
## - A12 付费撤离：带钱出发，在付费撤离点付费撤离，结算时局外档写失败 → 重启：钱只扣一次、盾只入库一次
## - A6 合成：配方输入和会带词条的装备求交集；没有交集就给出清单和「合不了」的证据
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Loop := preload("res://tests/run/test_p04_loop.gd")
const FormalLoop := preload("res://tests/run/test_p04_formal_loop.gd")
const Rel := preload("res://tests/run/test_p04_reliability.gd")
const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const PREFIX := "p04a6"


## 奉大地出发、搜到钢圆盾、贴边放进包（挂上大地守护）。返回 {g, flow, run, shield, def, rolls}
static func _earth_shield(t: TestCase, root: Window, funds := 0) -> Dictionary:
	var route: Dictionary = FormalLoop.EARTH_ROUTE
	var g := Formal.game(root, PREFIX)
	Formal.open_temple(g.flow, TempLayers.EARTH)
	var run := Formal.depart(g, int(route["seed"]), &"", -1, TempLayers.EARTH, funds)
	if run == null:
		t.check(false, "出发不了")
		g.free()
		return {}
	var shield := FormalLoop._search_shield(t, g.flow, run, route)
	if shield == null:
		g.free()
		return {}
	FormalLoop.leave_room(t, run, shield.uid, true)
	t.check(TempLayers.held(shield), "盾挂着真实的大地守护")
	var e := FormalLoop._match(t, run, shield, "入包", true)
	t.check(" ".join(e["parts"]).contains("大地守护"), "编译里有大地守护这一层")
	return {"g": g, "flow": g.flow, "run": run, "shield": shield, "def": shield.def, "rolls": (ItemAffixes.of(shield).get("rolls", []) as Array).duplicate(true)}


## 这面盾（同种 + 词条逐字段相同）在局外仓库 + 结算棋盘 + 包架里一共几件
static func _count_meta(meta: MetaState, def: ItemDef, rolls: Array) -> int:
	return Rel._count_warehouse(meta, def, rolls)


static func _find(list: Array, def: ItemDef, rolls: Array) -> ItemInstance:
	for raw in list:
		if Rel._same(raw as ItemInstance, def, rolls):
			return raw
	return null


static func frame_full_warehouse(t: TestCase, root: Window) -> void:
	t.begin("P04-5 返修 · A6 仓满待收：带词条、挂着真实大地守护的盾撤离，仓库满了收不下 → 留在结算棋盘待收；卖一件腾位再收；下一局带得出")
	var got := _earth_shield(t, root)
	if got.is_empty():
		Support.cleanup(PREFIX)
		return
	var g: Node = got["g"]
	var flow: GameFlow = got["flow"]
	var def: ItemDef = got["def"]
	var rolls: Array = got["rolls"]
	FormalLoop._walk_extract(flow, got["run"])
	t.check(flow.result != null and flow.result.is_extracted(), "撤离成功")
	# 前提：老玩家仓库已满（测试直接用 1 格的燧石把空位塞满）
	var flint := flow.items.get_def(&"flint")
	var filled := 0
	while flow.meta.warehouse.try_add(ItemInstance.create(flint), true):
		filled += 1
	t.check(filled >= 0 and not flow.meta.warehouse.can_admit(flint), "仓库塞满了（塞进 %d 块燧石）" % filled)
	flow.finish_result()
	var moved: Dictionary = flow.store_all()
	var waiting := _find(flow.meta.board.items() if flow.meta.board != null else [], def, rolls)
	t.not_null(waiting, "盾收不进仓库，留在结算棋盘上待收（%s）" % [moved])
	if waiting == null:
		g.free()
		Support.cleanup(PREFIX)
		return
	t.check(not TempLayers.held(waiting), "待收的不挂临时层（回营清零）")
	t.eq(_count_meta(flow.meta, def, rolls), 1, "局外只有这一处")
	flow.save_meta()
	var disk := MetaSave.read(flow.items, flow.meta_path)
	t.not_null(_find(disk.board.items() if disk != null and disk.board != null else [], def, rolls), "存档读回来还在待收的棋盘上")
	t.eq(_count_meta(disk, def, rolls), 1, "读回来也只有一处")
	# 腾位：在出售页卖掉一块燧石（真出售，拿钱），再收
	var funds0 := flow.meta.funds
	var sold := 0
	while _find(flow.meta.warehouse.items(), def, rolls) == null and sold < filled:     # 别的战利品也会来抢腾出的格子，最多把燧石卖光
		var one := _first_of(flow.meta.warehouse, flint)
		if one == null or flow.sell_item(one.uid) < 0:
			break
		sold += 1
		flow.store_all()     # 每卖一块就再点一次「全部收起」，收得下为止
	t.check(sold > 0, "卖掉 %d 块燧石后收得下" % sold)
	t.check(flow.meta.funds >= funds0, "卖了拿钱（%d → %d）" % [funds0, flow.meta.funds])
	var stored := _find(flow.meta.warehouse.items(), def, rolls)
	t.not_null(stored, "腾出位置后收进仓库")
	t.eq(_count_meta(flow.meta, def, rolls), 1, "还是只有一件")
	if stored != null:
		t.check(not TempLayers.held(stored), "仓库里的不挂临时层")
		# 下一局：把燧石清走一些好让出发页带得进包（玩家会挑着带；这里只关心这面盾）
		for raw in flow.meta.warehouse.items():
			if (raw as ItemInstance).def == flint:
				flow.meta.warehouse.remove((raw as ItemInstance).uid)
		var run2 := Formal.depart(g, 39, &"", -1, TempLayers.EARTH)
		var again := _find(run2.board.items(), def, rolls) if run2 != null else null
		t.not_null(again, "下一局从出发页带着它出发")
		if again != null:
			t.check(not TempLayers.held(again), "仓库带出的不再挂大地守护")
	g.free()
	Support.cleanup(PREFIX)


static func _first_of(box: ItemContainer, def: ItemDef) -> ItemInstance:
	for raw in box.items():
		if (raw as ItemInstance).def == def:
			return raw
	return null


static func frame_entrust_breakpoints(t: TestCase, root: Window) -> void:
	t.begin("P04-5 返修 · A6/A12 托付：带词条、挂着大地守护的盾在免费撤离点托付；确认前存档重启、确认后局内档写失败重启，最后只交出一次、只入库一次")
	var got := _earth_shield(t, root)
	if got.is_empty():
		Support.cleanup(PREFIX)
		return
	var g: Node = got["g"]
	var flow: GameFlow = got["flow"]
	var run: RunState = got["run"]
	var uid: int = (got["shield"] as ItemInstance).uid
	var def: ItemDef = got["def"]
	var rolls: Array = got["rolls"]
	var exit := Loop._nearest_free_extract(run)
	t.check(exit >= 0, "有免费撤离点 %d" % exit)
	Support.walk_to(flow, exit, GameFlow.Screen.EVENT)
	t.check(flow.entrust_open(run.current_node()), "站在免费撤离点上能托付")
	t.check(flow.open_safe(run.current_node()), "打开托付")
	var safe := SafeModule.of(run)
	t.check(InventoryService.transfer_auto(run.board, uid, safe.inventory), "盾放进托付格子")
	t.check(TempLayers.held(safe.inventory.get_item(uid)), "放进去还没确认：临时层还在")
	# 断点 ①：确认前存档退出 → 重启
	t.check(flow.save_and_quit(), "确认前存档退出")
	g.free()
	g = Formal.game(root, PREFIX, true)
	flow = g.flow
	t.check(flow.continue_run(), "重启继续")
	run = flow.run
	safe = SafeModule.of(run)
	t.eq(Rel._count_run(run, def, rolls) + (1 if safe.inventory.has_item(uid) else 0), 1, "① 重启后这面盾只在一处")
	t.check(safe.inventory.has_item(uid) and not safe.is_sealed(uid), "① 还在托付格子里、没交出去")
	# 断点 ②：确认托付后局内档写失败 → 重启：磁盘上是确认前那份，再确认一次
	if flow.screen != GameFlow.Screen.SAFE:
		flow.open_safe(run.current_node())
	var tmp := Rel._block(t, flow.save_path)
	t.check(flow.close_safe(), "确认托付（交出去）")
	t.check(safe.is_sealed(uid), "内存里交出去了")
	t.check(not TempLayers.held(safe.inventory.get_item(uid)), "确认托付清除临时层")
	t.check(not flow.save(), "这时局内档写失败")
	g.free()
	Rel._unblock(t, tmp)
	g = Formal.game(root, PREFIX, true)
	flow = g.flow
	t.check(flow.continue_run(), "② 重启继续（磁盘上是确认前那份）")
	run = flow.run
	safe = SafeModule.of(run)
	t.check(safe.inventory.has_item(uid) and not safe.is_sealed(uid), "② 没提交：还在格子里、没交出去")
	t.eq(Rel._count_run(run, def, rolls) + (1 if safe.inventory.has_item(uid) else 0), 1, "② 只在一处")
	if flow.screen != GameFlow.Screen.SAFE:
		flow.open_safe(run.current_node())
	t.check(flow.close_safe(), "② 再确认一次")
	t.check(safe.is_sealed(uid), "交出去了")
	t.check(flow.save(), "这回存上了")
	# 撤离结算：托付的照样算带出，入库一次
	FormalLoop._walk_extract(flow, run)
	t.check(flow.result != null and flow.result.is_extracted(), "撤离成功")
	t.eq(flow.result.carried.filter(func(i: ItemInstance) -> bool: return Rel._same(i, def, rolls)).size(), 0, "不算背出去的")
	t.eq(flow.result.safe_items.filter(func(i: ItemInstance) -> bool: return Rel._same(i, def, rolls)).size(), 1, "结算的托付件里这面盾 1 件")
	flow.finish_result()
	flow.store_all()
	t.eq(_count_meta(flow.meta, def, rolls), 1, "入库 1 件")
	var stored := _find(flow.meta.warehouse.items(), def, rolls)
	t.check(stored != null and not TempLayers.held(stored), "仓库里那件没有临时层，词条照旧")
	var disk := MetaSave.read(flow.items, flow.meta_path)
	t.eq(_count_meta(disk, def, rolls), 1, "局外存档里 1 件")
	print("[p04-a6] 托付：撤离点 %d，盾 %s 词条 %s；确认前重启、确认后写失败重启各一次，最后交出 1 次、入库 1 件" % [exit, def.id, JSON.stringify(rolls)])
	g.free()
	Support.cleanup(PREFIX)


static func frame_paid_extract_fee(t: TestCase, root: Window) -> void:
	t.begin("P04-5 返修 · A12 付费撤离：带钱出发，付费撤离点扣费后、结算局外档写失败 → 重启：钱只扣一次、盾只入库一次、局数只记一次")
	var got := _earth_shield(t, root, 100)
	if got.is_empty():
		Support.cleanup(PREFIX)
		return
	var g: Node = got["g"]
	var flow: GameFlow = got["flow"]
	var run: RunState = got["run"]
	var def: ItemDef = got["def"]
	var rolls: Array = got["rolls"]
	t.eq(run.wallet.balance, 100, "出发页带了 100")
	var paid := -1
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"extract" and PaidExtracts.fee_of(n) > 0 and dist.has(id) and (paid < 0 or int(dist[id]) < int(dist[paid])):
			paid = id
	t.check(paid >= 0, "有走得到的付费撤离点 %d" % paid)
	if paid < 0:
		g.free()
		Support.cleanup(PREFIX)
		return
	var fee := PaidExtracts.fee_of(run.map.get_node(paid))
	Support.walk_to(flow, paid, GameFlow.Screen.EVENT)
	var wallet0 := run.wallet.balance
	var funds0 := flow.meta.funds
	var runs0 := flow.meta.runs
	t.check(flow.save(), "到撤离点时存上（之后的扣费和结算都没落盘）")
	var tmp := Rel._block(t, flow.meta_path)
	if flow.screen == GameFlow.Screen.EVENT and run.events.pending_event() != null:
		flow.choose_event(0)
		Support.settle(flow)
	if flow.screen != GameFlow.Screen.RESULT and not run.is_over():
		flow.extract()
	t.check(flow.result != null and flow.result.is_extracted(), "付费撤离成功")
	t.eq(run.wallet.balance, wallet0 - fee, "内存里扣了 %d（%d → %d）" % [fee, wallet0, run.wallet.balance])
	var disk := MetaSave.read(flow.items, flow.meta_path)
	t.eq(disk.funds, funds0, "局外档没写成：磁盘上资金没动")
	t.eq(_count_meta(disk, def, rolls), 0, "磁盘上没有这面盾")
	g.free()
	Rel._unblock(t, tmp)
	g = Formal.game(root, PREFIX, true)
	flow = g.flow
	t.check(flow.continue_run(), "重启：回到付费撤离点那一步")
	run = flow.run
	t.eq(run.wallet.balance, wallet0, "钱包是扣费前的 %d（没扣两次）" % wallet0)
	if flow.screen == GameFlow.Screen.EVENT and run.events.pending_event() != null:
		flow.choose_event(0)
		Support.settle(flow)
	if flow.screen != GameFlow.Screen.RESULT and not run.is_over():
		flow.extract()
	t.check(flow.result != null and flow.result.is_extracted(), "再撤一次成功")
	var balance := flow.result.balance if flow.result != null else -1
	t.eq(run.wallet.balance, wallet0 - fee, "只扣一次")
	flow.finish_result()
	flow.store_all()
	t.eq(_count_meta(flow.meta, def, rolls), 1, "入库 1 件")
	t.eq(flow.meta.runs, runs0 + 1, "局数只记一次")
	var disk2 := MetaSave.read(flow.items, flow.meta_path)
	t.eq(disk2.funds, flow.meta.funds, "磁盘上资金和内存一致（%d → %d，结算余额 %d）" % [funds0, disk2.funds, balance])
	t.eq(_count_meta(disk2, def, rolls), 1, "磁盘上 1 件")
	print("[p04-a6] 付费撤离：点 %d 收 %d；钱包 %d → %d；局外资金 %d → %d；结算余额 %d；写失败重启后只扣一次、入库 1 件" % [paid, fee, wallet0, run.wallet.balance, funds0, flow.meta.funds, balance])
	g.free()
	Support.cleanup(PREFIX)


static func frame_fusion_intersection(t: TestCase, root: Window) -> void:
	t.begin("P04-5 返修 · A6 合成：配方输入和会带词条的装备求交集；没有交集 = 带词条的装备合不了（给清单和拒绝证据）")
	var c := TestSupport.load_content("free_mode")
	var eligible := {}
	for raw_id in c.items.all_ids():
		var def := c.items.get_def(StringName(String(raw_id)))
		if def != null and def.rarity >= 1 and ItemAffixes.exclusion(def).is_empty() and ItemAffixes.slot_range(def.rarity).y > 0:
			eligible[String(def.id)] = true
	var recipes := RecipeDef.load_all()
	var inputs := {}
	var hits: Array[String] = []
	for raw in recipes:
		var r := raw as RecipeDef
		for id in r.inputs:
			inputs[String(id)] = true
			if eligible.has(String(id)):
				hits.append("%s ← %s" % [r.id, id])
	t.check(eligible.size() > 0 and recipes.size() > 0, "清单：会带词条的装备 %d 种，配方 %d 条（输入 %d 种）" % [eligible.size(), recipes.size(), inputs.size()])
	print("[p04-a6] 合成交集：%s" % [hits])
	var g := Formal.game(root, PREFIX)
	var s := Formal.depart(g, 5)     # 正式出发的局：合成模块拿的是游戏给的配方表
	if s != null:
		g.flow.pick_spawn(s.map.entry_ids[0])
	# 有交集的配方逐条真合一次：带词条的输入被吃掉，成品不继承词条（P04.md：本轮无可继承配方）、来源记合成、只在一处
	for raw in recipes:
		var r := raw as RecipeDef
		var listed: Array = r.inputs.filter(func(id: StringName) -> bool: return eligible.has(String(id)))
		if listed.is_empty() or s == null:
			continue
		var other_id: StringName = r.inputs[0] if r.inputs[1] == listed[0] else r.inputs[1]
		var a := ItemInstance.create(c.items.get_def(listed[0]))
		var b := ItemInstance.create(c.items.get_def(other_id))
		var stash := s.board.items().duplicate()
		s.record_source(a, "search")
		s.record_source(b, "search")
		ItemAffixes.stamp(a, ItemAffixes.seed_of(s.run_seed, "search", 0, 0, 0), "search", c.items)
		var rolls: Array = (ItemAffixes.of(a).get("rolls", []) as Array).duplicate(true)
		t.check(not rolls.is_empty(), "%s：输入 %s 带词条 %s" % [r.id, a.def.id, JSON.stringify(rolls)])
		for x in stash:
			if not s.board.acts_as_bag((x as ItemInstance).def):
				InventoryService.transfer_auto(s.board, (x as ItemInstance).uid, s.storage)     # 玩家先把包腾空，给成品留地方
		t.check(s.board.try_add(a, true), "带词条的那件放进包")
		t.check(s.storage.admit(b), "另一件在地上")
		var before := {}
		for x in s._owned_now():
			before[(x as ItemInstance).uid] = true
		var craft0 := CraftingModule.of(s)
		var res: Dictionary = craft0.fuse_items(b, s.storage, a, s.board) if craft0 != null else {}
		t.check(bool(res.get("ok", false)), "%s：真合成功（%s）" % [r.id, res])
		# 按新成品编号核：这一局所有容器（背包、地上、保险箱）里新出现的编号恰好一件，且只在一处；两件输入哪儿都没有
		var fresh: Array[ItemInstance] = []
		for x in s._owned_now():
			if not before.has((x as ItemInstance).uid):
				fresh.append(x)
		t.eq(fresh.size(), 1, "%s：合成后新出现的实物恰好一件（%s）" % [r.id, fresh.map(func(i: ItemInstance) -> String: return "%s#%d" % [i.def.id, i.uid])])
		for gone in [a, b]:
			t.check(s.holder_of((gone as ItemInstance).uid) == null and not s._owned_now().any(func(i: ItemInstance) -> bool: return i.uid == (gone as ItemInstance).uid),
				"%s：输入 %s#%d 被吃掉，哪儿都没有" % [r.id, (gone as ItemInstance).def.id, (gone as ItemInstance).uid])
		var out: ItemInstance = fresh[0] if fresh.size() == 1 else null
		if out != null:
			t.eq(String(out.def.id), String(r.output), "%s：新编号 %d 就是成品 %s" % [r.id, out.uid, r.output])
			var homes := s._owned_now().filter(func(i: ItemInstance) -> bool: return i.uid == out.uid).size()
			t.eq(homes, 1, "%s：成品编号 %d 在所有容器里只出现一次" % [r.id, out.uid])
			t.check(s.holder_of(out.uid) != null, "%s：成品在背包或地上（%s）" % [r.id, res.get("where", "")])
			var src: Dictionary = s.item_sources.get(str(out.uid), {})
			t.eq(String(src.get("source", "")), "craft", "%s：成品来源记合成" % r.id)
			var parents: Array = (src.get("parents", []) as Array).duplicate()
			parents.sort()
			var want := [a.uid, b.uid]
			want.sort()
			t.eq(parents, want, "%s：成品记的两件输入就是吃掉的那两件" % r.id)
			t.check(ItemAffixes.of(out).is_empty(), "成品不继承词条，也不另抽")
			t.check(not TempLayers.held(out), "成品没有临时层")
			print("[p04-a6] 真合成 %s：%s%s + %s → %s#%d；成品词条 %s，来源 %s" % [r.id, a.def.id, JSON.stringify(rolls), b.def.id, out.def.id, out.uid,
				JSON.stringify(ItemAffixes.of(out)), src])
	# 拒绝证据：清单盾（临时层只发给它们）和每一条配方的每一种输入配对，两种顺序都解析不出配方
	var craft := CraftingModule.of(s) if s != null else null
	# 能挂临时层的盾按临时层自己的发放条件（[method TempLayers.refusal]：有效奉大地、普通搜索来源、没发过）逐个定义判，
	# 另按标签 + 属性独立核一遍（有盾标签、本体格挡 > 0、不是赐福派生和信仰物、在 P04 词条清单里），不按名字推断
	var shields: Array[ItemDef] = []
	var mismatch := 0
	var unlisted: Array[String] = []
	for raw_id in c.items.all_ids():
		var def := c.items.get_def(StringName(String(raw_id)))
		if def == null:
			continue
		var gate := TempLayers.refusal(ItemInstance.create(def), TempLayers.EARTH_GUARD, "search", TempLayers.EARTH, {}) == ""
		var prof := BattleCompiler.profile_of(def, false)     # 不参战的（材料、食物）没有战斗档案
		var block := float(prof.base_stats.get(&"block", 0.0)) if prof != null else 0.0
		var by_tags := def.tags.has(&"shield") and block > 0.0 and not def.is_blessed() and not def.has_faith()
		if by_tags and not ItemAffixes.exclusion(def).is_empty():
			unlisted.append("%s（%s）" % [def.id, ItemAffixes.exclusion(def)])     # 是盾、有格挡，但不在 P04 词条清单里：不发
			by_tags = false
		if gate != by_tags:
			t.eq(gate, by_tags, "%s：发放条件 = 标签和属性（盾、格挡、在词条清单里）" % def.id)
		mismatch += 0 if gate == by_tags else 1
		if gate:
			shields.append(def)
	t.eq(mismatch, 0, "发放条件和标签 + 属性逐个定义一致")
	t.check(shields.size() > 1, "能挂临时层的盾 %d 种：%s" % [shields.size(), shields.map(func(d: ItemDef) -> String: return String(d.id))])
	var crossing := shields.filter(func(d: ItemDef) -> bool: return inputs.has(String(d.id)))
	t.eq(crossing.size(), 0, "能挂临时层的盾都不在任何配方输入里：临时层不会被合成消耗")
	t.not_null(craft, "这一局有合成")
	if craft == null:
		g.free()
		Support.cleanup(PREFIX)
		return
	var tried := 0
	var resolved: Array[String] = []
	for shield in shields:
		for id in inputs:
			var other := c.items.get_def(StringName(id))
			if other == null:
				continue
			tried += 1
			if not craft.resolve(shield, other).is_empty() or not craft.resolve(other, shield).is_empty():
				resolved.append("%s + %s" % [shield.id, id])
	t.check(tried > 0, "每种盾和每种配方输入配对，两种顺序都试（%d 对）" % tried)
	t.eq(resolved, [] as Array[String], "没有一对解析得出配方")
	print("[p04-a6] 能挂临时层的盾 %d 种 %s × 配方输入 %d 种：%d 对、两种顺序都解析不出配方；有盾标签和格挡但不在词条清单（不发）：%s" % [shields.size(),
		shields.map(func(d: ItemDef) -> String: return String(d.id)), inputs.size(), tried, unlisted])
	g.free()
	Support.cleanup(PREFIX)
