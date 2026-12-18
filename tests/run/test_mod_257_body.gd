extends RefCounted
## MOD-257：元素之躯的免疫与异色增伤。替身（手搓上下文）逐包对照同属性、其他属性、毒、物理、真实伤害、易伤、护甲；
## 实战（同种子）小刀原版 / 火晶石改型 / 冰晶石改型三把打火之躯木桩；施印免疫与伤害免疫分开；开关只去明细。

const K := preload("res://core/run/mod_257/mod257_keys.gd")
const M := preload("res://core/run/mod_257/mod257_body.gd")
const ONE := 10000


static func _spec(defs: Array, hp: float, body: StringName = &"") -> CombatantSpec:
	var g := GridInventory.new(Vector2i(8, 8), 9600)
	for d in defs:
		var inst := ItemInstance.create(d)
		var done := false
		for y in g.size.y:
			for x in g.size.x:
				if not done and g.can_place_item(inst, Vector2i(x, y), 0):
					done = g.place(inst, Vector2i(x, y), 0)
	var s := BattleCompiler.compile(g, CompileInput.of(CombatantBaseline.with_hp(hp)))
	s.element_body = body
	return s


static func _crystal_rule(db: ItemDatabase, id: StringName) -> AbilityRule:
	for r in db.get_def(id).adjacency.feed_rules:
		if (r as AbilityRule).trigger is OnBeforeDamage:
			return r
	return null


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


## 替身：A 空手打火之躯 B（300 血）；[param armor] 点护甲、[param vuln] 层易伤（系统层）
static func _stand(armor: int = 0, vuln: int = 0) -> BattleContext:
	var a := CombatantRuntime.from_spec(_spec([], 300.0), 0)
	var b := CombatantRuntime.from_spec(_spec([], 300.0, &"fire"), 1)
	var ctx := BattleContext.create(a, b, RandomNumberGenerator.new())
	if armor > 0:
		b.resources.define(BattleStats.RES_ARMOR, armor * ONE)
	if vuln > 0:
		ShiftAxis.shift(ctx, b, StatAxes.DAMAGE_TAKEN, vuln, true)
	return ctx


## 打一包 10 点，返回 [这一行, 护甲变化, 生命变化]
static func _hit(ctx: BattleContext, type: StringName, pure: bool = false) -> Array:
	var b := ctx.sides[1] as CombatantRuntime
	var hp0 := b.resources.current(BattleStats.RES_HP)
	var ar0 := b.resources.current(BattleStats.RES_ARMOR) if b.resources.has(BattleStats.RES_ARMOR) else 0
	var p := DamagePacket.create(type, 10 * ONE, b, 0, 0, DamagePacket.Route.ATTACK)
	p.pure = pure
	DamageResolver.resolve(ctx, p)
	var r := BattleResult.new()
	r.log = ctx.log.duplicate()
	var rows: Array = M.read(r, 1, b.element_body, b.element_body_factor)["rows"]
	var ar1 := b.resources.current(BattleStats.RES_ARMOR) if b.resources.has(BattleStats.RES_ARMOR) else 0
	return [rows.back(), ar0 - ar1, hp0 - b.resources.current(BattleStats.RES_HP)]


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-257 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: 0}) == {"on": false, "why": "bad_value"}, "数字：只停这一项")


static func run_kinds(t: TestCase) -> void:
	t.begin("MOD-257 · 分类与宿主次序")
	t.check(M.kind_of(&"fire", &"fire", false) == "immune", "同属性：免疫")
	t.check(M.kind_of(&"fire", &"ice", false) == "boosted" and M.kind_of(&"fire", &"lightning", false) == "boosted" and M.kind_of(&"fire", &"poison", false) == "boosted", "冰 / 雷 / 毒：增伤")
	t.check(M.kind_of(&"fire", &"physical", false) == "none" and M.kind_of(&"fire", &"bleed", false) == "none", "物理、流血：不适用")
	t.check(M.kind_of(&"fire", &"fire", true) == "none", "真实伤害：不适用")
	t.check(M.kind_of(&"", &"fire", false) == "none", "没有元素之躯：不适用")
	t.check(M.order_of(&"fire", &"ice", false) == ["block", "taken_axis", "taken_by_type", "element_body", "armor", "hp"], "增伤排在易伤之后、护甲之前")
	t.check(M.order_of(&"fire", &"fire", false) == ["cancel"], "免疫：直接取消")


