## P02 · 验证提交前后账目，复用 P00 冻结样本。
extends RefCounted

const Base := preload("res://tests/run/test_p00_baseline.gd")
const Preview := preload("res://tests/run/test_action_preview.gd")
const Shop := preload("res://tests/run/test_shop_barter_290.gd")


static func run_rejected(t: TestCase) -> void:
	t.begin("P02 · 失效传送不能关托付、清地面或修改行动账")
	var c := Base._content()
	var s := Preview._run(c, 5)
	t.check(s.pick_spawn(s.map.entry_ids[0]), "出生")
	var safe := SafeModule.of(s)
	var inst := ItemInstance.create(c.items.get_def(&"bandage"))
	t.check(safe.inventory.try_add(inst), "暂放")
	var before := s.travel.to_dict()
	t.check(not s.relocate(MoveIntent.teleport(-1, s.travel.available_moves()[0], 1)), "拒绝过期意图")
	t.check(not safe.is_sealed(inst.uid), "仍可撤回")
	t.eq(s.travel.to_dict(), before, "不挪动、不计账")
	t.check(RunResult.estimate(s, false).safe_items.is_empty(), "暂放不算已交付")


static func run_unpaid(t: TestCase) -> void:
	t.begin("P02 · 交易前拖到自己一侧不算获得，货物丢失不能扣款")
	var c := Base._content()
	var s := Preview._run(c, 5)
	s.wallet.earn(100000, &"test")
	var shop := Shop._shop(c.items, s.wallet)
	s.events.current_shop = shop
	shop.home_ground = s.storage
	var item := Shop._cheapest(shop)
	shop.board.remove(item.uid)
	t.check(s.storage.admit(item), "暂放在玩家地面")
	shop.sync()
	t.eq(s.reconcile_owned(), 0, "没付钱不授予获得奖励")
	var coins := s.wallet.balance
	s.storage.remove(item.uid)
	t.check(not shop.deal(), "成交前再次检查实物")
	t.eq(s.wallet.balance, coins, "缺货不扣款")


static func _reload(s: RunState) -> RunState:
	return RunSave.from_text(RunSave.to_text(s), s.items, s.enemies, s.sets)


static func _bill(t: TestCase, p: Dictionary, cost: int, distance: int, sites: int, steps: int) -> void:
	t.eq(p.get(ActionPreview.ACTIONS), cost, "时间")
	t.eq(p.get(ActionPreview.DISTANCE), distance, "距离")
	t.eq(p.get(ActionPreview.DISCOVERIES), sites, "首次地点")
	t.eq(p.get(ActionPreview.EXPLORATION), steps, "有效探索步")


static func run_route(t: TestCase) -> void:
	t.begin("P02 · 进阶七，等待、超重、免费折返、重复边、传送与重载")
	var c := Base._content()
	var s := Preview._run(c, 5, &"ascension_7")
	var start := s.map.entry_ids[0]
	t.check(s.pick_spawn(start), "出生")
	var travel := s.travel
	var to := travel.available_moves()[0]
	travel.clock.total = 9
	var cd := CountdownModule.of(s)
	var old := cd.spent()
	var wait := ActionPreview.waiting(s, 1)
	_bill(t, wait, 1, 0, 0, 0)
	travel.wait(1)
	t.eq(cd.spent() - old, wait[ActionPreview.COUNTDOWN], "进阶取整")
	t.eq(travel.distance, 0, "等待不移动")
	t.eq(travel.arrivals.keys(), [start], "只到过出生点")
	travel.action_cost_mult = 2
	travel.free_step_every = 1
	var before := RunSave.to_text(s)
	var path: Array[int] = [to, start, to]
	var p := ActionPreview.of(s, path)
	_bill(t, p, 4, 3, 1, 1)
	t.eq(ActionPreview.of(s, path), p, "重复悬停预览一致")
	t.eq(RunSave.to_text(s), before, "预览不写入、不动随机流")
	# 隔离节点事件，保留真实移动、行动时钟和倒计时。
	travel.arrival_gate = Callable()
	travel.on_node_event = Callable()
	old = cd.spent()
	t.check(travel.step_to(to), "超重首步")
	t.eq(travel.last_cost, 2, "超重扣两点")
	_bill(t, ActionPreview.of(s, [start]), 0, 1, 0, 0)
	t.check(travel.step_to(start), "免费折返")
	t.eq(travel.last_cost, 0, "免费仍走了一格")
	t.check(travel.step_to(to), "再走同一条边")
	t.eq(cd.spent() - old, p[ActionPreview.COUNTDOWN], "整条路线与实扣一致")
	t.eq(travel.distance, 3, "实际三段")
	t.eq(travel.exploration, 1, "重复边不增加探索")
	var remote := s.map.node_ids().filter(func(id): return not travel.arrivals.has(id) and not travel.available_moves().has(id))
	t.check(not remote.is_empty(), "有远处落点")
	if remote.is_empty():
		return
	var jump := MoveIntent.teleport(to, remote[0], 3)
	_bill(t, ActionPreview.relocation(s, jump), 0, 1, 1, 0)
	t.check(travel.apply(jump), "免费传送")
	t.eq(travel.last_cost, 0, "没有按地图间隔多扣")
	var back := _reload(s)
	t.eq(back.run_id, s.run_id, "远征标识不变")
	t.eq(back.travel.to_dict(), travel.to_dict(), "重载不添账")
	t.eq(back.travel.arrivals.size(), 3, "传送只发现终点")
	t.eq(back.travel.distance, 4, "四段实际路线")
	t.eq(back.travel.exploration, 1, "传送不算步行探索")


