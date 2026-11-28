## 411（作者 11-28，确认台 134–136）：五条类型乘区；出手方改类型挪到乘区之前；格挡只减物理攻击
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const Pipe := preload("res://tests/battle/test_damage_pipeline.gd")


## 1 秒时打一下 10 点物理；[param to] 非空时这件武器「造成伤害前改成 to」（晶石挂到武器上的那条）
static func _gun(to: StringName = &"") -> CombatantSpec:
	var cd := CooldownCadence.new()
	cd.seconds = 1.0
	var rules: Array = [H._rule(OnSchedule.new(), cd, [Pipe._hit(10.0)])]
	if to != &"":
		var trig := OnBeforeDamage.new()
		trig.direction = DamageTrigger.Direction.DEALT
		trig.own_only = true
		var conv := ConvertDamageType.new()
		conv.to = to
		rules.append(H._rule(trig, Always.new(), [conv]))
	return H._spec(100.0, [H._compiled(1, "gun", {}, rules)])


static func _hit_once(attacker: CombatantSpec, defender: CombatantSpec, axis: StringName = &"", stacks: int = 0) -> Array:
	var ctx := H._battle(attacker, defender)
	if axis != &"":
		ctx.sides[0].shift_axis(axis, stacks)
	Pipe._run(ctx)
	var type := &""
	for raw in ctx.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.side == 1:
			type = e.get_name(&"type")
	return [100 - Pipe._hp(ctx, 1), type]


static func run_type_axes(t: TestCase) -> void:
	t.begin("411 · 类型乘区：物理【锋锐】、冰霜【凛冽】、闪电【雷鸣】、毒素【烈毒】和火焰【炽烈】一样每层 3%，一下只吃自己类型那一条")
	for type in [DamageTypes.PHYSICAL, DamageTypes.FIRE, DamageTypes.ICE, DamageTypes.LIGHTNING]:
		var axis: StringName = StatAxes.TYPE_AXIS[type]
		t.check(StatAxes.has(axis), "%s 有乘区 %s" % [type, axis])
		t.eq(int(_hit_once(Pipe._attacker(10.0, type), Pipe._defender(), axis, 10)[0]), 13, "%s：10 层 ×1.3，10 打成 13" % type)
	t.eq(int(_hit_once(Pipe._attacker(10.0, DamageTypes.ICE), Pipe._defender(), StatAxes.FIRE_DAMAGE, 10)[0]), 10, "冰霜不吃【炽烈】")
	t.eq(int(_hit_once(Pipe._attacker(10.0), Pipe._defender(), StatAxes.ICE_DAMAGE, 10)[0]), 10, "物理不吃【凛冽】")
	t.eq(StatAxes.name_of(StatAxes.PHYSICAL_DAMAGE, 1), "锋锐", "物理正名")
	t.eq(StatAxes.name_of(StatAxes.PHYSICAL_DAMAGE, -1), "卷刃", "物理负名")
	t.eq(StatAxes.name_of(StatAxes.ICE_DAMAGE, -1), "回暖", "冰霜负名")
	t.eq(StatAxes.name_of(StatAxes.LIGHTNING_DAMAGE, 1), "雷鸣", "闪电正名")
	t.eq(StatAxes.name_of(StatAxes.POISON_DAMAGE, -1), "稀释", "毒素负名")
	t.check(not StatAxes.TYPE_AXIS.has(DamageTypes.BLEED), "流血是真实伤害，没有乘区")

	# 毒素：持续伤害无来源，按挨打者的对手的【烈毒】算
	var dot := BuffDef.new()
	dot.id = &"poison_411"
	dot.is_debuff = true
	var tick := CooldownCadence.new()
	tick.seconds = 1.0
	var self_tick := Pipe._hit(10.0, DamageTypes.POISON)
	self_tick.target = CombatEffect.Target.SELF
	dot.rules = [H._rule(OnSchedule.new(), tick, [self_tick])] as Array[AbilityRule]
	var give := ApplyStatus.new()
	give.target = ApplyStatus.Target.OPPONENT
	give.buff = dot
	var ctx := H._battle(H._spec(100.0, [H._compiled(1, "vial", {}, [Pipe._opener([give])])]), Pipe._defender())
	ctx.sides[0].shift_axis(StatAxes.POISON_DAMAGE, 10)
	Pipe._start(ctx)
	H._advance_to(ctx, 1.5)
	t.eq(Pipe._hp(ctx, 1), 87, "毒每跳 10，对手【烈毒】10 层：扣 13")


