## P00 · 固定 b86a8da6d 的输入与账目。所有写入只用测试槽，样本只读。
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Prologue := preload("res://tests/run/test_prologue.gd")
const ROOT := "res://tests/fixtures/saves/2026-12-13-p00-"
const SLOT := "p00_replay"


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["loadouts", "events", "buffs", "faiths",
			"recipes", "characters", "hunter_defs", "difficulties", "meta_rules", "brutus"])


## 同 [method _content]，给固定种子的路线用：后来才进随机池的道具先拿掉（见 p04_formal.gd 的 LATER）
static func _route_content() -> TestSupport.Content:
	var c := _content()
	preload("res://tests/run/p04_formal.gd").hold_later(c.items)
	c.chapter = preload("res://tests/run/p04_formal.gd").route_chapter(c.chapter)
	preload("res://tests/run/p04_formal.gd").hold_later_enemies(c.enemies)
	return c


static func _load(t: TestCase, c: TestSupport.Content, key: String, local: String = "") -> GameFlow:
	var f := S.flow(c, SLOT, 0.0)
	f.chapters = GameFlow.load_chapters()
	var data := FileAccess.get_file_as_string(ROOT + key + "/meta.json")
	t.check(not data.is_empty(), key + " 局外样本")
	t.eq(AtomicFile.write(f.meta_path, data), OK, key + " 局外副本")
	f.meta = MetaSave.read(c.items, f.meta_path, c.meta_rules)
	if not local.is_empty():
		data = FileAccess.get_file_as_string(ROOT + local + "/run.json")
		t.check(not data.is_empty(), local + " 局内样本")
		t.eq(AtomicFile.write(f.save_path, data), OK, local + " 局内副本")
	return f


static func run_profiles(t: TestCase) -> void:
	t.begin("P00 · 全新、跳过教程的双图旧档、旧品质与赐福、独有物及满仓")
	var c := _content()
	var f := _load(t, c, "new")
	t.eq(f.meta.runs, 0, "未出发")
	t.eq(f.available_chapters().map(func(a): return a.id), [&"prologue"], "初始序章")
	f = _load(t, c, "unlocked")
	t.eq(f.available_chapters().map(func(a): return a.id), [&"free_mode", &"clockwork_hourglass"], "旧双图")
	t.eq(f.meta.warehouse.items().size(), 9, "出发前库存")
	var m := _load(t, c, "packed").meta
	t.eq(m.warehouse.items().size(), 75, "满仓")
	t.check(not m.warehouse.try_add(ItemInstance.create(c.items.get_def(&"bandage"))), "一格也放不下")
	t.check(UniqueItems.owned(&"duanshui", m), "独有物仍在")
	var sword := false
	var salve := false
	for x in m.warehouse.items():
		if x.def.id == &"shortsword" and x.quality() == 2:
			sword = true
		if x.def.id == &"salve_nature" and x.def.blessed_of == &"salve":
			salve = true
	t.check(sword, "品质 2 短剑")
	t.check(salve, "自然赐福药膏")
	S.cleanup(SLOT)


static func run_intro(t: TestCase) -> void:
	t.begin("P00 · 序章 1301 续玩、装备和撤离")
	var c := _content()
	var f := _load(t, c, "intro", "intro")
	t.check(f.continue_game(), "接回教程")
	if f.run != null:
		t.eq(f.run.run_seed, 1301, "序章种子")
		S.settle(f)
		# 复用序章的逐步断言，和原套件一样直接模拟战斗，略过战前 UI。
		f.run.events.pause_before_battle = false
		var seen := f.seen_loot
		f.run.events.search_shown.connect(func(_node: MapNode, session: SearchSession):
			for item in session.haul_box.items():
				seen[item.uid] = true)
		Prologue.walk_from_spawn(t, c, f.run)
		f.resume()
		S.settle(f)
		t.check(f.result != null and f.result.is_extracted(), "序章撤离")
		t.eq(f.meta.battles_won, 3, "首战、搜索遭遇、守卫")
		t.eq(f.meta.funds, 167, "序章资金")
		t.eq(f.meta.score, 1017, "序章分数")
		f.run.dispose()
	S.cleanup(SLOT)


static func _store(t: TestCase, f: GameFlow) -> void:
	var result := f.store_all()
	t.eq(result.moved, 16, "收纳")
	t.eq(result.left, 0, "清空")
	t.eq(f.store_all().moved, 0, "不重复收纳")
	t.eq(f.meta.warehouse.items().size(), 20, "仓库")
	t.eq(f.meta.rack.count_of(&"bag_leather"), 4, "皮包入架")
	t.eq(f.meta.rack.count_of(&"bag_small"), 1, "小包入架")