static func run_interruption(t: TestCase) -> void:
	t.begin("P02 · 挂起再读档，不记未走的路线，落地或驱逐只结一次")
	var c := Base._content()
	var s := Preview._run(c, 5)
	t.check(s.pick_spawn(s.map.entry_ids[0]), "出生")
	var travel := s.travel
	var to := travel.available_moves()[0]
	travel.arrival_gate = func(_i, _first): return true
	t.check(travel.step_to(to) and travel.is_holding(), "移动被拦")
	t.eq(travel.distance, 1, "已走的一段")
	t.eq(travel.exploration, 0, "未落地")
	t.check(not travel.step_to(s.map.entry_ids[0]), "拦截中禁止继续路线")
	t.check(ActionPreview.of(s, [s.map.entry_ids[0]]).is_empty(), "拦截中不预告下一段")
	for finish in [false, true]:
		var restored := _reload(s).travel
		restored.on_node_event = Callable()
		t.check(restored.finish_arrival() if finish else restored.cancel_arrival(), "处理挂起")
		t.check(not restored.finish_arrival(), "不能再处理")
		t.eq(restored.arrivals.has(to), finish, "驱逐不记进入")
		t.eq(restored.exploration, int(finish), "探索一次")
		t.eq(restored.distance, 1, "未走的后半段不入账")
		t.eq(restored.clock.total, travel.clock.total, "不重复扣时")


static func run_ownership(t: TestCase) -> void:
	t.begin("P02 · v8 迁移与托付确认前后，带出、损失互斥")
	var c := Base._content()
	var path := "user://p02_v8.json"
	var raw := FileAccess.get_file_as_string(Base.ROOT + "open/run.json")
	t.eq(AtomicFile.write(path, raw), OK, "写入样本副本")
	var s := RunSave.read(c.items, c.enemies, c.sets, path)
	t.eq(FileAccess.get_file_as_string(path + ".v8.bak"), raw, "迁移前保留原件")
	var safe := SafeModule.of(s)
	var uid: int = safe.inventory.items()[0].uid
	t.eq(s.travel.exploration, 0, "旧档不追发探索")
	t.eq(s.trades, [], "不伪造交易")
	var before := RunResult.estimate(s, false)
	t.eq(before.destinations[uid].target, "lost", "未确认时没有保护")
	t.check(safe.lock() and not safe.lock(), "确认一次")
	for extract in [false, true]:
		var back := _reload(s)
		t.check(back.force_extract() if extract else back.fail(&"time_out"), "结束")
		var result := RunResult.settle(back)
		t.eq(result.run_id, s.run_id, "同一远征")
		t.eq(result.safe_items.size(), 1, "托付物一件")
		t.eq(result.safe_items[0].uid, uid, "原 UID")
		t.eq(result.destinations[uid].target, "entrusted", "托付优先")
		t.check(not result.carried.any(func(item): return item.uid == uid), "不会又放进带出")
		var at_risk := back.board.items().filter(func(item): return not item.is_pinned() and not item.def.is_commission())
		t.check(not at_risk.is_empty(), "有其他在险物品")
		for item in at_risk:
			t.eq(result.destinations.get(item.uid, {}).get("target"), "carried" if extract else "lost", "其余实物按胜负结算")
		var meta := MetaSave.from_text(FileAccess.get_file_as_string(Base.ROOT + "open/meta.json"), c.items, c.meta_rules)
		meta.absorb(result)
		var total := meta.runs
		t.check(meta.absorb(result).get("duplicate", false), "重试被拦")
		t.eq(meta.runs, total, "没再结算")
	RunSave.remove(path)


