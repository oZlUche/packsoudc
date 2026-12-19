## MOD-368：战力估算的受益方与每秒折算。全用默认 PowerWeights（对面 12 伤害/秒、1 下/秒、heal 0.333、stamina 0.125、
## assumed_hp 100、horizon 30、crit_rate 0.05、stamina_regen 8），主人 20 伤害/秒、2 下/秒；每个期望值都在注释里手算。
extends RefCounted

const M := preload("res://core/run/mod_368/mod368_carrier_value.gd")
const EPS := 0.0001


static func _near(t: TestCase, got: float, want: float, msg: String) -> void:
	t.check(absf(got - want) < EPS, "%s：得 %.5f，手算 %.5f" % [msg, got, want])


static func _owner(dps: float = 20.0, hz: float = 2.0) -> PowerContext:
	return M.make(PowerWeights.new(), dps, hz, true)


static func run_views(t: TestCase) -> void:
	t.begin("MOD-368 · 两侧视角：主人 20/2，对面 12/1，换边后频率、每下大小对调")
	var o: Dictionary = M.view(_owner())
	_near(t, o.dps, 20.0, "主人 dps")
	_near(t, o.hz, 2.0, "主人每秒出手")
	_near(t, o.other_dps, 12.0, "对面 dps")
	_near(t, o.hit_size, 10.0, "主人每下 20/2")
	_near(t, o.incoming_hit, 12.0, "对面每下 12/1")
	_near(t, o.hits_taken, 1.0, "主人每秒挨 1 下（对面频率）")
	var f: Dictionary = M.flip(_owner())
	var other: Dictionary = f.other
	_near(t, other.dps, 12.0, "对手视角 dps = 对面 12")
	_near(t, other.hz, 1.0, "对手视角每秒出手 = hit_rate 1")
	_near(t, other.other_dps, 20.0, "对手视角的对面 = 主人 20")
	_near(t, other.hit_size, 12.0, "对手每下 12/1")
	_near(t, other.incoming_hit, 10.0, "对手挨的每下 = 主人 20/2")
	_near(t, other.hits_taken, 2.0, "对手每秒挨 2 下（主人频率）")
	var mine: Dictionary = f.owner
	_near(t, mine.hit_size, 10.0, "for_carrier(true) 与原视角一致")
	t.check(f.owner_is_owner and not f.other_is_owner, "true 留在主人，false 换到对手")
	t.eq(f.depth, 1, "换边加一层深度")


static func run_flip_fields(t: TestCase) -> void:
	t.begin("MOD-368 · 换边带过去与重置的字段")
	var c := _owner()
	c.stacks = 3.0
	c.incoming = false
	c.applied_rate = {&"burn": 0.5}
	c.buffs = {&"x": BuffDef.new()}
	var f: Dictionary = M.flip(c)
	for k in ["weights", "own_dps", "own_hz", "buffs"]:
		t.check(k in f.kept, "带过去：%s" % k)
	t.check("stacks→1" in f.reset or "stacks→1.0" in f.reset, "层数重置成 1：%s" % str(f.reset))
	t.check("incoming→true" in f.reset, "incoming 重置成真")
	t.check("applied_rate→{}" in f.reset, "applied_rate 清空")
	t.check("stats→空" in f.reset, "stats 换成新空表")


