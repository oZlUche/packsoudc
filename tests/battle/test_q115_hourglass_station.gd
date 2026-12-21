extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const Pipeline := preload("res://tests/battle/test_damage_pipeline.gd")
const Signs := preload("res://ui/game/core_signs.gd")
const Intel := preload("res://ui/game/core_intel_preview.gd")
const U := StatMath.ONE


static func _battle(reverse: bool, cut: int = 3, block: int = 0) -> BattleContext:
	var spec := Pipeline._defender({"block": block})
	spec.pendulum_cut = cut
	spec.pendulum_reverse = reverse
	return H._battle(H._spec(100, []), spec)


static func _hit(ctx: BattleContext, at: int, raw: int = 8) -> DamagePacket:
	ctx.now = at
	var p := DamagePacket.create(DamageTypes.PHYSICAL, raw * U, ctx.sides[1], 0, 7, DamagePacket.Route.ATTACK)
	DamageResolver.resolve(ctx, p)
	return p


static func run(t: TestCase) -> void:
	t.begin("Q115 校时台开场反摆")
	t.eq(CombatantSpec.new().pendulum_reverse, false, "规格默认正摆")
	t.eq(EnemyKit._pendulum_reverse_of({}), false, "缺字段正摆")
	t.eq(EnemyKit._pendulum_reverse_of({"pendulum_reverse": true}), true, "布尔真值")
	t.eq(EnemyKit._pendulum_reverse_of({"pendulum_reverse": "true"}), false, "伪字段无效")
	t.eq(EnemyKit._pendulum_reverse_of({"pendulum_reverse": 1}), false, "非布尔无效")

	var started := _battle(true)
	t.eq(started.sides[1].pendulum_reverse, true, "运行时收到开场反摆")
	for pair in [[0, 6], [0, 0], [U, 0], [4 * U - 1, 0], [4 * U, -3], [4 * U + 1, -3], [8 * U - 1, -3], [8 * U, 6], [8 * U + 1, 0], [12 * U, -3], [16 * U, 6]]:
		var p := _hit(started, pair[0])
		t.eq(p.pendulum, pair[1] * U, "开场反摆逐击")

	var forward := _battle(false)
	for pair in [[0, -3], [U, -3], [4 * U, 6], [4 * U + 1, 0], [8 * U, -3], [8 * U + 1, -3]]:
		var p := _hit(forward, pair[0])
		t.eq(p.pendulum, pair[1] * U, "未校时保持正摆")

	var blocked := _battle(true, 3, 20)
	t.eq(_hit(blocked, 0).block, 14 * U, "格挡前加伤")
	t.eq(_hit(blocked, 0).pendulum, 0, "被挡也消费首击")
	t.eq(_hit(blocked, 8 * U).pendulum, 6 * U, "下一反摆窗口重置")

	var gated := _battle(true)
	gated.now = 0
	for kind in ["pure", "cancelled", "inverted", "self", "dot", "effect", "reaction", "unknown", "zero", "immune"]:
		var p := DamagePacket.create(DamageTypes.PHYSICAL, U, gated.sides[1], 0, 7, DamagePacket.Route.ATTACK)
		match kind:
			"self": p.source_side = 1
			"unknown": p.source_side = -1
			"zero": p.raw = 0
			"dot": p.route = DamagePacket.Route.DOT
			"effect": p.route = DamagePacket.Route.EFFECT
			"reaction": p.route = DamagePacket.Route.REACTION
			"immune": gated.sides[1].element_body = p.type
			_: p.set(kind, true)
		DamageResolver.resolve(gated, p)
		t.eq(p.pendulum, 0, "不合格不触发：" + kind)
		t.eq(gated.sides[1].pendulum_window, -1, "不合格不消费：" + kind)
		gated.sides[1].element_body = &""
	t.eq(_hit(gated, 0).pendulum, 6 * U, "真实伤害不占首击")
	t.eq(_hit(gated, 0).pendulum, 0, "同刻第二击不加")
	for cut in [0, 1, 5]:
		var invalid := _battle(true, cut)
		t.eq(_hit(invalid, 0).pendulum, 0, "无效减伤档位不生效")

	var hints := CombatantSpec.new()
	hints.pendulum_cut = 3
	var state := RunState.new()
	state.sign_enemy = "pendulum_foreman"
	t.check(String(Signs._fact(state, hints).get("zh", "")).contains("起始正摆"), "迹象默认正摆")
	t.check(Intel.pendulum_rule(hints).contains("先正摆"), "浮窗默认正摆")
	hints.pendulum_reverse = true
	t.check(String(Signs._fact(state, hints).get("zh", "")).contains("开场反摆"), "迹象同步反摆")
	t.check(Intel.pendulum_rule(hints).contains("开场反摆"), "浮窗同步反摆")
