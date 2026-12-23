## QA-Entrust-Coverage#qa-2050（P1 · MOD-161 教程奖励）：缺定义不能少发了就结清；开场拒绝、营地跳过、通关领取写盘失败时
## 内存退回到磁盘那一版，旧盘重试照账本发；通关了奖励没落地的段读档补领一次，不记成老档、不重奖
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "qa_tut_claim"


static func _flow(c: TestSupport.Content, keep: bool = false) -> GameFlow:
	var f := Support.flow(c, PREFIX, 0.0, c.meta_rules, keep)
	f.chapters = GameFlow.load_chapters(&"")
	return f


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["loadouts", "meta_rules"])


## 挡住局外档写入（临时文件位置放一个目录）/ 撤去
static func _block(f: GameFlow) -> String:
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.meta_path))
	DirAccess.make_dir_recursive_absolute(tmp)
	return tmp


static func _unblock(tmp: String) -> void:
	DirAccess.remove_absolute(tmp)


static func _disk(f: GameFlow, c: TestSupport.Content) -> MetaState:
	return MetaSave.read(c.items, f.meta_path, c.meta_rules) if MetaSave.exists(f.meta_path) else null


static func _count(m: MetaState, id: StringName) -> int:
	var n := 0
	for inst in m.warehouse.items():
		if (inst as ItemInstance).def.id == id:
			n += 1
	return n


## 局外这几样的指纹：金币、仓库件数、待入库、券、账本、解锁、旗标
static func _print(m: MetaState) -> String:
	var ids: Array = m.warehouse.items().map(func(i: ItemInstance) -> String: return String(i.def.id))
	ids.sort()
	return JSON.stringify([m.funds, ids, m.reward_pending.size(), m.tickets, m.tutorial_ledger, Array(m.unlocks), m.flags], "", true)


## 从道具库里临时拿掉一件定义（人工缺件）；返回拿掉的，[method _put] 放回
static func _take(c: TestSupport.Content, id: StringName) -> ItemDef:
	var def := c.items.get_def(id)
	c.items._defs.erase(id)
	return def


static func _put(c: TestSupport.Content, def: ItemDef) -> void:
	if def != null:
		c.items._defs[def.id] = def


## 开第一段教程、过开场、站到撤离点撤离
static func _clear_first(t: TestCase, f: GameFlow, seed_: int) -> bool:
	var ch := f.tutorial_chapters()[0]
	var run := f.begin_direct(ch, seed_)
	if run == null:
		t.check(false, "开第一段教程")
		return false
	f.accept_tutorial()
	var guard := 0
	while f.screen == GameFlow.Screen.EVENT and guard < 10:
		guard += 1
		f.choose_event(0)
	run.travel.start_at(run.map.goal_ids[0])
	return f.extract()


static func run_missing(t: TestCase) -> void:
	t.begin("qa-2050 · 缺件：缺 salve 或没有道具库时，跳过整次不提交、通关段不发不记账；补回定义后照表全发")
	var c := _content()
	var f := _flow(c)
	var tuts := f.tutorial_chapters()
	var probe := ChapterDef.new()
	probe.id = &"qa_probe"
	probe.tutorial_funds = 50
	probe.tutorial_items = [&"knife"] as Array[StringName]
	t.eq(TutorialRewards.claim(f.meta, probe, null, TutorialRewards.COMPLETED), {}, "没有道具库：不发")
	t.eq(TutorialRewards.state_of(f.meta, &"qa_probe"), "", "没有道具库：不记账")
	t.eq(f.meta.funds, 0, "没有道具库：金币也不发（不能只发钱就结清）")
	var salve := _take(c, &"salve")
	t.eq(TutorialRewards.missing(tuts[0], c.items), ["salve"], "第一段缺 salve")
	t.check(f.first_kit_missing().has("salve"), "开局那套也缺 salve")
	var before := _print(f.meta)
	t.eq(TutorialRewards.claim(f.meta, tuts[0], c.items, TutorialRewards.COMPLETED), {}, "第一段缺件：不发")
	t.eq(f.grant_first_kit(), 0, "开局那套缺件：不发")
	t.check(not f.skip_prologue(), "跳过：缺件整次不跳")
	t.check(not f.skip_remaining_tutorials(), "营地跳过：缺件整次不跳")
	t.eq(_print(f.meta), before, "金币、仓库、账本、解锁、旗标都没动")
	t.eq(f.meta.flag(GameFlow.TUTORIAL_ASKED), 0, "没记「问过」")
	t.check(not MetaSave.exists(f.meta_path), "没落盘")
	_put(c, salve)
	t.check(f.skip_prologue(), "补回定义：跳过成了")
	t.eq(f.meta.funds, 250, "金币 250")
	t.eq(f.meta.warehouse.item_count() + f.meta.reward_pending.size(), 9, "共 9 件（检验对照值），一件不少")
	t.eq(_count(f.meta, &"salve"), 2, "开局那套和第一段各一盒 salve")
	var d := _disk(f, c)
	t.check(d != null and TutorialRewards.state_of(d, tuts[0].id) == TutorialRewards.SKIPPED, "盘上第一段记成跳过")
	Support.cleanup(PREFIX)


