## LIVE-MARCUS-01（docs/collaboration/推进/发布/2026-12-23-内容第五批.md#live-marcus-01）：协防转正后的验收对照。
## 元素、真实、持续伤害照旧不吃格挡，协防也不例外；双盾敌人只取最高；
## 马库斯两面圆盾打第一张图的普通敌人：胜率比只取最高时高，但没有一场是零损伤通关。
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const P := preload("res://tests/battle/test_damage_pipeline.gd")
const G := preload("res://tests/run/test_p07_marcus_guard_run.gd")
## 第一张图（standard_ruins）外围与废墟的普通敌人
const FOES := ["raider", "marksman", "butcher", "brute", "flame_wolf", "frost_toad", "shock_eel", "pit_viper", "ragpicker", "smuggler"]
const FIGHTS := 40
const PLAYER_HP := 195.0


static func _gun(e: DealDamage) -> CombatantSpec:
	var cd := CooldownCadence.new()
	cd.seconds = 1.0
	return H._spec(100.0, [H._compiled(1, "gun", {}, [H._rule(OnSchedule.new(), cd, [e])])])


static func _hp_after(attacker: CombatantSpec, on: bool) -> int:
	var ctx := H._battle(attacker, G._def([G._shield(2, 5.0), G._shield(3, 5.0)], on))
	P._run(ctx)
	return P._hp(ctx, 1)


static func run_types(t: TestCase) -> void:
	t.begin("LIVE-MARCUS-01 · 两面圆盾：物理 10 开协防掉 3；元素、真实伤害与中毒每秒掉血开关一样，都不吃格挡")
	t.eq([_hp_after(P._attacker(10.0), false), _hp_after(P._attacker(10.0), true)], [95, 97], "物理 10：原规则掉 5，协防掉 3")
	for type in [DamageTypes.FIRE, DamageTypes.ICE, DamageTypes.LIGHTNING]:
		t.eq([_hp_after(P._attacker(10.0, type), false), _hp_after(P._attacker(10.0, type), true)], [90, 90], "%s 10：都掉 10" % type)
	var pure := P._hit(10.0)
	pure.pure = true
	t.eq([_hp_after(_gun(pure), false), _hp_after(_gun(pure), true)], [90, 90], "真实 10：都掉 10")
	var burn := BuffDef.new()
	burn.id = &"poison_test"
	burn.is_debuff = true
	var tick := CooldownCadence.new()
	tick.seconds = 1.0
	var self_tick := P._hit(5.0, DamageTypes.POISON)
	self_tick.target = CombatEffect.Target.SELF
	var typed: Array[AbilityRule] = [H._rule(OnSchedule.new(), tick, [self_tick])]
	burn.rules = typed
	var poisoner := ApplyStatus.new()
	poisoner.target = ApplyStatus.Target.OPPONENT
	poisoner.buff = burn
	var vial := H._spec(100.0, [H._compiled(1, "vial", {}, [P._opener([poisoner])])])
	var got: Array = []
	for on in [false, true]:
		var ctx := H._battle(vial, G._def([G._shield(2, 5.0), G._shield(3, 5.0)], on))
		P._start(ctx)
		H._advance_to(ctx, 1.5)
		got.append(P._hp(ctx, 1))
	t.eq(got, [95, 95], "中毒每秒 5：都掉 5")


static func run_enemy(t: TestCase) -> void:
	t.begin("LIVE-MARCUS-01 · 双盾敌人：编译出来不挂协防，两面圆盾只取最高 5")
	var c := TestSupport.load_content("free_mode", [])
	var g := GridInventory.new(Vector2i(4, 3), 1, false)
	g.place(ItemInstance.create(c.items.get_def(&"round_shield")), Vector2i(0, 0), 0)
	g.place(ItemInstance.create(c.items.get_def(&"round_shield")), Vector2i(2, 0), 0)
	var spec := BattleCompiler.compile_board(g)
	var rt := CombatantRuntime.from_spec(spec, 1)
	t.eq([rt.block_rule.is_valid(), rt.stat_int(BattleStats.BLOCK)], [false, 5], "敌方单位：原规则 5")


