## MOD-423：概率条件短路与战斗随机序列。
## 原 ChanceCondition.can_pay 在 RuleEngine.unpaid 里逐笔掷骰（钳制 0..100、掷 1..100、≤ need 放行），第一笔付不起就停；
## 停之前掷过的骰子已经推进了随机流。这里用测试配置的一件「每秒自主一下」的道具走正式入口（棋盘 → 编译 → 固定种子战斗），
## 只读原战斗记录（rng / rule_fire / rule_skip），在独立的随机副本里按同样的消耗顺序算预期，逐次对照：条件顺序、首次失败、
## 实际掷骰、后续随机值、是否出手。不在原战斗里重掷；单笔探针只读 rng 状态、在副本里看下一个值。
class_name Mod423Chance
extends RefCounted

const ITEM := &"mod423_item"
const UNIT := 1.0


# ---------------------------------------------------------------- 构造

## 消耗写法：["c", 百分比] = 概率条件；["s", 耐力] = 耐力消耗
static func costs_of(specs: Array) -> Array[Cost]:
	var out: Array[Cost] = []
	for s: Array in specs:
		if String(s[0]) == "c":
			var c := ChanceCondition.new()
			c.percent = int(s[1])
			out.append(c)
		else:
			var r := ResourceCost.new()
			r.resource_key = BattleStats.RES_STAMINA
			r.amount = float(s[1])
			out.append(r)
	return out


static func item(specs: Array, cd: float = 1.0) -> ItemDef:
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var c := CooldownCadence.new()
	c.seconds = cd
	r.cadence = c
	var hit := DealDamage.new()
	hit.damage_stat = &""
	hit.amount = UNIT
	var te: Array[CombatEffect] = [hit]
	r.effects = te
	r.costs = costs_of(specs)
	var def := ItemDef.new()
	def.id = ITEM
	def.shape = ItemShape.new()
	def.tags = [&"weapon"] as Array[StringName]
	var prof := CombatProfile.new()
	var rules: Array[AbilityRule] = [r]
	prof.rules = rules
	def.combat = prof
	return def


static func _baseline(stamina: float) -> CombatantBaseline:
	var b := CombatantBaseline.new()
	b.base_stats = {"max_hp": 1000.0, "max_stamina": stamina, "regen_stamina": 0.0, "max_mana": 20.0}
	return b


## 固定种子的上下文（我方一件道具，对方空棋盘），带原战斗记录
static func context(specs: Array, seed_value: int, stamina: float) -> Dictionary:
	var board := GridInventory.new(Vector2i(1, 1), 0, false)
	var inst := ItemInstance.create(item(specs))
	board.place(inst, Vector2i(0, 0), 0)
	var inp := CompileInput.new()
	inp.baseline = _baseline(stamina)
	var me := BattleCompiler.compile(board, inp)
	var foe_in := CompileInput.new()
	foe_in.baseline = _baseline(stamina)
	var foe := BattleCompiler.compile(GridInventory.new(Vector2i(1, 1), 0, false), foe_in)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(foe, 1), rng)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	return {"ctx": ctx, "uid": inst.uid}


## 独立随机副本：同种子、同状态，不碰原上下文的随机流
static func copy_rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	var c := RandomNumberGenerator.new()
	c.seed = rng.seed
	c.state = rng.state
	return c