static func run_skip_write_fail(t: TestCase) -> void:
	t.begin("qa-2050 · 营地跳过写盘失败：旗标、金币、道具、账本、解锁都退回；撤去故障再跳照发一次，两轮读回不重奖")
	var c := _content()
	var f := _flow(c)
	var before := _print(f.meta)
	var tmp := _block(f)
	t.check(not f.skip_remaining_tutorials(), "写不成：报没跳成")
	t.eq(_print(f.meta), before, "内存退回到跳过之前")
	t.eq(f.meta.flag(GameFlow.PROLOGUE_SKIPPED), 0, "「跳过了」的旗也退回")
	t.check(not MetaSave.exists(f.meta_path), "盘上没有")
	_unblock(tmp)
	t.check(f.skip_remaining_tutorials(), "重试：跳成了")
	t.eq(f.meta.funds, 250, "金币 250（只一份）")
	t.eq(f.meta.warehouse.item_count() + f.meta.reward_pending.size(), 9, "9 件")
	for i in 2:
		var g := _flow(c, true)
		g._migrate_tutorial_ledger()
		t.eq(g.meta.funds, 250, "第 %d 轮读回：250" % (i + 1))
		t.eq(g.meta.warehouse.item_count() + g.meta.reward_pending.size(), 9, "第 %d 轮读回：9 件" % (i + 1))
		t.check(not g.skip_prologue() or g.meta.funds == 250, "第 %d 轮再跳：不重奖" % (i + 1))
		t.eq(g.meta.funds, 250, "第 %d 轮再跳后仍 250" % (i + 1))
	Support.cleanup(PREFIX)


static func run_decline_write_fail(t: TestCase) -> void:
	t.begin("qa-2050 · 开场拒绝写盘失败：内存退回、局档留着；旧盘读回再拒绝照发一次，局档才删")
	var c := _content()
	var f := _flow(c)
	t.check(f.begin_direct(f.tutorial_chapters()[0], 11) != null, "开第一段")
	f.save()
	t.check(RunSave.exists(f.save_path), "有局档")
	f.save_meta()
	var disk_before := _print(_disk(f, c))
	var tmp := _block(f)
	f.decline_tutorial()
	t.eq(f.meta.flag(GameFlow.TUTORIAL_ASKED), 0, "「问过」退回")
	t.eq(f.meta.funds, 0, "金币退回")
	t.eq(f.meta.warehouse.item_count() + f.meta.reward_pending.size(), 0, "道具退回")
	t.eq(TutorialRewards.state_of(f.meta, &"prologue"), TutorialRewards.STARTED, "账本退回（仍是开局时记的进行中）")
	t.eq(_print(f.meta), disk_before, "内存和盘上一致")
	t.check(RunSave.exists(f.save_path), "局档留着")
	_unblock(tmp)
	var g := _flow(c, true)
	g._migrate_tutorial_ledger()
	t.check(g.continue_run(), "旧盘读回这一局")
	g.decline_tutorial()
	t.eq(g.meta.funds, 250, "重试：250")
	t.eq(g.meta.warehouse.item_count() + g.meta.reward_pending.size(), 9, "重试：9 件")
	t.check(not RunSave.exists(g.save_path), "存成了才删局档")
	var h := _flow(c, true)
	t.eq(h.meta.funds, 250, "读回：250，不重奖")
	Support.cleanup(PREFIX)