static func run_stats_owner(t: TestCase) -> void:
	t.begin("MOD-368 · 属性修饰逐项手算（主人视角）")
	var c := _owner()
	var add := StatModifier.Mode.ADD
	var mul := StatModifier.Mode.MULT
	var cases := [
		[BattleStats.DAMAGE, add, 3.0, 6.0, "伤害 +3 × 2 下/秒"],
		[BattleStats.DAMAGE, mul, 10.0, 2.0, "伤害 10% × 20"],
		[BattleStats.HASTE, mul, 10.0, 2.0, "急速 10% × 20"],
		[BattleStats.HASTE, add, 0.1, 2.0, "急速 0.1 × 20"],
		[BattleStats.COOLDOWN, mul, 10.0, -2.0, "冷却 +10% = −10% × 20"],
		[BattleStats.COOLDOWN, add, 0.5, -10.0, "冷却 +0.5 秒：20 × (1/(1+0.5×2) − 1)"],
		[BattleStats.BLOCK, add, 2.0, 2.0, "格挡 2 × 每秒挨 1 下"],
		[BattleStats.BLOCK, mul, 10.0, 0.0, "格挡百分比不计"],
		[BattleStats.MAX_HP, add, 30.0, 0.333, "生命 30 × 0.333 / 30"],
		[BattleStats.MAX_HP, mul, 10.0, 0.111, "生命 10% × 100 × 0.333 / 30"],
		[BattleStats.REGEN_HP, add, 2.0, 0.666, "回血 2 × 0.333"],
		[BattleStats.REGEN_HP, mul, 10.0, 0.0, "回血百分比不计"],
		[BattleStats.REGEN_STAMINA, add, 4.0, 0.5, "回耐 4 × 0.125"],
		[BattleStats.CRIT_CHANCE, add, 0.1, 2.0, "暴击率 0.1 × 20"],
		[BattleStats.CRIT_CHANCE, mul, 10.0, 200.0, "暴击率百分比被当成固定：10 × 20"],
		[BattleStats.CRIT_DAMAGE, add, 0.5, 0.5, "暴伤 0.5 × 0.05 × 20"],
		[BattleStats.STAMINA_COST, add, 2.0, -0.5, "耗耐 +2 × 2 下 × 0.125"],
		[BattleStats.STAMINA_COST, mul, 10.0, -0.1, "耗耐 +10% × 8 × 0.125"],
		[&"no_such_stat", add, 5.0, 0.0, "认不出的属性 0"],
	]
	for row in cases:
		var r: Dictionary = M.stat_row(c, row[0], row[1], row[2])
		_near(t, r.value, row[3], row[4])
	var sign_cd: Dictionary = M.stat_row(c, BattleStats.COOLDOWN, add, 0.5)
	t.eq(sign_cd.sign, -1, "冷却的负号来自上下文本值")
	var sign_sc: Dictionary = M.stat_row(c, BattleStats.STAMINA_COST, mul, 10.0)
	t.eq(sign_sc.sign, -1, "耗耐的负号来自上下文本值")
	var crit: Dictionary = M.stat_row(c, BattleStats.CRIT_CHANCE, mul, 10.0)
	t.check(not crit.mode_used, "暴击率不看模式")
	var unk: Dictionary = M.stat_row(c, &"no_such_stat", add, 5.0)
	t.check(not unk.known and unk.unit == M.U_NONE, "未知属性：不认、无单位")
	var dmg: Dictionary = M.stat_row(c, BattleStats.DAMAGE, add, 3.0)
	t.eq(dmg.unit, M.U_DPS, "伤害的单位")
	var hp: Dictionary = M.stat_row(c, BattleStats.MAX_HP, add, 30.0)
	t.eq(hp.unit, M.U_HEAL, "生命的单位")
	var st: Dictionary = M.stat_row(c, BattleStats.STAMINA_COST, add, 2.0)
	t.eq(st.unit, M.U_STAMINA, "耗耐的单位")


static func run_stats_other(t: TestCase) -> void:
	t.begin("MOD-368 · 对手视角：同一条修饰换成对面 12/1")
	var c: PowerContext = _owner().for_carrier(false)
	var add := StatModifier.Mode.ADD
	var r1: Dictionary = M.stat_row(c, BattleStats.DAMAGE, add, 3.0)
	_near(t, r1.value, 3.0, "伤害 +3 × 对手 1 下/秒")
	var r2: Dictionary = M.stat_row(c, BattleStats.BLOCK, add, 2.0)
	_near(t, r2.value, 4.0, "格挡 2 × 对手每秒挨 2 下")
	var r3: Dictionary = M.stat_row(c, BattleStats.DAMAGE, StatModifier.Mode.MULT, 10.0)
	_near(t, r3.value, 1.2, "伤害 10% × 12")
	var r4: Dictionary = M.stat_row(c, BattleStats.STAMINA_COST, add, 2.0)
	_near(t, r4.value, -0.25, "耗耐 +2 × 1 下 × 0.125")


static func run_axes(t: TestCase) -> void:
	t.begin("MOD-368 · 一层轴逐项手算，层数与正负由调用方乘")
	var c := _owner()
	var cases := [
		[StatAxes.ATTACK_SPEED, 0.6, "加速 3% × 20"],
		[StatAxes.DAMAGE_DEALT, 0.6, "强攻 3% × 20"],
		[StatAxes.DAMAGE_TAKEN, -0.6, "易伤 −5% × 对面 12"],
		[StatAxes.REGEN_HP, 0.333, "回春 1 × 0.333"],
		[StatAxes.REGEN_HP_PCT, 0.333, "再生 1% × 100 × 0.333"],
		[StatAxes.REGEN_STAMINA, 0.125, "耐力回复 1 × 0.125"],
		[StatAxes.CRIT_CHANCE, 0.2, "锐目 0.01 × 20"],
		[StatAxes.CRIT_DAMAGE, 0.05, "致命 0.05 × 0.05 × 20"],
		[StatAxes.STAMINA_COST, 0.03, "灵巧 (1 − 0.97) × 8 × 0.125"],
		[StatAxes.BLOCK, 1.0, "加固 1 × 每秒挨 1 下"],
		[StatAxes.MAX_HP, 0.0111, "生长 1 × 0.333 / 30"],
	]
	for row in cases:
		var r: Dictionary = M.axis_row(c, row[0])
		_near(t, r.one, row[1], row[2])
	for ax in [StatAxes.PHYSICAL_DAMAGE, StatAxes.FIRE_DAMAGE, StatAxes.ICE_DAMAGE, StatAxes.LIGHTNING_DAMAGE, StatAxes.POISON_DAMAGE, StatAxes.MAX_MANA]:
		var z: Dictionary = M.axis_row(c, ax)
		t.check(not z.valued and z.one == 0.0, "%s 现在估 0" % String(ax))
	var unk: Dictionary = M.axis_row(c, &"no_such_axis")
	t.check(unk.one == 0.0 and unk.step == 0.0, "未知轴：步长 0、估 0")
	var three: Dictionary = M.axis_row(c, StatAxes.ATTACK_SPEED, 3)
	_near(t, three.value, 1.8, "三层加速 = 3 × 0.6（线性乘，不按复利）")
	var taken_other: Dictionary = M.axis_row(c.for_carrier(false), StatAxes.DAMAGE_TAKEN)
	_near(t, taken_other.one, -1.0, "对手身上一层易伤：−5% × 主人 20")
	var block_other: Dictionary = M.axis_row(c.for_carrier(false), StatAxes.BLOCK)
	_near(t, block_other.one, 2.0, "对手身上一层加固 × 对手每秒挨 2 下")


