## MOD-432：品质对通用物品规则效果的逐件对照。
## 原 BattleCompiler.compile 第 6 步对每件调 quality_rules(profile.rules, 品质)：品质 0 只复制规则数组（规则对象和定义同一份），
## 正档逐条 duplicate(false) 再逐个效果 duplicate(false) 交 _quality_effect 加个数；第 2 步 quality_stats 改伤害 / 护甲 / 格挡 / 暴击基础值。
## 这里用一份测试配置的通用定义（每下一条 + 开战一条；施加层数、正 / 负 / 零移轴、固定伤害、读属性伤害、下一击加成、耐力价），
## 同一定义两件分别取零档和正档，经原 compile 编译，逐件对照数值和对象边界；换序、重编、再看原定义不变；
## 固定种子各打一场，按原战斗记录数实战量。不开按件修饰（CompileInput.scoped 留空），不碰 MOD-425 的选品质环节。只读，不改宿主。
class_name Mod432Quality
extends RefCounted

const DEF_ID := &"mod432_gear"
const MARK := &"mod432_mark"
const AX_UP := &"crit_damage"     # 正移轴：对手（无道具，不影响我方伤害）
const AX_DOWN := &"crit_chance"   # 负移轴：对手
const AX_ZERO := &"regen_stamina" # 零移轴：对手
const BASE_DAMAGE := 10.0
const STAMINA := 1.0
const FIX_HIT := 3.0
const FIX_ONCE := 5.0
const PRIME := 2.0
const SEED := 11
const SEC := 4.5


# ---------------------------------------------------------------- 构造

static func mark() -> BuffDef:
	var b := BuffDef.new()
	b.id = MARK
	b.is_debuff = true
	b.stackable = true
	return b


static func shift(axis: StringName, d: int) -> ShiftAxis:
	var e := ShiftAxis.new()
	e.axis = axis
	e.delta = d
	e.target = ShiftAxis.Target.OPPONENT
	return e


static func fixed(n: float) -> DealDamage:
	var e := DealDamage.new()
	e.damage_stat = &""
	e.amount = n
	return e


static func from_stat() -> DealDamage:
	var e := DealDamage.new()
	e.damage_stat = &"damage"
	e.amount = 0.0
	return e


static func apply(buff: BuffDef, n: int) -> ApplyStatus:
	var e := ApplyStatus.new()
	e.buff = buff
	e.stacks = n
	e.target = ApplyStatus.Target.OPPONENT
	return e


static func prime(n: float) -> PrimeNextHit:
	var e := PrimeNextHit.new()
	e.amount = n
	return e


static func _rule(trigger: Trigger, cadence: Cadence, costs: Array, effects: Array) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = trigger
	r.cadence = cadence
	var tc: Array[Cost] = []
	for c in costs:
		tc.append(c)
	r.costs = tc
	var te: Array[CombatEffect] = []
	for e in effects:
		te.append(e)
	r.effects = te
	return r


## 规则 0 = 每下（每秒一次，付 1 耐力）：施加 1 层、+1 / −1 / 0 移轴、固定 3、读属性；
## 规则 1 = 开战一次：施加 2 层、+2 / −2 / 0 移轴、固定 5、固定 0（门槛：0 不加）、下一击 +2
static func make_def() -> ItemDef:
	var buff := mark()
	var cost := ResourceCost.new()
	cost.resource_key = &"stamina"
	cost.amount = STAMINA
	var cd := CooldownCadence.new()
	cd.seconds = 1.0
	var per_hit := _rule(OnSchedule.new(), cd, [cost], [apply(buff, 1), shift(AX_UP, 1), shift(AX_DOWN, -1), shift(AX_ZERO, 0), fixed(FIX_HIT), from_stat()])
	var once := _rule(OnBattleStart.new(), Always.new(), [], [apply(buff, 2), shift(AX_UP, 2), shift(AX_DOWN, -2), shift(AX_ZERO, 0), fixed(FIX_ONCE), fixed(0.0), prime(PRIME)])
	var def := ItemDef.new()
	def.id = DEF_ID
	def.shape = ItemShape.new()
	def.tags = [&"weapon"] as Array[StringName]
	var prof := CombatProfile.new()
	prof.base_stats = {"damage": BASE_DAMAGE}
	prof.rules = [per_hit, once] as Array[AbilityRule]
	def.combat = prof
	return def


