extends RefCounted
## MOD-242：直接治疗、持续回复和实际阻疗。真实治疗道具（药膏 salve，45 点）配满血、残血、缺一点；菌血 50% / 燃血 100% 单个与叠加；
## 只截某类道具治疗的阻疗（菌血的内存副本，原数据不动）标签对得上 / 对不上；每秒回血打折。先拆后打：拆分与实际补血、阻疗记录一致。
## 开关关了只给开关结果，不重放治疗。

const K := preload("res://core/run/mod_242/mod242_keys.gd")
const M := preload("res://core/run/mod_242/mod242_heal.gd")
const ONE := 10000


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["buffs"]).items


static func _buff(id: String) -> BuffDef:
	return load("res://data/buffs/%s.tres" % id) as BuffDef


static func _tagged(tags: Array) -> BuffDef:
	var d := _buff("fungal_blood").duplicate() as BuffDef
	d.id = &"fungal_tagged"
	var t: Array[StringName] = []
	for x in tags:
		t.append(StringName(x))
	d.heal_cut_tags = t
	return d


## [rt, ctx, uid, fx]：一方带一瓶药膏，血量 100，先扣掉 [param missing] 点
static func _setup(db: ItemDatabase, missing: float, buffs: Array, regen_hp: float = 0.0) -> Array:
	var g := GridInventory.new(Vector2i(8, 8), 9600)
	var inst := ItemInstance.create(db.get_def(&"salve"))
	g.place(inst, Vector2i(0, 0), 0)
	var b := CombatantBaseline.with_hp(100.0)
	if regen_hp > 0.0:
		b.base_stats["regen_hp"] = regen_hp
	var rt := CombatantRuntime.from_spec(BattleCompiler.compile(g, CompileInput.of(b)), 0)
	var foe := CombatantRuntime.from_spec(BattleCompiler.compile(GridInventory.new(Vector2i(4, 4), 9600), CompileInput.of(CombatantBaseline.with_hp(100.0))), 1)
	var ctx := BattleContext.create(rt, foe, RandomNumberGenerator.new())
	for d in buffs:
		rt.apply_buff(d, 1, 0)
	if missing > 0.0:
		rt.resources.change(BattleStats.RES_HP, -StatMath.from_float(missing), BattleEvent.REASON_DAMAGE)
	rt.resources.reset_regen_clock(0)
	var uid := int(rt.item_base.keys()[0])
	var fx: ChangeResource = null
	for r in db.get_def(&"salve").combat.rules:
		for e in (r as AbilityRule).effects:
			if e is ChangeResource and (e as ChangeResource).resource_key == BattleStats.RES_HP:
				fx = e
	return [rt, ctx, uid, fx]


## 先拆（不动身上），再用药膏真打一口，回 [拆分, 实际回上, 日志合计]
static func _heal(db: ItemDatabase, missing: float, buffs: Array) -> Array:
	var s := _setup(db, missing, buffs)
	var rt := s[0] as CombatantRuntime
	var ctx := s[1] as BattleContext
	var tags: Array = Array(rt.tags_of(int(s[2])))
	var hp0 := rt.resources.current(BattleStats.RES_HP)
	var p := M.plan(rt, StatMath.from_float((s[3] as ChangeResource).amount), tags)
	var untouched := rt.resources.current(BattleStats.RES_HP) == hp0 and rt.stacks_of(&"poison") == 0
	var mark := ctx.log.size()
	(s[3] as ChangeResource).apply(RuleContext.create(ctx, rt, RuleRuntime.create(null, int(s[2]), null, 0)))     # 不 drain：只看这一口，不让听到它的规则再出手
	return [p, rt.resources.current(BattleStats.RES_HP) - hp0, M.from_log(ctx.log.slice(mark), 0), untouched]


static func _same(t: TestCase, res: Array, label: String) -> void:
	var p: Dictionary = res[0]
	var lg: Dictionary = res[2]
	t.check(bool(res[3]), "%s：拆分不动血量、不叠状态" % label)
	t.eq(int(p["healed"]), int(res[1]), "%s：真回上 %s = 实际生命差" % [label, StatMath.to_float(int(res[1]))])
	t.eq(int(lg["heal"]), int(res[1]), "%s：日志治疗合计一致" % label)
	var want := {}
	for c in p["cuts"]:
		if int(c["lost"]) > 0:
			want[c["buff"]] = int(c["lost"])
	t.eq(lg["blocked"], want, "%s：阻疗记录 = 拆分里真被截掉的那部分" % label)
	t.eq(int(p["asked"]), int(p["healed"]) + int(p["overflow"]) + int(p["blocked"]), "%s：要回的 = 真回上 + 溢出 + 被截" % label)


