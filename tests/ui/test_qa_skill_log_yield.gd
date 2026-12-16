## QA-Skill-Log（L1-12 A2）：让手战记里同名两件分得清 —— 实战按开战时的格位写「匕首（4, 0）」，旧记录没有格位写
## 「匕首（让出方）／匕首（接手方）」，异名照旧简写；不显示内部编号；开战后再挪背包不影响这一场的战记
extends RefCounted

const Flow := preload("res://tests/ui/test_p07_skill_yield_run_flow.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const NAMES := ["安德烈乌斯", "坑蝰"]


static func _ev(n: StringName, t: float, side: int, p: Dictionary = {}) -> BattleEvent:
	return BattleEvent.make(n, StatMath.from_float(t), side, p)


static func _yev(t: float, side: int, act: String, fields: Dictionary) -> BattleEvent:
	var p := {"effect": P07SkillYieldRunText.KEY, "act": act}
	p.merge(fields)
	return _ev(BattleEvent.EFFECT_RESOLVED, t, side, p)


static func _result(open: Dictionary, side: int = 0) -> BattleResult:
	var r := BattleResult.new()
	r.winner = -1
	r.duration = StatMath.from_float(5.0)
	var o := {"yielder": 11, "receiver": 12}
	o.merge(open, true)
	r.log = [
		_ev(BattleEvent.BATTLE_START, 0.0, -1),
		_yev(0.0, side, "open", o),
		_yev(0.6, side, "yield", {"yielder": 11, "receiver": 12, "have": 8 * StatMath.ONE, "ny": 5 * StatMath.ONE, "nr": 4 * StatMath.ONE, "next": StatMath.from_float(1.8)}),
		_yev(0.6, side, "found", {"receiver": 12, "paid": 4 * StatMath.ONE, "left": 4 * StatMath.ONE}),
		_ev(BattleEvent.BATTLE_END, 5.0, -1, {"winner": -1}),
	] as Array[BattleEvent]
	return r


static func _plain(r: BattleResult, items: Dictionary, side: int = 0) -> Array[String]:
	var names: Array = [{}, {}]
	names[side] = items
	var out: Array[String] = []
	for l in BattleNarrator.lines(r, NAMES, names):
		if String(l.get("kind", "")) != "report":
			out.append(BattleNarrator.plain(l))
	return out


static func run_same_name_cells(t: TestCase) -> void:
	t.begin("QA-Skill-Log L1-12：同名两件 —— 开 / 让出 / 接手三行都按开战时格位区分（中英）")
	UiText.lang = "zh"
	var same := {11: "匕首", 12: "匕首"}
	var p := _plain(_result({"y_at": [4, 0], "r_at": [5, 1]}), same)
	t.eq(p, [
		"0.0s  让手：匕首（4, 0） 让给 匕首（5, 1）。",
		"0.6s  匕首（4, 0）让出这一次（耐力 8，两件要 5 + 4），下次就绪 1.80 秒。",
		"0.6s  匕首（5, 1）接手出手，实付 4 耐力，剩 4。",
	] as Array[String], "中文：\n%s" % "\n".join(p))
	UiText.lang = "en"
	var e := _plain(_result({"y_at": [4, 0], "r_at": [5, 1]}), {11: "Knife", 12: "Knife"})
	t.eq(e, [
		"0.0s  Yield: Knife (4, 0) gives way to Knife (5, 1).",
		"0.6s  Knife (4, 0) gives way once (Stamina 8, the two need 5 + 4), ready again at 1.80 s.",
		"0.6s  Knife (5, 1) takes the turn, paying 4 Stamina, 4 left.",
	] as Array[String], "英文：\n%s" % "\n".join(e))
	UiText.lang = "zh"
	var foe := _plain(_result({"y_at": [4, 0], "r_at": [5, 1]}, 1), same, 1)
	t.check(foe.size() == 3 and foe[2].contains("匕首（5, 1）接手"), "对手那边一样写：%s" % "\n".join(foe))


static func run_old_record_roles(t: TestCase) -> void:
	t.begin("QA-Skill-Log L1-12：旧记录没有格位 → 让出方 / 接手方；不出内部编号；异名照旧简写")
	UiText.lang = "zh"
	var p := _plain(_result({}), {11: "匕首", 12: "匕首"})
	t.eq(p, [
		"0.0s  让手：匕首（让出方） 让给 匕首（接手方）。",
		"0.6s  匕首（让出方）让出这一次（耐力 8，两件要 5 + 4），下次就绪 1.80 秒。",
		"0.6s  匕首（接手方）接手出手，实付 4 耐力，剩 4。",
	] as Array[String], "旧记录：\n%s" % "\n".join(p))
	t.check(not "\n".join(p).contains("11") and not "\n".join(p).contains("12"), "不出 uid")
	UiText.lang = "en"
	var e := _plain(_result({}), {11: "Knife", 12: "Knife"})
	t.check(e.size() == 3 and e[0] == "0.0s  Yield: Knife (giving way) gives way to Knife (taking the turn)." and e[2].begins_with("0.6s  Knife (taking the turn) takes the turn"),
		"英文旧记录：\n%s" % "\n".join(e))
	UiText.lang = "zh"
	var diff := _plain(_result({"y_at": [4, 0], "r_at": [5, 1]}), {11: "短剑", 12: "匕首"})
	t.eq(diff[0], "0.0s  让手：短剑 让给 匕首。", "异名：照旧简写，不带格位")
	t.eq(diff[2], "0.6s  匕首接手出手，实付 4 耐力，剩 4。", "异名接手行")
	var bad := _plain(_result({"y_at": [4, 0], "r_at": [4, 0]}), {11: "匕首", 12: "匕首"})
	t.check(bad[0].contains("（让出方）") and bad[0].contains("（接手方）"), "两格一样（坏记录）退回角色：%s" % bad[0])


static func run_payload(t: TestCase) -> void:
	t.begin("QA-Skill-Log L1-12：让手账目规则 —— 实战带格位，演练（不带）不出格位键")
	var fx := P07SkillYieldEffect.of(P07SkillYieldEffect.rule_for(3, 4, [4, 0], [5, 1]))
	t.eq([fx.yielder_at, fx.receiver_at], [[4, 0], [5, 1]], "规则里留着开战时格位")
	var plain := P07SkillYieldEffect.of(P07SkillYieldEffect.rule_for(3, 4))
	t.eq([plain.yielder_at, plain.receiver_at], [[], []], "演练 / 旧调用：空")


## 正式路线（种子 38，A2 测试控制耐力 10）：真实开打一场，开 / 让出 / 接手三行都带「匕首（x, y）」，与开战时背包一致；
## 打完把两件挪走后重算战记，叫法不变（只读那一场的记录）
static func frame_live_cells(t: TestCase, root: Window) -> void:
	t.begin("QA-Skill-Log L1-12：实战同名两件按开战时格位写进战记；之后挪背包，回放不变")
	UiText.lang = "zh"
	var s := Flow._live(t, root, Flow.PREFIX + "_qa_log", Flow.CONTROL_STAMINA)
	if s.is_empty() or s["result"] == null:
		return
	var run: RunState = s["run"]
	var res: BattleResult = s["result"]
	var y := int(s["y"])
	var r := int(s["r"])
	var ya: Array = P07SkillYieldRun.piece(run, y)["at"]
	var ra: Array = P07SkillYieldRun.piece(run, r)["at"]
	var opened := {}
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and P07SkillYieldRunText.handles(e.payload) and String(e.payload.get("act", "")) == "open":
			opened = e.payload
	t.eq([opened.get("y_at"), opened.get("r_at")], [ya, ra], "开那一行带开战时格位")
	var items := {}
	for it in run.board.items():
		var inst := it as ItemInstance
		items[inst.uid] = Names.of_item(inst)
	t.eq(String(items.get(y, "")), String(items.get(r, "?")), "正式路线这一对同名（%s）" % String(items.get(y, "")))
	var yl := "%s（%d, %d）" % [items.get(y, ""), int(ya[0]), int(ya[1])]
	var rl := "%s（%d, %d）" % [items.get(r, ""), int(ra[0]), int(ra[1])]
	var want := ["让手：%s 让给 %s。" % [yl, rl], yl + "让出这一次", rl + "接手出手，实付 "]
	var before := _said(res, items)
	for w in want:
		t.check(before.any(func(x: String) -> bool: return x.contains(w)), "战记有「%s」：\n%s" % [w, "\n".join(before)])
	# 打完把让出方挪个位置（模拟之后整理背包）：重算这一场的战记，叫法不变
	var home: Vector2i = run.board.get_item(y).origin if run.board.get_item(y) != null else Vector2i(-1, -1)
	var inst_y := run.board.remove(y)
	var moved := false
	if inst_y != null:
		for yy in run.board.size.y:
			for xx in run.board.size.x:
				if not moved and Vector2i(xx, yy) != home and run.board.can_place_item(inst_y, Vector2i(xx, yy), inst_y.rotation):
					moved = run.board.place(inst_y, Vector2i(xx, yy), inst_y.rotation)
		if not moved:
			run.board.place(inst_y, home, inst_y.rotation)
	t.check(moved, "挪动了让出方（%s）" % str(P07SkillYieldRun.piece(run, y).get("at")))
	t.eq(_said(res, items), before, "回放只读那一场：挪动后重算一字不变")
	R._free(s["g"])


## 只讲这一场里让手自己写的几行（共用叙述器里技巧连击等别的行不在本单范围，在 main 的 #1692 修）
static func _said(res: BattleResult, items: Dictionary) -> Array[String]:
	var only := BattleResult.new()
	only.winner = res.winner
	only.duration = res.duration
	var evs: Array[BattleEvent] = []
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and P07SkillYieldRunText.handles(e.payload):
			evs.append(e)
	only.log = evs
	var out: Array[String] = []
	for l in BattleNarrator.lines(only, NAMES, [items, {}]):
		if String(l.get("kind", "")) != "report":
			out.append(BattleNarrator.plain(l))
	return out