# ---------------------------------------------------------------- 读值

static func effect_row(e: CombatEffect) -> Dictionary:
	if e is ApplyStatus:
		return {"kind": "apply", "stacks": (e as ApplyStatus).stacks, "buff": String((e as ApplyStatus).buff.id)}
	if e is ShiftAxis:
		return {"kind": "shift", "axis": String((e as ShiftAxis).axis), "delta": (e as ShiftAxis).delta}
	if e is DealDamage:
		var d := e as DealDamage
		return {"kind": "fixed" if d.damage_stat == &"" else "stat", "amount": d.amount, "stat": String(d.damage_stat)}
	if e is PrimeNextHit:
		return {"kind": "prime", "amount": (e as PrimeNextHit).amount}
	return {"kind": RegistryLookup.class_of(e)}


static func rules_rows(rules: Array) -> Array:
	var out: Array = []
	for r in rules:
		var rr := r as AbilityRule
		var fx: Array = []
		for e in rr.effects:
			fx.append(effect_row(e as CombatEffect))
		var cs: Array = []
		for c in rr.costs:
			if c is ResourceCost:
				cs.append({"res": String((c as ResourceCost).resource_key), "amount": (c as ResourceCost).amount})
		out.append({"trigger": RegistryLookup.class_of(rr.trigger), "effects": fx, "costs": cs})
	return out


## 编译出的这件对定义的对象边界：每条规则 / 每个效果是不是同一对象；costs 数组、cost、扳机、频率、buff 是否共用
static func identity(def: ItemDef, rules: Array) -> Array:
	var out: Array = []
	var orig := def.combat.rules
	for i in rules.size():
		var r := rules[i] as AbilityRule
		var o := orig[i] as AbilityRule
		var fx: Array = []
		var buff_same := true
		for j in r.effects.size():
			fx.append(is_same(r.effects[j], o.effects[j]))
			if r.effects[j] is ApplyStatus:
				buff_same = buff_same and is_same((r.effects[j] as ApplyStatus).buff, (o.effects[j] as ApplyStatus).buff)
		var cost_same := true
		for j in r.costs.size():
			cost_same = cost_same and is_same(r.costs[j], o.costs[j])
		out.append({"rule": is_same(r, o), "effects_array": is_same(r.effects, o.effects), "effects": fx,
			"costs_array": is_same(r.costs, o.costs), "costs": cost_same, "trigger": is_same(r.trigger, o.trigger),
			"cadence": is_same(r.cadence, o.cadence), "buff": buff_same})
	return out


# ---------------------------------------------------------------- 编译

static func _input() -> CompileInput:
	var inp := CompileInput.new()
	var b := CombatantBaseline.new()
	b.base_stats = {"max_hp": 100000.0, "max_stamina": 40.0, "regen_stamina": 0.0, "max_mana": 20.0}
	inp.baseline = b
	return inp


## 按 [param qualities] 的先后摆件（先摆的 uid 小），经原 compile 编译；返回 {spec, items: [{uid, q, rules, ids, damage}]}
static func compile(def: ItemDef, qualities: Array) -> Dictionary:
	var board := GridInventory.new(Vector2i(maxi(1, qualities.size()), 1), 0, false)
	var by_uid: Dictionary = {}
	for i in qualities.size():
		var inst := ItemInstance.create(def)
		inst.set_quality(int(qualities[i]))
		board.place(inst, Vector2i(i, 0), 0)
		by_uid[inst.uid] = inst.quality()
	var spec := BattleCompiler.compile(board, _input())
	var items: Array = []
	for it in spec.items:
		var ci := it as CompiledItem
		items.append({"uid": ci.source_uid, "q": int(by_uid.get(ci.source_uid, -1)), "rules": rules_rows(ci.rules),
			"ids": identity(def, ci.rules), "damage": ci.stats.total_of(BattleStats.DAMAGE), "rule_objs": ci.rules})
	return {"spec": spec, "items": items}