static func run_convert_before_axis(t: TestCase) -> void:
	t.begin("411 · 改类型挪到乘区之前：火晶石那条改成火，吃得到【炽烈】，不吃【锋锐】")
	var fire := _hit_once(_gun(DamageTypes.FIRE), Pipe._defender(), StatAxes.FIRE_DAMAGE, 10)
	t.eq(StringName(fire[1]), DamageTypes.FIRE, "打出去的是火")
	t.eq(int(fire[0]), 13, "【炽烈】10 层：10 打成 13（以前改类型在乘区之后，只打 10）")
	t.eq(int(_hit_once(_gun(DamageTypes.FIRE), Pipe._defender(), StatAxes.PHYSICAL_DAMAGE, 10)[0]), 10, "【锋锐】不加到改成火的那一下")
	t.eq(int(_hit_once(_gun(), Pipe._defender(), StatAxes.PHYSICAL_DAMAGE, 10)[0]), 13, "不改类型的照吃【锋锐】")


static func run_block_physical_only(t: TestCase) -> void:
	t.begin("411 · 格挡只减物理攻击：火 / 冰 / 闪电的攻击绕过格挡")
	t.eq(int(_hit_once(Pipe._attacker(10.0), Pipe._defender({"block": 3.0}))[0]), 7, "物理 10，格挡 3：扣 7")
	for type in [DamageTypes.FIRE, DamageTypes.ICE, DamageTypes.LIGHTNING]:
		t.eq(int(_hit_once(Pipe._attacker(10.0, type), Pipe._defender({"block": 3.0}))[0]), 10, "%s 攻击不吃格挡" % type)
	t.eq(int(_hit_once(_gun(DamageTypes.FIRE), Pipe._defender({"block": 3.0}))[0]), 10, "晶石改成火的也不吃格挡")


static func run_aegis(t: TestCase) -> void:
	t.begin("411 · 【庇护】：减攻击里的物理和火冰闪电；只取最高；和格挡取较高的一个；持续伤害不吃；护身符 = 庇护 3")
	t.eq(int(_hit_once(Pipe._attacker(10.0, DamageTypes.FIRE), Pipe._defender({"aegis": 3.0}))[0]), 7, "火 10，庇护 3：扣 7")
	t.eq(int(_hit_once(Pipe._attacker(10.0), Pipe._defender({"aegis": 3.0}))[0]), 7, "物理也减")
	t.eq(int(_hit_once(Pipe._attacker(10.0), Pipe._defender({"aegis": 3.0, "block": 5.0}))[0]), 5, "格挡 5 比庇护 3 高：按格挡")
	t.eq(int(_hit_once(Pipe._attacker(10.0), Pipe._defender({"aegis": 4.0, "block": 2.0}))[0]), 6, "庇护 4 比格挡 2 高：按庇护，不相加")
	t.eq(int(_hit_once(Pipe._attacker(10.0, DamageTypes.ICE), Pipe._defender({"aegis": 2.0, "block": 5.0}))[0]), 8, "冰的攻击：格挡不算，按庇护 2")
	var two := H._battle(Pipe._attacker(10.0), H._spec(100.0, [H._compiled(2, "a", {"aegis": 2.0}), H._compiled(3, "b", {"aegis": 3.0})]))
	Pipe._run(two)
	t.eq(Pipe._hp(two, 1), 93, "两件庇护 2 和 3：只算 3")
	var fx := GrantAegis.new()
	fx.amount = 3.0
	var cd := CooldownCadence.new()
	cd.seconds = 0.2
	var giver := H._spec(100.0, [H._compiled(2, "charm", {}, [H._rule(OnSchedule.new(), cd, [fx])])])
	var ctx := H._battle(Pipe._attacker(10.0), giver)
	Pipe._run(ctx)
	t.eq(ctx.sides[1].aegis_value(), StatMath.from_float(3.0), "效果给的庇护固定 3，触发几次都不叠")
	t.eq(Pipe._hp(ctx, 1), 93, "挨 10 扣 7")
	var db := ItemDatabase.new()
	db.load_dir()
	var charm := db.get_def(&"warding_charm")
	t.check(charm != null and float(charm.combat.base_stats.get("aegis", 0.0)) == 3.0, "护身符 = 庇护 3")
	t.check(charm != null and charm.combat.rules.is_empty(), "不再每秒叠层")
