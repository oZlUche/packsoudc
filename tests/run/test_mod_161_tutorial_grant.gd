extends RefCounted
## MOD-161：教程跳过与通关共用奖励账本。新档、旧档迁移、中途跳过、已领后再跳、带回同名件、仓库满、
## 存盘失败、缺服务、重复登录、关图鉴 / 成就 / 日志后正常通关仍领一次。

const B := preload("res://tests/run/test_unified_tutorial_b.gd")
const Support := preload("res://tests/run/flow_support.gd")
const L := preload("res://core/run/mod_161/mod161_ledger.gd")
const R := preload("res://core/run/mod_161/mod161_run.gd")
const PREFIX := "unified_b"
const SAVE := "user://test_mod161_run.json"
const META := "user://test_mod161_meta.json"


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["loadouts", "meta_rules"])


static func _row(lst: Dictionary, stage: String) -> Dictionary:
	for r in lst["rows"]:
		if r["stage"] == stage:
			return r
	return {}


static func run_fresh(t: TestCase) -> void:
	t.begin("MOD-161 · 新档：清单分段、与原预览同额，跳过一次领齐；再跳、读档再跳都是 done")
	var c := _c()
	var f := B._flow(c)
	var tuts := f.tutorial_chapters()
	t.eq(tuts.size(), 2, "两段教程")
	var lst := L.list(f)
	t.eq(int(lst["funds"]), 250, "清单 250")
	t.check(lst["matches"], "与原 TutorialRewards.preview 同额同件")
	var st := _row(lst, "start")
	t.eq(st["class"], L.OPEN, "开局那套未领")
	t.check(not (st["owed"]["items"] as Array).is_empty(), "开局那套有件")
	t.check(bool(_row(lst, String(tuts[0].id))["reachable"]), "第一段可达")
	t.check(not bool(_row(lst, String(tuts[1].id))["reachable"]), "第二段暂不可达")
	var ledger0: Dictionary = f.meta.tutorial_ledger.duplicate(true)
	L.list(f)
	L.migrate_preview(f)
	t.eq(f.meta.tutorial_ledger, ledger0, "预览与迁移预演不动账本")
	t.eq(f.meta.funds, 0, "预览不发钱")
	t.eq(L.migrate_preview(f)["marks"], {}, "新档迁移什么也不记")
	var res := L.skip(f)
	t.check(res["ok"], "跳过成功")
	t.eq(int(res["funds"]), 250, "领 250")
	t.eq(f.meta.funds, 250, "余额 250")
	for ch in tuts:
		t.eq(TutorialRewards.state_of(f.meta, ch.id), TutorialRewards.SKIPPED, "%s 记跳过" % ch.id)
	t.eq(_row(L.list(f), "start")["class"], L.CLAIMED, "开局那套记已领")
	t.eq(int(L.list(f)["funds"]), 0, "清单清空")
	var n := f.meta.warehouse.item_count()
	var again := L.skip(f)
	t.eq(again["why"], L.WHY_DONE, "再跳：done")
	t.eq(f.meta.funds, 250, "再跳：金币不变")
	t.eq(f.meta.warehouse.item_count(), n, "再跳：道具不变")
	var back := MetaSave.read(c.items, f.meta_path, c.meta_rules, f.tech_defs)
	t.not_null(back, "重复登录读得回")
	if back != null:
		var g := B._flow(c)
		g.meta = back
		var l2 := L.list(g)
		t.eq((l2["claimed"] as Array).size(), 3, "读回三段已领")
		t.eq(L.skip(g)["why"], L.WHY_DONE, "读回再跳：done")
		t.eq(back.funds, 250, "读回金币不变")
	Support.cleanup(PREFIX)


static func run_partial(t: TestCase) -> void:
	t.begin("MOD-161 · 第一段已领、第二段进行中再跳：只补第二段，第一段保持正常完成")
	var c := _c()
	var f := B._flow(c)
	var tuts := f.tutorial_chapters()
	TutorialRewards.claim(f.meta, tuts[0], c.items, TutorialRewards.COMPLETED)
	TutorialRewards.mark(f.meta, tuts[1].id, TutorialRewards.STARTED)
	f.meta.grant_unlock(tuts[0].hidden_by_unlock)
	var lst := L.list(f)
	t.eq(_row(lst, String(tuts[0].id))["class"], L.CLAIMED, "第一段已领")
	t.eq(int(_row(lst, String(tuts[0].id))["paid"]["funds"]), 100, "第一段账上 100")
	t.eq(_row(lst, String(tuts[1].id))["class"], L.IN_PROGRESS, "第二段进行中")
	t.check(bool(_row(lst, String(tuts[1].id))["reachable"]), "第二段此时可达")
	t.eq(int(lst["funds"]), 150, "清单 150")
	t.check(lst["matches"], "与原预览一致")
	var funds0 := f.meta.funds
	var res := L.skip(f)
	t.check(res["ok"], "跳过成功")
	t.eq(f.meta.funds - funds0, 150, "只补 150")
	t.check((res["stages"] as Array).has(String(tuts[1].id)) and not (res["stages"] as Array).has(String(tuts[0].id)), "领的段只有第二段（与开局那套）")
	t.eq(TutorialRewards.state_of(f.meta, tuts[0].id), TutorialRewards.COMPLETED, "第一段仍是正常完成")
	t.eq(TutorialRewards.state_of(f.meta, tuts[1].id), TutorialRewards.SKIPPED, "第二段记跳过")
	Support.cleanup(PREFIX)