static func run_direct(t: TestCase) -> void:
	t.begin("MOD-242 · 真实药膏：满血、残血、缺一点；单个 / 叠加阻疗")
	var db := _db()
	var fungal := _buff("fungal_blood")
	var scorched := _buff("scorched_blood")
	var full := _heal(db, 0.0, [fungal])
	_same(t, full, "满血 + 菌血")
	t.eq([full[0]["healed"], full[0]["overflow"], full[0]["blocked"], full[0]["blocked_real"]], [0, 225000, 225000, 0], "满血：全溢出，截了也不算真阻")
	var low := _heal(db, 60.0, [])
	_same(t, low, "残血无阻疗")
	t.eq([low[0]["healed"], low[0]["overflow"]], [450000, 0], "残血：45 全回上")
	var cut := _heal(db, 60.0, [fungal])
	_same(t, cut, "残血 + 菌血")
	t.eq([cut[0]["healed"], cut[0]["blocked_real"]], [225000, 225000], "菌血截一半：回 22.5，真阻 22.5")
	var bit := _heal(db, 10.0, [fungal])
	_same(t, bit, "缺 10 + 菌血")
	t.eq([bit[0]["healed"], bit[0]["overflow"], bit[0]["blocked_real"]], [100000, 125000, 0], "缺 10：回 10、溢出 12.5，截掉的本来也装不下")
	var both := _heal(db, 60.0, [fungal, scorched])
	_same(t, both, "菌血 + 燃血叠加")
	t.eq((both[0]["cuts"] as Array).map(func(c: Dictionary) -> Array: return [c["buff"], c["cut"], c["lost"]]), [["fungal_blood", 225000, 225000], ["scorched_blood", 225000, 225000]], "叠加：按登记顺序，每个截剩下的那部分")
	t.eq(both[0]["healed"], 0, "叠加：一点没回上")


static func run_tags(t: TestCase) -> void:
	t.begin("MOD-242 · 只截某类道具治疗：标签对得上才截，不碰每秒回血")
	var db := _db()
	var hit := _heal(db, 60.0, [_tagged(["remedy"])])
	_same(t, hit, "标签对上")
	t.eq(hit[0]["blocked_real"], 225000, "药膏带 remedy：截一半")
	var miss := _heal(db, 60.0, [_tagged(["no_such_tag"])])
	_same(t, miss, "标签对不上")
	t.eq([miss[0]["healed"], miss[0]["skipped"]], [450000, ["fungal_tagged"]], "对不上：全回上，列为跳过")
	var s := _setup(db, 60.0, [_tagged(["remedy"])])
	var sc: Array = M.scope(s[0])
	t.eq([sc[0]["heals"], sc[0]["regen"], sc[0]["tags"]], ["tagged", false, ["remedy"]], "作用范围：只截带 remedy 的治疗，不截回血")
	t.eq(M.regen(s[0])["kept"], ONE, "回血：全留")


static func run_regen(t: TestCase) -> void:
	t.begin("MOD-242 · 每秒回血：打折后的速率与实际 10 秒补血一致")
	var db := _db()
	for case in [[[], ONE], [[_buff("fungal_blood")], 5000], [[_buff("fungal_blood"), _buff("scorched_blood")], 0], [[_tagged(["remedy"])], ONE]]:
		var s := _setup(db, 60.0, case[0], 2.0)
		var rt := s[0] as CombatantRuntime
		var v := M.regen(rt)
		t.eq([v["kept"], v["kept"]], [case[1], rt.heal_kept()], "还剩 %s 成，与原版 heal_kept 一致" % StatMath.to_float(int(case[1])))
		var hp0 := rt.resources.current(BattleStats.RES_HP)
		rt.settle_regen(10 * ONE)
		t.eq(rt.resources.current(BattleStats.RES_HP) - hp0, int(v["rate_after"]) * 10, "10 秒实际补 %s" % StatMath.to_float(int(v["rate_after"]) * 10))


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-242 · 开关：关 / 坏值只给开关结果，不重放治疗")
	var db := _db()
	var s := _setup(db, 60.0, [_buff("fungal_blood")])
	var rt := s[0] as CombatantRuntime
	var hp0 := rt.resources.current(BattleStats.RES_HP)
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: "x"}]:
		var p := M.plan(rt, 450000, ["remedy"], cfg)
		res.append([p["on"], p["why"], p.has("healed"), M.regen(rt, cfg).has("kept")])
	t.eq(res, [[true, "default", true, true], [false, "set", false, false], [false, "bad_value", false, false]], "开有明细，关 / 坏值没有")
	t.eq([rt.resources.current(BattleStats.RES_HP), (s[1] as BattleContext).log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.RESOURCE_CHANGED and String(e.payload.get("reason", "")) == "heal").size()], [hp0, 0], "三次都没真治疗")
	rt.dead = true
	t.eq(M.plan(rt, 450000)["healed"], 0, "倒下的：不回")
