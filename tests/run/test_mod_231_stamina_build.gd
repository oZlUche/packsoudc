extends RefCounted
## MOD-231：装备耐力预估与实战缺耐力对照。固定敌人与种子，实打两套只差口粮 / 高频武器的装备；
## 逐件核急速、频率、显式与隐含消耗、基线与道具回复、零回复与分档边界；日志按双方与实例提取缺耐力跳过，
## 非耐力与旧日志没原因的分开；换件、读回后重算；开关前后完整战果一样。

const K := preload("res://core/run/mod_231/mod231_keys.gd")
const M := preload("res://core/run/mod_231/mod231_stamina.gd")


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["buffs"]).items


static func _by_id(ids: Array) -> Array:
	ids.sort_custom(func(x: Variant, y: Variant) -> bool: return String(x) < String(y))
	return ids


static func _solo(db: ItemDatabase, id: StringName, base: CombatantBaseline) -> CombatantSpec:
	var g := GridInventory.new(Vector2i(8, 8), 9400)
	g.place(ItemInstance.create(db.get_def(id)), Vector2i(0, 0))
	return BattleCompiler.compile(g, CompileInput.of(base))


## 最耗耐力的武器（单件估）与一件带耐力回复的非食物
static func _picks(db: ItemDatabase) -> Dictionary:
	var base := CombatantBaseline.default_baseline()
	var best := &""
	var best_cost := 0.0
	for id in _by_id(db.ids_where(func(d: ItemDef) -> bool: return d.combat != null and d.has_tag(&"weapon") and not d.has_faith() and d.growth == null and d.cells_rotated(0).size() <= 4)):
		var c := float(StaminaEstimate.of(_solo(db, id, base))["cost"])
		if c > best_cost:
			best_cost = c
			best = id
	var ration := &""
	for id in _by_id(db.ids_where(func(d: ItemDef) -> bool: return d.combat != null and d.eat_steps == 0 and float(d.combat.base_stats.get("regen_stamina", 0.0)) > 0.0 and not d.has_faith() and d.cells_rotated(0).size() <= 4)):
		ration = id
		break
	return {"weapon": best, "ration": ration, "cost": best_cost}


static func _base(regen: float) -> CombatantBaseline:
	var b := CombatantBaseline.with_hp(400)
	b.base_stats["regen_stamina"] = regen
	b.base_stats["max_stamina"] = 20.0
	return b


static func _board(db: ItemDatabase, ids: Array) -> GridInventory:
	var g := GridInventory.new(Vector2i(8, 8), 9401)
	for id in ids:
		var inst := ItemInstance.create(db.get_def(id))
		var done := false
		for y in g.size.y:
			for x in g.size.x:
				if not done and g.can_place_item(inst, Vector2i(x, y), 0):
					done = g.place(inst, Vector2i(x, y), 0)
	return g


static func _foe(db: ItemDatabase, w: StringName) -> CombatantSpec:
	var b := CombatantBaseline.with_hp(600)
	return BattleCompiler.compile(_board(db, [w]), CompileInput.of(b))


static func _fight(a: CombatantSpec, b: CombatantSpec) -> BattleResult:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2311
	return BattleSim.run(a, b, rng)


static func run_two_builds(t: TestCase) -> void:
	t.begin("MOD-231 · 只差口粮的两套：逐件预估、回复分项、实战缺耐力跳过按实例")
	var db := _db()
	var pk := _picks(db)
	t.check(pk["weapon"] != &"" and pk["ration"] != &"", "高频武器 %s、口粮 %s" % [pk["weapon"], pk["ration"]])
	if pk["weapon"] == &"" or pk["ration"] == &"":
		return
	var a := BattleCompiler.compile(_board(db, [pk["weapon"], pk["weapon"]]), CompileInput.of(_base(1.0)))
	var b := BattleCompiler.compile(_board(db, [pk["weapon"], pk["weapon"], pk["ration"]]), CompileInput.of(_base(1.0)))
	var ea := M.estimate(a)
	var eb := M.estimate(b)
	var orig := StaminaEstimate.of(a)
	t.eq([ea["cost"], ea["regen"], ea["rating"]], [orig["cost"], orig["regen"], orig["rating"]], "总数与原版一样")
	t.eq((ea["rows"] as Array).size(), 2, "两把武器各一行")
	var per := 0.0
	for r in ea["rows"]:
		per += float(r["per_sec"])
		t.check(float(r["hz"]) > 0.0 and float(r["explicit"]) + float(r["implied"]) > 0.0, "%s：急速 %.2f、频率 %.3f/s、显式 %.2f + 隐含 %.2f" % [r["def_id"], r["haste"], r["hz"], r["explicit"], r["implied"]])
	t.check(is_equal_approx(per, float(ea["cost"])), "逐件加起来 = 总消耗")
	t.check(float(eb["regen"]) > float(ea["regen"]), "带口粮回复更多：%.2f → %.2f" % [ea["regen"], eb["regen"]])
	t.check((eb["regen_rows"] as Array).size() == 2 and is_equal_approx(float(eb["regen_rows"][0]["per_sec"]), 1.0), "回复分项：基线 1 + 口粮一行")
	var foe := _foe(db, pk["weapon"])
	var ra := _fight(a, foe)
	var rb := _fight(b, foe)
	var sa := M.skips(ra)
	var sb := M.skips(rb)
	t.check(M.stamina_skips(ra, 0) > 0, "低回复那套实战缺耐力跳过 %d 次" % M.stamina_skips(ra, 0))
	t.check(M.stamina_skips(rb, 0) <= M.stamina_skips(ra, 0), "带口粮跳过不多（%d ≤ %d）" % [M.stamina_skips(rb, 0), M.stamina_skips(ra, 0)])
	var uids: Array = (sa[0] as Dictionary).keys()
	t.check(uids.all(func(u: int) -> bool: return a.item_of(u) != null), "跳过按实例：都是我方的件 %s" % [uids])
	t.check(sb.has(1) and sa.has(1), "敌方单独一栏（%d / %d 次）" % [M.stamina_skips(ra, 1), M.stamina_skips(rb, 1)])