static func run_legacy(t: TestCase) -> void:
	t.begin("MOD-161 · 旧档迁移：预演在副本上，标记与真迁移一致；历史已发不补")
	var c := _c()
	var f := B._flow(c)
	f.meta.runs = 3
	f.meta.grant_unlock(&"prologue_done")
	var before: Dictionary = f.meta.tutorial_ledger.duplicate(true)
	var pre := L.migrate_preview(f)
	t.eq(f.meta.tutorial_ledger, before, "预演不动原账本")
	t.eq(pre["marks"], {"prologue": TutorialRewards.LEGACY, "start": TutorialRewards.LEGACY}, "预演：第一段与开局那套记历史")
	f._migrate_tutorial_ledger()
	var marks := {}
	for k in f.meta.tutorial_ledger:
		marks[String(k).get_slice("/", 1)] = String(f.meta.tutorial_ledger[k]["state"])
	t.eq(marks, pre["marks"], "真迁移与预演一致")
	var lst := L.list(f)
	t.eq((lst["legacy"] as Array).size(), 2, "两段历史已发")
	t.eq(int(lst["funds"]), 150, "只欠第二段")
	var res := L.skip(f)
	t.check(res["ok"], "跳过成功")
	t.eq(f.meta.funds, 150, "历史段不补")
	t.eq(TutorialRewards.state_of(f.meta, &"prologue"), TutorialRewards.LEGACY, "历史段状态不改")
	Support.cleanup(PREFIX)


static func run_carried(t: TestCase) -> void:
	t.begin("MOD-161 · 带回同名件：开了抵扣的段单列抵扣件，欠的少一件；没开抵扣的段不抵")
	var c := _c()
	var f := B._flow(c)
	var ch := ChapterDef.new()
	ch.id = &"carried_probe"
	ch.tutorial_funds = 200
	ch.tutorial_items = [&"shortsword", &"whetstone"] as Array[StringName]
	ch.tutorial_items_carried = true
	var whet := ItemInstance.create(c.items.get_def(&"whetstone"), 0)
	var r := L.row(f, ch, [whet])
	t.eq(r["owed"]["items"], ["shortsword"], "只欠短剑")
	t.eq(r["offset"], ["whetstone"], "磨刀石抵扣")
	t.eq(int(r["owed"]["funds"]), 200, "金币照欠")
	var got := TutorialRewards.claim(f.meta, ch, c.items, TutorialRewards.COMPLETED, [whet])
	t.eq(got["items"], r["owed"]["items"], "原领取与核对行一致")
	ch.tutorial_items_carried = false
	var r2 := L.row(B._flow(c), ch, [whet])
	t.eq(r2["owed"]["items"], ["shortsword", "whetstone"], "没开抵扣：全欠")
	t.eq(r2["offset"], [], "没开抵扣：无抵扣件")
	var lst := L.list(f, [whet])
	t.eq(lst["carried"], ["whetstone"], "清单列出带回件")
	Support.cleanup(PREFIX)


static func run_full(t: TestCase) -> void:
	t.begin("MOD-161 · 仓库满：放不下的记待入库，不丢不折钱，照样记已领")
	var c := _c()
	var rules: MetaRules = c.meta_rules.duplicate()
	rules.warehouse_size = Vector2i(1, 1)
	var f := B._flow(c)
	f.meta = MetaState.new(rules)
	f.meta_rules = rules
	var lst := L.list(f)
	var want := (lst["to_store"] as Array).size()
	t.eq((lst["to_store"] as Array).size() + (lst["to_tickets"] as Array).size() + (lst["not_kept"] as Array).size(), (lst["items"] as Array).size(), "去向分完")
	var res := L.skip(f)
	t.check(res["ok"], "跳过成功")
	t.check(int(res["pending"]) > 0, "有待入库 %d 件" % int(res["pending"]))
	t.eq(f.meta.warehouse.item_count() + f.meta.reward_pending.size(), want, "件数一件不少")
	t.eq(f.meta.funds, 250, "金币不折")
	t.eq((L.list(f)["claimed"] as Array).size(), 3, "三段已领")
	Support.cleanup(PREFIX)


