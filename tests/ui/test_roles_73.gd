extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Fury := preload("res://tests/run/test_brutus_fury.gd")


static func frame_grit(t: TestCase, root: Window) -> void:
	t.begin("咬牙坚持实付与续玩")
	S.cleanup("roles73")
	var game: Variant = Setup._game(root, "roles73", false)
	preload("res://tests/ui/test_roles_71.gd")._play(t, game, &"brutus", true)
	game.free()
	S.cleanup("roles73")


static func run_order(t: TestCase) -> void:
	t.begin("燃命、破釜沉舟、咬牙坚持、余烬顺序")
	var spec := Fury._make_spec(300)
	spec.baseline.set_base(BattleStats.REGEN_STAMINA, 8 * StatMath.ONE)
	BrutusBattle.of(spec).grit = 2
	BrutusBattle.of(spec).burn = true
	BrutusBattle.of(spec).last = true
	BrutusBattle.of(spec).ember = 2
	var actor := Fury._make_actor(spec, 0, 1)
	var foe := Fury._make_actor(Fury._make_spec(300), 0, 0)
	var ctx := BattleContext.create(foe, actor, RandomNumberGenerator.new())
	DamageResolver.deal(ctx, actor, 400 * StatMath.ONE, DamageTypes.PHYSICAL, 0, 0, DamagePacket.Route.ATTACK, &"test")
	t.eq(actor.resources.maximum(BattleStats.RES_HP), 324 * StatMath.ONE, "上限324")
	t.eq(actor.resources.current(BattleStats.RES_HP), 120 * StatMath.ONE, "96后补24")
	t.eq(actor.stat(BattleStats.REGEN_STAMINA), StatMath.from_float(8.64), "回耐8.64")
	t.eq(actor.resources.current(BattleStats.RES_ARMOR), StatMath.from_float(32.4), "余烬按324")
	t.eq(BrutusBattle.of(actor).last_amp.bonus, StatMath.from_float(0.272), "破釜按96/300")
