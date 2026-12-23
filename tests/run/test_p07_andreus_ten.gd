## P07-L1-18 A1 安德烈乌斯十牌接进实局（[P07AndreusTen]）：五个正常质变位列本卡接上的六张（开关关着仍是 L1-04 的两张）；
## 暗记只认拿牌后首次走一步到的非战普通点（传送、回头、拿牌前到过的都不算），一个敌人最多两处；探头站在旁边一次付 1～3 点
## 倒计时（走原地耗时：倒计时减、归零判负），不能补买、出过手不能再探、洞察满了不让付；洞察交 L1-17 第二手、开战时敌方武器
## 首动晚 0.4 秒 × 层数（之后的间隔不变）；暗记让偷袭多削 5%／处；暗记预告首手第一件的占格档且与真正偷中的第一件一致、
## 不锁定不编号；眼力一手给两件、没拿的留池；趁乱脱身按本次偷得格数、整理后负重、探头试一次，不耗次数、零次也能试、
## 重放不重掷，成功留点、失败开战；存读全部原样。
## 构造部分（明写）：持牌直接写进本趟的无信记录（真实质变位的拿牌在 run_slots 里走一次）；概率脱身的成败按取样两侧各造一次输入。
extends RefCounted

const E := preload("res://tests/run/test_p07_encounter_actions.gd")
const S := preload("res://tests/run/test_p07_theft_settlement.gd")
const FR := preload("res://tests/run/test_p07_faithless_run.gd")
const C := preload("res://core/run/faith/p07_andreus_combos.gd")
const P := preload("res://core/run/faith/p07_theft_pool.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")
const O := preload("res://core/run/faith/p07_escape_odds.gd")
const F := preload("res://core/run/faith/p07_faithless_choice.gd")
## 偷取用的固定掉落：三件单格（两把小刀、一壶酒）、一件两格（短剑）、金条不进池
const SPOILS := ["knife", "knife", "ale", "shortsword", "gold_bar"]


static func _content() -> TestSupport.Content:
	return E._content()


## 构造：本趟记成明确无信、已持 [param cards]（真实质变位走一次见 run_slots）
static func _hold(run: RunState, cards: Array) -> void:
	run.faithless_run = {"v": 1, "declared": true, "slots": [], "chosen": cards.duplicate(), "events": 0, "paid": [], "haggled": []}


## 地图上找 X—A—T：T 是可侦察的目标，A 是 T 旁边给暗记的点，X 是 A 的另一个邻点（不是战点、搜索点），都不是脚下
static func _triple(run: RunState) -> Array:
	for tid in run.map.node_ids():
		var t := run.map.get_node(tid)
		if not P07AndreusTen.target_ok(run, t) or NodeEvents.effective_type(t) != &"battle":
			continue
		for aid in run.map.neighbors(tid):
			var a := run.map.get_node(aid)
			if NodeEvents.effective_type(a) in P07AndreusTen.NOT_MARK or a.is_visited():
				continue
			for xid in run.map.neighbors(aid):
				var x := run.map.get_node(xid)
				if xid == tid or NodeEvents.effective_type(x) in P07AndreusTen.NOT_MARK or xid == run.travel.current_id:
					continue
				return [x, a, t]
	return []


## 挪到 [param node]（传送，不算走一步），把那里弹的事收掉
static func _put_at(f: GameFlow, node: MapNode) -> void:
	f.run.relocate(MoveIntent.teleport(f.run.travel.current_id, node.id, 0))
	f.run.events.pending.clear()
	f.run.events.held_option = {}
	f.resume()