static func run_stand(t: TestCase) -> void:
	t.begin("MOD-257 · 替身逐包：取消标记、护甲变化、实扣生命与原事件")
	var c := _stand()
	var f := _hit(c, &"fire")
	t.check(f[0]["kind"] == "immune" and f[0]["outcome"] == "immune" and f[0]["immune"] and f[0]["cancelled"] and f[2] == 0 and f[0]["why"] == "", "火打火：取消、免疫标记、不掉血（%s）" % [f])
	var ice := _hit(c, &"ice")
	t.check(ice[0]["kind"] == "boosted" and ice[2] == 15 * ONE and ice[0]["hp_lost"] == 15 * ONE and ice[0]["factor"] == 15000, "冰打火：×1.5 = 15（%s）" % [ice[2]])
	var li := _hit(c, &"lightning")
	t.check(li[0]["kind"] == "boosted" and li[2] == 15 * ONE, "雷打火：15")
	var po := _hit(c, &"poison")
	t.check(po[0]["kind"] == "boosted" and po[2] == 15 * ONE, "毒打火：15（%s）" % [po[2]])
	var ph := _hit(c, &"physical")
	t.check(ph[0]["kind"] == "none" and ph[2] == 10 * ONE and not ph[0]["immune"], "物理：10，不适用")
	var pf := _hit(c, &"fire", true)
	t.check(pf[0]["kind"] == "none" and pf[0]["pure"] and pf[2] == 10 * ONE and not pf[0]["cancelled"], "真实火伤：不免疫，10")
	var v := _stand(0, 4)
	var vi := _hit(v, &"ice")
	t.check(vi[2] == 18 * ONE, "易伤 +20%% 再乘 1.5：18（%s）" % [vi[2]])
	var vf := _hit(v, &"fire")
	t.check(vf[2] == 0 and vf[0]["outcome"] == "immune", "易伤也救不了同属性：免疫")
	var ar := _stand(5)
	t.check((ar.sides[1] as CombatantRuntime).resources.current(BattleStats.RES_ARMOR) == 5 * ONE, "替身带 5 点护甲")
	var af := _hit(ar, &"fire")
	t.check(af[1] == 0 and af[2] == 0 and af[0]["armor_taken"] == 0, "火打火：护甲也不动")
	var ai := _hit(ar, &"ice")
	t.check(ai[1] == 5 * ONE and ai[2] == 10 * ONE and ai[0]["armor_taken"] == 5 * ONE and ai[0]["kind"] == "boosted", "冰：先乘到 15，护甲吃 5，落血 10（%s / %s）" % [ai[1], ai[2]])
	var big := _stand(50)
	var bp := _hit(big, &"physical")
	t.check(bp[0]["outcome"] == "absorbed_all" and bp[2] == 0 and bp[1] == 10 * ONE and not bp[0]["immune"] and not bp[0]["cancelled"], "物理被护甲全吃：完全吸收，不是免疫")
	var bf := _hit(big, &"fire")
	t.check(bf[0]["outcome"] == "immune" and bf[1] == 0, "同一身护甲下的火：免疫，护甲不动")


static func run_marks(t: TestCase) -> void:
	t.begin("MOD-257 · 施印免疫与伤害免疫分开")
	var scorch := load(ContentPaths.asset_file("buffs", "scorch")) as BuffDef
	var chill := load(ContentPaths.asset_file("buffs", "chill")) as BuffDef
	t.check(scorch != null and chill != null and scorch.element == &"fire" and chill.element == &"ice", "灼伤是火、冰寒是冰")
	t.check(M.mark_of(&"fire", scorch) == "aura_immune", "火之躯：灼伤印不上")
	t.check(M.mark_of(&"fire", chill) == "applies", "火之躯：冰寒照上")
	t.check(M.mark_of(&"fire", chill, [&"chill"]) == "buff_immune", "按 id 免疫另列")
	var c := _stand()
	var b := c.sides[1] as CombatantRuntime
	t.check(b.apply_buff(scorch, 1, 0) == 0 and b.find_buff(&"scorch") == null, "宿主：灼伤没叠上")
	t.check(b.apply_buff(chill, 1, 0) > 0, "宿主：冰寒叠上了")


