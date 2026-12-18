## MOD-240：格挡、护甲和穿透的逐击实收（真伤害管线：可控单包 + 真实整场；同敌同种子换盾 / 换甲对照）。
extends RefCounted

const Q := preload("res://core/run/mod_240/mod240_hit_ledger.gd")
const P := preload("res://tests/battle/test_damage_pipeline.gd")
const H := preload("res://tests/battle/test_effect_system.gd")


static func fp(v: float) -> int:
	return StatMath.from_float(v)


static func res(ctx: BattleContext, side: int) -> Array:
	var r := ctx.sides[side].resources
	return [r.current(BattleStats.RES_HP), r.current(BattleStats.RES_ARMOR) if r.has(BattleStats.RES_ARMOR) else 0]


## 打一包：返回 [账上这一行, 结算前 [血, 甲], 结算后 [血, 甲], resolve 的返回值]
static func shot(ctx: BattleContext, l: Mod240HitLedger, p: DamagePacket) -> Array:
	var before := res(ctx, 1)
	var got := DamageResolver.resolve(ctx, p)
	var after := res(ctx, 1)
	return [l.hits.back() if not l.hits.is_empty() else {}, before, after, got]


static func pk(ctx: BattleContext, raw: float, type: StringName = DamageTypes.PHYSICAL, pierce: bool = false) -> DamagePacket:
	return DamagePacket.create(type, fp(raw), ctx.sides[1], 0, 1, DamagePacket.Route.ATTACK, pierce)


static func run_single(t: TestCase) -> void:
	t.begin("MOD-240 · 可控单包：全挡、部分吸收、护甲耗尽、穿透绕甲、真实伤害、反转治疗、过量；账上每一项 = 结算前后真读的资源")
	var ctx := H._battle(P._attacker(1.0), P._defender({"max_armor": 30.0, "block": 5.0}))
	P._start(ctx)
	var l := Q.attach(ctx)
	t.check(l != null and ctx.trace == l, "挂上")
	var a := shot(ctx, l, pk(ctx, 4.0))
	t.eq([a[0]["block"], a[0]["final"], a[0]["absorbed"], a[0]["hp_lost"]], [fp(4.0), 0, 0, 0], "全挡：格挡 4（只挡到伤害为止），没吸、没掉血")
	var b := shot(ctx, l, pk(ctx, 20.0))
	t.eq([b[0]["block"], b[0]["final"], b[0]["absorbed"]], [fp(5.0), fp(15.0), fp(15.0)], "部分吸收：挡 5，最终 15，护甲吃 15")
	t.eq([b[0]["armor_before"], b[0]["armor_after"]], [b[1][1], b[2][1]], "护甲吸前吸后 = 真读的")
	t.eq([b[0]["hp_before"], b[0]["hp_after"], b[0]["hp_lost"]], [b[1][0], b[2][0], 0], "血没动")
	var c := shot(ctx, l, pk(ctx, 50.0))
	t.eq([c[0]["absorbed"], c[0]["armor_after"]], [fp(15.0), 0], "护甲耗尽：只剩 15 吸 15，见底")
	t.eq([c[0]["final"], c[0]["to_hp"], c[0]["hp_lost"]], [fp(45.0), fp(30.0), c[1][0] - c[2][0]], "最终 45、落血 30 = 真掉的血")
	ctx.sides[1].resources.change(BattleStats.RES_ARMOR, fp(10.0), &"test")
	var d := shot(ctx, l, pk(ctx, 12.0, DamageTypes.PHYSICAL, true))
	t.eq([d[0]["penetration"], d[0]["absorbed"], d[0]["armor_before"], d[0]["armor_after"]], [true, 0, fp(10.0), fp(10.0)], "穿透：护甲不动")
	t.eq([d[0]["block"], d[0]["hp_lost"]], [fp(5.0), fp(7.0)], "穿透：格挡照挡 5，7 见血")
	var e := pk(ctx, 9.0)
	e.pure = true
	var ee := shot(ctx, l, e)
	t.eq([ee[0]["block"], ee[0]["absorbed"], ee[0]["hp_lost"]], [0, 0, fp(9.0)], "真实伤害：不挡、不吸，原值见血")
	var f := pk(ctx, 6.0, DamageTypes.POISON)
	f.inverted = true
	f.route = DamagePacket.Route.EFFECT
	var ff := shot(ctx, l, f)
	t.eq([ff[0]["final"] < 0, ff[0]["healed"], ff[0]["hp_lost"]], [true, ff[2][0] - ff[1][0], 0], "反转治疗：记治疗量，不记扣血")
	t.check(int(ff[0]["healed"]) > 0, "确实回了血")
	ctx.sides[1].resources.change(BattleStats.RES_ARMOR, -ctx.sides[1].resources.current(BattleStats.RES_ARMOR), &"test")
	var g := shot(ctx, l, pk(ctx, 500.0))
	t.eq([g[0]["hp_after"], g[0]["hp_lost"]], [0, g[1][0]], "过量：血打到 0，实际只扣剩下的")
	t.eq(g[0]["overkill"], int(g[0]["to_hp"]) - int(g[1][0]), "过量 = 要落的 − 实际扣的")
	t.eq(l.hits.size(), 7, "七包七行")
	var seqs := l.hits.map(func(h): return int(h["event"]))
	l.join(ctx.log)
	t.check(l.hits.all(func(h): return bool(h["joined"])), "每行都对上原事件号")
	t.check(l.hits.all(func(h): return int(h["event_amount"]) == maxi(0, int(h["hp_lost"])) or int(h["healed"]) > 0), "原事件的扣血 = 账上实际扣血")
	t.eq(seqs, seqs.duplicate(), "事件号按结算顺序")
	l.detach()
	t.eq(ctx.trace, null, "摘下：日志口还原")