static func run_caller_sign(t: TestCase) -> void:
	t.begin("MOD-368 · 调用方符号与上下文本值分开")
	var c := _owner()
	var self_haste: Dictionary = M.caller_axis(c, StatAxes.ATTACK_SPEED, 2, true)
	_near(t, self_haste.value, 1.2, "给自己 2 层加速：+2 × 0.6")
	var foe_haste: Dictionary = M.caller_axis(c, StatAxes.ATTACK_SPEED, 2, false)
	_near(t, foe_haste.one, 0.36, "对手身上一层加速：3% × 12")
	_near(t, foe_haste.value, -0.72, "给对手 2 层加速：调用方 −1 × 2 × 0.36")
	var foe_vuln: Dictionary = M.caller_axis(c, StatAxes.DAMAGE_TAKEN, 2, false)
	_near(t, foe_vuln.one, -1.0, "对手身上一层易伤本值为负（−5% × 20）")
	_near(t, foe_vuln.value, 2.0, "给对手 2 层易伤：两个负号相乘为正 = −1 × 2 × −1")
	var self_vuln: Dictionary = M.caller_axis(c, StatAxes.DAMAGE_TAKEN, 1, true)
	_near(t, self_vuln.value, -0.6, "自己挂 1 层易伤：+1 × −0.6")
	var neg_layers: Dictionary = M.caller_axis(c, StatAxes.ATTACK_SPEED, -2, true)
	_near(t, neg_layers.value, -1.2, "负层（减速）由调用方乘负层数")


static func run_reflect(t: TestCase) -> void:
	t.begin("MOD-368 · 反伤：每下按对面每下，每秒由挨打频率乘")
	var r1: Dictionary = M.reflect_row(_owner(), 50, 1.0)
	_near(t, r1.per_hit, 7.0, "主人反伤：12 × 50% + 1")
	_near(t, r1.per_sec, 7.0, "× 每秒挨 1 下")
	var r2: Dictionary = M.reflect_row(_owner().for_carrier(false), 50, 1.0)
	_near(t, r2.per_hit, 6.0, "对手反伤：主人每下 10 × 50% + 1")
	_near(t, r2.per_sec, 12.0, "× 对手每秒挨 2 下")
	var r3: Dictionary = M.reflect_row(_owner(30.0, 1.0), 50, 1.0)
	_near(t, r3.per_hit, 7.0, "主人攻速伤害变了，主人反伤不变（只看对面）")


static func run_zero_frequency(t: TestCase) -> void:
	t.begin("MOD-368 · 零频率：每下大小退回与 0.01 下限")
	var still: Dictionary = M.view(_owner(20.0, 0.0))
	t.check(still.fallback, "主人 0 下/秒 → 每下退回")
	_near(t, still.hit_size, 12.0, "退回到对面每下 12/1（不是主人自己的）")
	_near(t, still.hits_taken, 1.0, "主人挨打频率不受影响")
	var d0: Dictionary = M.stat_row(_owner(20.0, 0.0), BattleStats.DAMAGE, StatModifier.Mode.ADD, 3.0)
	_near(t, d0.value, 0.0, "不出手：固定加伤 × 0 = 0")
	var cd0: Dictionary = M.stat_row(_owner(20.0, 0.0), BattleStats.COOLDOWN, StatModifier.Mode.ADD, 0.5)
	_near(t, cd0.value, 0.0, "不出手：冷却 20 × (1/1 − 1) = 0")
	var flipped: Dictionary = M.view(_owner(5.0, 0.0).for_carrier(false))
	t.check(flipped.floored, "对手视角下对面（主人）0 下/秒 → 按 0.01 除")
	_near(t, flipped.incoming_hit, 500.0, "对手挨的每下 = 5 / 0.01")
	_near(t, flipped.hits_taken, 0.0, "对手每秒挨 0 下")
	var rf: Dictionary = M.reflect_row(_owner(5.0, 0.0).for_carrier(false), 50, 0.0)
	_near(t, rf.per_hit, 250.0, "对手反伤每下 500 × 50%")
	_near(t, rf.per_sec, 0.0, "但每秒 × 0 下 = 0")
	var zero_both: Dictionary = M.view(_owner(0.0, 0.0).for_carrier(false))
	t.check(not zero_both.floored, "主人 0 伤害 0 频率：无下限问题")
	_near(t, zero_both.incoming_hit, 0.0, "0 / 0.01 = 0")