static func run_settle_write_fail(t: TestCase) -> void:
	t.begin("qa-2050 · 通关结算写盘失败：教程奖励退回、账本仍是进行中、局档留着；旧盘重试照发一次")
	var c := _content()
	var a := _flow(c)
	t.check(_clear_first(t, a, 5), "对照：撤离")
	var ok_funds := a.meta.funds
	var ok_n := a.meta.warehouse.item_count() + a.meta.reward_pending.size()
	t.eq(TutorialRewards.state_of(a.meta, &"prologue"), TutorialRewards.COMPLETED, "对照：记成完成")
	t.eq(int(a.last_tutorial_reward.get("funds", -1)), 100, "对照：发 100")
	var f := _flow(c)
	var tmp := ""
	var ch := f.tutorial_chapters()[0]
	var run := f.begin_direct(ch, 5)
	f.accept_tutorial()
	var guard := 0
	while f.screen == GameFlow.Screen.EVENT and guard < 10:
		guard += 1
		f.choose_event(0)
	run.travel.start_at(run.map.goal_ids[0])
	f.save()
	tmp = _block(f)
	t.check(f.extract(), "撤离")
	t.eq(TutorialRewards.state_of(f.meta, &"prologue"), TutorialRewards.STARTED, "写不成：账本仍是进行中")
	t.eq(f.meta.funds, ok_funds - 100, "写不成：这 100 退回（其余结算照旧）")
	t.eq(f.meta.warehouse.item_count() + f.meta.reward_pending.size(), ok_n - 3, "写不成：3 件退回")
	t.eq(f.last_tutorial_reward, {}, "结算屏不列没落地的奖励")
	t.check(RunSave.exists(f.save_path), "局档留着")
	_unblock(tmp)
	var g := _flow(c, true)
	g._migrate_tutorial_ledger()
	t.check(g.continue_run(), "旧盘读回这一局（站在撤离点上）")
	Support.settle(g)
	g.run.travel.start_at(g.run.map.goal_ids[0])
	t.check(g.extract(), "重试：再撤离")
	t.eq(TutorialRewards.state_of(g.meta, &"prologue"), TutorialRewards.COMPLETED, "重试：记成完成")
	t.eq(int(g.last_tutorial_reward.get("funds", -1)), 100, "重试：发 100")
	t.check(not RunSave.exists(g.save_path), "重试：存成了，局档删了")
	for i in 2:
		var h := _flow(c, true)
		h._migrate_tutorial_ledger()
		t.eq(TutorialRewards.state_of(h.meta, &"prologue"), TutorialRewards.COMPLETED, "第 %d 轮读回：完成" % (i + 1))
		t.eq(h.meta.funds, g.meta.funds, "第 %d 轮读回：金币不变（不重奖）" % (i + 1))
	Support.cleanup(PREFIX)


static func run_owed_on_load(t: TestCase) -> void:
	t.begin("qa-2050 · 保住权益：写失败后同一会话别处存盘成功（解锁落盘、局档作废），读档按账本补领一次，不记老档")
	var c := _content()
	var f := _flow(c)
	var run := f.begin_direct(f.tutorial_chapters()[0], 5)
	f.accept_tutorial()
	var guard := 0
	while f.screen == GameFlow.Screen.EVENT and guard < 10:
		guard += 1
		f.choose_event(0)
	run.travel.start_at(run.map.goal_ids[0])
	var tmp := _block(f)
	f.extract()
	_unblock(tmp)
	var funds := f.meta.funds
	t.check(f.save_meta(), "同一会话之后别处存盘成功")
	RunSave.remove(f.save_path)     # 局档被新的一局盖掉
	var d := _disk(f, c)
	t.check(d.has_unlock(&"prologue_done") and TutorialRewards.state_of(d, &"prologue") == TutorialRewards.STARTED, "盘上：通关了、账本进行中")
	var g := _flow(c, true)
	g._migrate_tutorial_ledger()
	t.eq(TutorialRewards.state_of(g.meta, &"prologue"), TutorialRewards.COMPLETED, "读档补领：记成完成（不是老档）")
	t.eq(g.meta.funds, funds + 100, "补了 100")
	t.eq(_count(g.meta, &"knife"), _count(f.meta, &"knife") + 1, "补了 knife")
	for i in 2:
		var h := _flow(c, true)
		h._migrate_tutorial_ledger()
		t.eq(h.meta.funds, funds + 100, "第 %d 轮读回：不重奖" % (i + 1))
	# 老档（没有账本行）仍记 legacy、不追发
	var o := _flow(c)
	o.meta.runs = 2
	o.meta.grant_unlock(&"prologue_done")
	o._migrate_tutorial_ledger()
	t.eq(TutorialRewards.state_of(o.meta, &"prologue"), TutorialRewards.LEGACY, "老档：记 legacy")
	t.eq(o.meta.funds, 0, "老档：不追发")
	Support.cleanup(PREFIX)


