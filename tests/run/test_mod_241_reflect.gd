extends RefCounted
## MOD-241：反伤来源与连锁边界。实战单方 / 双方反伤（镶钉皮甲 10%）；手搭的环境伤、自伤、同刻两击和固定加值；
## 旧日志没有父事件标未知；默认反伤不互相引燃；回看一样；开关只去关联。

const K := preload("res://core/run/mod_241/mod241_keys.gd")
const M := preload("res://core/run/mod_241/mod241_reflect.gd")


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["buffs"]).items


static func _spec_defs(defs: Array, hp: float) -> CombatantSpec:
	var g := GridInventory.new(Vector2i(8, 8), 9600)
	for d in defs:
		var inst := ItemInstance.create(d)
		var done := false
		for y in g.size.y:
			for x in g.size.x:
				if not done and g.can_place_item(inst, Vector2i(x, y), 0):
					done = g.place(inst, Vector2i(x, y), 0)
	return BattleCompiler.compile(g, CompileInput.of(CombatantBaseline.with_hp(hp)))


static func _spec(db: ItemDatabase, ids: Array, hp: float) -> CombatantSpec:
	return _spec_defs(ids.map(func(id: StringName) -> ItemDef: return db.get_def(id)), hp)


static func _fight(db: ItemDatabase, a: Array, b: Array, p_seed: int = 2411) -> BattleResult:
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	return BattleSim.run(_spec(db, a, 300.0), _spec(db, b, 300.0), rng)


## 固定加值的反伤：镶钉皮甲的内存副本，只换那条效果（原数据不动）
static func _flat_leather(db: ItemDatabase, flat: float) -> ItemDef:
	var base := db.get_def(&"studded_leather")
	var d := base.duplicate() as ItemDef
	var c := base.combat.duplicate() as CombatProfile
	var rule := base.combat.rules[0].duplicate() as AbilityRule
	var fx := ReflectDamage.new()
	fx.percent = 0
	fx.flat = flat
	var effs: Array[CombatEffect] = [fx]
	rule.effects = effs
	var rules: Array[AbilityRule] = [rule]
	c.rules = rules
	d.combat = c
	return d


static func _check_links(t: TestCase, r: BattleResult, label: String) -> Array:
	var v := M.rows(r)
	var refl: Array = (v["rows"] as Array).filter(func(x: Dictionary) -> bool: return x["kind"] == "reflect")
	t.check(refl.all(func(x: Dictionary) -> bool: return x["why"] == "" and int(x["parent"]) >= 0), "%s：每下反弹都找到原那一下" % label)
	var bad := 0
	for x in refl:
		var p := r.log[int(x["parent"])]
		if M.kind_of(p) == "reflect" or p.side != int(x["source"]) or p.get_int(&"source_side") != int(x["victim"]) or p.time != int(x["at"]) or int(x["parent"]) <= int(x["event"]):
			bad += 1
	t.eq(bad, 0, "%s：父事件同刻、在后、挨打方 = 反伤方、出手方 = 被弹方，且不是反弹" % label)
	t.check(refl.all(func(x: Dictionary) -> bool: return not x.has("children")), "%s：反弹不再引出反弹（默认类型不招致反伤）" % label)
	var parents := {}
	for x in refl:
		parents[x["parent"]] = int(parents.get(x["parent"], 0)) + 1
	return [refl, parents, v]


static func run_one_side(t: TestCase) -> void:
	t.begin("MOD-241 · 实战单方反伤：只弹回出手方，一下一弹")
	var db := _db()
	var r := _fight(db, [&"knife", &"knife"], [&"studded_leather", &"knife"])
	var res := _check_links(t, r, "单方")
	var refl: Array = res[0]
	t.check(refl.size() > 0, "有反弹（%d 下）" % refl.size())
	t.check(refl.all(func(x: Dictionary) -> bool: return int(x["victim"]) == 0 and int(x["source"]) == 1), "反弹全打在 0 方、来自 1 方")
	t.check((res[1] as Dictionary).values().all(func(n: int) -> bool: return n == 1), "每个原攻击只弹一次")
	var provoking := 0
	for e in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"source_side") == 0 and e.get_bool(&"provokes"):
			provoking += 1
	t.check(refl.size() <= provoking, "反弹数（%d）不多于 1 方挨的会招致反伤的打击（%d）" % [refl.size(), provoking])
	var c := M.counts(res[2])
	t.eq(int(c[1].get("reflect", 0)), 0, "1 方没挨反弹")
	t.check(int(c[1].get("attack", 0)) > 0 and int(c[0].get("attack", 0)) > 0, "双方都有原攻击")


