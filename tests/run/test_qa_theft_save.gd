## QA-Action-Ledger#settlement-17（L1-17 A2 存读返修）：偷取 / 查空 / 选物写档没成功 —— 不报命中、不扣次、不进整理，
## 次数账、偷取原池、技能次数、待取战利品与来源放回原样；撤去挡写后原样再按，同一手、同一候选。
## 选物后存档再继续：回到整理页（不是战前页）；收取 / 弃置完了就落盘，读最近的档不再回到没整理。照旧单 #1680 重做。
extends RefCounted

const S := preload("res://tests/run/test_p07_theft_settlement.gd")
const E := preload("res://tests/run/test_p07_encounter_actions.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func _block(t: TestCase, f: GameFlow) -> String:
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.save_path))
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "挡住局内档的写入")
	return tmp


static func _unblock(t: TestCase, tmp: String) -> void:
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去挡写")


static func _state(f: GameFlow) -> Array:
	var run := f.run
	return [run.encounter_actions.duplicate(true), run.theft_settlement.duplicate(true), run.skills.uses_left.duplicate(true),
		run.skills.spent.duplicate(true), run.events.pending_battle.duplicate(true), run.pending_loot, run.loot_commits,
		run.item_sources.duplicate(true), f.screen]


## 继续游戏（同 continue_run：从盘上读回来接着玩）
static func _resume(_c: TestSupport.Content, f: GameFlow) -> GameFlow:
	var g := Support.flow(_c, E.PREFIX, 10000.0, null, true)
	g.settings.earth_trial = true
	g.save_path = f.save_path
	return g if g.continue_run() else null


static func run_steal_save_fail(t: TestCase) -> void:
	t.begin("QA-Action-Ledger · L1-17 偷取：写档失败不报命中、不扣次、不锁定；撤去后原样再按 = 同一手同一候选")
	var c := S._content()
	var f := S._at_point(c)
	if f == null:
		t.check(false, "到战点")
		return
	t.check(f.save(), "到点先存一次")
	var v := f.steal_view()
	var before := _state(f)
	var tmp := _block(t, f)
	var res := f.steal(v)
	t.eq([bool(res["ok"]), String(res["why"]), bool(res.get("hit", false))], [false, P07TheftSettlement.X_SAVE, false], "写档失败：不报命中")
	t.eq(_state(f), before, "次数账、原池（没锁定）、技能次数、待战、战利品都放回原样")
	t.eq(P07EncounterActions.chances(f.run), Vector2i(3, 3), "不扣次")
	var again := f.steal(v)
	t.eq(String(again["why"]), P07TheftSettlement.X_SAVE, "仍挡着再按：照样没成，不回放成功")
	_unblock(t, tmp)
	var ok := f.steal(v)
	t.eq([bool(ok["ok"]), bool(ok["hit"]), bool(ok["replay"]), int(ok["hand"])], [true, true, false, 1], "撤去后原样再按：第一手偷中（真执行）")
	t.eq(P07EncounterActions.chances(f.run), Vector2i(2, 3), "这时才扣 1")
	var keys: Array = []
	for k in ok["offer"]:
		keys.append(String(k))
	var rep := f.steal(v)
	t.eq([bool(rep["replay"]), rep["offer"], P07EncounterActions.chances(f.run)], [true, ok["offer"], Vector2i(2, 3)], "再按回放：同一候选、不再扣")


static func run_empty_save_fail(t: TestCase) -> void:
	t.begin("QA-Action-Ledger · L1-17 查空：写档失败不记住没货；撤去后再按才记住")
	var c := S._content()
	var f := S._at_point(c, ["gold_bar", "bag_small"])
	if f == null:
		t.check(false, "到战点")
		return
	t.check(f.save(), "先存一次")
	var v := f.steal_view()
	var before := _state(f)
	var tmp := _block(t, f)
	var res := f.steal(v)
	t.eq([bool(res["ok"]), bool(res["empty"]), String(res["why"])], [false, false, P07TheftSettlement.X_SAVE], "写档失败：不算查空")
	t.eq(_state(f), before, "整份放回")
	t.eq(bool(f.steal_view()["known_empty"]), false, "不记住没货")
	_unblock(t, tmp)
	var ok := f.steal(v)
	t.eq([bool(ok["empty"]), String(ok["why"])], [true, L.X_EMPTY], "撤去后再按：查空")
	t.eq(bool(f.steal_view()["known_empty"]), true, "这时才记住")