static func run_missing_settle(t: TestCase) -> void:
	t.begin("qa-2050 · 通关时缺 salve：不发不结清，账本仍欠；补回定义读档照表全发（含 salve），不重奖")
	var c := _content()
	var f := _flow(c)
	var salve := _take(c, &"salve")
	var ok := _clear_first(t, f, 5)
	_put(c, salve)
	t.check(ok, "撤离")
	t.eq(TutorialRewards.state_of(f.meta, &"prologue"), TutorialRewards.STARTED, "缺件：账本仍是进行中")
	t.eq(f.last_tutorial_reward, {}, "缺件：没发")
	var funds := f.meta.funds
	var salves := _count(f.meta, &"salve")
	var g := _flow(c, true)
	g._migrate_tutorial_ledger()
	t.eq(TutorialRewards.state_of(g.meta, &"prologue"), TutorialRewards.COMPLETED, "补回定义读档：补领")
	t.eq(g.meta.funds, funds + 100, "100")
	t.eq(_count(g.meta, &"salve"), salves + 1, "salve 一盒不少")
	var h := _flow(c, true)
	h._migrate_tutorial_ledger()
	t.eq(h.meta.funds, funds + 100, "再读：不重奖")
	Support.cleanup(PREFIX)


## 构造：临时给第一段的章节资源开带回抵扣（资源有缓存，读档重建的局拿到的是同一个对象）；用完关回去
static func _carried_flow(c: TestSupport.Content, keep: bool = false) -> GameFlow:
	var f := _flow(c, keep)
	f.tutorial_chapters()[0].tutorial_items_carried = true
	return f


static func _uncarry(c: TestSupport.Content) -> void:
	_flow(c, true).tutorial_chapters()[0].tutorial_items_carried = false


static func c_items(f: GameFlow) -> ItemDatabase:
	return f.items


## 通关前往背包里放一盒 salve（同名带回）
static func _clear_with_salve(t: TestCase, f: GameFlow, seed_: int, block: bool) -> String:
	var run := f.begin_direct(f.tutorial_chapters()[0], seed_)
	f.accept_tutorial()
	var guard := 0
	while f.screen == GameFlow.Screen.EVENT and guard < 10:
		guard += 1
		f.choose_event(0)
	var salve := ItemInstance.create(c_items(f).get_def(&"salve"))
	var placed := run.board.try_add(salve, true)
	if not placed:     # 教程开局背包可能没有包：先放一只皮包
		run.board.try_add(ItemInstance.create(c_items(f).get_def(&"bag_leather")), true)
		placed = run.board.try_add(salve, true)
	for inst in run.board.items():
		if placed:
			break
		if not run.board.acts_as_bag((inst as ItemInstance).def):
			run.board.remove((inst as ItemInstance).uid)
			placed = run.board.try_add(salve, true)
	t.check(placed, "背包里放进一盒 salve（腾一格）")
	run.travel.start_at(run.map.goal_ids[0])
	f.save()
	var tmp := _block(f) if block else ""
	t.check(f.extract(), "撤离")
	return tmp


