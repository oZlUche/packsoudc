## 411（作者 11-28）：伤害包带「造成者」「途径」两个标签；直接伤害 = 途径是攻击；触发条件按两者筛
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const Pipe := preload("res://tests/battle/test_damage_pipeline.gd")


static func _damage_events(ctx: BattleContext, victim: int) -> Array:
	var out := []
	for raw in ctx.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.side == victim:
			out.append(e)
	return out


## 自己身上挂一层每秒掉 [param amount] 点 [param type] 的 buff（持续伤害），由对手开场施加
static func _dot_attacker(amount: float, type: StringName) -> CombatantSpec:
	var dot := BuffDef.new()
	dot.id = &"dot_411"
	dot.is_debuff = true
	var tick := CooldownCadence.new()
	tick.seconds = 1.0
	var self_tick := Pipe._hit(amount, type)
	self_tick.target = CombatEffect.Target.SELF
	dot.rules = [H._rule(OnSchedule.new(), tick, [self_tick])] as Array[AbilityRule]
	var give := ApplyStatus.new()
	give.target = ApplyStatus.Target.OPPONENT
	give.buff = dot
	return H._spec(100.0, [H._compiled(1, "vial", {}, [Pipe._opener([give])])])


static func run_labels(t: TestCase) -> void:
	t.begin("411 · 途径与造成者：武器 = 攻击（记出手方）；持续伤害 = 持续伤害（无来源）；反伤 = 效果；反应那一下 = 元素反应")
	var ctx := H._battle(Pipe._attacker(10.0), Pipe._defender())
	Pipe._run(ctx)
	var hits := _damage_events(ctx, 1)
	t.check(not hits.is_empty(), "武器打中了")
	var e0 := hits[0] as BattleEvent
	t.eq(DamagePacket.route_of_event(e0), DamagePacket.Route.ATTACK, "武器出手：途径 = 攻击")
	t.eq(e0.get_int(&"source_side", -1), 0, "造成者 = 出手方")
	t.check(e0.get_bool(&"direct"), "直接伤害 = 途径是攻击")

	var ctx2 := H._battle(_dot_attacker(5.0, DamageTypes.POISON), Pipe._defender({"block": 3.0}))
	Pipe._start(ctx2)
	H._advance_to(ctx2, 1.5)
	var ticks := _damage_events(ctx2, 1)
	t.check(not ticks.is_empty(), "毒跳了")
	var e1 := ticks[0] as BattleEvent
	t.eq(DamagePacket.route_of_event(e1), DamagePacket.Route.DOT, "状态每秒跳的：途径 = 持续伤害")
	t.eq(e1.get_int(&"source_side", 0), -1, "作者 130. B：持续伤害无来源")
	t.eq(Pipe._hp(ctx2, 1), 95, "不吃格挡")

	var thorns := ReflectDamage.new()
	thorns.percent = 50
	var ctx3 := H._battle(Pipe._attacker(20.0), H._spec(200.0, [H._compiled(2, "thorns", {}, [Pipe._before_rule(thorns)])]))
	Pipe._run(ctx3)
	var back := _damage_events(ctx3, 0)
	t.check(not back.is_empty() and DamagePacket.route_of_event(back[0] as BattleEvent) == DamagePacket.Route.EFFECT, "反伤：途径 = 效果")

	var ctx4 := H._battle(Pipe._attacker(10.0), Pipe._defender())
	Pipe._start(ctx4)
	ctx4.reacting = 1
	ctx4.reaction = &"test_reaction"
	var p := DamagePacket.create(DamageTypes.FIRE, StatMath.from_float(4.0), ctx4.sides[1], 0, 0)
	DamageResolver.resolve(ctx4, p)
	ctx4.reacting = 0
	t.eq(p.route, DamagePacket.Route.REACTION, "反应结算期间、没有来源道具的那一下：途径 = 元素反应")


## 受到伤害时，自己加一层标记
static func _listener(route: DamageTrigger.RouteFilter, source: DamageTrigger.SourceFilter = DamageTrigger.SourceFilter.ANY) -> AbilityRule:
	var trig := OnDamage.new()
	trig.direction = DamageTrigger.Direction.TAKEN
	trig.route_filter = route
	trig.source_filter = source
	var mark := BuffDef.new()
	mark.id = &"mark_411"
	var give := ApplyStatus.new()
	give.target = ApplyStatus.Target.SELF
	give.buff = mark
	return H._rule(trig, Always.new(), [give])