static func of_q(made: Dictionary, q: int) -> Dictionary:
	for it in made["items"]:
		if int(it["q"]) == q:
			return it
	return {}


## 预期：只按卡面的 _quality_effect 规则手算（不调宿主）
static func expect_rows(q: int) -> Array:
	var base := rules_rows(make_def().combat.rules)
	if q <= 0:
		return base
	for r in base:
		for e in r["effects"]:
			match String(e["kind"]):
				"apply":
					e["stacks"] = int(e["stacks"]) + q
				"shift":
					e["delta"] = int(e["delta"]) + (q if int(e["delta"]) >= 0 else -q)
				"fixed":
					if float(e["amount"]) > 0.0:
						e["amount"] = float(e["amount"]) + q
				"prime":
					e["amount"] = float(e["amount"]) + q
	return base


static func expect_damage(q: int) -> int:
	var raw := StatMath.from_float(BASE_DAMAGE)
	if q <= 0:
		return raw
	return int(floor(float(raw) * (1.0 + BattleCompiler.QUALITY_STEP * q)))


# ---------------------------------------------------------------- 固定种子战斗

## 一件、品质 [param q] 打 [param sec] 秒；按原记录：每条 RULE_FIRE 之后到下一条 RULE_FIRE 的对手侧事件归这条规则
static func fight(def: ItemDef, q: int, sec: float = SEC, seed_value: int = SEED) -> Dictionary:
	var board := GridInventory.new(Vector2i(1, 1), 0, false)
	var inst := ItemInstance.create(def)
	inst.set_quality(q)
	board.place(inst, Vector2i(0, 0), 0)
	var me := BattleCompiler.compile(board, _input())
	var foe := BattleCompiler.compile(GridInventory.new(Vector2i(1, 1), 0, false), _input())
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(foe, 1), rng)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	var st0 := (ctx.sides[0] as CombatantRuntime).resources.current(&"stamina")
	BattleSim.run_context(ctx, sec)
	var st1 := (ctx.sides[0] as CombatantRuntime).resources.current(&"stamina")
	var fires := [0, 0]
	var hits: Array = []     # 每下：[{applied, up, down, zero, fixed, stat, crit}]
	var once: Dictionary = {}
	var cur: Dictionary = {}
	var cur_order := -1
	for e in ctx.trace.entries:
		var k := String(e["kind"])
		var d: Dictionary = e["data"]
		if k == BattleTrace.RULE_FIRE and int(e["side"]) == 0 and int(d.get("uid", 0)) == inst.uid:
			cur_order = int(d.get("order", -1))
			cur = {"applied": 0, "up": 0, "down": 0, "zero": 0, "fixed": [], "stat": [], "crit": []}
			if cur_order == 0:
				fires[0] += 1
				hits.append(cur)
			elif cur_order == 1:
				fires[1] += 1
				once = cur
			continue
		if k != BattleTrace.EVENT or cur.is_empty() or int(e["side"]) != 1:
			continue
		var name := String(d["name"])
		var p: Dictionary = d["payload"]
		if name == String(BattleEvent.STATUS_APPLIED) and String(p["buff"]) == String(MARK):
			cur["applied"] = int(cur["applied"]) + int(p["delta"])
		elif name == String(BattleEvent.AXIS_SHIFTED):
			var ax := String(p["axis"])
			var slot := "up" if ax == String(AX_UP) else ("down" if ax == String(AX_DOWN) else "zero")
			cur[slot] = int(cur[slot]) + int(p["delta"])
		elif name == String(BattleEvent.DAMAGE) and int(p.get("uid", 0)) == inst.uid:
			# 规则里固定伤害排在读属性前：一次出手的第一包是固定，第二包是读属性（开战那条只有固定）
			if cur_order == 0 and (cur["fixed"] as Array).size() >= 1:
				(cur["stat"] as Array).append(int(p["raw"]))
				(cur["crit"] as Array).append(bool(p.get("crit", false)))
			else:
				(cur["fixed"] as Array).append(int(p["raw"]))
	var foe_rt := ctx.sides[1] as CombatantRuntime
	return {"q": q, "uid": inst.uid, "fires": fires, "hits": hits, "once": once, "stamina_spent": st0 - st1,
		"mark": foe_rt.stacks_of(MARK), "axes": {"up": foe_rt.axis_stacks(AX_UP), "down": foe_rt.axis_stacks(AX_DOWN), "zero": foe_rt.axis_stacks(AX_ZERO)},
		"damage_stat": me.items[0].stats.total_of(BattleStats.DAMAGE), "crit_mult": me.items[0].stats.total_of(BattleStats.CRIT_DAMAGE)}


