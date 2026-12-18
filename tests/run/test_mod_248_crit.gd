extends RefCounted
## MOD-248：武器暴击机会与多段实际伤害。真实武器处刑刃（属性段 + 18 点真实伤害段）与它的替身（只改暴击率 0 / 1 / 0.5、
## 或在同一条规则末尾加一段 4 点固定伤）对木桩；同名双件；内部日志逐个核暴击掷骰；缺证据标未知；回看一样；开关只去明细。

const K := preload("res://core/run/mod_248/mod248_keys.gd")
const M := preload("res://core/run/mod_248/mod248_crit.gd")
const ONE := 10000


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["buffs"]).items


## 替身：只换暴击率（定点万分比，<0 = 不改），[param fixed] > 0 时在攻击规则末尾加一段固定伤。原数据不动
static func _variant(db: ItemDatabase, id: StringName, chance: int, fixed: float = 0.0) -> ItemDef:
	var base := db.get_def(id)
	var d := base.duplicate() as ItemDef
	var c := base.combat.duplicate() as CombatProfile
	var stats := base.combat.base_stats.duplicate()
	if chance >= 0:
		stats["crit_chance"] = float(chance) / ONE
	c.base_stats = stats
	var rules: Array[AbilityRule] = []
	for r in base.combat.rules:
		var rule := r as AbilityRule
		if fixed > 0.0 and M.rule_segments(rule).has("stat"):
			rule = rule.duplicate() as AbilityRule
			var effs: Array[CombatEffect] = []
			effs.assign(rule.effects)
			var fx := DealDamage.new()
			fx.amount = fixed
			fx.damage_stat = &""
			effs.append(fx)
			rule.effects = effs
		rules.append(rule)
	c.rules = rules
	d.combat = c
	return d


## [spec, uid → def]
static func _build(defs: Array, hp: float) -> Array:
	var g := GridInventory.new(Vector2i(8, 8), 9600)
	var by_uid := {}
	for d in defs:
		var inst := ItemInstance.create(d)
		var done := false
		for y in g.size.y:
			for x in g.size.x:
				if not done and g.can_place_item(inst, Vector2i(x, y), 0):
					done = g.place(inst, Vector2i(x, y), 0)
		by_uid[inst.uid] = d
	var b := CombatantBaseline.with_hp(hp)
	b.base_stats["regen_stamina"] = 30.0
	b.base_stats["max_stamina"] = 200.0
	return [BattleCompiler.compile(g, CompileInput.of(b)), by_uid]


static func _info(spec: CombatantSpec, by_uid: Dictionary) -> Dictionary:
	var rt := CombatantRuntime.from_spec(spec, 0)
	var out := {}
	for uid in by_uid:
		out[uid] = {"def": by_uid[uid], "chance": rt.item_stat(uid, BattleStats.CRIT_CHANCE, BattleStats.default_base(BattleStats.CRIT_CHANCE)),
			"crit_mult": rt.item_stat(uid, BattleStats.CRIT_DAMAGE, BattleStats.default_base(BattleStats.CRIT_DAMAGE)), "plain": rt.crit_plain}
	return out