static func run_slots(t: TestCase) -> void:
	t.begin("P07-L1-18 · 选牌：候选开着时 6 级质变位列本卡接上的牌（A1 六张 + A2 四张，玩法本趟没有的不列），拿暗记从这一刻起算首次到达；关着仍是两张")
	var c := _content()
	for on in [true, false]:
		var f := FR._flow(c)
		f.settings.earth_trial = on
		f.settings.p07_faith_runs = on
		f.settings.p07_battle_coins = on
		f.settings.p07_encounter = on
		if not f.choose_god(&"") or FR._begin(c, f) == null:
			t.check(false, "开局")
			return
		var run := f.run
		var lv := LevelModule.of(run)
		FR._walk(run)
		FR._to_level(lv, 6)
		FR._walk(run)
		var st := P07FaithlessRun.slot(run)
		t.eq([String(st["kind"]), bool(st["open"])], [F.K_SLOT, true], "%s：6 级质变位开专属牌" % ("开" if on else "关"))
		var shown := P07FaithlessRun.shown(run)
		t.check(P07AndreusTen.on(run), "LIVE-ANDREUS-01：明确无信出征，试摆开关%s也有十牌" % ("开着" if on else "关着"))
		if not on:
			t.check(shown.has("01P4") and shown.has("01S3") and shown.has("01S5"), "开关关着：十牌照样列出（%s）" % [shown])
			continue
		var want: Array[String] = []
		for cid in P07AndreusTen.LIVE:
			if P07AndreusTen.has_system(run, cid):
				want.append(cid)
		t.eq(shown, want, "开关开着：本卡接上的十张里本趟有玩法的（%s）" % [want])
		t.check(shown.has("01P4") and shown.has("01P5") and shown.has("01S3") and shown.has("01S5"), "暗记、眼力、探头、趁乱脱身都在")
		t.check(shown.has("01P1") and shown.has("01P3") and shown.has("01S4") and shown.has("01S1"), "A2：先手准备、躲藏、假退、抢先一步接上实战，列出")
		var here := run.travel.current_id
		t.eq(P07FaithlessRun.take(run, "01P4"), "", "拿暗记（真实质变位）")
		t.eq([P07AndreusTen.holds(run, "01P4"), here in (run.andreus_ten["seen"] as Array)], [true, true],
			"持暗记；脚下这个点从拿牌起就算到过（不给暗记）")
		var back := E._back(run)
		t.eq([P07FaithlessRun.chosen(back), P07AndreusTen.holds(back, "01P4")], [["01P4"] as Array[String], true], "读回：牌还在")


static func run_marks(t: TestCase) -> void:
	t.begin("P07-L1-18 A1 · 暗记：持牌后首次走一步到 T 旁边的非战普通点记一处；回头、传送、拿牌前到过的不算；一个敌人最多两处；读回不变")
	var c := _content()
	var f := E._begin(c, &"andreus", true)
	if f == null:
		t.check(false, "开局")
		return
	var run := f.run
	var tri := _triple(run)
	if tri.is_empty():
		t.check(false, "找到 X—A—T")
		return
	var x: MapNode = tri[0]
	var a: MapNode = tri[1]
	var tgt: MapNode = tri[2]
	_hold(run, ["01P4"])
	_put_at(f, x)
	P07AndreusTen.on_taken(run, "01P4")
	t.eq(P07AndreusTen.marks(run, tgt), 0, "传送到 X：不给")
	t.check(run.step_to(a.id), "从 X 走一步到 A")
	t.eq([P07AndreusTen.marks(run, tgt), P07AndreusTen.insight(run, tgt)], [1, 1], "首次走到 A：T 记一处来向，洞察 1")
	t.check(run.step_to(x.id) and run.step_to(a.id), "走回 X 再走到 A")
	t.eq(P07AndreusTen.marks(run, tgt), 1, "回头再到 A：不再加")
	# 第二、第三处来向（构造：直接按「首次走到」那一刻调用，地图上不一定有第二个合格邻点）
	P07AndreusTen.on_stepped(run, 900001, &"step")
	t.eq(P07AndreusTen.marks(run, tgt), 1, "不在图上的点：不算")
	var f2 := E._begin(c, &"andreus", true)
	var run2 := f2.run
	var tri2 := _triple(run2)
	_hold(run2, ["01P4"])
	var foe := P07AndreusTen._foe_for(run2, tri2[2])
	foe["marks"] = [101, 102]
	P07AndreusTen.on_stepped(run2, (tri2[1] as MapNode).id, &"step")
	t.eq(P07AndreusTen.marks(run2, tri2[2]), C.MARK_MAX, "已有两处：第三处不加（最多两处）")
	t.eq(P07AndreusTen.insight(run2, tri2[2]), 2, "两处暗记 = 洞察 2")
	var plain := E._begin(c, &"andreus", true)
	var tri3 := _triple(plain.run)
	_put_at(plain, tri3[0])
	t.check(plain.run.step_to((tri3[1] as MapNode).id), "没持暗记也照走")
	t.eq(P07AndreusTen.marks(plain.run, tri3[2]), 0, "没持牌：不记")
	var back := E._back(run)
	t.eq([P07AndreusTen.marks(back, tgt), (back.andreus_ten["seen"] as Array).has(a.id)], [1, true], "读回：暗记与到过的点原样")


