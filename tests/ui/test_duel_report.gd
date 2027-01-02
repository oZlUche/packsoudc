## 战后战报（作者 2026-12-25）：打完两边展开盖住棋盘，往回拖就收起；放大和评价各有开关；明细的数和伤害统计同一本账；评价只照这一场的数说
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const Pipe := preload("res://tests/battle/test_damage_pipeline.gd")
const Loss := preload("res://tests/ui/test_loss_01.gd")



static func frame_report(t: TestCase, root: Window) -> void:
	t.begin("战报 · 看完展开、盖在各自的棋盘上，拖时间轴收起，键来回切；数和伤害统计一样")
	var game := Loss.fight(root, 90.0)
	var screen = game.overlay()
	var view: BattleView = screen.view()
	t.check(screen.report() == null, "没打完：没有战报")
	view.skip_to_end()
	var report: DuelReport = screen.report()
	t.check(report != null, "看完：建好了")
	report.open(false)
	t.check(report.visible and not screen.damage_meter().visible, "展开，伤害统计让位")
	for side in 2:
		var page := report.detail(side)
		t.check(page.get_global_rect().intersects(view.board_view(side).get_global_rect()), "明细盖在这一边的棋盘上")
		var sum := 0
		var rows := report.recap.rows(side, screen._names[side])
		for row in rows:
			sum += int(row["amount"])
		t.eq(sum, report.recap.meter(side, report.recap.duration).total, "各行加起来 = 合计")
		t.eq(page.find_child("Rows", true, false).get_child_count(), rows.size(), "一样东西一行")
	t.eq(report.recap.meter(0, report.recap.duration).total, view.meter.total, "和伤害统计同一本账")
	for to in DuelReport.TABS.size():     # 2027-01-02：伤害、恢复、效果三页，两边一起翻
		report.show_tab(to)
		for side in 2:
			for i in DuelReport.TABS.size():
				t.eq((report._pages[side][i] as Control).is_visible_in_tree(), i == to, "翻到第 %d 页" % to)
	report.show_tab(0)
	t.check(report.verdict_text() != "", "有一句评价：%s" % report.verdict_text())
	view.seek(1.0)
	report._process(0.0)
	t.check(not report.visible and screen.damage_meter().visible, "往回拖：收起来，伤害统计回来")
	screen.toggle_report()
	t.check(report.is_open and view.at_end(), "按键：跳到末尾再展开")
	screen.toggle_report()
	t.check(not report.is_open, "再按：看棋盘")
	Loss.done(game)


static func run_support(t: TestCase) -> void:
	t.begin("战报 · 恢复和效果：认得出是哪件道具给的，数和日志逐条加起来一样，满血溢出不算")
	var heal := ChangeResource.new()
	heal.amount = 20.0
	var give := ApplyStatus.new()
	give.buff = ContentLibrary.buffs()[&"bleed"]
	give.stacks = 2
	var slow := ShiftAxis.new()
	slow.target = CombatEffect.Target.OPPONENT
	slow.axis = StatAxes.ATTACK_SPEED
	slow.delta = -3
	var ctx := H._battle(H._spec(100.0, [H._compiled(7, "salve", {}, [Pipe._opener([heal, give, slow])])]), Pipe._defender())
	ctx.sides[0].resources.change(BattleStats.RES_HP, -StatMath.from_float(15.0), BattleEvent.REASON_COST)
	Pipe._run(ctx)
	var r := BattleResult.new()
	r.log = ctx.log
	r.buffs = ctx.seen_buffs
	var mine := SupportMeter.of(r, 0, {7: "药膏"})
	t.eq([StatMath.to_int(mine.healed), StatMath.to_int(mine.best)], [15, 15], "给 20、只缺 15：记 15")
	t.eq(mine.heal_rows().map(func(row: Dictionary) -> Array: return [row["name"], row["uid"], row["times"]]), [["药膏", 7, 1]], "是药膏回的")
	var gifts := mine.gift_rows(true)
	t.eq(gifts.map(func(row: Dictionary) -> Array: return [row["id"], row["stacks"], row["from"][0]["uid"]]), [["axis:attack_speed", -3, 7], ["bleed", 2, 7]], "减速 3 层、流血 2 层，都是药膏给的")
	t.eq(mine.gift_rows(false).size(), 0, "没给自己什么")
	var foe := SupportMeter.of(r, 1, {})
	t.eq([foe.healed, foe.gift_rows(true).size(), foe.gift_rows(false).size()], [0, 0, 0], "对手没回血、也没给效果")


static func frame_switches(t: TestCase, root: Window) -> void:
	t.begin("战报 · 放大和评价各有开关，存得住")
	var s := GameSettings.new()
	t.check(s.battle_report_grow and s.battle_verdict, "默认都开")
	s.battle_verdict = false
	var back := GameSettings.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	t.eq([back.battle_report_grow, back.battle_verdict], [true, false], "各存各的")
	var game := Loss.fight(root, 90.0)
	game.flow.settings.battle_report_grow = false
	game.flow.settings.battle_verdict = false
	var screen = game.overlay()
	screen.view().skip_to_end()
	t.check(not screen.report().is_open, "关了放大：停在棋盘")
	t.eq(screen.report().verdict_text(), "", "关了评价：没有那句话")
	screen.toggle_report()
	t.check(screen.report().is_open, "按键照样能看")
	Loss.done(game)


## 一场只有生命的假战斗：双方起止生命、谁赢、几秒
static func _fight(mine: Array, foe: Array, winner: int, secs: float) -> FightRecap:
	var r := BattleResult.new()
	r.winner = winner
	r.duration = StatMath.from_float(secs)
	r.initial = {"sides": [{"resources": {&"hp": [mine[0], mine[0]]}}, {"resources": {&"hp": [foe[0], foe[0]]}}]}
	for side in 2:
		var pool: Array = [mine, foe][side]
		if pool[1] != pool[0]:
			r.log.append(BattleEvent.make(BattleEvent.RESOURCE_CHANGED, r.duration, side, {"key": "hp", "current": StatMath.from_float(pool[1]), "max": StatMath.from_float(pool[0])}))
	return FightRecap.of(r)


static func run_verdict(t: TestCase) -> void:
	t.begin("战报 · 评价照数说")
	for row: Array in [
			[_fight([100.0, 100.0], [80.0, 0.0], 0, 9.0), "verdict.untouched"],
			[_fight([100.0, 8.0], [80.0, 0.0], 0, 9.0), "verdict.narrow"],
			[_fight([100.0, 60.0], [80.0, 0.0], 0, 4.0), "verdict.swift"],
			[_fight([100.0, 0.0], [100.0, 15.0], 1, 9.0), "verdict.close"],
			[_fight([100.0, 0.0], [100.0, 70.0], 1, 9.0), "verdict.outmatched"]]:
		t.eq(FightVerdict.of(row[0]), UiText.t(row[1]), row[1])
	t.eq(FightVerdict.of(_fight([100.0, 60.0], [80.0, 0.0], 0, 9.0)), "", "没什么可说：空着")
	t.eq(FightVerdict.of(_fight([100.0, 50.0], [80.0, 40.0], -1, 60.0)), "", "平局不夸也不贬")