## [结果, 明细, 内部日志]
static func _fight(defs: Array, p_seed: int = 2481) -> Array:
	var a := _build(defs, 400.0)
	var b := _build([], 3000.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var trace := BattleTrace.new()
	var r := BattleSim.run(a[0], b[0], rng, 60.0, null, trace)
	return [r, M.read(r, _info(a[0], a[1]), trace), trace]


static func _stat(v: Dictionary) -> Array:
	var out: Array = []
	for f in v["fires"]:
		for p in f["packets"]:
			if p["seg"] == "stat":
				out.append(p)
	return out


static func _all(v: Dictionary) -> Array:
	var out: Array = []
	for f in v["fires"]:
		out.append_array(f["packets"])
	return out


static func _segs(v: Dictionary) -> Array:
	return _all(v).map(func(p: Dictionary) -> String: return p["seg"])


static func run_chances(t: TestCase) -> void:
	t.begin("MOD-248 · 真实处刑刃与替身：暴击率 0 / 1 / 0.5，属性段与真实伤害段分开，掷骰逐个对上")
	var db := _db()
	t.eq(M.item_segments(db.get_def(&"execution_blade"))[0], ["stat", "pure"], "处刑刃一击两段：属性 + 真实伤害")
	var zero := _fight([_variant(db, &"execution_blade", 0)])
	var full := _fight([_variant(db, &"execution_blade", ONE)])
	var mid := _fight([_variant(db, &"execution_blade", 5000)])
	var real := _fight([db.get_def(&"execution_blade")])
	for c in [[zero, "0"], [full, "1"], [mid, "0.5"], [real, "原版"]]:
		var v: Dictionary = c[0][1]
		t.check((v["fires"] as Array).size() >= 3, "%s：出手 %d 次" % [c[1], (v["fires"] as Array).size()])
		var segs := _segs(v)
		t.check(segs.all(func(x: String) -> bool: return x != "unknown"), "%s：每个包都对上规则段（%s）" % [c[1], segs.slice(0, 5)])
		t.check(_all(v).filter(func(p: Dictionary) -> bool: return p["seg"] == "pure").all(func(p: Dictionary) -> bool: return p["crit"] == false and p["rolled"] == false and int(p["raw"]) == 18 * ONE), "%s：真实伤害段 18 点、不掷不暴" % c[1])
		t.eq(v["rolls"]["mismatch"], 0, "%s：事件暴击位与掷骰结果逐个一致" % c[1])
		t.eq(int(v["rolls"]["used"]) + int(v["rolls"]["orphan"]), int(v["rolls"]["seen"]), "%s：掷骰 = 对上的 %d + 没有看得见伤害的 %d" % [c[1], v["rolls"]["used"], v["rolls"]["orphan"]])
	t.check(_stat(zero[1]).all(func(p: Dictionary) -> bool: return p["crit"] == false), "率 0：全不暴")
	t.check(_stat(full[1]).all(func(p: Dictionary) -> bool: return p["crit"] == true), "率 1：全暴")
	t.eq([zero[1]["rolls"]["seen"], full[1]["rolls"]["seen"]], [0, 0], "率 0 / 1：一次随机数都不消耗")
	var ms := _stat(mid[1])
	t.eq(mid[1]["rolls"]["used"], ms.size(), "率 0.5：每个看得见的属性段都对上一次掷骰（%d）" % ms.size())
	t.check(ms.any(func(p: Dictionary) -> bool: return p["crit"] == true) and ms.any(func(p: Dictionary) -> bool: return p["crit"] == false), "率 0.5：有暴有不暴")
	var z0: Dictionary = _stat(zero[1])[0]
	var f0: Dictionary = _stat(full[1])[0]
	t.eq(int(f0["added_raw"]), int(f0["raw"]) - int(z0["raw"]), "暴击加的原始值（倒推 %d）= 同一下暴与不暴的实际差" % int(f0["added_raw"]))
	t.check(int(f0["amount"]) > int(z0["amount"]), "实际扣血：暴的那下更多（%d > %d）" % [int(f0["amount"]), int(z0["amount"])])
	t.check(_stat(zero[1]).all(func(p: Dictionary) -> bool: return int(p["added_raw"]) == 0), "不暴：加的为 0")


static func run_fixed_and_twins(t: TestCase) -> void:
	t.begin("MOD-248 · 固定段不暴击；同名双件各掷各的")
	var db := _db()
	var fx := _fight([_variant(db, &"execution_blade", ONE, 4.0)])
	var v: Dictionary = fx[1]
	t.eq(_segs(v).slice(0, 3), ["stat", "pure", "fixed"], "加了固定段：第一次出手三段按规则顺序对上")
	t.check(_segs(v).all(func(x: String) -> bool: return x != "unknown"), "全场每个包都对上")
	var fixed := _all(v).filter(func(p: Dictionary) -> bool: return p["seg"] == "fixed")
	t.check(fixed.size() > 0 and fixed.all(func(p: Dictionary) -> bool: return p["crit"] == false and p["rolled"] == false and int(p["raw"]) == 4 * ONE), "固定段 4 点：不暴不掷（%d 段）" % fixed.size())
	t.check(_stat(v).all(func(p: Dictionary) -> bool: return p["crit"] == true), "率 1：属性段全暴")
	var twin_def := _variant(db, &"execution_blade", 5000)
	var tw := _fight([twin_def, twin_def])
	var uids := {}
	for f in tw[1]["fires"]:
		uids[f["uid"]] = true
	t.eq(uids.size(), 2, "同名双件：两个来源实例各自出手")
	t.eq(tw[1]["rolls"]["mismatch"], 0, "两件交错掷骰：逐个仍对上")
	t.eq(tw[1]["rolls"]["used"], _stat(tw[1]).size(), "两件的属性段每段一掷")
	var tot := M.totals(tw[1], 0)
	t.eq([tot["stat"], tot["pure"], tot["unknown"]], [_stat(tw[1]).size(), _all(tw[1]).filter(func(p: Dictionary) -> bool: return p["pure"]).size(), 0], "合计：按段计数，没有未知")


static func run_unknown(t: TestCase) -> void:
	t.begin("MOD-248 · 缺证据：旧事件没有暴击位、不认识的道具、没给内部日志")
	var r := BattleResult.new()
	r.log.append(BattleEvent.make(BattleEvent.ITEM_FIRED, 1000, 0, {"uid": 9}))
	r.log.append(BattleEvent.make(BattleEvent.DAMAGE, 1000, 1, {"type": "physical", "raw": 50000, "amount": 50000, "source_side": 0, "uid": 9}))
	var v := M.read(r, {})
	var p: Dictionary = v["fires"][0]["packets"][0]
	t.eq([p["crit"], p["seg"], p["rolled"]], ["unknown", "unknown", "unknown"], "没有暴击位 / 不认识的道具：都标未知")
	t.eq(M._assign([{"pure": false}, {"pure": false}], [["stat", "pure"]]), ["unknown", "unknown"], "包与规则段式对不上：从那里起标未知")
	t.eq(M._assign([{"pure": false}, {"pure": true}, {"pure": false}], [["stat", "pure"], ["stat"]]), ["stat", "pure", "stat"], "一次出手后接追击：两条规则依次对上")
	t.eq(v["rolls"], {}, "没给内部日志：不核掷骰")
	t.eq(M.read(BattleResult.new(), {})["fires"], [], "空日志：没有出手")


static func run_replay_and_switch(t: TestCase) -> void:
	t.begin("MOD-248 · 回看一样；关 / 坏值只去明细，不掷骰、原战报不变")
	var db := _db()
	var a := _build([_variant(db, &"execution_blade", 5000)], 400.0)
	var b := _build([], 3000.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2481
	var r := BattleSim.run(a[0], b[0], rng, 60.0)
	var after := rng.state
	var raw := JSON.stringify(r.to_dict())
	var info := _info(a[0], a[1])
	var v := M.read(r, info)
	var back := BattleResult.from_dict(JSON.parse_string(raw))
	t.eq(M.read(back, info)["fires"], v["fires"], "回看（读回）：逐段一样")
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: "on"}]:
		var x := M.read(r, info, null, cfg)
		res.append([x["on"], x["why"], x.has("fires")])
	t.eq(res, [[true, "default", true], [false, "set", false], [false, "bad_value", false]], "开有明细，关 / 坏值没有")
	t.eq([JSON.stringify(r.to_dict()), rng.state], [raw, after], "读后原战报与随机数状态都不变")