## 一包：破甲 [param bonus]%，护甲 [param armor]、生命 [param hp] 起；返回 [账上这一行, 前, 后, 不挂账同包的 [返回值, 后]]
static func bonus_shot(bonus: int, armor: float, hp: float, pierce: bool = false) -> Array:
	var out: Array = []
	for hang in [true, false]:
		var ctx := H._battle(P._attacker(1.0), P._defender({"max_armor": 30.0}))
		P._start(ctx)
		var r := ctx.sides[1].resources
		r.change(BattleStats.RES_ARMOR, fp(armor) - r.current(BattleStats.RES_ARMOR), &"test")
		r.change(BattleStats.RES_HP, fp(hp) - r.current(BattleStats.RES_HP), &"test")
		var l := Q.attach(ctx) if hang else null
		var p := pk(ctx, 10.0, DamageTypes.PHYSICAL, pierce)
		p.armor_bonus = bonus
		if hang:
			out = shot(ctx, l, p)
		else:
			var got := DamageResolver.resolve(ctx, p)
			out.append([got, res(ctx, 1)])
	return out


static func run_armor_bonus(t: TestCase) -> void:
	t.begin("MOD-240 · 破甲（QA handoff-261）：耗甲与抵消分两列，应落血按原管线折回；实扣不变；不破甲、足甲、零甲、穿透对照")
	var rows := [
		# [名, 破甲, 甲, 血, 穿透, 耗甲, 抵消, 应落血, 实扣, 过量]
		["破甲 50% 甲 6 血 20", 50, 6.0, 20.0, false, 6.0, 4.0, 6.0, 6.0, 0.0],
		["破甲 50% 甲 6 血 5", 50, 6.0, 5.0, false, 6.0, 4.0, 6.0, 5.0, 1.0],
		["不破甲 甲 6 血 20", 0, 6.0, 20.0, false, 6.0, 6.0, 4.0, 4.0, 0.0],
		["不破甲 甲 6 血 3", 0, 6.0, 3.0, false, 6.0, 6.0, 4.0, 3.0, 1.0],
		["破甲 50% 足甲 30 血 20", 50, 30.0, 20.0, false, 15.0, 10.0, 0.0, 0.0, 0.0],
		["破甲 50% 零甲 血 20", 50, 0.0, 20.0, false, 0.0, 0.0, 10.0, 10.0, 0.0],
		["破甲 50% 穿透 甲 6 血 20", 50, 6.0, 20.0, true, 0.0, 0.0, 10.0, 10.0, 0.0],
	]
	for row in rows:
		var o := bonus_shot(int(row[1]), float(row[2]), float(row[3]), bool(row[4]))
		var h: Dictionary = o[0]
		t.eq([h["absorbed"], h.get("armor_cut", -1), h["to_hp"], h["hp_lost"], h["overkill"]],
			[fp(row[5]), fp(row[6]), fp(row[7]), fp(row[8]), fp(row[9])], "%s：耗甲 / 抵消 / 应落血 / 实扣 / 过量" % row[0])
		t.eq([o[1][0] - o[2][0], o[1][1] - o[2][1]], [h["hp_lost"], h["absorbed"]], "%s：实扣、耗甲 = 资源前后差" % row[0])
		t.eq([o[4][0], o[4][1]], [o[3], o[2]], "%s：挂不挂账同包结算一样（返回值、血、甲）" % row[0])
		t.eq(h.get("armor_bonus", -1), int(row[1]), "%s：记下破甲比例" % row[0])
	var a := bonus_shot(50, 6.0, 20.0)
	var b := bonus_shot(50, 6.0, 5.0)
	var l := Mod240HitLedger.new()
	l.hits = [a[0], b[0]]
	for h in l.hits:
		h["victim"] = 1
	var tot := l.totals(1)
	t.eq([tot["absorbed"], tot.get("armor_cut", -1), tot["hp_lost"], tot["overkill"]], [fp(12.0), fp(8.0), fp(11.0), fp(1.0)], "合计：耗甲、抵消分开累计")


