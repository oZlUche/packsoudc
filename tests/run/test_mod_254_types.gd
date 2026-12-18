extends RefCounted
## MOD-254：攻击改型与元素加成顺序。小刀原版与挂上火晶石改型规则的小刀副本（规则取自火晶石喂给法杖的那条，原数据不动）；
## 单包对照同类 / 非同类加成、真实伤害、持续伤害、构造的守方改型；实战核每包原类型、攻方改型、乘区次数、通知类型；
## 没有内部日志标未知；内部日志开关与明细开关都不改出手次序。

const K := preload("res://core/run/mod_254/mod254_keys.gd")
const M := preload("res://core/run/mod_254/mod254_types.gd")
const ONE := 10000


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["buffs"]).items


static func _crystal_rule(db: ItemDatabase) -> AbilityRule:
	for r in db.get_def(&"fire_crystal").adjacency.feed_rules:     # 晶石喂给邻接法杖的那条改型规则
		if (r as AbilityRule).trigger is OnBeforeDamage:
			return r
	return null


## [param base] 的内存副本，规则末尾加 [param extra]
static func _with_rule(db: ItemDatabase, base: StringName, extra: AbilityRule) -> ItemDef:
	var src := db.get_def(base)
	var d := src.duplicate() as ItemDef
	var c := src.combat.duplicate() as CombatProfile
	var rules: Array[AbilityRule] = []
	rules.assign(src.combat.rules)
	rules.append(extra)
	c.rules = rules
	d.combat = c
	return d


static func _defender_rule(to: StringName) -> AbilityRule:
	var trig := OnBeforeDamage.new()
	trig.direction = DamageTrigger.Direction.TAKEN
	var fx := ConvertDamageType.new()
	fx.to = to
	var r := AbilityRule.new()
	r.trigger = trig
	r.cadence = Always.new()
	r.effects = [fx] as Array[CombatEffect]
	return r


static func _spec(defs: Array, hp: float) -> CombatantSpec:
	var g := GridInventory.new(Vector2i(8, 8), 9600)
	for d in defs:
		var inst := ItemInstance.create(d)
		var done := false
		for y in g.size.y:
			for x in g.size.x:
				if not done and g.can_place_item(inst, Vector2i(x, y), 0):
					done = g.place(inst, Vector2i(x, y), 0)
	return BattleCompiler.compile(g, CompileInput.of(CombatantBaseline.with_hp(hp)))


## [ctx, 攻方, 守方, 攻方第一件的 uid]
static func _ctx(a_defs: Array, b_defs: Array) -> Array:
	var a := CombatantRuntime.from_spec(_spec(a_defs, 300.0), 0)
	var b := CombatantRuntime.from_spec(_spec(b_defs, 300.0), 1)
	var ctx := BattleContext.create(a, b, RandomNumberGenerator.new())
	ctx.trace = BattleTrace.new()
	return [ctx, a, b, int(a.item_base.keys()[0]) if not a.item_base.is_empty() else 0]


static func _one(s: Array, type: StringName = DamageTypes.PHYSICAL, route: int = DamagePacket.Route.ATTACK, pure: bool = false) -> Dictionary:
	var ctx := s[0] as BattleContext
	var p := DamagePacket.create(type, 10 * ONE, s[2], 0, int(s[3]), route)
	p.pure = pure
	DamageResolver.resolve(ctx, p)
	var r := BattleResult.new()
	r.log = ctx.log.duplicate()
	var rows: Array = M.read(r, ctx.trace)["rows"]
	return rows.back()


static func _pick(row: Dictionary) -> Array:
	return [row["orig"], row["attacker_type"], row["notify"], row["boost_axis"], row["boosts"], row["why"]]