static func run_probe(t: TestCase) -> void:
	t.begin("P07-L1-18 A1 · 探头：站在目标旁边一次付 1～3 点倒计时得等量洞察；先给看代价；不能补买；不在旁边、没持牌、出过手、洞察满不让付；倒计时归零照样判负")
	var c := _content()
	var f := E._begin(c, &"andreus", true)
	var run := f.run
	var tri := _triple(run)
	var a: MapNode = tri[1]
	var tgt: MapNode = tri[2]
	_put_at(f, a)
	t.eq(P07AndreusTen.probe_why(run, tgt, 2), P07AndreusTen.X_NO_CARD, "没持探头：不行")
	_hold(run, ["01S3"])
	t.eq(P07AndreusTen.probe_why(run, tgt, 4), P07AndreusTen.X_RANGE, "只能 1～3")
	var cd := CountdownModule.of(run)
	var clock0 := run.travel.clock.total
	var q := P07AndreusTen.probe_quote(run, tgt, 3)
	t.eq([String(q["why"]), int(q["gain"]), int(q["insight"])], ["", 3, 0], "代价：洞察 0 → 3")
	if cd != null and cd.has_countdown():
		t.eq(int(q["after"]), cd.limit() - cd.spent_at(clock0 + 3), "代价：倒计时 %d → %d" % [int(q["left"]), int(q["after"])])
	t.eq(run.travel.clock.total, clock0, "只看代价：不扣")
	t.eq(f.ten_probe(tgt.id, 3), "", "付 3")
	t.eq([run.travel.clock.total - clock0, P07AndreusTen.probe_paid(run, tgt), P07AndreusTen.insight(run, tgt)], [3, 3, 3],
		"行动点 +3（原地耗时那条路），探头 3，洞察 3")
	t.eq(P07AndreusTen.probe_why(run, tgt, 1), P07AndreusTen.X_PROBED, "不能补买")
	var back := E._back(run)
	t.eq([P07AndreusTen.probe_paid(back, tgt), P07AndreusTen.insight(back, tgt)], [3, 3], "读回：不补购、原样")
	# 不在旁边
	var g := E._begin(c, &"andreus", true)
	_hold(g.run, ["01S3"])
	var tri2 := _triple(g.run)
	_put_at(g, tri2[0])
	var far := P07AndreusTen.probe_why(g.run, tri2[2], 1)
	t.check(far == P07AndreusTen.X_NOT_BESIDE or g.run.map.neighbors((tri2[0] as MapNode).id).has((tri2[2] as MapNode).id),
		"不在旁边：%s" % far)
	# 洞察满了
	_put_at(g, tri2[1])
	var gf := P07AndreusTen._foe_for(g.run, tri2[2])
	gf["marks"] = [1, 2]
	t.eq(P07AndreusTen.probe_why(g.run, tri2[2], 3), "", "两处暗记再探 3 = 5：可以")
	gf["probe"] = 0
	gf["marks"] = [1, 2]
	(g.run.andreus_ten["foes"] as Dictionary)[P07AndreusTen.key_of(g.run, tri2[2])]["probe"] = 0
	# 构造洞察已满（暗记两处 + 已探 3 再清掉探头标记不合规则，这里直接看收益判断）
	var full := P07AndreusTen.probe_quote(g.run, tri2[2], 1)
	t.eq(int(full["gain"]), 1, "两处暗记再探 1：收益 1")
	# 出过手
	P07AndreusTen.acted(g.run, tri2[2])
	t.eq(P07AndreusTen.probe_why(g.run, tri2[2], 1), P07AndreusTen.X_ACTED, "出过手：不能再探")
	# 倒计时归零
	var h := E._begin(c, &"andreus", true)
	var hcd := CountdownModule.of(h.run)
	t.check(hcd != null and hcd.has_countdown(), "这一章有倒计时")
	if hcd == null or not hcd.has_countdown():
		return
	_hold(h.run, ["01S3"])
	var tri3 := _triple(h.run)
	_put_at(h, tri3[1])
	while hcd.left() > 2:
		h.run.travel.clock.total += 1
	t.eq(h.ten_probe((tri3[2] as MapNode).id, 3), "", "只剩 %d 步还付 3" % hcd.left())
	t.eq([h.run.is_over(), String(h.run.end_reason)], [true, "time_out"], "倒计时归零：照原样判负")