static func first_rolls(seed_value: int, n: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var out: Array = []
	for i in n:
		out.append(r.randi_range(1, 100))
	return out


# ---------------------------------------------------------------- 预期（独立副本）

## 按消耗顺序走一遍：概率条件从副本取数，耐力按 have 比；返回 {rolls, fail (下标 / "total" / -1), fire, spent}
static func expect_once(specs: Array, ind: RandomNumberGenerator, have: int) -> Dictionary:
	var rolls: Array = []
	var total := 0
	var n := 0
	for i in specs.size():
		var s: Array = specs[i]
		if String(s[0]) == "c":
			var need := clampi(int(s[1]), 0, 100)
			var v := ind.randi_range(1, 100)
			rolls.append({"at": i, "need": need, "value": v, "hit": v <= need})
			if v > need:
				return {"rolls": rolls, "fail": i, "fire": false, "spent": 0}
		else:
			var amt := StatMath.from_float(float(s[1]))
			if have < amt:
				return {"rolls": rolls, "fail": i, "fire": false, "spent": 0}
			total += amt
			n += 1
	if n > 1 and have < total:
		return {"rolls": rolls, "fail": "total", "fire": false, "spent": 0}
	return {"rolls": rolls, "fail": -1, "fire": true, "spent": total}


# ---------------------------------------------------------------- 单次探针（直接调原 unpaid）

## 原 unpaid 跑一次：实际掷骰（原记录）、返回哪一笔、之后的随机状态在副本里取下一个值；与独立预期对照
static func probe(specs: Array, seed_value: int = 7, stamina: float = 20.0) -> Dictionary:
	var made := context(specs, seed_value, stamina)
	var ctx: BattleContext = made["ctx"]
	var owner := ctx.sides[0] as CombatantRuntime
	var rt := RuleEngine._own_rule(owner, int(made["uid"]))
	var rc := RuleContext.create(ctx, owner, rt)
	var costs := rt.rule.effective_costs()
	var ind := copy_rng(ctx.rng)
	var have := owner.resources.current(BattleStats.RES_STAMINA)
	var want := expect_once(specs, ind, have)
	var short := RuleEngine.unpaid(costs, rc)
	var rolls: Array = []
	for e in ctx.trace.of_kind(BattleTrace.RNG):
		var d: Dictionary = e["data"]
		rolls.append({"need": int(d.get("need", -1)), "value": int(d["value"]), "hit": bool(d.get("hit", false)), "purpose": String(d["purpose"])})
	var fail: Variant = -1
	var info := {}
	if short != null:
		info = short.trace_info(rc)
		var at := costs.find(short)
		if at >= 0:
			fail = at
		else:
			fail = "total"
	var next := copy_rng(ctx.rng).randi_range(1, 100)
	var ind_next := ind.randi_range(1, 100)
	var same_rolls := rolls.size() == (want["rolls"] as Array).size()
	if same_rolls:
		for i in rolls.size():
			if int(rolls[i]["value"]) != int(want["rolls"][i]["value"]) or int(rolls[i]["need"]) != int(want["rolls"][i]["need"]):
				same_rolls = false
	return {"specs": specs, "seed": seed_value, "have": StatMath.to_int(have), "rolls": rolls, "fail": fail, "fire": short == null, "info": info,
		"next": next, "want": want, "want_next": ind_next, "match": same_rolls and str(fail) == str(want["fail"]) and (short == null) == bool(want["fire"]) and next == ind_next}


# ---------------------------------------------------------------- 固定种子战斗

## 原战斗照跑（记录照记），返回原记录与出手；开关开着才按记录在副本里逐次算预期
static func fight(specs: Array, seed_value: int = 7, sec: float = 12.0, stamina: float = 20.0, cfg: Variant = {}) -> Dictionary:
	var made := context(specs, seed_value, stamina)
	var ctx: BattleContext = made["ctx"]
	var uid := int(made["uid"])
	BattleSim.run_context(ctx, sec)
	var out := {"why": Mod423Config.from(cfg).why(), "seed": seed_value, "specs": specs, "uid": uid,
		"rng": raw_rng(ctx.trace), "fires": fire_times(ctx, uid)}
	if out["why"] != "":
		return out
	out.merge(replay(ctx.trace, specs, seed_value, uid, StatMath.from_float(stamina)))
	return out


static func raw_rng(trace: BattleTrace) -> Array:
	var out: Array = []
	for e in trace.of_kind(BattleTrace.RNG):
		var d: Dictionary = e["data"]
		out.append([String(d["purpose"]), int(d["value"]), int(d["lo"]), int(d["hi"])])
	return out


static func fire_times(ctx: BattleContext, uid: int) -> Array:
	var out: Array = []
	for e in ctx.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == uid:
			out.append(e.time)
	return out


## 逐条读原记录：概率条件的骰子攒在本次尝试下，遇到本道具的出手 / 因消耗跳过就收一次；其余用途的骰子在副本里按同样范围取数核对
static func replay(trace: BattleTrace, specs: Array, seed_value: int, uid: int, stamina_fp: int) -> Dictionary:
	var ind := RandomNumberGenerator.new()
	ind.seed = seed_value
	var have := stamina_fp
	var buf: Array = []
	var rows: Array = []
	var other_ok := true
	var others := 0
	for e in trace.entries:
		var k := String(e["kind"])
		var d: Dictionary = e["data"]
		if k == BattleTrace.RNG:
			if String(d["purpose"]) == "chance":
				buf.append({"need": int(d.get("need", -1)), "value": int(d["value"]), "hit": bool(d.get("hit", false))})
			else:
				others += 1
				if ind.randi_range(int(d["lo"]), int(d["hi"])) != int(d["value"]):
					other_ok = false
			continue
		if int(e["side"]) != 0 or int(d.get("uid", -1)) != uid:
			continue
		var fired := k == BattleTrace.RULE_FIRE
		if not fired and not (k == BattleTrace.RULE_SKIP and String(d.get("reason", "")) == "cost"):
			continue
		var want := expect_once(specs, ind, have)
		if bool(want["fire"]):
			have -= int(want["spent"])
		var cost: Dictionary = d.get("cost", {})
		var same := buf.size() == (want["rolls"] as Array).size() and fired == bool(want["fire"])
		if same:
			for i in buf.size():
				if int(buf[i]["value"]) != int(want["rolls"][i]["value"]) or int(buf[i]["need"]) != int(want["rolls"][i]["need"]):
					same = false
		rows.append({"t": int(e["t"]), "rolls": buf, "fire": fired, "cost": String(cost.get("cost", "")), "parts": int(cost.get("parts", 1)),
			"want": want, "match": same})
		buf = []
	var bad := rows.filter(func(r: Dictionary) -> bool: return not bool(r["match"]))
	return {"rows": rows, "others": others, "other_ok": other_ok, "left": buf.size(), "all_match": bad.is_empty() and other_ok and buf.is_empty()}


# ---------------------------------------------------------------- 换序

## 同样几笔换个顺序：单次探针各掷了几次、返回哪一笔、下一个随机值；整场出手次数与时刻
static func reorder(a: Array, b: Array, seed_value: int = 7, stamina: float = 20.0) -> Dictionary:
	var pa := probe(a, seed_value, stamina)
	var pb := probe(b, seed_value, stamina)
	var fa := fight(a, seed_value, 12.0, stamina)
	var fb := fight(b, seed_value, 12.0, stamina)
	return {"a": pa, "b": pb, "fight_a": fa, "fight_b": fb,
		"rolls_diff": (pa["rolls"] as Array).size() != (pb["rolls"] as Array).size(), "next_diff": int(pa["next"]) != int(pb["next"]),
		"fires_diff": fa["fires"] != fb["fires"], "rng_diff": fa["rng"] != fb["rng"]}


## 开关明细：同一场开 / 关 / 非布尔各跑一次，原记录（掷骰流、出手）逐条一样
static func switch_case(specs: Array, seed_value: int = 7) -> Dictionary:
	var on := fight(specs, seed_value)
	var off := fight(specs, seed_value, 12.0, 20.0, {"combat.chance_detail": false})
	var bad := fight(specs, seed_value, 12.0, 20.0, {"combat.chance_detail": "on"})
	return {"on": on, "off": off, "bad": bad, "same": on["rng"] == off["rng"] and on["rng"] == bad["rng"] and on["fires"] == off["fires"] and on["fires"] == bad["fires"]}


static func look(specs: Array = [["c", 50], ["s", 3]], cfg: Variant = {}) -> Dictionary:
	var f := fight(specs, 7, 12.0, 20.0, cfg)
	f.erase("rng")
	return f