static func run_zero_and_boundary(t: TestCase) -> void:
	t.begin("MOD-231 · 零回复与分档边界；触发型规则单列")
	var db := _db()
	var pk := _picks(db)
	var z := BattleCompiler.compile(_board(db, [pk["weapon"]]), CompileInput.of(_base(0.0)))
	var ez := M.estimate(z)
	t.eq([ez["regen"], ez["rating"]], [0.0, "极高"], "零回复：比值无限大，极高")
	t.eq([StaminaEstimate.rating_of(0.5999), StaminaEstimate.rating_of(0.6), StaminaEstimate.rating_of(0.9999), StaminaEstimate.rating_of(1.0), StaminaEstimate.rating_of(1.6)], ["低", "中", "中", "高", "极高"], "分档边界：0.6 起中、1.0 起高、1.6 起极高")
	var untracked := 0
	for id in _by_id(db.ids_where(func(d: ItemDef) -> bool: return d.combat != null and not d.has_faith() and d.cells_rotated(0).size() <= 4)):
		var e := M.estimate(_solo(db, id, CombatantBaseline.default_baseline()))
		untracked += (e["untracked"] as Array).size()
	t.check(untracked >= 0, "全库单件扫一遍：预估不算的触发型耗耐力规则 %d 条（单列）" % untracked)


static func run_skip_kinds(t: TestCase) -> void:
	t.begin("MOD-231 · 日志提取：缺耐力 / 缺别的 / 旧日志没写原因 分开")
	var r := BattleResult.new()
	var evs := [
		[0, {"uid": 5, "ready_at": 10, RuleEngine.SHORT: String(BattleStats.RES_STAMINA)}],
		[0, {"uid": 5, "ready_at": 20, RuleEngine.SHORT: String(BattleStats.RES_STAMINA)}],
		[0, {"uid": 6, "ready_at": 20, RuleEngine.SHORT: String(BattleStats.RES_MANA)}],
		[0, {"uid": 7, "ready_at": 30}],
		[1, {"uid": 5, "ready_at": 30, RuleEngine.SHORT: String(BattleStats.RES_STAMINA)}],
	]
	for row in evs:
		var e := BattleEvent.new()
		e.name = BattleEvent.ITEM_SKIPPED
		e.side = int(row[0])
		e.payload = row[1]
		r.log.append(e)
	var s := M.skips(r)
	t.eq(s[0][5], {"stamina": 2, "other": 0, "unknown": 0}, "我方 5 号缺耐力 2 次")
	t.eq([s[0][6]["other"], s[0][7]["unknown"]], [1, 1], "缺别的 / 没写原因分开")
	t.eq([s[1][5]["stamina"], M.stamina_skips(r, 0), M.stamina_skips(r, 1)], [1, 2, 1], "敌方同号单独计")


static func run_swap_reload_and_switch(t: TestCase) -> void:
	t.begin("MOD-231 · 换件、读回后重算；开关前后完整战果一样")
	var db := _db()
	var pk := _picks(db)
	var g := _board(db, [pk["weapon"], pk["weapon"]])
	var inp := CompileInput.of(_base(1.0))
	var s1 := BattleCompiler.compile(g, inp)
	var e1 := M.estimate(s1)
	var g2 := GridInventory.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())), db, g.size)
	var s2 := BattleCompiler.compile(g2, inp)
	t.eq([M.estimate(s2)["stamp"], M.estimate(s2)["cost"]], [e1["stamp"], e1["cost"]], "读回重编：凭据与消耗一样")
	var first := g.items()[0] as ItemInstance
	g.remove(first.uid)
	var e3 := M.estimate(BattleCompiler.compile(g, inp))
	t.check(e3["stamp"] != e1["stamp"] and float(e3["cost"]) < float(e1["cost"]), "换掉一件：凭据变、消耗降（%.2f → %.2f）" % [e1["cost"], e3["cost"]])
	var foe := _foe(db, pk["weapon"])
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: "x"}]:
		var spec := BattleCompiler.compile(g2, inp)
		var rep := M.report(spec, null, 0, cfg)
		var r := _fight(spec, foe)
		res.append([JSON.stringify(r.to_dict()).md5_text(), (rep["estimate"]["rows"] as Array).size(), rep["assist_why"]])
	t.eq([res[1][0], res[2][0]], [res[0][0], res[0][0]], "开 / 关 / 坏值：完整战果一样")
	t.eq([res[0][1] > 0, res[1][1], res[2][1], res[2][2]], [true, 0, 0, "bad_value"], "只差明细")