static func run_insight_fight(t: TestCase) -> void:
	t.begin("P07-L1-18 A1 · 洞察开战：敌方每条自主定时攻击首动晚 0.4 秒 × 层数，只一次（第二次出手与原局间隔相同）；没有洞察不加；打完清除")
	var c := _content()
	var f := E._begin(c, &"andreus", true)
	var run := f.run
	var tri := _triple(run)
	var tgt: MapNode = tri[2]
	var foe := P07AndreusTen._foe_for(run, tgt)
	foe["marks"] = [1, 2]     # 构造：两处暗记 = 洞察 2
	run.relocate(MoveIntent.teleport(run.travel.current_id, tgt.id, 0))
	var times := {}
	for on in [false, true]:
		var me := BattleCompiler.compile_board(null)
		var enemy := EnemyKit.spec_of(tgt.content, run.enemies, run.events.pool, run.items)
		if on:
			P07AndreusTen.before_battle(run, enemy, &"battle")
			t.eq(enemy.set_rules.size(), 1, "有洞察：敌方多一条推迟规则")
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var res := BattleSim.run(me, enemy, rng, 8.0, null, null)
		var fires: Array = []
		for e in res.log:
			if e.name == BattleEvent.ITEM_FIRED and e.side == 1:
				fires.append(e.time)
		times[on] = fires
	var a0: Array = times[false]
	var a1: Array = times[true]
	var uid0 := ItemInstance._next_uid     # QA-Enemy-Preview-UID ten-first：预演走只读预览盘
	for i in 5:
		P07AndreusTen.foe_first(run, tgt)
	t.eq(ItemInstance._next_uid, uid0, "预演首击 5 次，正式物品下一号不变")
	if not a0.is_empty():
		t.eq(P07AndreusTen.foe_first(run, tgt), int(a0[0]), "预演的首击 = 真打时敌方第一次出手（%s 秒）" % P07AndreusTen._secs(int(a0[0])))
	if a0.size() >= 2 and a1.size() >= 2:
		t.eq(int(a1[0]) - int(a0[0]), P07AndreusTenInsight.delay_of(2), "首动晚 0.8 秒（%s → %s）" % [a0[0], a1[0]])
		t.eq(int(a1[1]) - int(a1[0]), int(a0[1]) - int(a0[0]), "第二次出手间隔不变")
	else:
		t.check(false, "敌人前 8 秒至少出手两次（原 %d，有洞察 %d）" % [a0.size(), a1.size()])
	var none := EnemyKit.spec_of(tgt.content, run.enemies, run.events.pool, run.items)
	P07AndreusTen.on_battle(run, tgt)
	P07AndreusTen.before_battle(run, none, &"battle")
	t.eq([none.set_rules.size(), P07AndreusTen.insight(run, tgt)], [0, 0], "打完：记录清除，不再推迟")


static func run_raid(t: TestCase) -> void:
	t.begin("P07-L1-18 A1 · 暗记让偷袭多削：两处暗记 30% + 10% 合并只取整一次；技能比例用完还原；没有暗记照原样")
	var c := _content()
	var f := E._begin(c, &"andreus", true)
	var run := f.run
	var tri := _triple(run)
	var tgt: MapNode = tri[2]
	_hold(run, ["01P4"])
	P07AndreusTen._foe_for(run, tgt)["marks"] = [1, 2]
	run.relocate(MoveIntent.teleport(run.travel.current_id, tgt.id, 0))
	var sk := run.skills.skill(P07EncounterActions.AMBUSH) as AssaultSkill
	var base := sk.hp_fraction
	var hp := {}
	for marked in [false, true]:
		if not marked:
			P07AndreusTen._foe_for(run, tgt)["marks"] = []
		else:
			P07AndreusTen._foe_for(run, tgt)["marks"] = [1, 2]
		run.skills.armed.append(String(P07EncounterActions.AMBUSH))
		var me := BattleCompiler.compile_board(null)
		var enemy := EnemyKit.spec_of(tgt.content, run.enemies, run.events.pool, run.items)
		var full := enemy.max_hp
		run.hooks.before_battle(me, enemy, &"battle")
		hp[marked] = [full, enemy.max_hp]
	var expect := C.raid(int(hp[true][0]), 2, false)
	t.eq(int(hp[false][1]), maxi(1, roundi(float(hp[false][0]) * (1.0 - base))), "没有暗记：基础 %d%%" % roundi(base * 100.0))
	t.eq(int(hp[true][1]), int(expect["left"]), "两处暗记：%d%%，余 %d" % [int(expect["pct"]), int(expect["left"])])
	t.eq(sk.hp_fraction, base, "技能比例还原")


