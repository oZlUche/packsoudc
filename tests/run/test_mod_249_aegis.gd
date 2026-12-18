extends RefCounted
## MOD-249：多来源【庇护】刷新与实际减免。单包：护符（常驻 3）+ 效果刷新层（同源刷新、不同来源强弱互换、移除最高层、并列）、
## 圆盾格挡 5 与庇护相等 / 更高、不适用的类型与途径；每下按判定核实际扣减、不叠加。实战：小刀打带护符的一方，逐击庇护不超 3、来源不乱点。

const K := preload("res://core/run/mod_249/mod249_keys.gd")
const M := preload("res://core/run/mod_249/mod249_aegis.gd")
const ONE := 10000


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["buffs"]).items


static func _spec(db: ItemDatabase, ids: Array, hp: float) -> CombatantSpec:
	var g := GridInventory.new(Vector2i(8, 8), 9600)
	for id in ids:
		var inst := ItemInstance.create(db.get_def(id))
		var done := false
		for y in g.size.y:
			for x in g.size.x:
				if not done and g.can_place_item(inst, Vector2i(x, y), 0):
					done = g.place(inst, Vector2i(x, y), 0)
	return BattleCompiler.compile(g, CompileInput.of(CombatantBaseline.with_hp(hp)))


static func _setup(db: ItemDatabase, ids: Array) -> Array:
	var a := CombatantRuntime.from_spec(_spec(db, [&"knife"], 300.0), 0)
	var b := CombatantRuntime.from_spec(_spec(db, ids, 300.0), 1)
	return [b, BattleContext.create(a, b, RandomNumberGenerator.new())]


static func _grant(ctx: BattleContext, rt: CombatantRuntime, uid: int, amount: float) -> void:
	var fx := GrantAegis.new()
	fx.amount = amount
	fx.apply(RuleContext.create(ctx, rt, RuleRuntime.create(null, uid, null, rt.side)))


## 打一包，回这一下的 damage 事件载荷
static func _hit(ctx: BattleContext, rt: CombatantRuntime, type: StringName = DamageTypes.PHYSICAL, route: int = DamagePacket.Route.ATTACK) -> Dictionary:
	DamageResolver.deal(ctx, rt, 10 * ONE, type, 0, 99, route)
	for i in range(ctx.log.size() - 1, -1, -1):
		if ctx.log[i].name == BattleEvent.DAMAGE:
			return ctx.log[i].payload
	return {}


static func _src(j: Dictionary) -> Variant:
	return j["source"] if not (j["source"] is Dictionary) else [j["source"]["kind"], j["source"]["from_uid"], j["source"]["value"]]


static func run_layers(t: TestCase) -> void:
	t.begin("MOD-249 · 单包：常驻层、同源刷新、不同来源强弱互换、移除最高层、并列")
	var db := _db()
	var s := _setup(db, [&"warding_charm"])
	var rt := s[0] as CombatantRuntime
	var ctx := s[1] as BattleContext
	var charm := int(rt.aegis_layers[0]["uid"])
	var j := M.judge(rt, DamageTypes.PHYSICAL)
	t.eq([j["use"], j["aegis"], _src(j)], ["aegis", 3 * ONE, ["static", charm, 3 * ONE]], "只有护符：常驻 3，来源护符")
	var p := _hit(ctx, rt)
	t.eq([p["aegis"], p["block"], p["amount"]], [3 * ONE, 0, 7 * ONE], "实际：10 点减 3")
	_grant(ctx, rt, 7, 2.0)
	t.eq(_src(M.judge(rt, DamageTypes.PHYSICAL)), ["static", charm, 3 * ONE], "效果给 2：不如常驻 3，仍是护符")
	_grant(ctx, rt, 7, 6.0)
	t.eq(M.layers(rt).size(), 2, "同源再给 6：还是两层（刷新，不另加一层）")
	j = M.judge(rt, DamageTypes.PHYSICAL)
	t.eq([j["aegis"], _src(j)], [6 * ONE, ["refresh", 7, 6 * ONE]], "取最高：7 号刷新层 6")
	t.eq(_hit(ctx, rt)["aegis"], 6 * ONE, "实际减 6，不是 3 + 6")
	_grant(ctx, rt, 8, 4.0)
	_grant(ctx, rt, 7, 1.0)
	j = M.judge(rt, DamageTypes.PHYSICAL)
	t.eq(_src(j), ["refresh", 8, 4 * ONE], "强弱互换：7 号刷成 1，8 号 4 成最高")
	t.eq(_hit(ctx, rt)["aegis"], 4 * ONE, "实际减 4")
	rt.set_aegis_layer(&"fx_8", 0)
	t.eq([M.layers(rt).size(), _src(M.judge(rt, DamageTypes.PHYSICAL))], [2, ["static", charm, 3 * ONE]], "移除最高层：回到护符 3")
	t.eq(_hit(ctx, rt)["aegis"], 3 * ONE, "实际减 3")
	_grant(ctx, rt, 9, 3.0)
	j = M.judge(rt, DamageTypes.PHYSICAL)
	t.eq([j["aegis"], j["tied"], j["source"]], [3 * ONE, true, "tied"], "9 号也给 3：并列，不点名哪件")
	t.eq(_hit(ctx, rt)["aegis"], 3 * ONE, "实际仍减 3")