# ---------------------------------------------------------------- 汇总

## 全部对照。返回 {checks: [{id, ok, got, want}], fights, compiles}
static func run_all() -> Dictionary:
	var checks: Array = []
	var def := make_def()
	var before := rules_rows(def.combat.rules)
	var before_objs := def.combat.rules.duplicate()

	# 同一定义两件：零档 + 正档
	var pair := compile(def, [0, 2])
	var z := of_q(pair, 0)
	var p := of_q(pair, 2)
	checks.append(_c("q0.rows", z["rules"], expect_rows(0)))
	checks.append(_c("q2.rows", p["rules"], expect_rows(2)))
	checks.append(_c("q0.damage", z["damage"], expect_damage(0)))
	checks.append(_c("q2.damage", p["damage"], expect_damage(2)))
	# 对象边界
	for i in 2:
		var zi: Dictionary = z["ids"][i]
		var pi: Dictionary = p["ids"][i]
		checks.append(_c("q0.r%d.shared_rule" % i, zi["rule"], true))
		checks.append(_c("q0.r%d.shared_effects" % i, (zi["effects"] as Array).all(func(x): return x), true))
		checks.append(_c("q2.r%d.own_rule" % i, pi["rule"], false))
		checks.append(_c("q2.r%d.own_effects" % i, (pi["effects"] as Array).any(func(x): return x), false))
		checks.append(_c("q2.r%d.own_effects_array" % i, pi["effects_array"], false))
		checks.append(_c("q2.r%d.shared_cost" % i, pi["costs"], true))
		checks.append(_c("q2.r%d.shared_trigger" % i, pi["trigger"], true))
		checks.append(_c("q2.r%d.shared_cadence" % i, pi["cadence"], true))
		checks.append(_c("q2.r%d.shared_buff" % i, pi["buff"], true))
	# 零档和正档之间：规则互不相同；buff 同一份
	var zr: Array = z["rule_objs"]
	var pr: Array = p["rule_objs"]
	checks.append(_c("pair.rules_distinct", is_same(zr[0], pr[0]) or is_same(zr[1], pr[1]), false))
	checks.append(_c("pair.buff_shared", is_same((zr[0] as AbilityRule).effects[0].buff, (pr[0] as AbilityRule).effects[0].buff), true))
	checks.append(_c("pair.cost_shared", is_same((zr[0] as AbilityRule).costs[0], (pr[0] as AbilityRule).costs[0]), true))

	# 倒序再编译、正档重编、单件编：数值同上，原定义不动
	var rev := compile(def, [2, 0])
	checks.append(_c("rev.q0.rows", of_q(rev, 0)["rules"], expect_rows(0)))
	checks.append(_c("rev.q2.rows", of_q(rev, 2)["rules"], expect_rows(2)))
	var twice := compile(def, [2, 2])
	checks.append(_c("twice.rows", [twice["items"][0]["rules"], twice["items"][1]["rules"]], [expect_rows(2), expect_rows(2)]))
	checks.append(_c("twice.distinct", is_same(twice["items"][0]["rule_objs"][0], twice["items"][1]["rule_objs"][0]), false))
	var again := compile(def, [0, 2])
	checks.append(_c("again.rows", [of_q(again, 0)["rules"], of_q(again, 2)["rules"]], [expect_rows(0), expect_rows(2)]))
	var q1 := compile(def, [1])
	checks.append(_c("q1.rows", q1["items"][0]["rules"], expect_rows(1)))
	checks.append(_c("def.unchanged", rules_rows(def.combat.rules), before))
	var same_objs := true
	for i in before_objs.size():
		same_objs = same_objs and is_same(before_objs[i], def.combat.rules[i])
	checks.append(_c("def.same_objects", same_objs, true))

	# 零档共用对象的边界：只在一份拷来的定义上试，改编译出的零档规则的层数会写回定义；正档的不会
	var probe := make_def()
	var pz := compile(probe, [0, 2])
	var z_apply := (of_q(pz, 0)["rule_objs"][0] as AbilityRule).effects[0] as ApplyStatus
	var p_apply := (of_q(pz, 2)["rule_objs"][0] as AbilityRule).effects[0] as ApplyStatus
	p_apply.stacks += 10
	var after_p := ((probe.combat.rules[0] as AbilityRule).effects[0] as ApplyStatus).stacks
	z_apply.stacks += 10
	var after_z := ((probe.combat.rules[0] as AbilityRule).effects[0] as ApplyStatus).stacks
	checks.append(_c("boundary.q2_write_isolated", after_p, 1))
	checks.append(_c("boundary.q0_write_leaks", after_z, 11))
	var cost_q2 := (of_q(pz, 2)["rule_objs"][0] as AbilityRule).costs[0] as ResourceCost
	cost_q2.amount += 5.0
	checks.append(_c("boundary.q2_cost_write_leaks", ((probe.combat.rules[0] as AbilityRule).costs[0] as ResourceCost).amount, STAMINA + 5.0))

	# 实战
	var f0 := fight(def, 0)
	var f2 := fight(def, 2)
	for f in [f0, f2]:
		var q := int(f["q"])
		var tag := "fight.q%d" % q
		var hit_fixed := StatMath.from_float(FIX_HIT + (q if q > 0 else 0))
		var once_fixed := StatMath.from_float(FIX_ONCE + (q if q > 0 else 0))
		var prime_raw := StatMath.from_float(PRIME + (q if q > 0 else 0))
		var once: Dictionary = f["once"]
		checks.append(_c(tag + ".once_applied", once.get("applied", -1), 2 + q))
		checks.append(_c(tag + ".once_axes", [once.get("up"), once.get("down"), once.get("zero")], [2 + q, -(2 + q), q]))
		checks.append(_c(tag + ".once_fixed", once.get("fixed"), [once_fixed]))
		var applied_ok := true
		var axes_ok := true
		var fixed_ok := true
		var stat_ok := true
		var stat_seen: Array = []
		for i in (f["hits"] as Array).size():
			var h: Dictionary = f["hits"][i]
			applied_ok = applied_ok and int(h["applied"]) == 1 + q
			axes_ok = axes_ok and [h["up"], h["down"], h["zero"]] == [1 + q, -(1 + q), q]
			fixed_ok = fixed_ok and h["fixed"] == [hit_fixed]
			var want := expect_damage(q) + (prime_raw if i == 0 else 0)
			if (h["crit"] as Array).size() == 1 and not bool(h["crit"][0]):
				stat_ok = stat_ok and h["stat"] == [want]
			stat_seen.append({"raw": h["stat"], "crit": h["crit"], "want_plain": want})
		checks.append(_c(tag + ".hit_applied", applied_ok, true))
		checks.append(_c(tag + ".hit_axes", axes_ok, true))
		checks.append(_c(tag + ".hit_fixed", fixed_ok, true))
		checks.append(_c(tag + ".hit_stat_plain", stat_ok, true))
		checks.append(_c(tag + ".stamina", f["stamina_spent"], StatMath.from_float(STAMINA) * int(f["fires"][0])))
		checks.append(_c(tag + ".fired", int(f["fires"][0]) > 0 and int(f["fires"][1]) == 1, true))
		f["stat_seen"] = stat_seen
	checks.append(_c("fight.same_fires", f0["fires"], f2["fires"]))
	checks.append(_c("fight.def_unchanged", rules_rows(def.combat.rules), before))
	return {"checks": checks, "fights": [f0, f2], "rows": {"q0": z["rules"], "q2": p["rules"]}, "ids": {"q0": z["ids"], "q2": p["ids"]}}


static func _c(id: String, got: Variant, want: Variant) -> Dictionary:
	return {"id": id, "ok": got == want, "got": got, "want": want}


## 开关关 / 非布尔：只停明细
static func look(cfg: Mod432Config) -> Dictionary:
	var why := cfg.why()
	if why != "":
		return {"stopped": why}
	return run_all()