static func _failure(t: TestCase, f: GameFlow) -> void:
	t.eq(f.meta.runs, 1, "结算一次")
	t.eq(f.meta.deaths, 1, "失败一次")
	t.eq(f.meta.funds, 701, "钱包不退")
	t.eq(f.meta.score, 104, "失败分数")
	t.eq(f.meta.warehouse.items().size(), 10, "只增加托付物")
	t.eq(f.meta.warehouse.items().filter(func(x): return x.def.id == &"bandage").size(), 3, "纱布从两件变为三件")


static func run_routes(t: TestCase) -> void:
	t.begin("P00 · 正式双图 1202，从选落点重放到撤离或超时")
	var c := _content()
	for key in ["ruins", "clock"]:
		var f := _load(t, c, key, key)
		f.event_defs = f.event_defs.duplicate()
		f.event_defs.erase(&"event_brutus_heavy")     # ROLE-EVENT-01-BRUTUS：固定路线定下之后才有，会顶掉路上第一则普通事件
		t.check(f.continue_game(), key + " 续玩")
		var r := f.run
		if r == null:
			continue
		var ruins: bool = key == "ruins"
		t.eq(r.run_seed, 1202, "正式图种子")
		t.eq(r.chapter.id, &"free_mode" if ruins else &"clockwork_hourglass", "地图")
		t.eq(f.meta.funds, 701, "已扣出发款")
		t.eq(r.wallet.balance, 30, "随身金币")
		t.check(f.pick_spawn(1 if ruins else 3), "选落点")
		S.settle(f)
		var path := [7, 14, 13] if ruins else [9, 11, 13, 15, 19, 24]
		for n in path:
			t.check(f.step_to(n), "移动到 %d" % n)
			if n != path.back():
				S.settle(f)
		t.check(f.open_safe(r.current_node()), "打开托付")
		var safe := SafeModule.of(r)
		for x in r.board.items():
			if x.def.id == &"bandage":
				t.check(InventoryService.transfer_auto(r.board, x.uid, safe.inventory), "移入纱布")
				break
		t.eq(safe.item_count(), 1, "只托付一件")
		t.check(f.close_safe(), "封存")
		if ruins:
			t.check(f.extract(), "免费撤离")
			S.settle(f)
			t.check(f.result != null and f.result.is_extracted(), "成功撤离")
			t.eq(f.meta.battles_won, 2, "两胜")
			t.eq(f.meta.funds, 776, "撤离资金")
			t.eq(f.meta.score, 783, "撤离分数")
			_store(t, f)
		else:
			# 注入等待，按 NodeEvents 的顺序推进时间并通知倒计时。
			var delta := CountdownModule.of(r).left()
			t.eq(delta, 15, "剩余时间")
			r.travel.wait(delta, &"event")
			r.events.waited.emit(r.current_node(), delta)
			f.resume()
			S.settle(f)
			t.check(f.result != null and f.result.reason == &"time_out", "超时失败")
			_failure(t, f)
		r.dispose()
	S.cleanup(SLOT)


static func run_interruptions(t: TestCase) -> void:
	t.begin("P00 · 出发中断、托付前后、结算重进和失败重开")
	var c := _content()
	for key in ["open", "sealed"]:
		var pair := _load(t, c, key, key)
		t.check(pair.continue_game(), key + " 恢复")
		if pair.run != null:
			var safe := SafeModule.of(pair.run)
			t.eq(safe.item_count(), 1, "保险箱一件")
			for x in safe.inventory.items():
				t.eq(x.def.id, &"bandage", "托付物")
				t.eq(safe.is_sealed(x.uid), key == "sealed", "封存状态")
			pair.run.dispose()
	var f := _load(t, c, "unlocked", "ruins")
	t.check(not f.continue_game() and not f.has_save(), "出发未提交，丢弃孤立局内档")
	t.eq(f.meta.funds, 731, "不扣钱")
	f = _load(t, c, "loot")
	_store(t, f)
	f = _load(t, c, "returned", "ruins")
	t.check(not f.continue_game() and not f.has_save(), "撤离不能再结算")
	t.eq(f.meta.runs, 1, "仍是一局")
	t.eq(f.meta.funds, 776, "不重复入账")
	t.eq(f.meta.warehouse.items().size(), 20, "不复制库存")
	f = _load(t, c, "due", "due")
	t.check(f.continue_game(), "接回待结算")
	_failure(t, f)
	if f.run != null:
		f.finish_result()
		f.run.dispose()
	t.eq(AtomicFile.write(f.save_path, FileAccess.get_file_as_string(ROOT + "due/run.json")), OK, "模拟未删档")
	f = S.flow(c, SLOT, 0.0, null, true)
	t.check(not f.continue_game() and not f.has_save(), "失败不能再结算")
	_failure(t, f)
	var r := f.begin(c.chapter, c.loadouts.filter(func(a): return a.id == &"standard")[0],
			1202, [] as Array[int], c.brutus, [], c.difficulties.filter(func(a): return a.id == &"normal")[0], &"small")
	t.check(r != null and f.has_save(), "失败后可重新出发")
	if r != null:
		r.dispose()
	S.cleanup(SLOT)