static func run_battle(t: TestCase) -> void:
	t.begin("MOD-257 · 实战（同种子）：小刀 / 火改型 / 冰改型打火之躯木桩")
	var db := TestSupport.load_content("free_mode", ["buffs"]).items
	var arms := [db.get_def(&"knife"), _with_rule(db, &"knife", _crystal_rule(db, &"fire_crystal")), _with_rule(db, &"knife", _crystal_rule(db, &"ice_crystal"))]
	var out: Array = []
	for d in arms:
		var rng := RandomNumberGenerator.new()
		rng.seed = 2571
		var dummy := _spec([], 400.0, &"fire")
		var r := BattleSim.run(_spec([d], 300.0), dummy, rng, 20.0)
		var m := M.read(r, 1, &"fire", StatMath.from_float(dummy.element_body_taken))
		out.append([r, m])
	var plain: Array = out[0][1]["rows"]
	var fire: Array = out[1][1]["rows"]
	var ice: Array = out[2][1]["rows"]
	t.check(plain.size() > 3 and fire.size() > 3 and ice.size() > 3, "三场都打了好几下（%d / %d / %d）" % [plain.size(), fire.size(), ice.size()])
	t.check(plain.all(func(x: Dictionary) -> bool: return x["kind"] == "none" and x["outcome"] == "hit"), "原版小刀：物理，全不适用")
	t.check(fire.all(func(x: Dictionary) -> bool: return x["kind"] == "immune" and x["outcome"] == "immune" and x["hp_lost"] == 0), "火改型：每包免疫、不掉血")
	t.check(ice.all(func(x: Dictionary) -> bool: return x["kind"] == "boosted" and x["factor"] == 15000), "冰改型：每包吃 1.5 倍")
	t.check([out[0][1]["counts"]["mismatch"], out[1][1]["counts"]["mismatch"], out[2][1]["counts"]["mismatch"]] == [0, 0, 0], "分类与原事件的免疫标记全对上")
	var hp_of := func(r: BattleResult) -> int: return int(r.final["sides"][1]["resources"]["hp"][0])
	t.check(hp_of.call(out[1][0]) == 400, "火改型：木桩满血收场")
	var lost_p := 0
	var lost_i := 0
	for x in plain:
		lost_p += int(x["hp_lost"])
	for x in ice:
		lost_i += int(x["hp_lost"])
	t.check(lost_i > lost_p, "冰改型掉血比原版多（%d > %d）" % [lost_i, lost_p])
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 2571
	var again := BattleSim.run(_spec([arms[2]], 300.0), _spec([], 400.0, &"fire"), rng2, 20.0)
	var dump := JSON.stringify(again.to_dict())
	var off := M.read(again, 1, &"fire", 15000, {K.KEY: false})
	var bad := M.read(again, 1, &"fire", 15000, {K.KEY: "x"})
	t.check(off == {"on": false, "why": "set"} and bad == {"on": false, "why": "bad_value"}, "关 / 坏值：只给开关结果")
	var on2: Array = M.read(again, 1, &"fire", 15000)["rows"]
	t.check(JSON.stringify(again.to_dict()) == dump, "读不读、开不开：战报与反应逐条一样")
	t.check(on2.map(func(x: Dictionary) -> Array: return [x["time"], x["type"], x["hp_lost"], x["kind"]]) == ice.map(func(x: Dictionary) -> Array: return [x["time"], x["type"], x["hp_lost"], x["kind"]]), "同种子再打一场：逐包时刻、类型、掉血一样")
	var back := BattleResult.from_dict(JSON.parse_string(JSON.stringify(BattleResult.from_dict(JSON.parse_string(dump)).to_dict())))
	var m2 := M.read(back, 1, &"fire", 15000)
	t.check((m2["rows"] as Array).size() == ice.size() and m2["counts"] == out[2][1]["counts"], "两轮存读回读：分类与计数一致")