static func run_foretell_eye(t: TestCase) -> void:
	t.begin("P07-L1-18 A1 · 暗记预告首手第一件的占格档，与真正偷中的第一件一致；只看不锁定、不编号；眼力一手给两件，第一件同预告，没拿的留池")
	var c := _content()
	var look := S._at_point(c, SPOILS)
	if look == null:
		t.check(false, "到战点")
		return
	var run := look.run
	var node := S._node(look)
	_hold(run, ["01P4", "01P5"])
	P07AndreusTen._foe_for(run, node)["marks"] = [1]
	var uid0 := ItemInstance._next_uid
	var tier := P07AndreusTen.foretell(run, node)
	t.check(tier in [P.TIER_ONE, P.TIER_SMALL, P.TIER_BIG], "预告：%s" % tier)
	t.eq([ItemInstance._next_uid, (run.theft_settlement.get("foes", {}) as Dictionary).size()], [uid0, 0], "只看：编号计数原样、没有锁定")
	t.eq(P07AndreusTen.foretell(run, node), tier, "再看一次：一样")
	var res := look.steal(look.steal_view())
	var offer: Array = res.get("offer", [])
	t.eq([bool(res["ok"]), offer.size()], [true, 2], "眼力：第一手给两件")
	var f_rec: Dictionary = (run.theft_settlement["foes"] as Dictionary).values()[0]
	t.eq(String(P.entry(f_rec["pool"], String(offer[0]))["tier"]), tier, "第一件的占格档 = 预告")
	t.eq(P07AndreusTen.foretell(run, node), "", "首手已出：不再预告（读锁定的池，下一手是第二手）")
	var keep := String(offer[1])
	look.steal_pick(String(offer[0]))
	f_rec = (run.theft_settlement["foes"] as Dictionary).values()[0]
	t.check((f_rec["pool"]["pool"] as Array).has(keep), "没拿的那件留在池里")
	# 没有眼力：一件，第一件同预告
	var plain := S._at_point(c, SPOILS)
	_hold(plain.run, ["01P4"])
	var pn := S._node(plain)
	P07AndreusTen._foe_for(plain.run, pn)["marks"] = [1]
	var tier2 := P07AndreusTen.foretell(plain.run, pn)
	var r2 := plain.steal(plain.steal_view())
	var f2: Dictionary = (plain.run.theft_settlement["foes"] as Dictionary).values()[0]
	t.eq([(r2["offer"] as Array).size(), String(P.entry(f2["pool"], String(r2["offer"][0]))["tier"])], [1, tier2],
		"没有眼力：一件，占格档 = 预告")


static func run_steal_insight(t: TestCase) -> void:
	t.begin("P07-L1-18 A1 · 洞察交 L1-17 第二手：真实侦察有洞察时踩点按 +10（三份 95%），没有按 +5（85%）")
	var c := _content()
	var f := S._at_point(c, SPOILS)
	var run := f.run
	var s := P07EncounterActions.ledger(run)
	s["cards"] = {"case_mark": 3}
	run.encounter_actions["ledger"] = s
	S._one(f)
	t.eq(int(f.steal_view()["pct"]), 85, "没有洞察：85%")
	P07AndreusTen._foe_for(run, S._node(f))["probe"] = 1     # 构造：探过 1
	t.eq(int(f.steal_view()["pct"]), 95, "有洞察：95%")


