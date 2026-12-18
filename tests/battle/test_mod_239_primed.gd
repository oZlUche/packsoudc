## MOD-239 下一击加成的来源与消耗时点（[Mod239Config] [Mod239Tap] [Mod239Primed] [Mod239Run]），真实阔剑 / 小刀，
## 原编译 + 原 BattleSim.run_context：蓄力、重复触发（不叠）、取用、实际伤害分开；两把同名阔剑不串用；固定伤害 / 真实伤害不取；
## 同一笔两个从属性取伤害的效果只取一次；跨场重置；预览 peek 不消耗；关查询时事件序列与战果相同。
extends RefCounted

const P := preload("res://tests/battle/test_p04_call.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _baseline() -> CombatantBaseline:
	var b := CombatantBaseline.new()
	b.base_stats = {"max_hp": 5000.0, "max_stamina": 1000.0, "regen_stamina": 0.0, "crit_chance": 0.0}
	return b


## defs 竖着从左到右放（每件占一列）
static func _board(defs: Array) -> Dictionary:
	ItemInstance.reset_uid_counter()
	var g := GridInventory.new(Vector2i(maxi(1, defs.size()), 3), 0, false)
	var uids: Array[int] = []
	for i in defs.size():
		# 不暴击：取用那一下的 raw 才能直接对数（真实阔剑 / 小刀的数值、规则不动）
		var d := (defs[i] as ItemDef).duplicate(true) as ItemDef
		d.combat.base_stats["crit_chance"] = 0.0
		var inst := ItemInstance.create(d)
		g.place(inst, Vector2i(i, 0), 0)
		uids.append(inst.uid)
	return {"board": g, "uids": uids}


static func _ctx(g: GridInventory, seed_value: int = 5) -> BattleContext:
	var inp := CompileInput.new()
	inp.baseline = _baseline()
	var me := BattleCompiler.compile(g, inp)
	var foe_in := CompileInput.new()
	foe_in.baseline = _baseline()
	var foe := BattleCompiler.compile(GridInventory.new(Vector2i(1, 1), 0, false), foe_in)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(foe, 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	return ctx


static func _kinds(rows: Array) -> Array[String]:
	var out: Array[String] = []
	for r in rows:
		out.append(String(r["kind"]))
	return out


static func _sig(ctx: BattleContext) -> Array:
	var out: Array = []
	for e in ctx.log:
		var ev := e as BattleEvent
		out.append([String(ev.name), ev.time, ev.side, JSON.stringify(ev.payload)])
	return out


static func run_config(t: TestCase) -> void:
	t.begin("MOD-239 · 开关：缺省开，关 / 非布尔只停查询，未知键留着，存读")
	t.eq(Mod239Config.from({}).why(), "", "缺省开")
	t.eq(Mod239Config.from({"prime.detail": false}).why(), "off", "关")
	t.eq(Mod239Config.from({"prime.detail": 2}).why(), "invalid", "非布尔")
	t.eq(Mod239Run.restore(Mod239Run.save(Mod239Config.from({"prime.detail": false}))).why(), "off", "存读")
	t.eq(Mod239Run.restore({}).why(), "", "旧档：开")


static func run_knife_sword(t: TestCase) -> void:
	t.begin("MOD-239 · 小刀 + 阔剑：小刀出手给阔剑蓄 +2，再触发不叠（repeat），阔剑从属性取伤害那一下取走；raw = 13 + 2")
	var db := _db()
	var b := _board([db.get_def(&"knife"), db.get_def(&"broadsword")])
	var ctx := _ctx(b["board"])
	var sword: int = b["uids"][1]
	var out := Mod239Primed.fight(ctx, 3.05)
	var tap: Mod239Tap = out["tap"]
	var rows := Mod239Primed.of_item(tap, 0, sword)
	t.check(rows.size() >= 4, "阔剑有蓄力与取用行（%d）" % rows.size())
	var knife_kinds := _kinds(Mod239Primed.of_item(tap, 0, b["uids"][0]))
	t.check(knife_kinds.size() > 0, "小刀出手也按命中记行（%d）" % knife_kinds.size())
	t.eq(knife_kinds.filter(func(k: String) -> bool: return k != "empty"), [], "小刀自己从没攒着：只有 empty 行")
	var ks := _kinds(rows)
	t.eq(ks.filter(func(k: String) -> bool: return k == "other"), [], "没有对不上来源的变化")
	t.check(ks.has("prime") and ks.has("repeat") and ks.has("take"), "蓄力、重复、取用都有（%s）" % [ks])
	for r in rows:
		if String(r["kind"]) == "prime":
			t.eq([int(r["before"]), int(r["after"])], [0, 2 * StatMath.ONE], "蓄力：0 → 2")
		elif String(r["kind"]) == "repeat":
			t.eq([int(r["before"]), int(r["after"])], [2 * StatMath.ONE, 2 * StatMath.ONE], "重复：不叠，仍 2")
		elif String(r["kind"]) == "take":
			t.eq(int(r["after"]), 0, "取用：清零")
			t.eq(int((r["damage"] as Dictionary).get("raw", -1)), 15 * StatMath.ONE, "这一下 raw = 13 + 2")
		elif String(r["kind"]) == "empty":
			t.eq(int((r["damage"] as Dictionary).get("raw", -1)), 13 * StatMath.ONE, "没攒着：raw = 13")
	var sm: Dictionary = Mod239Primed.summary(tap)[0][sword]
	t.eq(int(sm["bonus"]), int(sm["take"]) * 2 * StatMath.ONE, "取走合计 = 次数 × 2")
	# 按出手定位：每个取用行的 fire_seq 是阔剑那次出手事件
	for r in rows:
		if String(r["kind"]) != "take":
			continue
		var ev: BattleEvent = null
		for e in ctx.log:
			if (e as BattleEvent).seq == int(r["fire_seq"]):
				ev = e
		t.check(ev != null and ev.name == BattleEvent.ITEM_FIRED and ev.get_int(&"uid") == sword, "fire_seq 指向阔剑的出手事件")
		t.eq(Mod239Primed.at_fire(tap, int(r["fire_seq"])), [r], "按出手查回这一行")
		break


static func run_twins(t: TestCase) -> void:
	t.begin("MOD-239 · 两把同名阔剑：互相蓄力，各记各的 uid，不串用；取走的都是自己那份")
	var db := _db()
	var b := _board([db.get_def(&"broadsword"), db.get_def(&"broadsword")])
	var ctx := _ctx(b["board"])
	var tap: Mod239Tap = Mod239Primed.fight(ctx, 4.05)["tap"]
	for uid in b["uids"]:
		var rows := Mod239Primed.of_item(tap, 0, uid)
		var level := 0
		for r in rows:
			t.eq(int(r["before"]), level, "%d：行前值 = 自己上次留下的（%s）" % [uid, r["kind"]])
			level = int(r["after"])
		t.check(_kinds(rows).has("take"), "%d 取用过" % uid)
		t.eq(_kinds(rows).filter(func(k: String) -> bool: return k == "other"), [], "%d 没有串来的变化" % uid)


static func run_fixed_pure(t: TestCase) -> void:
	t.begin("MOD-239 · 固定伤害 / 真实伤害不取：攒着的留着；下一次从属性取伤害才取")
	var db := _db()
	var prime_rule := P._rule(OnItemFired.new(), 0.0, [PrimeNextHit.new()])
	var fixed := DealDamage.new()
	fixed.damage_stat = &""
	fixed.amount = 5.0
	var pure := DealDamage.new()
	pure.pure = true
	var probe := P._def(&"probe_fixed", [P._rule(OnSchedule.new(), 1.0, [fixed, pure]), prime_rule])
	probe.combat.base_stats = {"damage": 7.0}
	var b := _board([db.get_def(&"knife"), probe])
	var ctx := _ctx(b["board"])
	var tap: Mod239Tap = Mod239Primed.fight(ctx, 2.05)["tap"]
	var rows := Mod239Primed.of_item(tap, 0, b["uids"][1])
	var ks := _kinds(rows)
	t.check(ks.has("prime"), "蓄上了（%s）" % [ks])
	t.check(not ks.has("take") and not ks.has("empty"), "固定 / 真实那一下不算取值")
	t.eq(Mod239Primed.peek(ctx.sides[0], b["uids"][1]), 2 * StatMath.ONE, "战后还攒着 2")


static func run_once_per_hit(t: TestCase) -> void:
	t.begin("MOD-239 · 同一笔两个从属性取伤害的效果：只取一次（第一包 +2，第二包原值）")
	var db := _db()
	var prime_rule := P._rule(OnItemFired.new(), 0.0, [PrimeNextHit.new()])
	var twice := P._def(&"probe_twice", [P._rule(OnSchedule.new(), 1.0, [DealDamage.new(), DealDamage.new()]), prime_rule])
	twice.combat.base_stats = {"damage": 7.0}
	var b := _board([db.get_def(&"knife"), twice])
	var ctx := _ctx(b["board"])
	var tap: Mod239Tap = Mod239Primed.fight(ctx, 1.05)["tap"]
	var take: Dictionary = {}
	for r in Mod239Primed.of_item(tap, 0, b["uids"][1]):
		if String(r["kind"]) == "take":
			take = r
	t.check(not take.is_empty(), "有一次取用")
	var raws: Array = []
	for e in ctx.log:
		var ev := e as BattleEvent
		if ev.name == BattleEvent.DAMAGE and int(ev.payload.get("uid", 0)) == int(b["uids"][1]) and int(ev.payload.get("source_side", -1)) == 0:
			raws.append(StatMath.to_int(int(ev.payload.get("raw", 0))))
	t.eq(raws.slice(0, 2), [9, 7], "第一包 7 + 2，第二包 7")


static func run_reset_peek(t: TestCase) -> void:
	t.begin("MOD-239 · 跨场重置、peek 不消耗：一场打完攒着的，下一场同一套从 0 起；peek 两次值不变")
	var db := _db()
	var b := _board([db.get_def(&"knife"), db.get_def(&"broadsword")])
	var ctx := _ctx(b["board"])
	Mod239Primed.fight(ctx, 1.25)
	var sword: int = b["uids"][1]
	var left := Mod239Primed.peek(ctx.sides[0], sword)
	t.eq(left, 2 * StatMath.ONE, "1.2 秒小刀出手后阔剑攒着 2（还没出下一下）")
	t.eq(Mod239Primed.peek(ctx.sides[0], sword), left, "peek 再看：不消耗")
	var next := _ctx(b["board"])
	t.eq(Mod239Primed.peek(next.sides[0], sword), 0, "下一场从 0 起")


static func run_off_same(t: TestCase) -> void:
	t.begin("MOD-239 · 关查询：不挂旁听；事件序列、双方生命与胜负与开着时逐条相同；已有回放 trace 时不覆盖")
	var db := _db()
	var b := _board([db.get_def(&"knife"), db.get_def(&"broadsword"), db.get_def(&"broadsword")])
	var on := _ctx(b["board"])
	var r_on := Mod239Primed.fight(on, 4.05)
	var off := _ctx(b["board"])
	var r_off := Mod239Primed.fight(off, 4.05, Mod239Config.from({"prime.detail": false}))
	t.eq(r_off["tap"], null, "关：没挂")
	t.eq(_sig(off), _sig(on), "事件序列逐条相同（%d 条）" % on.log.size())
	t.eq((r_off["result"] as BattleResult).winner, (r_on["result"] as BattleResult).winner, "胜负相同")
	t.eq(StatMath.to_int(off.sides[1].resources.current(BattleStats.RES_HP)), StatMath.to_int(on.sides[1].resources.current(BattleStats.RES_HP)), "对手生命相同")
	var bad := _ctx(b["board"])
	t.eq(Mod239Primed.fight(bad, 1.0, Mod239Config.from({"prime.detail": "x"}))["tap"], null, "非布尔：不挂")
	var traced := _ctx(b["board"])
	var orig := BattleTrace.new()
	traced.trace = orig
	t.eq(Mod239Primed.fight(traced, 1.0)["tap"], null, "已有 trace：不挂、不覆盖")
	t.check(traced.trace == orig, "原 trace 还在")
