## ELITE-04：林海两名、船骸一名精英（设计稿 docs/plans/2026-12-24-elites-and-hunters-4.md 第一节）——
## 掏鸟窝的：你实际回上多少，他回一半；长苔的铠甲：护甲每 4 秒长 20，打空一次就停；
## 偷渡客：每 5 秒躲 1.5 秒，直接伤害打不中，持续伤害照算，他也不出手
extends RefCounted

const E1 := preload("res://tests/enemies/test_elite_01.gd")
const E3 := preload("res://tests/enemies/test_elite_03.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Locals := preload("res://tests/enemies/test_hunter_02_locals.gd")
const NEST := &"nest_robber"
const MOSS := &"moss_armor"
const STOW := &"stowaway"
const WHERE := {NEST: [&"tangled_wood", &"tangled_wood"], MOSS: [&"tangled_wood", &"tangled_wood"], STOW: [&"stranded_hulk", &"stranded_hulk"]}
const ARMS := {NEST: &"long_hook", MOSS: &"stone_fist", STOW: &"short_knife"}
const FIGHTS := 40
const KITS := {
	NEST: {"大锤": ["siege_hammer", "warhammer"], "快刀": ["steel_twin_blades", "steel_stiletto", "chain_mail"], "靠回血": ["steel_broadsword", "strong_salve", "healing_draught", "salve", "steel_round_shield"]},
	MOSS: {"大锤": ["siege_hammer", "warhammer"], "只有快刀": ["steel_twin_blades", "steel_stiletto"], "带盾": ["steel_round_shield", "siege_hammer", "steel_broadsword"]},
	STOW: {"大锤": ["siege_hammer", "warhammer"], "快刀": ["steel_twin_blades", "steel_stiletto", "chain_mail"], "带毒": ["poison_vial", "poison_vial", "steel_broadsword", "steel_stiletto"]},
}


static func _at(e: BattleEvent) -> float:
	return snappedf(StatMath.to_float(e.time), 0.01)


## [param side] 的生命因为 [param reasons] 涨了多少：[[时刻, 量], …]
static func _gains(r: BattleResult, side: int, reasons: Array) -> Array:
	var out: Array = []
	for e in r.log:
		if e.name == BattleEvent.RESOURCE_CHANGED and e.side == side and String(e.payload["key"]) == "hp" and e.get_int(&"delta") > 0 and reasons.has(StringName(String(e.payload["reason"]))):
			out.append([_at(e), e.get_int(&"delta")])
	return out


static func _pair(me: CombatantSpec, foe: CombatantSpec) -> BattleContext:
	var ctx := BattleContext.new()
	ctx.sides.assign([CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(foe, 1)])
	for s in ctx.sides:
		(s as CombatantRuntime).bind_context(ctx)
	return ctx


static func run_nest(t: TestCase) -> void:
	t.begin("ELITE-04 · 掏鸟窝的：你实际回上多少，他当下回一半；满血时的治疗不分；每秒回血攒到整秒一起分")
	var c := E1._c()
	var foe := Locals._foe(c, NEST)
	var me := E1._me(E3._kit(t, c, ["knife"]), 200.0)
	for row: Array in [[0, 40, 0], [100, 40, 20], [30, 40, 15]]:     # 先掉多少血、治疗多少、他该回多少
		var ctx := _pair(me, foe)
		var mine := ctx.sides[0] as CombatantRuntime
		var his := ctx.sides[1] as CombatantRuntime
		his.resources.change(BattleStats.RES_HP, StatMath.from_float(-200.0), BattleEvent.REASON_DAMAGE)
		mine.resources.change(BattleStats.RES_HP, StatMath.from_float(-float(row[0])), BattleEvent.REASON_DAMAGE)
		var before := his.resources.current(BattleStats.RES_HP)
		mine.heal(ctx, StatMath.from_float(float(row[1])))
		FoeTrick.resolve_due(ctx)
		t.eq(StatMath.to_int(his.resources.current(BattleStats.RES_HP) - before), row[2], "掉 %d 治 %d" % [row[0], row[1]])
	var slow := E1._me(E3._kit(t, c, ["steel_stiletto"]), 9000.0)
	slow.meal_regen_hp = 6.0
	var r := BattleSim.run(slow, foe, Trio._rng(1), 20.0)
	var mine_all := 0
	for g: Array in _gains(r, 0, [BattleEvent.REASON_REGEN]):
		mine_all += g[1]
	var his_gains := _gains(r, 1, [BattleEvent.REASON_HEAL])
	var his_all := 0
	for g: Array in his_gains:
		his_all += g[1]
		t.check(is_equal_approx(g[0], roundf(g[0])), "%.2f 秒是整秒" % g[0])
	@warning_ignore("integer_division")
	t.check(mine_all > 0 and his_all > 0 and his_all <= mine_all / 2 and mine_all / 2 - his_all <= StatMath.from_float(4.0), "他回 %d，你回 %d" % [his_all, mine_all])
	t.eq(Locals._notes(r).size(), 0, "每秒回血不刷战记")


static func run_nest_intel(t: TestCase) -> void:
	t.begin("ELITE-04 · 掏鸟窝的战前列出会回血的几件；没有就说没有")
	var c := E1._c()
	var foe := Locals._foe(c, NEST)
	var board := E3._kit(t, c, ["knife", "salve", "salve", "healing_draught", "poison_vial"])
	foe.trick_names = FoePrepare.healing_names(board, E1._me(board))
	t.eq(foe.trick_names.size(), 2, str(foe.trick_names))
	t.check(FoeTrick.intel(foe).contains(Names.of(c.items.get_def(&"salve"))), FoeTrick.intel(foe))
	foe.trick_names.clear()
	t.check(FoeTrick.intel(foe).contains("没有恢复生命的东西"), FoeTrick.intel(foe))


static func run_moss(t: TestCase) -> void:
	t.begin("ELITE-04 · 长苔的铠甲：开战护甲 140，每 4 秒长 20、不超过开战那么多；打空一次就停，之后一直是零")
	var c := E1._c()
	var foe := Locals._foe(c, MOSS)
	var top := CombatantRuntime.from_spec(foe, 1).resources.current(BattleStats.RES_ARMOR)
	t.eq(StatMath.to_int(top), 140, "开战护甲")
	var soft := BattleSim.run(E1._me(E3._kit(t, c, ["knife"]), 90000.0), foe, Trio._rng(1), 20.0)
	var grown: Array = []
	var peak := 0
	for e in soft.log:
		if e.name == BattleEvent.RESOURCE_CHANGED and e.side == 1 and String(e.payload["key"]) == "armor":
			peak = maxi(peak, e.get_int(&"current"))
			if e.get_int(&"delta") > 0:
				grown.append(_at(e))
				t.check(e.get_int(&"delta") <= MossRegrow.BACK, "一次最多长 20")
	t.check(not grown.is_empty() and grown.all(func(x: float) -> bool: return is_equal_approx(fmod(x, 4.0), 0.0)), str(grown))
	t.check(peak <= StatMath.from_float(140.0), "不超过开战那么多：%d" % peak)
	var hard := BattleSim.run(E1._me(E3._kit(t, c, ["siege_hammer", "warhammer"]), 90000.0), foe, Trio._rng(1), 60.0)
	var gone := -1
	var after := 0
	for e in hard.log:
		if e.name == BattleEvent.RESOURCE_CHANGED and e.side == 1 and String(e.payload["key"]) == "armor":
			if gone >= 0:
				after += 1
			elif e.get_int(&"current") == 0:
				gone = e.time
	t.check(gone >= 0, "打空了")
	t.eq(after, 0, "打空以后再没动过")
	t.eq(Locals._notes(hard).size(), 1, "战记写一次")
	t.eq(Locals._notes(hard)[0].time, gone, "就在打空那一刻")


static func run_stow(t: TestCase) -> void:
	t.begin("ELITE-04 · 偷渡客：5、10、15 秒各躲 1.5 秒；躲着时直接伤害为零、照付耐力，中毒照跳，他不出手；出来接着打")
	var c := E1._c()
	var foe := Locals._foe(c, STOW)
	foe.max_hp = StatMath.from_float(90000.0)
	var r := BattleSim.run(E1._me(E3._kit(t, c, ["steel_twin_blades", "poison_vial", "poison_vial"]), 90000.0, 9000.0), foe, Trio._rng(1), 20.0)
	t.eq(Locals._notes(r).map(_at), [5.0, 10.0, 15.0, 20.0], "什么时候躲")
	var inside := func(x: float) -> bool: return x >= 5.0 and fmod(x, 5.0) < 1.499
	var missed := 0
	var hit := 0
	var dots := 0
	var paid := 0
	for e in r.log:
		var x := _at(e)
		if e.name == BattleEvent.DAMAGE and e.side == 1 and x < 20.0:
			var n := e.get_int(&"amount") + maxi(0, e.get_int(&"absorbed"))
			if int(e.payload.get("route", -1)) == DamagePacket.Route.ATTACK:
				if inside.call(x):
					missed += 1
					t.check(n == 0 and e.get_bool(&"cancelled"), "%.2f 秒打不中" % x)
				elif n > 0:
					hit += 1
			elif inside.call(x) and n > 0:
				dots += 1
		if e.name == BattleEvent.RESOURCE_CHANGED and e.side == 0 and String(e.payload["key"]) == "stamina" and e.get_int(&"delta") < 0 and inside.call(x):
			paid += 1
		if e.name == BattleEvent.ITEM_FIRED and e.side == 1 and x < 20.0:
			t.check(not inside.call(x), "他在 %.2f 秒没躲着" % x)
	t.check(missed > 0 and hit > 0 and dots > 0, "空 %d 中 %d 毒 %d" % [missed, hit, dots])
	t.check(paid > 0, "打空的也付耐力")
	for e in r.log:
		if e.name == BattleEvent.STATUS_STACKED and e.get_name(&"buff") == CrateHide.MARK:
			t.eq(e.get_int(&"expires_at"), e.time + CrateHide.HIDE, "战斗画面拿得到倒数")
	var ctx := _pair(E1._me(E3._kit(t, c, ["knife"])), foe)
	ctx.now = CrateHide.EVERY
	FoeTrick.resolve_due(ctx)
	var him := ctx.sides[1] as CombatantRuntime
	var full := him.resources.current(BattleStats.RES_HP)
	var pure := DamagePacket.new()
	pure.route = DamagePacket.Route.ATTACK
	t.check(him.trick.dodges(ctx, pure), "真实伤害的一下也问这里")
	t.eq(him.resources.current(BattleStats.RES_HP), full, "没掉血")
	t.eq(him.find_buff(CrateHide.MARK).expires_at - ctx.now, CrateHide.HIDE, "头上倒数 1.5 秒")


static func run_armed(t: TestCase) -> void:
	t.begin("ELITE-04 顺带 · 敌人不背护送夹袋：里面的东西不参战，唯一的武器放进去就整场不出手")
	var c := E1._c()
	for id: StringName in [NEST, STOW, &"cage_carrier"]:
		var idle: Array = []
		for i in 60:
			var content: Dictionary = Trio._build(c, id, 3, i)["content"]
			var spec := EnemyKit.spec_of(content, c.enemies, c.pool, c.items)
			if Trio._ids(content).has("escort_pouch") or not spec.items.any(func(it: CompiledItem) -> bool: return it.is_active() and it.tags.has(&"weapon")):
				idle.append(i)
		t.eq(idle, [], "%s 都拿得出武器" % id)


static func run_replay(t: TestCase) -> void:
	t.begin("ELITE-04 · 三名：战斗包存盘再重跑，逐项一致；四档配装都带着自己的武器、都摆得下（偷渡客偶尔多揣一把匕首，躲着时一起停）")
	var c := E1._c()
	var me := E1._me(E3._kit(t, c, ["knife", "steel_round_shield", "poison_vial", "salve"]))
	for id: StringName in WHERE:
		var foe := EnemyKit.spec_of(Trio._build(c, id, 3, 0)["content"], c.enemies, c.pool, c.items)
		var pack := BattleDiagPack.capture(me, foe, Trio._rng("replay"), 60.0, null)
		pack.expected = BattleDiagPack.summary(BattleSim.run(me, foe, Trio._rng("replay"), 60.0))
		t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "%s" % id)
		var bad: Array = []
		for tier in 4:
			for i in 15:
				var built := Trio._build(c, id, tier, i)
				var arms := Trio._ids(built["content"]).filter(func(x: String) -> bool: return x == String(ARMS[id]) or c.items.get_def(StringName(x)).has_tag(&"weapon"))
				if (arms != [String(ARMS[id])] if id != STOW else not arms.has(String(ARMS[id]))) or not EnemyKit.unplaced_items(built["content"], c.items).is_empty():
					bad.append([tier, i, arms])
		t.eq(bad, [], "%s 的配装" % id)