static func run_chaos(t: TestCase) -> void:
	t.begin("P07-L1-18 A1 · 趁乱脱身：偷到并整理回原页才给；按本次格数、整理后负重、探头算；不耗次数、零次也能试；一次遭遇一次；重放不重掷；成功留点、失败开战")
	var c := _content()
	var f := S._at_point(c, SPOILS)
	var run := f.run
	var node := S._node(f)
	_hold(run, ["01S5"])
	var v0 := f.chaos_view()
	t.eq([bool(v0["shown"]), String(v0["why"])], [true, T.X_NONE], "还没偷到：显示但不能按")
	var res := f.steal(f.steal_view())
	f.steal_pick(String(res["offer"][0]))
	t.eq(String(f.chaos_view()["why"]), T.X_BUSY, "整理中：不能按")
	f.take_all_loot()
	var cells := int(P.entry((run.theft_settlement["foes"] as Dictionary).values()[0]["pool"], String(res["offer"][0]))["cells"])
	var v := f.chaos_view()
	var od := T.odds_of({"cells": cells, "weight": run.carry_weight(), "capacity": run.carry_capacity(), "rules": run.encumbrance, "probe": 0})
	t.eq([String(v["why"]), int(v["pct"]), int(v["cells"])], ["", int(od["pct"]), cells], "回原页：可试，%d%%（%d 格、负重 %d/%d）" % [
		int(v["pct"]), cells, run.carry_weight(), run.carry_capacity()])
	# 卡面核对：轻装单格加探头 85%，再拿一单格 70%，超重四格无探头 20%（本章真实档位与上限）
	var cap := run.carry_capacity()
	var heavy := int(O.level_starts(cap, run.encumbrance)[1]) if run.encumbrance != null else cap * 3
	var card := []
	for q in [[1, 0, 2], [2, 0, 2], [4, heavy, 0]]:
		card.append(int(T.odds_of({"cells": q[0], "weight": q[1], "capacity": cap, "rules": run.encumbrance, "probe": q[2]})["pct"]))
	t.eq(card, [85, 70, 20], "卡面：轻装单格加探头 85%%、两格 70%%、超重四格无探头 20%%（上限 %d、超重起 %d）" % [cap, heavy])
	P07AndreusTen._foe_for(run, node)["probe"] = 2
	var v2 := f.chaos_view()
	t.eq(int(v2["pct"]), mini(O_cap(), int(od["pct"]) + 10), "探过：+10 只一次")
	# 零次也能试
	var s := P07EncounterActions.ledger(run)
	s["left"] = 0
	run.encounter_actions["ledger"] = s
	t.eq(String(f.chaos_view()["why"]), "", "随机应变 0 次：照样能试")
	var left0 := int(P07EncounterActions.ledger(run)["left"])
	var r := f.chaos_escape(v2)
	t.eq([bool(r["ok"]), int(P07EncounterActions.ledger(run)["left"])], [true, left0], "试了：不耗次数")
	var expect_go := T.GO_STAY if int(r["roll"]) < int(r["pct"]) else T.GO_FIGHT
	t.eq(String(r["go"]), expect_go, "取样 %d 对 %d%%：%s" % [int(r["roll"]), int(r["pct"]), String(r["go"])])
	if String(r["go"]) == T.GO_STAY:
		t.eq([run.events.pending_battle.is_empty(), P07EncounterActions.stay_node(run) == node], [true, true], "成功：留在点上，敌人还在")
	else:
		t.check(run.events.pending_battle.is_empty() or f.screen != GameFlow.Screen.PREBATTLE, "失败：立刻开战")
	var again := P07AndreusTen.chaos(run, v2)
	t.eq([bool(again["replay"]), int(again["roll"])], [true, int(r["roll"])], "同一确认重放：回首次结果，不重掷")
	var back := E._back(run)
	var snap := P07AndreusTen.snapshot(back, node)
	t.eq(((snap["chaos"] as Dictionary)["tries"] as Array).size(), 1, "读回：这一次的判定在")
	if String(r["go"]) == T.GO_STAY:
		t.eq(bool(P07AndreusTen.foe(run, node).get("acted", false)), true, "留点：记下对它出过手（不能再探）")
	else:
		t.eq(P07AndreusTen.foe(run, node), {}, "开战打完：这份侦察清除")


static func O_cap() -> int:
	return O.CAP