static func run_refuse(t: TestCase) -> void:
	t.begin("MOD-161 · 存盘失败退回、缺道具服务与缺件不领不标、局内不跳")
	var c := _c()
	var f := B._flow(c)
	f.newer_slot = 1
	var res := L.skip(f)
	t.eq(res["why"], L.WHY_SAVE, "存盘失败")
	t.eq(f.meta.funds, 0, "退回：金币 0")
	t.eq(f.meta.tutorial_ledger, {}, "退回：账本空")
	t.eq(f.meta.flag(GameFlow.TUTORIAL_ASKED), 0, "退回：没记问过")
	t.eq(f.meta.warehouse.item_count(), 0, "退回：仓库空")
	f.newer_slot = 0
	t.check(L.skip(f)["ok"], "恢复后能跳一次")
	t.eq(f.meta.funds, 250, "只领一次")
	var g := B._flow(c)
	var items := g.items
	g.items = null
	t.eq(L.skip(g)["why"], L.WHY_NO_ITEMS, "缺道具服务")
	t.eq(g.meta.tutorial_ledger, {}, "缺道具服务：不标")
	g.items = items
	var bad := ChapterDef.new()
	bad.id = &"mod161_bad"
	bad.hidden_by_unlock = &"mod161_bad_done"
	bad.order = 999
	bad.tutorial_funds = 10
	bad.tutorial_items = [&"mod161_no_such_item"] as Array[StringName]
	g.chapters.append(bad)
	var lst := L.list(g)
	t.eq(lst["missing"], ["mod161_no_such_item"], "清单列出缺件")
	t.eq(L.skip(g)["why"], L.WHY_MISSING_ITEM, "缺件：不跳")
	t.eq(g.meta.tutorial_ledger, {}, "缺件：不标")
	t.eq(L.skip(null)["why"], L.WHY_NO_FLOW, "无流程")
	var d: Dictionary = R.dump(g)[R.KEY]
	t.eq(d["skip"]["why"], L.WHY_MISSING_ITEM, "导出同一判断")
	Support.cleanup(PREFIX)


static func run_settle(t: TestCase) -> void:
	t.begin("MOD-161 · 正常通关：关图鉴、成就、日志仍领一次；与跳过共用资格，下一段可达")
	var c := TestSupport.load_content("prologue", ["characters", "events", "faiths"])
	RunSave.remove(SAVE)
	MetaSave.remove(META)
	var f := GameFlow.new(c.items, c.enemies, c.sets, MetaState.new())
	f.chapters = GameFlow.load_chapters()
	f.characters = c.characters
	f.event_defs = c.events
	f.save_path = SAVE
	f.meta_path = META
	var off := [Mod10Settle.KEY_CODEX, Mod10Settle.KEY_ACHIEVEMENTS, Mod10Settle.KEY_STATS]
	f.settle_switch = func(key: String) -> Variant: return not off.has(key)
	f.new_run()
	var run := f.run
	t.not_null(run, "开了第一段")
	if run == null:
		return
	var ch := run.chapter
	var lst := L.list(f)
	t.eq(_row(lst, String(ch.id))["class"], L.IN_PROGRESS, "开局后记进行中")
	t.eq(int(_row(lst, String(ch.id))["owed"]["funds"]), ch.tutorial_funds, "欠本段金币")
	f.choose_event(0)
	run.travel.start_at(run.map.goal_ids[0])
	t.check(f.extract(), "撤离")
	t.eq(int(f.last_tutorial_reward.get("funds", -1)), ch.tutorial_funds, "领了本段金币")
	t.eq(TutorialRewards.state_of(f.meta, ch.id), TutorialRewards.COMPLETED, "记正常完成")
	var after := L.list(f)
	t.eq(_row(after, String(ch.id))["class"], L.CLAIMED, "清单：已领")
	var tuts := f.tutorial_chapters()
	var at := tuts.find(ch)
	if at >= 0 and at + 1 < tuts.size():
		t.check(bool(_row(after, String(tuts[at + 1].id))["reachable"]), "下一段可达")
	var funds := f.meta.funds
	t.eq(TutorialRewards.claim(f.meta, ch, c.items, TutorialRewards.SKIPPED), {}, "跳过不再发这一段")
	t.eq(f.meta.funds, funds, "金币不变")
	var back := MetaSave.read(c.items, META)
	t.check(back != null and TutorialRewards.state_of(back, ch.id) == TutorialRewards.COMPLETED, "读回仍是正常完成")
	RunSave.remove(SAVE)
	MetaSave.remove(META)
