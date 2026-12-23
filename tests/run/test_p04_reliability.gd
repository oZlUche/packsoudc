## P04-5 · A12 可靠性：在 P04 会落盘的几个提交点上让写入失败（用同名目录挡住 [AtomicFile] 的临时文件，同 12-02 出征页的做法），
## 再从磁盘重载重试。要的是「完整成功一次或完全未提交」：同一面盾（同种 + 词条逐字段相同）在局内外合计只有 0 或 1 件，
## 不重掷、不重复入库、不重复记账、不重结算。
## 提交点：① 搜到盾、留空确认后存档退出（局内档写失败）；② 撤离结算时局外档写失败（同会话重试 / 直接重启两条）；
## ③ 「试试留空」演示完成时局外档写失败（来源提示照出；内存标记撤回、磁盘上没记；重载后还会再邀请一次，没有实物或收益漏出）
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Loop := preload("res://tests/run/test_p04_loop.gd")
const PREFIX := "p04loop"
const SEED := 5


static func _block(t: TestCase, path: String) -> String:
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(path))
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "挡住 %s 的写入" % path.get_file())
	return tmp


static func _unblock(t: TestCase, tmp: String) -> void:
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")


static func _same(inst: ItemInstance, def: ItemDef, rolls: Array) -> bool:
	return inst != null and inst.def == def and JSON.stringify(ItemAffixes.of(inst).get("rolls", [])) == JSON.stringify(rolls)


## 局内（棋盘 + 地上 + 各点地上）同一面盾的件数
static func _count_run(run: RunState, def: ItemDef, rolls: Array) -> int:
	var n := 0
	var pools: Array = [run.board.items(), run.storage.items()]
	var stored := NodeStorageModule.of(run)
	if stored != null:
		for contents in stored.nodes.values():
			pools.append(contents)
	for pool in pools:
		for raw in pool:
			if _same(raw as ItemInstance, def, rolls):
				n += 1
	return n


static func _count_warehouse(meta: MetaState, def: ItemDef, rolls: Array) -> int:
	var n := 0
	for raw in meta.warehouse.items():
		if _same(raw as ItemInstance, def, rolls):
			n += 1
	if meta.board != null:
		for raw in meta.board.items():
			if _same(raw as ItemInstance, def, rolls):
				n += 1
	return n


## 从磁盘开一个新的 GameFlow（等于重启游戏）
static func _reopen(c: TestSupport.Content) -> GameFlow:
	var f := Support.flow(c, PREFIX, 10000.0, null, true)
	f.event_defs = c.events
	return f


## 走到最近的免费撤离点、选「撤离」，停在结算屏
static func _extract(f: GameFlow) -> void:
	var run := f.run
	var target := Loop._nearest_free_extract(run)
	if target >= 0 and run.travel.current_id != target:
		Support.walk_to(f, target, GameFlow.Screen.EVENT)
	if f.screen == GameFlow.Screen.EVENT and run.events.pending_event() != null:
		f.choose_event(0)
		Support.settle(f)
	if f.screen != GameFlow.Screen.RESULT and not run.is_over():
		f.extract()