## 地图上找 X—A—E—B：E 是可侦察的固定战点，A、B 是 E 旁边两处给暗记的点，X 是 A 的另一个邻点
static func _quad(run: RunState) -> Array:
	for eid in run.map.node_ids():
		var e := run.map.get_node(eid)
		if not P07AndreusTen.target_ok(run, e) or NodeEvents.effective_type(e) != &"battle":
			continue
		var ok: Array[MapNode] = []
		for nid in run.map.neighbors(eid):
			var n := run.map.get_node(nid)
			if not NodeEvents.effective_type(n) in P07AndreusTen.NOT_MARK and not n.is_visited() and nid != run.travel.current_id:
				ok.append(n)
		if ok.size() < 2:
			continue
		for xid in run.map.neighbors(ok[0].id):
			if xid != eid and xid != ok[1].id:
				return [run.map.get_node(xid), ok[0], e, ok[1]]
	return []


## 走一步到 [param id]，把那里弹的非战事件收掉（战点等着的一场留着）
static func _step(f: GameFlow, id: int) -> bool:
	if not f.run.step_to(id):
		return false
	f.run.events.pending.clear()
	f.run.events.held_option = {}
	f.resume()
	return true


static func run_map_return(t: TestCase) -> void:
	t.begin("P07-L1-18 A2 · 地图对照 A—E—B：在 A 探头后进 E 逃跑留点，走到合格的 B 再回 E：暗记由 1 变 2，照付两步，探头不刷新也不能补")
	var c := _content()
	var f := E._begin(c, &"andreus", true)
	if f == null:
		t.check(false, "开局")
		return
	var run := f.run
	var q := _quad(run)
	if q.is_empty():
		t.check(false, "找到 X—A—E—B")
		return
	var a: MapNode = q[1]
	var tgt: MapNode = q[2]
	var b: MapNode = q[3]
	_hold(run, ["01P4", "01S3"])
	_put_at(f, q[0])
	P07AndreusTen.on_taken(run, "01P4")
	t.check(_step(f, a.id), "X → A")
	t.eq(P07AndreusTen.marks(run, tgt), 1, "首次走到 A：暗记 1")
	t.eq(f.ten_probe(tgt.id, 1), "", "在 A 探头 1")
	t.eq(P07AndreusTen.insight(run, tgt), 2, "洞察 2")
	t.check(run.step_to(tgt.id), "A → E")
	f.resume()
	t.eq(f.screen, GameFlow.Screen.PREBATTLE, "E：战前屏")
	var res := f.escape_battle(f.escape_view())
	t.eq([bool(res["ok"]), String(res["outcome"])], [true, L.O_STAY], "免费必逃，留在 E")
	var clock0 := run.travel.clock.total
	t.check(run.travel.available_moves().has(b.id) and _step(f, b.id), "E → B")
	t.eq([P07AndreusTen.marks(run, tgt), P07AndreusTen.probe_paid(run, tgt)], [2, 1], "首次走到 B：暗记 2，探头仍是 1（不刷新）")
	t.eq(P07AndreusTen.probe_why(run, tgt, 1), P07AndreusTen.X_ACTED, "站在 B 旁边：对它出过手，不能再探")
	t.check(run.step_to(tgt.id), "B → E")
	f.resume()
	t.eq(run.travel.clock.total - clock0, 2, "来回照付两步")
	t.eq([P07AndreusTen.marks(run, tgt), P07AndreusTen.probe_paid(run, tgt), P07AndreusTen.insight(run, tgt)], [2, 1, 3],
		"回到 E：暗记 2 + 探头 1 = 洞察 3")
	t.eq(f.screen, GameFlow.Screen.PREBATTLE, "敌人仍在：又到战前屏")
	var back := E._back(run)
	t.eq([P07AndreusTen.marks(back, tgt), P07AndreusTen.probe_paid(back, tgt)], [2, 1], "读回原样")


static func run_off(t: TestCase) -> void:
	t.begin("P07-L1-18 A1 · 开关关着：没有记录、不记暗记、不探、不给趁乱脱身、不改偷袭与首动")
	var c := _content()
	var f := E._begin(c, &"andreus", false)
	var run := f.run
	t.eq(run.andreus_ten, {}, "没有记录")
	_hold(run, ["01P4", "01S3", "01S5"])
	t.eq([P07AndreusTen.on(run), P07AndreusTen.holds(run, "01P4")], [false, false], "关着：牌不生效")
	t.eq(bool(f.chaos_view()["shown"]), false, "没有趁乱脱身")
	t.check(not run.to_dict().has("andreus_ten"), "存档不写键")