static func run_block_and_types(t: TestCase) -> void:
	t.begin("MOD-249 · 与格挡比高低、不适用的类型与途径；每下格挡与庇护只用一边")
	var db := _db()
	var s := _setup(db, [&"round_shield"])
	var rt := s[0] as CombatantRuntime
	var ctx := s[1] as BattleContext
	_grant(ctx, rt, 7, 5.0)
	var j := M.judge(rt, DamageTypes.PHYSICAL)
	t.eq([j["use"], j["block"], j["aegis"], j["block_uid"] == int(rt.block_layers[0]["uid"])], ["block", 5 * ONE, 5 * ONE, true], "庇护 5 = 格挡 5：算格挡（圆盾）")
	var p := _hit(ctx, rt)
	t.eq([p["block"], p["aegis"]], [5 * ONE, 0], "实际：格挡 5，庇护 0")
	_grant(ctx, rt, 7, 6.0)
	t.eq(M.judge(rt, DamageTypes.PHYSICAL)["use"], "aegis", "刷成 6：庇护更高")
	p = _hit(ctx, rt)
	t.eq([p["block"], p["aegis"]], [0, 6 * ONE], "实际：庇护 6，格挡 0，不相加")
	j = M.judge(rt, DamageTypes.FIRE)
	t.eq([j["use"], j["block"], j["aegis"]], ["aegis", 0, 6 * ONE], "火：格挡不管，庇护管")
	t.eq(_hit(ctx, rt, DamageTypes.FIRE)["aegis"], 6 * ONE, "实际火也减 6")
	j = M.judge(rt, &"poison")
	t.eq([j["applies"], j["use"]], [false, "none"], "毒：庇护不适用")
	t.eq(_hit(ctx, rt, &"poison")["aegis"], 0, "实际毒不减")
	j = M.judge(rt, DamageTypes.PHYSICAL, false)
	t.eq([j["applies"], j["use"]], [false, "none"], "效果途径的物理：都不管")
	t.eq([_hit(ctx, rt, DamageTypes.PHYSICAL, DamagePacket.Route.EFFECT)["aegis"], _hit(ctx, rt, DamageTypes.PHYSICAL, DamagePacket.Route.EFFECT)["block"]], [0, 0], "实际效果途径不减")
	var both := 0
	for e in ctx.log:
		if e.name == BattleEvent.DAMAGE and e.get_int(&"aegis") > 0 and e.get_int(&"block") > 0:
			both += 1
	t.eq(both, 0, "逐击：格挡与庇护从不同时扣")


static func run_battle(t: TestCase) -> void:
	t.begin("MOD-249 · 实战：小刀打带护符的一方，逐击庇护不超 3，只看日志不点名来源；开关只去查询")
	var db := _db()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2491
	var r := BattleSim.run(_spec(db, [&"knife", &"knife"], 300.0), _spec(db, [&"warding_charm", &"knife"], 300.0), rng)
	var raw := JSON.stringify(r.to_dict())
	var v := M.hits(r, 1)
	var att: Array = (v["rows"] as Array).filter(func(x: Dictionary) -> bool: return x["route"] == DamagePacket.Route.ATTACK and x["type"] == "physical")
	t.check(att.size() > 0, "1 方挨了 %d 下物理攻击" % att.size())
	t.check(att.all(func(x: Dictionary) -> bool: return int(x["aegis"]) > 0 and int(x["aegis"]) <= 3 * ONE and int(x["block"]) == 0), "每下都被庇护减、不超过 3、没有格挡")
	t.check((v["rows"] as Array).filter(func(x: Dictionary) -> bool: return x["route"] != DamagePacket.Route.ATTACK).all(func(x: Dictionary) -> bool: return int(x["aegis"]) == 0), "非攻击途径不减")
	t.check(att.all(func(x: Dictionary) -> bool: return x["source"] == "unknown"), "只看日志：来源一律未知，不乱点装备")
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: []}]:
		var x := M.hits(r, 1, cfg)
		res.append([x["on"], x["why"], x.has("rows")])
	t.eq(res, [[true, "default", true], [false, "set", false], [false, "bad_value", false]], "开有查询，关 / 坏值没有")
	t.eq(JSON.stringify(r.to_dict()), raw, "读后原战报不变")
	var rt := CombatantRuntime.from_spec(_spec(db, [&"warding_charm"], 300.0), 1)
	var before := rt.aegis_layers.duplicate(true)
	M.judge(rt, DamageTypes.PHYSICAL)
	M.judge(rt, DamageTypes.PHYSICAL, true, {K.KEY: false})
	t.eq(rt.aegis_layers, before, "查询不改层")