static func run_single(t: TestCase) -> void:
	t.begin("MOD-254 · 单包：同类 / 非同类加成、攻方改型、真实伤害、持续伤害、守方改型")
	var db := _db()
	var knife := db.get_def(&"knife")
	var conv := _with_rule(db, &"knife", _crystal_rule(db))
	t.check(_crystal_rule(db) != null, "火晶石有攻方改型规则")
	var s := _ctx([knife], [])
	(s[1] as CombatantRuntime).shift_axis(StatAxes.PHYSICAL_DAMAGE, 4, true)
	var row := _one(s)
	t.eq(_pick(row), ["physical", "physical", "physical", "physical_damage", 1, ""], "普通攻击 + 物理加成：乘一次")
	t.eq([row["passes"], row["raw"] > row["raw_in"], row["amount"]], [2, true, row["raw"]], "两遍受伤前（改型遍 + 常规遍），原值被放大，实际扣血 = 放大后")
	s = _ctx([knife], [])
	(s[1] as CombatantRuntime).shift_axis(StatAxes.FIRE_DAMAGE, 4, true)
	t.eq(_pick(_one(s)), ["physical", "physical", "physical", "physical_damage", 0, ""], "普通攻击 + 火加成：不同类，不乘")
	s = _ctx([conv], [])
	(s[1] as CombatantRuntime).shift_axis(StatAxes.FIRE_DAMAGE, 4, true)
	row = _one(s)
	t.eq(_pick(row), ["physical", "fire", "fire", "fire_damage", 1, ""], "晶石改型 + 火加成：先改成火再乘火")
	t.eq(row["converted_by_attacker"], true, "攻方改型")
	s = _ctx([conv], [])
	(s[1] as CombatantRuntime).shift_axis(StatAxes.PHYSICAL_DAMAGE, 4, true)
	t.eq(_pick(_one(s)), ["physical", "fire", "fire", "fire_damage", 0, ""], "晶石改型 + 物理加成：改型后物理加成不算")
	s = _ctx([conv], [])
	(s[1] as CombatantRuntime).shift_axis(StatAxes.PHYSICAL_DAMAGE, 4, true)
	row = _one(s, DamageTypes.PHYSICAL, DamagePacket.Route.ATTACK, true)
	t.eq([row["passes"], row["orig"], row["notify"], row["boosts"]], [1, "physical", "physical", 0], "真实伤害：不跑改型遍、不改型、不乘")
	s = _ctx([knife], [])
	(s[1] as CombatantRuntime).shift_axis(StatAxes.FIRE_DAMAGE, 4, true)
	row = _one(s, DamageTypes.FIRE, DamagePacket.Route.DOT)
	t.eq([row["passes"], row["notify"], row["boosts"], row["source"]], [1, "fire", 1, -1], "持续伤害：无来源、只一遍，按挨打者的对手乘火")
	var guard := _with_rule(db, &"warding_charm", _defender_rule(DamageTypes.ICE))
	s = _ctx([knife], [guard])
	(s[1] as CombatantRuntime).shift_axis(StatAxes.PHYSICAL_DAMAGE, 4, true)
	row = _one(s)
	t.eq([row["orig"], row["attacker_type"], row["notify"], row["boosts"], row["converted_after"]], ["physical", "physical", "ice", 1, true], "构造的守方改型：按物理乘过之后才改成冰，通知冰")


static func run_battle(t: TestCase) -> void:
	t.begin("MOD-254 · 实战：普通小刀与晶石改型小刀对木桩，逐包对上内部日志；没有内部日志标未知；开关不改出手次序")
	var db := _db()
	var conv := _with_rule(db, &"knife", _crystal_rule(db))
	var out: Array = []
	for a in [[db.get_def(&"knife")], [conv]]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 2541
		var trace := BattleTrace.new()
		var r := BattleSim.run(_spec(a, 300.0), _spec([], 400.0), rng, 30.0, null, trace)
		out.append([r, M.read(r, trace)])
	var plain: Array = (out[0][1]["rows"] as Array).filter(func(x: Dictionary) -> bool: return x["victim"] == 1)
	var fire: Array = (out[1][1]["rows"] as Array).filter(func(x: Dictionary) -> bool: return x["victim"] == 1)
	t.check(plain.size() > 3 and fire.size() > 3, "两场都打了好几下（%d / %d）" % [plain.size(), fire.size()])
	t.check((out[0][1]["rows"] as Array).all(func(x: Dictionary) -> bool: return x["why"] == "") and (out[1][1]["rows"] as Array).all(func(x: Dictionary) -> bool: return x["why"] == ""), "每包都对上内部日志")
	t.check(plain.all(func(x: Dictionary) -> bool: return x["notify"] == "physical" and x["converted_by_attacker"] == false and x["boosts"] == 0), "普通小刀：物理、没改型、没乘区")
	t.check(fire.all(func(x: Dictionary) -> bool: return x["orig"] == "physical" and x["attacker_type"] == "fire" and x["notify"] == "fire" and x["boosts"] == 0), "改型小刀：物理改火、通知火、没有火加成就不乘")
	var none := M.read(out[1][0])
	t.check((none["rows"] as Array).all(func(x: Dictionary) -> bool: return x["orig"] == "unknown" and x["boosts"] == "unknown" and x["why"] == "no_trace"), "没有内部日志：中间态标未知，只剩通知类型")
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 2541
	var bare := BattleSim.run(_spec([conv], 300.0), _spec([], 400.0), rng2, 30.0)
	var seq := func(r: BattleResult) -> Array: return r.log.map(func(e: BattleEvent) -> Array: return [e.name, e.side, e.time])
	t.eq(seq.call(bare), seq.call(out[1][0]), "开不开内部日志：事件次序一样")
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: "x"}]:
		var x := M.read(out[1][0], null, cfg)
		res.append([x["on"], x["why"], x.has("rows")])
	t.eq(res, [[true, "default", true], [false, "set", false], [false, "bad_value", false]], "开有明细，关 / 坏值没有")
	var raw := JSON.stringify(out[1][0].to_dict())
	M.read(out[1][0])
	t.eq(JSON.stringify(out[1][0].to_dict()), raw, "读后原战报不变")