static func run_run_save_failure(t: TestCase) -> void:
	t.begin("P04-5 · A12 ① 搜到盾、留空确认后存档退出时局内档写失败 → 重启：完全未提交或完整一次；重搜同一面、不重掷；修复后再存成功")
	var c := NodeScreens._route_content()
	var kit := NodeScreens._kit(c)
	var route := Loop.find_route(c, kit, SEED, SEED + 1)
	if route.is_empty():
		t.check(false, "种子 %d 的路线不在了" % SEED)
		return
	var got := Loop._start_with_shield(t, c, kit, route, false)
	if got.is_empty():
		return
	var f: GameFlow = got["flow"]
	var run: RunState = got["run"]
	var shield: ItemInstance = got["shield"]
	var def := shield.def
	var rolls: Array = ItemAffixes.of(shield).get("rolls", []).duplicate(true)
	Loop._leave_room(t, run, shield.uid)
	t.check(run.board.has_item(shield.uid), "留空确认：盾进了包")
	var clock := run.travel.clock.total
	var tmp := _block(t, f.save_path)
	t.check(not f.save_and_quit(), "局内档写失败：存档退出报失败")
	_unblock(t, tmp)
	var f2 := _reopen(c)
	t.check(f2.continue_run(), "重启后照样能继续（上一次写成的档）")
	var run2 := f2.run
	if run2 == null:
		Support.cleanup(PREFIX)
		return
	var n := _count_run(run2, def, rolls)
	t.check(n <= 1, "重启后这面盾 %d 件（只能 0 或 1）" % n)
	print("[p04-a12] 局内档写失败后重启：这面盾 %d 件" % n)
	t.check(run2.travel.clock.total <= clock, "时钟没有走到失败那次之后")
	if n == 0:
		# 搜索没提交：人回到搜索点的事件屏，重新搜，翻出的是同一面、同样的词条（同输入不重掷，A3）
		if f2.screen != GameFlow.Screen.EVENT:
			Support.settle_one(f2)
		t.eq(f2.screen, GameFlow.Screen.EVENT, "回到搜索点的事件屏")
		t.check(f2.choose_event(0), "再选「搜索」")
		var session := run2.events.current_search
		var again: ItemInstance = null
		for k in int(route["searches"]):
			for raw in session.last_new:
				f2.seen_loot[(raw as ItemInstance).uid] = true
				if _same(raw as ItemInstance, def, rolls):
					again = raw as ItemInstance
			if again != null or not session.active:
				break
			session.search()
		t.not_null(again, "重搜翻出同一面盾、词条逐字段相同")
		if session != null and session.active:
			session.leave()
		Support.settle(f2)
		if again != null:
			Loop._leave_room(t, run2, again.uid)
	else:
		var found: ItemInstance = null
		for raw in run2.board.items() + run2.storage.items():
			if _same(raw as ItemInstance, def, rolls):
				found = raw as ItemInstance
		t.not_null(found, "重启后那 1 件在背包或地上")
		if found != null and not run2.board.has_item(found.uid):
			# 搜索收获已落盘、留空确认没落盘：盾在地上，包还是确认前的样子（确认整体未提交），再确认一次
			t.check(run2.storage.has_item(found.uid), "确认前的状态：盾在地上")
			Loop._leave_room(t, run2, found.uid)
	t.eq(_count_run(run2, def, rolls), 1, "重试后局内正好 1 件")
	t.check(f2.save_and_quit(), "修复写入后存档退出成功")
	var f3 := _reopen(c)
	t.check(f3.continue_run(), "再重启继续")
	if f3.run != null:
		t.eq(_count_run(f3.run, def, rolls), 1, "磁盘上正好 1 件")
		var on_board := 0
		for raw in f3.run.board.items():
			if _same(raw as ItemInstance, def, rolls):
				on_board += 1
		t.eq(on_board, 1, "在包里（留空确认的结果完整落盘）")
		f3.to_main_menu()
	Support.cleanup(PREFIX)