static func run_two_sides(t: TestCase) -> void:
	t.begin("MOD-241 · 实战双方反伤：各弹各的，不互相引燃")
	var db := _db()
	var r := _fight(db, [&"studded_leather", &"knife"], [&"studded_leather", &"knife"])
	var res := _check_links(t, r, "双方")
	var refl: Array = res[0]
	var to := [0, 0]
	for x in refl:
		to[int(x["victim"])] += 1
	t.check(to[0] > 0 and to[1] > 0, "双方都挨了反弹（%s）" % [to])
	t.check((res[1] as Dictionary).values().all(func(n: int) -> bool: return n == 1), "每个原攻击只弹一次")
	t.eq(refl.filter(func(x: Dictionary) -> bool: return x["type"] != String(DamageTypes.REFLECT)).size(), 0, "反弹全是 reflect 类型")
	t.check(r.log.all(func(e: BattleEvent) -> bool: return not (e.name == BattleEvent.DAMAGE and String(e.payload.get("type", "")) == String(DamageTypes.REFLECT) and e.get_bool(&"provokes"))), "原始日志：reflect 一律 provokes = false")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-241 · 手搭：环境伤与自伤不弹；同刻两击各弹各的；固定加值照打")
	var db := _db()
	var a := CombatantRuntime.from_spec(_spec(db, [&"knife"], 300.0), 0)
	var b := CombatantRuntime.from_spec(_spec_defs([_flat_leather(db, 3.0)], 300.0), 1)
	var ctx := BattleContext.create(a, b, RandomNumberGenerator.new())
	var hit := StatMath.from_float(10.0)
	DamageResolver.deal(ctx, b, hit, DamageTypes.PHYSICAL, -1, 0, DamagePacket.Route.EFFECT)
	DamageResolver.deal(ctx, b, hit, DamageTypes.PHYSICAL, 1, 0, DamagePacket.Route.EFFECT)
	DamageResolver.deal(ctx, b, hit, DamageTypes.PHYSICAL, 0, 7, DamagePacket.Route.ATTACK)
	DamageResolver.deal(ctx, b, hit, DamageTypes.PHYSICAL, 0, 8, DamagePacket.Route.ATTACK)
	ctx.drain()
	var r := BattleResult.new()
	r.log = ctx.log.duplicate()
	var v := M.rows(r)
	var kinds: Array = (v["rows"] as Array).map(func(x: Dictionary) -> String: return x["kind"])
	t.eq(kinds, ["ownerless", "self", "reflect", "attack", "reflect", "attack"], "环境、自伤不弹；两下攻击各先结一次反弹")
	var rows: Array = v["rows"]
	t.eq([rows[2]["parent"], rows[4]["parent"]], [rows[3]["event"], rows[5]["event"]], "同刻两击：各指自己那一下")
	t.eq([rows[3].get("children", []), rows[5].get("children", [])], [[rows[2]["event"]], [rows[4]["event"]]], "反查：原那一下引出的就是那一下反弹")
	t.eq([int(rows[2]["amount"]), int(rows[4]["amount"])], [StatMath.from_float(3.0), StatMath.from_float(3.0)], "固定加值：每下正好 3 点（出手方没护甲）")
	t.eq(int(rows[2]["uid"]), int(rows[4]["uid"]), "两下反弹出自同一件")


static func _ev(n: StringName, side: int, at: int, payload: Dictionary) -> BattleEvent:
	return BattleEvent.make(n, at, side, payload)


static func run_old_logs(t: TestCase) -> void:
	t.begin("MOD-241 · 旧日志 / 截断：没有父事件标未知；越界、非反弹各有原因")
	var r := BattleResult.new()
	r.log.append(_ev(BattleEvent.DAMAGE, 0, 1000, {"type": "reflect", "amount": 10000, "source_side": 1, "uid": 3}))
	r.log.append(_ev(BattleEvent.DAMAGE, 1, 2000, {"type": "physical", "amount": 50000, "source_side": 0, "direct": true}))
	r.log.append(_ev(BattleEvent.DAMAGE, 0, 3000, {"type": "reflect", "amount": 10000}))
	r.log.append(_ev(BattleEvent.DAMAGE, 0, 3000, {"type": "physical", "amount": 10000, "source_side": 1, DamageResolver.COUNTER: true}))
	t.eq(M.link(r, 0), {"parent": -1, "why": "unknown"}, "下一刻才有攻击：不跨时刻认亲，未知")
	t.eq(M.link(r, 2), {"parent": -1, "why": "unknown"}, "旧日志没写出手方：未知")
	t.eq(M.link(r, 1)["why"], "not_reflect", "不是反弹：not_reflect")
	t.eq(M.link(r, 9)["why"], "bad_index", "越界：bad_index")
	t.eq(M.kind_of(r.log[3]), "counter", "挨打后连带出手：反击")
	t.eq(M.rows(BattleResult.new())["rows"], [], "空日志：没有行")


static func run_replay_and_switch(t: TestCase) -> void:
	t.begin("MOD-241 · 回看一样；关 / 坏值只去关联，分类与原战报不变")
	var db := _db()
	var r := _fight(db, [&"studded_leather", &"knife"], [&"studded_leather", &"knife"])
	var raw := JSON.stringify(r.to_dict())
	var v := M.rows(r)
	var back := BattleResult.from_dict(JSON.parse_string(raw))
	t.eq(M.rows(back)["rows"], v["rows"], "回看（读回）：逐行一样")
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: 1}]:
		var x := M.rows(r, cfg)
		res.append([x["on"], x["why"], (x["rows"] as Array).any(func(y: Dictionary) -> bool: return y.has("parent")),
			(x["rows"] as Array).map(func(y: Dictionary) -> Array: return [y["event"], y["kind"], y["amount"]])])
	t.eq(res.map(func(a: Array) -> Array: return a.slice(0, 3)), [[true, "default", true], [false, "set", false], [false, "bad_value", false]], "开有关联，关 / 坏值没有")
	t.eq([res[1][3], res[2][3]], [res[0][3], res[0][3]], "分类与数值一样")
	t.eq(JSON.stringify(r.to_dict()), raw, "读后原战报不变")