static func run_wins(t: TestCase) -> void:
	t.begin("ELITE-04 · 三套行装各打 40 场（3 档，生命 200）：每名至少两套能赢；12 秒内打空长苔的护甲，比拖到后面明显轻松")
	var c := E1._c()
	var got := {}
	var early: Array[int] = [0, 0]     # [场数, 剩下的生命]
	var late: Array[int] = [0, 0]
	for id: StringName in KITS:
		got[id] = {}
		for kit: String in KITS[id]:
			var me := E1._me(E3._kit(t, c, KITS[id][kit]))
			var w := 0
			for i in FIGHTS:
				var foe := EnemyKit.spec_of(Trio._build(c, id, 3, i)["content"], c.enemies, c.pool, c.items)
				var r := BattleSim.run(me, foe, Trio._rng(["fight", i]))
				w += 1 if r.winner == 0 else 0
				if id == MOSS:
					var notes := Locals._notes(r)
					var into := early if not notes.is_empty() and notes[0].time <= StatMath.from_float(12.0) else late
					into[0] += 1
					into[1] += maxi(0, int(r.final["sides"][0]["resources"][BattleStats.RES_HP][0])) if r.winner == 0 else 0
			got[id][kit] = w
		t.check(got[id].values().filter(func(w: int) -> bool: return w >= FIGHTS / 6.0).size() >= 2, "%s：%s" % [id, str(got[id])])
	t.check(early[0] > 0 and late[0] > 0 and early[1] * late[0] > 2 * late[1] * early[0], "早打空剩得多：%s / %s" % [str(early), str(late)])
	print("[elite-04] ", got, " 早打空 ", early, " 晚打空 ", late)


static func run_map(t: TestCase) -> void:
	t.begin("ELITE-04 · 各在自己那张图的精英点，别处没有；普通点不变；读档不换人")
	E1.check_map(t, WHERE, "elite_04")
	var pools := {}
	for f in DirAccess.get_files_at("res://data/authoring/enemy_pools"):
		var text := FileAccess.get_file_as_string("res://data/authoring/enemy_pools/" + f)
		for id: StringName in WHERE:
			if text.contains('"%s"' % id):
				pools[id] = (pools.get(id, []) as Array) + [f.get_basename()]
	for id: StringName in WHERE:
		t.eq(pools.get(id), [String(WHERE[id][1])], "%s 只在自己那张图" % id)