static func _marks(route: DamageTrigger.RouteFilter, source: DamageTrigger.SourceFilter = DamageTrigger.SourceFilter.ANY) -> int:
	var ctx := H._battle(_dot_attacker(2.0, DamageTypes.FIRE), H._spec(100.0, [H._compiled(2, "ear", {}, [_listener(route, source)])]))
	Pipe._start(ctx)
	H._advance_to(ctx, 2.5)
	return ctx.sides[1].stacks_of(&"mark_411")


static func run_trigger_filters(t: TestCase) -> void:
	t.begin("411 · 触发条件按途径 / 造成者筛：默认只认攻击；写了持续伤害才认灼伤跳的；造成者筛「敌人」不认无来源")
	t.eq(_marks(DamageTrigger.RouteFilter.DEFAULT), 0, "默认（没写类型）：灼伤每秒跳的不点亮「受到伤害时」")
	t.eq(_marks(DamageTrigger.RouteFilter.DOT), 2, "途径 = 持续伤害：两跳点亮两次")
	t.eq(_marks(DamageTrigger.RouteFilter.ANY), 2, "任何途径：也认")
	t.eq(_marks(DamageTrigger.RouteFilter.ATTACK), 0, "只认攻击：不认")
	t.eq(_marks(DamageTrigger.RouteFilter.DOT, DamageTrigger.SourceFilter.ENEMY), 0, "造成者 = 敌人：持续伤害无来源，不认")
	t.eq(_marks(DamageTrigger.RouteFilter.DOT, DamageTrigger.SourceFilter.NONE), 2, "造成者 = 无来源：认")
	var ctx := H._battle(Pipe._attacker(10.0), H._spec(100.0, [H._compiled(2, "ear", {}, [_listener(DamageTrigger.RouteFilter.DEFAULT, DamageTrigger.SourceFilter.ENEMY)])]))
	Pipe._run(ctx)
	t.eq(ctx.sides[1].stacks_of(&"mark_411"), 1, "敌人的武器打来：默认途径 + 造成者敌人，认")
	var trig := OnDamage.new()
	trig.route_filter = DamageTrigger.RouteFilter.DOT
	trig.source_filter = DamageTrigger.SourceFilter.ENEMY
	t.check(trig.describe().contains(UiText.t("trig.route_2")) and trig.describe().contains(UiText.t("trig.source_2")), "规则文字写出途径和造成者（%s）" % trig.describe())


static func run_blight_censer(t: TestCase) -> void:
	t.begin("411 · 腐蚀香炉（作者 11-28 A）：对手受到毒素伤害时，20% 让对手破绽 1 层 —— 中毒每秒跳的也认")
	var db := ItemDatabase.new()
	db.load_dir()
	var censer := db.get_def(&"blight_censer")
	t.not_null(censer, "有腐蚀香炉")
	if censer == null:
		return
	var rule := censer.combat.rules[0] as AbilityRule
	t.eq((rule.trigger as DamageTrigger).direction, DamageTrigger.Direction.FOE_TAKEN, "扳机：对手受到")
	t.check(rule.trigger.describe().begins_with("对手受到"), "规则文字：%s" % rule.trigger.describe())
	var dot := BuffDef.new()
	dot.id = &"poison_411c"
	dot.is_debuff = true
	var tick := CooldownCadence.new()
	tick.seconds = 0.5
	var self_tick := Pipe._hit(1.0, DamageTypes.POISON)
	self_tick.target = CombatEffect.Target.SELF
	dot.rules = [H._rule(OnSchedule.new(), tick, [self_tick])] as Array[AbilityRule]
	var give := ApplyStatus.new()
	give.target = ApplyStatus.Target.OPPONENT
	give.buff = dot
	var me := H._spec(100.0, [H._compiled(1, "vial", {}, [Pipe._opener([give])]), H._compiled(2, "blight_censer", {}, [rule])])
	var ctx := H._battle(me, H._spec(1000.0, []))
	Pipe._start(ctx)
	H._advance_to(ctx, 30.5)
	t.check(ctx.sides[1].axis_total(StatAxes.BLOCK) < 0, "六十跳毒之后对手挂上了破绽（%d 层）" % ctx.sides[1].axis_total(StatAxes.BLOCK))
	var quiet := H._battle(H._spec(100.0, [H._compiled(1, "vial", {}, [Pipe._opener([give])]), H._compiled(2, "blight_censer", {}, [rule])]), H._spec(1000.0, []))
	Pipe._start(quiet)
	t.eq(quiet.sides[0].axis_total(StatAxes.BLOCK), 0, "自己没挂破绽")