static func run_pick_save_fail(t: TestCase) -> void:
	t.begin("QA-Action-Ledger · L1-17 选物：写档失败不拿、不进整理，候选还在；撤去后再选拿到同一件")
	var c := S._content()
	var f := S._at_point(c)
	if f == null:
		t.check(false, "到战点")
		return
	var res := f.steal(f.steal_view())
	t.check(bool(res.get("hit", false)), "偷中")
	if not bool(res.get("hit", false)):
		return
	var key := String((res["offer"] as Array)[0])
	var uid := int(P07TheftPool.entry((f.run.theft_settlement["foes"] as Dictionary).values()[0]["pool"], key)["uid"])
	var before := _state(f)
	var tmp := _block(t, f)
	t.is_null(f.steal_pick(key), "写档失败：没拿成")
	var panel := P07TheftSettlementPick.new(f.run, res["offer"])
	var asked: Array[String] = []
	panel.taken.connect(func(k: String) -> void:
		asked.append(k)
		f.steal_pick(k))
	panel.take(key)
	panel.take(key)
	t.eq(asked, [key, key] as Array[String], "没拿成：选物窗还能再点")
	panel.free()
	t.eq(_state(f), before, "原池、次数账、战利品、来源都放回原样")
	t.eq(P07TheftSettlement.tidying(f.run), "", "没进整理")
	_unblock(t, tmp)
	var inst := f.steal_pick(key)
	t.not_null(inst, "撤去后再选：拿到")
	if inst != null:
		t.eq(inst.uid, uid, "同一件（锁定时的编号）")
	t.eq([P07TheftSettlement.tidying(f.run), f.screen], [key, GameFlow.Screen.LOOT], "进整理页")


static func run_resume_tidy(t: TestCase) -> void:
	t.begin("QA-Action-Ledger · L1-17 选物后存档再继续：回到整理页；收取 / 弃置完了就落盘，再继续回战前页、不再待取")
	var c := S._content()
	for how in ["take", "drop"]:
		var f := S._at_point(c)
		if f == null:
			t.check(false, "到战点")
			continue
		var res := f.steal(f.steal_view())
		if not bool(res.get("hit", false)):
			t.check(false, "偷中")
			continue
		var key := String((res["offer"] as Array)[0])
		f.steal_pick(key)
		t.eq(f.screen, GameFlow.Screen.LOOT, "%s：选完在整理页" % how)
		var g := _resume(c, f)
		t.not_null(g, "%s：继续游戏" % how)
		if g == null:
			continue
		t.eq([g.screen, P07TheftSettlement.tidying(g.run), g.run.pending_loot != null], [GameFlow.Screen.LOOT, key, true],
			"%s：继续后回到整理页（偷来那件还等着）" % how)
		if how == "take":
			g.take_all_loot()
		else:
			g.discard_loot()
		t.eq([g.screen, P07TheftSettlement.tidying(g.run)], [GameFlow.Screen.PREBATTLE, ""], "%s：处理完回战前页" % how)
		var h := _resume(c, g)
		t.not_null(h, "%s：再继续" % how)
		if h != null:
			t.eq([h.screen, h.run.pending_loot == null, P07TheftSettlement.tidying(h.run)], [GameFlow.Screen.PREBATTLE, true, ""],
				"%s：读最近的档 = 已处理，回战前页" % how)
			t.eq(L.stage(P07EncounterActions.ledger(h.run)), L.stage(P07EncounterActions.ledger(g.run)), "%s：次数账阶段一致" % how)