static func run_carried(t: TestCase) -> void:
	t.begin("claim-2077 · 带回抵扣（构造：现用章节都没开 tutorial_items_carried）：正常抵扣；写失败后读档补领不把未知当零，继续欠；旧局档重算按实际带回发，重启不重奖")
	var c := _content()
	t.check(not GameFlow.load_chapters(&"").any(func(ch: ChapterDef) -> bool: return ch.tutorial_items_carried), "现用章节：都没开带回抵扣")
	# 对照：可写、带回 salve → 只发 knife、bandage
	var a := _carried_flow(c)
	_clear_with_salve(t, a, 5, false)
	t.eq(a.last_tutorial_reward.get("items", []), ["knife", "bandage"], "对照：带回的 salve 抵一个名额")
	var ok_funds := a.meta.funds
	var ok_n := a.meta.warehouse.item_count() + a.meta.reward_pending.size()
	# A：写失败、之后没再存盘 → 旧局档读回重算，按实际带回抵扣
	var f := _carried_flow(c)
	var tmp := _clear_with_salve(t, f, 5, true)
	t.eq(TutorialRewards.state_of(f.meta, &"prologue"), TutorialRewards.STARTED, "写不成：欠着")
	_unblock(tmp)
	var h := _carried_flow(c, true)
	h._migrate_tutorial_ledger()
	t.eq(TutorialRewards.state_of(h.meta, &"prologue"), TutorialRewards.STARTED, "读档：盘上没通关，不补领")
	t.check(h.continue_run(), "旧局档读回")
	Support.settle(h)
	h.run.travel.start_at(h.run.map.goal_ids[0])
	t.check(h.extract(), "重算：再撤离")
	t.eq(h.last_tutorial_reward.get("items", []), ["knife", "bandage"], "重算：照实际带回抵扣，只发两件")
	t.eq(TutorialRewards.state_of(h.meta, &"prologue"), TutorialRewards.COMPLETED, "重算：记成完成")
	for i in 2:
		var k := _carried_flow(c, true)
		k._migrate_tutorial_ledger()
		t.eq(k.meta.funds, h.meta.funds, "第 %d 轮重启：不重奖" % (i + 1))
	# B：写失败后同一会话别处存盘成功（通关落盘、账本进行中，局档作废）→ 带回不明，继续欠，不按零抵扣多发
	var g0 := _carried_flow(c)
	tmp = _clear_with_salve(t, g0, 5, true)
	_unblock(tmp)
	t.check(g0.save_meta(), "同一会话之后别处存盘成功")
	var funds := g0.meta.funds
	for i in 2:
		var g := _carried_flow(c, true)
		g._migrate_tutorial_ledger()
		t.eq(TutorialRewards.state_of(g.meta, &"prologue"), TutorialRewards.STARTED, "第 %d 轮读档：带回不明，继续欠" % (i + 1))
		t.eq(g.meta.funds, funds, "第 %d 轮读档：没发" % (i + 1))
	_uncarry(c)
	t.check(not GameFlow.load_chapters(&"").any(func(ch: ChapterDef) -> bool: return ch.tutorial_items_carried), "构造开关已关回")
	t.check(ok_funds > 0 and ok_n > 0, "对照数据有效")
	Support.cleanup(PREFIX)


static func run_owed_guards(t: TestCase) -> void:
	t.begin("claim-2077 · 读档补领分别核：只读档不补、已领不补、老档不补、缺定义继续欠、补领写失败退回可重试")
	var c := _content()
	var f := _flow(c)
	var tmp := ""
	f.meta.grant_unlock(&"prologue_done")
	TutorialRewards.mark(f.meta, &"prologue", TutorialRewards.STARTED)
	t.check(f.save_meta(), "盘上：通关、进行中")
	# 只读档
	var r := _flow(c, true)
	r.newer_slot = 99
	r._migrate_tutorial_ledger()
	t.eq(TutorialRewards.state_of(r.meta, &"prologue"), TutorialRewards.STARTED, "只读档：不补、不改")
	t.eq(r.meta.funds, 0, "只读档：没发")
	# 缺定义
	var salve := _take(c, &"salve")
	var m := _flow(c, true)
	m._migrate_tutorial_ledger()
	_put(c, salve)
	t.eq(TutorialRewards.state_of(m.meta, &"prologue"), TutorialRewards.STARTED, "缺定义：继续欠")
	t.eq(m.meta.funds, 0, "缺定义：没发")
	# 补领写失败
	var w := _flow(c, true)
	tmp = _block(w)
	w._migrate_tutorial_ledger()
	t.eq(TutorialRewards.state_of(w.meta, &"prologue"), TutorialRewards.STARTED, "补领写失败：退回，仍欠")
	t.eq(w.meta.funds, 0, "补领写失败：金币退回")
	t.eq(w.meta.warehouse.item_count(), 0, "补领写失败：道具退回")
	_unblock(tmp)
	var ok := _flow(c, true)
	ok._migrate_tutorial_ledger()
	t.eq(ok.meta.funds, 100, "撤去故障再读：补了 100")
	# 已领
	var again := _flow(c, true)
	again._migrate_tutorial_ledger()
	t.eq(again.meta.funds, 100, "已领：不再补")
	# 旧版已发（legacy）
	var o := _flow(c)
	o.meta.grant_unlock(&"prologue_done")
	TutorialRewards.mark(o.meta, &"prologue", TutorialRewards.LEGACY)
	o._migrate_tutorial_ledger()
	t.eq(o.meta.funds, 0, "旧版已发：不补")
	Support.cleanup(PREFIX)