static func run_trade(t: TestCase) -> void:
	t.begin("P02 · 撤桌与实际成交前后读档，货款和来源同步")
	var c := Base._content()
	var s := Preview._run(c, 5)
	t.check(s.pick_spawn(s.map.entry_ids[0]), "出生")
	s.wallet.earn(100000, &"test")
	var node := s.current_node()
	s.events._open_shop(node)
	var shop := s.events.current_shop
	var item := Shop._cheapest(shop)
	t.not_null(item, "有货物")
	if item == null:
		return
	var uid := item.uid
	var coins := s.wallet.balance
	for commit in [false, true]:
		shop.board.remove(uid)
		t.check(s.storage.admit(item), "放到交易一侧")
		shop.sync()
		var price := shop.my_coins
		t.check(price > 0, "有报价")
		t.eq(RunSave.write(s, "user://p02_busy.json"), ERR_BUSY, "不保存未成交的桌面")
		if not commit:
			shop.cancel_table()
			t.eq(s.trades.size(), 0, "撤回不记交易")
			var copy := _reload(s)
			t.eq(copy.wallet.balance, coins, "撤回不扣款")
			t.is_null(copy.holder_of(uid), "撤回未入手")
			continue
		t.check(shop.deal() and not shop.deal(), "空桌不可复购")
		var back := _reload(s)
		t.eq(back.trades.size(), 1, "一笔")
		t.eq(int(back.trades[0].paid), price, "货款")
		t.eq(back.wallet.balance, coins - price, "只扣一次")
		t.eq(back.item_sources[str(uid)].source, "shop", "来源保留")
		t.check(back.storage.has_item(uid), "货物已到")
		back.events._open_shop(back.current_node())
		t.check(not back.events.current_shop.board.has_item(uid), "货架没有复制")


static func run_departure(t: TestCase) -> void:
	t.begin("P02 · 仓库实物去重、品质、来源、待入库独有和只读快照")
	var c := Base._content()
	var f := Base._load(t, c, "packed")
	f.skip_prologue()
	var sword: ItemInstance
	for item in f.meta.warehouse.items():
		if item.def.id == &"shortsword" and item.quality() == 2:
			sword = item
			break
	t.not_null(sword, "品质 2 样本")
	if sword == null:
		return
	var uid := sword.uid
	var count := f.meta.warehouse.item_count()
	var s := f.begin(c.chapter, null, 1202, [uid, uid])
	t.not_null(s, "正式出征")
	if s == null:
		return
	t.eq(f.meta.warehouse.item_count(), count - 1, "只从仓库拿走一件")
	var back := _reload(s)
	var copies := 0
	for inst in back._owned_now():
		var origin: Dictionary = back.item_sources.get(str(inst.uid), {})
		if origin.get("source") == "warehouse" and int(origin.source_uid) == uid:
			copies += 1
			t.eq(inst.quality(), 2, "旧品质保留")
	t.eq(copies, 1, "同一个仓库 UID 不会变成两份")
	var meta := MetaState.new()
	var unique := ItemInstance.create(c.items.get_def(&"duanshui"))
	meta.reward_pending.append(unique)
	t.check(UniqueItems.owned(unique.def.id, meta), "待收也占独有名额")
	meta.reward_pending.clear()
	t.check(not UniqueItems.owned(unique.def.id, meta), "只在历史样本里的记录不占名额")
	Base.S.cleanup(Base.SLOT)


static func run_no_limit(t: TestCase) -> void:
	t.begin("P02 · 无倒计时仍记有效探索，地面物品留在原点")
	var c := Base._content()
	var s := Preview._run(c, 5)
	t.check(s.pick_spawn(s.map.entry_ids[0]), "出生")
	s.chapter = ChapterDef.new()
	s.chapter.step_limit = 0
	var item := ItemInstance.create(c.items.get_def(&"bandage"))
	t.check(s.storage.admit(item), "放到地面")
	var to := s.travel.available_moves()[0]
	var p := ActionPreview.of(s, [to])
	t.eq(p[ActionPreview.COUNTDOWN], -1, "未启用倒计时")
	_bill(t, p, 1, 1, 1, 1)
	t.check(s.step_to(to), "真走一步")
	t.eq(s.travel.exploration, 1, "无时限探索")
	t.eq(RunResult.estimate(s).destinations[item.uid].target, "lost", "其他节点地面物品不带回")
