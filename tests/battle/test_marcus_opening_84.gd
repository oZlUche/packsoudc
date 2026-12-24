extends RefCounted

const Fixture := preload("res://tests/battle/test_effect_system.gd")


static func run_opening(t: TestCase) -> void:
	t.begin("齐步仅同步首动，按共边方位处理同刻冲突")
	var fast := Fixture._compiled(12, "fast", {}, [_timed(1.0)])
	var remote := Fixture._compiled(13, "remote", {}, [_timed(2.0)])
	var slow := Fixture._compiled(11, "slow", {}, [_timed(3.0)])
	var spec := Fixture._spec(100, [fast, remote, slow])
	var foe := Fixture._spec(100, [])
	var owner := CombatantRuntime.from_spec(spec, 0)
	var normal := BattleContext.create(owner, CombatantRuntime.from_spec(foe, 1), RandomNumberGenerator.new())
	t.eq(normal.schedule.pop()[ScheduleHeap.RULE].source_uid, 12, "无牌照原冷却")
	t.eq(normal.schedule.pop()[ScheduleHeap.RULE].source_uid, 13, "无牌时远端第二")
	MarcusBattle.of(spec).directions = {11: 0, 12: 1}
	owner = CombatantRuntime.from_spec(spec, 0)
	var battle := BattleContext.create(owner, CombatantRuntime.from_spec(foe, 1), RandomNumberGenerator.new())
	var first := battle.schedule.pop()
	var second := battle.schedule.pop()
	t.eq(first[ScheduleHeap.T], StatMath.from_float(1.0), "首动同步到一秒")
	t.eq(second[ScheduleHeap.T], first[ScheduleHeap.T], "两件同刻")
	var top: RuleRuntime = first[ScheduleHeap.RULE]
	t.eq(top.source_uid, 11, "上方慢件领先")
	t.eq(second[ScheduleHeap.RULE].source_uid, 12, "右方快件其次")
	t.check(top.order > int(second[ScheduleHeap.RULE].order), "后续登记次序保持")
	t.eq(battle.schedule.pop()[ScheduleHeap.RULE].source_uid, 13, "远端不加入齐步")
	var rule_context := RuleContext.create(battle, owner, top)
	top.rule.cadence.commit(rule_context, int(first[ScheduleHeap.T]))
	t.eq(top.rule.cadence.next_time(rule_context, 0), StatMath.from_float(4.0), "慢件之后仍等三秒")


static func _timed(seconds: float) -> AbilityRule:
	return Fixture._rule(OnSchedule.new(), Fixture._cooldown(seconds), [Fixture._damage(1.0)])