static func _same(a: BattleResult, b: BattleResult) -> bool:
	return a.winner == b.winner and a.duration == b.duration and JSON.stringify(a.final) == JSON.stringify(b.final) and a.log.size() == b.log.size()


static func run_battle_swaps(t: TestCase) -> void:
	t.begin("MOD-240 · 真实整场、同敌同种子：只换盾（格挡 3 → 8）、只换甲（护甲 20 → 60）；挂不挂账逐条一样；场长随换装变；账上合计 = 资源前后差")
	var cases := [["基线", {"max_armor": 20.0, "block": 3.0}], ["换盾", {"max_armor": 20.0, "block": 8.0}], ["换甲", {"max_armor": 60.0, "block": 3.0}]]
	var sums := {}
	for c in cases:
		var rng_a := RandomNumberGenerator.new()
		rng_a.seed = 7
		var plain := BattleSim.run(P._attacker(14.0), P._defender(c[1]), rng_a, 30.0)
		var rng_b := RandomNumberGenerator.new()
		rng_b.seed = 7
		var got := Q.run(P._attacker(14.0), P._defender(c[1]), rng_b, {}, 30.0)
		var r: BattleResult = got["result"]
		var l: Mod240HitLedger = got["ledger"]
		t.check(_same(plain, r), "%s：挂账不改结果（胜负、时长、终局、日志条数）" % c[0])
		var tot := l.totals(1)
		var hp0 := int(l.of_victim(1)[0]["hp_before"]) if tot["hits"] > 0 else 0
		var hp_end := int(l.of_victim(1).back()["hp_after"]) if tot["hits"] > 0 else 0
		t.eq(tot["hp_lost"] - tot["healed"], hp0 - hp_end, "%s：实际扣血合计 = 血量前后差" % c[0])
		var armor0 := int(l.of_victim(1)[0]["armor_before"]) if tot["hits"] > 0 else 0
		var armor_end := int(l.of_victim(1).back()["armor_after"]) if tot["hits"] > 0 else 0
		t.eq(tot["absorbed"], armor0 - armor_end, "%s：护甲吸收合计 = 护甲前后差" % c[0])
		t.check(l.hits.all(func(h): return bool(h["joined"])), "%s：每行对上原事件" % c[0])
		sums[c[0]] = tot
	t.check(int(sums["换盾"]["block"]) > int(sums["基线"]["block"]), "换盾：格挡合计变多")
	t.check(int(sums["换盾"]["hits"]) >= int(sums["基线"]["hits"]), "换盾：撑得更久，挨打次数不少于基线")
	t.check(int(sums["换甲"]["absorbed"]) > int(sums["基线"]["absorbed"]), "换甲：护甲吸收变多")
	t.eq(int(sums["换甲"]["block"]) * int(sums["基线"]["hits"]), int(sums["基线"]["block"]) * int(sums["换甲"]["hits"]), "换甲：每击格挡不变")


static func run_switch_and_chain(t: TestCase) -> void:
	t.begin("MOD-240 · 关开关不挂；原来有内部日志的照转（条数和不挂账一样）；不重触发受击效果")
	var ctx := H._battle(P._attacker(5.0), P._defender())
	t.eq(Q.attach(ctx, {String(Q.KEY): false}), null, "关着不挂")
	t.eq(ctx.trace, null, "日志口没动")
	var off := Q.run(P._attacker(5.0), P._defender(), RandomNumberGenerator.new(), {String(Q.KEY): false}, 10.0)
	t.eq(off["ledger"], null, "整场：关着照原样打")
	var t1 := BattleTrace.new()
	var rng1 := RandomNumberGenerator.new()
	rng1.seed = 3
	BattleSim.run(P._attacker(9.0), P._defender({"max_armor": 10.0}), rng1, 10.0, null, t1)
	var t2 := BattleTrace.new()
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 3
	var c2 := BattleContext.create(CombatantRuntime.from_spec(P._attacker(9.0), 0), CombatantRuntime.from_spec(P._defender({"max_armor": 10.0}), 1), rng2)
	c2.trace = t2
	c2.overtime = OvertimeRules.or_default(null)
	var l := Q.attach(c2)
	BattleSim.run_context(c2, 10.0)
	l.detach()
	t.eq(t2.entries.size(), t1.entries.size(), "原日志照转，条数一样")
	t.eq(t2.of_kind(BattleTrace.RULE_FIRE).size(), t1.of_kind(BattleTrace.RULE_FIRE).size(), "规则触发次数一样（不重触发）")
	t.eq(c2.trace, t2, "摘下后还给原日志")
	t.check(not l.hits.is_empty(), "账上有记")