static func run_settle_failure(t: TestCase) -> void:
	t.begin("P04-5 · A12 ② 撤离结算时局外档写失败：同会话重试 / 直接重启，两条都只入库一次、资金只记一次、不重结算")
	var c := NodeScreens._route_content()
	var kit := NodeScreens._kit(c)
	var route := Loop.find_route(c, kit, SEED, SEED + 1)
	if route.is_empty():
		t.check(false, "种子 %d 的路线不在了" % SEED)
		return
	for path in ["retry", "restart"]:
		var got := Loop._start_with_shield(t, c, kit, route, false)
		if got.is_empty():
			continue
		var f: GameFlow = got["flow"]
		var run: RunState = got["run"]
		var shield: ItemInstance = got["shield"]
		var def := shield.def
		var rolls: Array = ItemAffixes.of(shield).get("rolls", []).duplicate(true)
		Loop._leave_room(t, run, shield.uid)
		var funds0 := f.meta.funds
		var runs0 := f.meta.runs
		var tmp := _block(t, f.meta_path)
		_extract(f)
		t.eq(f.screen, GameFlow.Screen.RESULT, "%s：撤离到结算屏" % path)
		t.check(f.result != null and f.result.is_extracted(), "%s：撤离成功" % path)
		t.check(f.has_save(), "%s：局外档没写成，这一局的档留着（还能重新结算）" % path)
		var disk := MetaSave.read(c.items, f.meta_path, c.meta_rules)
		t.eq(_count_warehouse(disk, def, rolls), 0, "%s：磁盘上的仓库没有这面盾（完全未提交）" % path)
		t.eq(disk.funds, funds0, "%s：磁盘上的资金没动" % path)
		_unblock(t, tmp)
		var funds_done := -1
		if path == "retry":
			f.finish_result()
			f.store_all()
			t.eq(_count_warehouse(f.meta, def, rolls), 1, "retry：同会话收进仓库 1 件")
			funds_done = f.meta.funds
			var saved := MetaSave.read(c.items, f.meta_path, c.meta_rules)
			t.eq(_count_warehouse(saved, def, rolls), 1, "retry：磁盘上 1 件")
			f.to_main_menu()
		# 重启：留着的这一局的档再走一遍（retry 那条局外已经记过 → 认出重复，不再记）
		var f2 := _reopen(c)
		# retry：局外已经记过 → 继续时认出「已经结算过」，删档、不再继续；restart：局外没记 → 回到撤离点那一步接着来
		t.eq(f2.continue_game(), path == "restart", "%s：重启后%s" % [path, "接着这一局" if path == "restart" else "认出已结算、不再继续"])
		if f2.run != null and f2.screen != GameFlow.Screen.RESULT and not f2.run.is_over():
			_extract(f2)
		if f2.screen == GameFlow.Screen.RESULT:
			f2.finish_result()
			f2.store_all()
		t.eq(_count_warehouse(f2.meta, def, rolls), 1, "%s：仓库里正好 1 件" % path)
		t.eq(f2.meta.runs, runs0 + 1, "%s：局数只记一次（%d → %d）" % [path, runs0, f2.meta.runs])
		if funds_done >= 0:
			t.eq(f2.meta.funds, funds_done, "retry：资金不重复记（%d）" % funds_done)
		t.check(not f2.has_save(), "%s：结算过的局档删掉了" % path)
		var f3 := _reopen(c)
		t.eq(_count_warehouse(f3.meta, def, rolls), 1, "%s：再重启仍是 1 件" % path)
		t.eq(f3.meta.funds, f2.meta.funds, "%s：资金一致" % path)
		t.check(not f3.continue_game() or f3.run == null or f3.screen == GameFlow.Screen.META, "%s：没有可继续的旧局" % path)
		Support.cleanup(PREFIX)


static func run_demo_failure(t: TestCase) -> void:
	t.begin("P04-5 · A12 ③ 「试试留空」演示完成时局外档写失败：提示照出、磁盘上未记；重启后还会再邀请一次；没有实物或收益漏出；修复后记一次")
	var c := NodeScreens._route_content()
	var kit := NodeScreens._kit(c)
	var f := Support.flow(c, PREFIX)
	f.event_defs = c.events
	var run := f.begin(c.chapter, kit, SEED)
	if run == null:
		t.check(false, "开不了局")
		return
	t.check(f.save_meta(), "开局先存一份局外")
	var funds0 := f.meta.funds
	var items0 := f.meta.warehouse.item_count()
	var board0 := JSON.stringify(run.board.to_dict())
	t.check(not EmptySlotDemo.handled(f.meta), "演示还没做过")
	var notes: Array[String] = []
	var tmp := _block(t, f.meta_path)
	t.check(not EmptySlotOffer.settle(f, run, true, func(s: String): notes.append(s)), "写入失败：报没存上")
	t.eq(notes.size(), 1, "提示照出一次（说的是包从哪来，不是「已保存」）")
	t.check(not EmptySlotDemo.handled(f.meta), "内存里的标记撤回（和磁盘一致，留重试）")
	var disk := MetaSave.read(c.items, f.meta_path, c.meta_rules)
	t.check(not EmptySlotDemo.done(disk), "磁盘上没记（完全未提交）")
	_unblock(t, tmp)
	t.eq(JSON.stringify(run.board.to_dict()), board0, "真实背包一格没动")
	t.eq(f.meta.funds, funds0, "资金没动")
	t.eq(f.meta.warehouse.item_count(), items0, "仓库件数没动")
	var f2 := _reopen(c)
	t.check(not EmptySlotDemo.handled(f2.meta), "重启后还会邀请（磁盘上没记处理过）")
	EmptySlotOffer.settle(f2, null, true, func(_s: String): pass)
	var f3 := _reopen(c)
	t.check(EmptySlotDemo.done(f3.meta), "修复后完成一次就记上")
	t.check(EmptySlotDemo.handled(f3.meta), "之后不再邀请")
	t.eq(f3.meta.funds, funds0, "前后资金一致")
	t.eq(f3.meta.warehouse.item_count(), items0, "前后仓库件数一致")
	f.to_main_menu()
	Support.cleanup(PREFIX)