static func _marcus(c: TestSupport.Content, on: bool, shields := 2) -> CombatantSpec:
	var g := GridInventory.new(Vector2i(7, 3), 1, false)
	g.place(ItemInstance.create(c.items.get_def(&"shortsword")), Vector2i(0, 0), 0)
	for i in shields:
		g.place(ItemInstance.create(c.items.get_def(&"round_shield")), Vector2i(1 + 2 * i, 0), 0)
	var spec := BattleCompiler.compile_board(g)
	spec.max_hp = StatMath.from_float(PLAYER_HP)
	if on:
		spec.block_rule = P07MarcusGuardRun.rule_for(P07MarcusGuardRun.shields_of(spec))
	return spec


static func run_round_shields(t: TestCase) -> void:
	t.begin("LIVE-MARCUS-01 · 真实圆盾：马库斯一面挡 5、两面 7、三面 9；关掉协防（别的角色）一律 5")
	var c := TestSupport.load_content("free_mode", [])
	var on: Array = []
	var off: Array = []
	for n in [1, 2, 3]:
		on.append(CombatantRuntime.from_spec(_marcus(c, true, n), 0).stat_int(BattleStats.BLOCK))
		off.append(CombatantRuntime.from_spec(_marcus(c, false, n), 0).stat_int(BattleStats.BLOCK))
	t.eq(on, [5, 7, 9], "马库斯 5 / 7 / 9")
	t.eq(off, [5, 5, 5], "只取最高 5 / 5 / 5")


static func _foe(c: TestSupport.Content, id: String, seed_: int) -> CombatantSpec:
	var def := c.enemies.enemy(StringName(id))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var content: Dictionary = EnemyPlacer.build_content(def, c.pool, c.items, def.strength, rng)["content"]
	return EnemyKit.spec_of(content, c.enemies, c.pool, c.items)


## 这一场玩家一共实际掉了多少血（受击事件里扣下的点数；回血不抵）
static func _taken(r: BattleResult) -> int:
	var sum := 0
	for e in r.log:
		var ev := e as BattleEvent
		if ev.name == BattleEvent.DAMAGE and ev.side == 0:
			sum += maxi(0, int(ev.payload.get("amount", 0)))
	return sum


## 每名敌人 [胜场, 零损伤胜场]
static func _score(c: TestSupport.Content, on: bool) -> Dictionary:
	var out := {}
	for id in FOES:
		var wins := 0
		var clean := 0
		for i in FIGHTS:
			var rng := RandomNumberGenerator.new()
			rng.seed = 5000 + i
			var ctx := BattleContext.create(CombatantRuntime.from_spec(_marcus(c, on), 0),
				CombatantRuntime.from_spec(_foe(c, id, 300 + i), 1), rng)
			ctx.overtime = OvertimeRules.or_default(null)
			var r := BattleSim.run_context(ctx)
			if r.winner == 0:
				wins += 1
				if _taken(r) <= 0:
					clean += 1
		out[id] = [wins, clean]
	return out


static func _sum(scores: Dictionary, k: int) -> int:
	var n := 0
	for id in scores:
		n += int(scores[id][k])
	return n


static func run_balance(t: TestCase) -> void:
	t.begin("LIVE-MARCUS-01 · 马库斯短剑加两面圆盾打第一张图十名普通敌人各 %d 场：协防胜场更多；没有哪名敌人被打成每场零损伤" % FIGHTS)
	var c := TestSupport.load_content("free_mode", [])
	var off := _score(c, false)
	var on := _score(c, true)
	print("LIVE-MARCUS-01 balance [wins, zero-damage wins] off %s" % off)
	print("LIVE-MARCUS-01 balance [wins, zero-damage wins] on  %s" % on)
	t.check(_sum(on, 0) > _sum(off, 0), "总胜场 %d → %d（共 %d 场）" % [_sum(off, 0), _sum(on, 0), FOES.size() * FIGHTS])
	for id in FOES:
		t.check(int(on[id][1]) < FIGHTS, "%s：零损伤 %d / %d，不是每场都零损伤" % [id, on[id][1], FIGHTS])
	t.check(_sum(on, 1) * 4 < FOES.size() * FIGHTS, "零损伤胜场合计 %d，不到四分之一" % _sum(on, 1))
