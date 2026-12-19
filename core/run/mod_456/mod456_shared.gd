## MOD-456：共用规则定义时的战斗状态隔离。
## 原 CombatantRuntime.from_spec 对每件编译物的每条规则登记一个 RuleRuntime（侧别、来源 UID、次序键），
## 冷却就绪时刻（CooldownCadence.READY_AT）、已用次数（UsesCost.KEY）都记在 RuleRuntime.state，不记在 AbilityRule 资源上。
## 这里让双方多件物品共用同一个 AbilityRule 资源（冷却按件属性、全场限 2 次、耗 3 耐力、对对手 1 点固定伤害），
## 同样的局面再用「每件一份独立副本」跑一遍，按（侧别, 来源 UID, 次序键）逐实例比出手时刻、跳过、已用次数、就绪时刻与双方资源差。
## 只读，不改宿主。
class_name Mod456Shared
extends RefCounted

const ONE := StatMath.ONE
const OWN_MAX := 5000
const HORIZON := 4.0
const USES := 2
const PAY := 3.0


# ---------------------------------------------------------------- 构造

static func rule() -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var c := CooldownCadence.new()
	c.seconds = 1.0
	c.use_haste = false
	r.cadence = c
	var u := UsesCost.new()
	u.max_uses = USES
	var pay := ResourceCost.new()
	pay.resource_key = BattleStats.RES_STAMINA
	pay.amount = PAY
	r.costs = [u, pay] as Array[Cost]
	var d := DealDamage.new()
	d.damage_stat = &""
	d.amount = 1.0
	r.effects = [d] as Array[CombatEffect]
	return r


## 共用定义的可见字段（跑完对照没被改）
static func fingerprint(r: AbilityRule) -> Dictionary:
	return {"cd": (r.cadence as CooldownCadence).seconds, "uses": (r.costs[0] as UsesCost).max_uses,
		"pay": (r.costs[1] as ResourceCost).amount, "amount": (r.effects[0] as DealDamage).amount,
		"meta": r.get_meta_list().size(), "n_costs": r.costs.size()}


## 一方的物品：[{uid, cd, twice}]；shared = 共用的 AbilityRule（null = 每件一份独立副本）；stamina = 耐力上限
static func spec(items: Array, shared: AbilityRule, stamina: float) -> CombatantSpec:
	var board := GridInventory.new(Vector2i(maxi(1, items.size()), 1), 0, false)
	for i in items.size():
		var it: Dictionary = items[i]
		var def := ItemDef.new()
		def.id = StringName("mod456_%d" % i)
		def.shape = ItemShape.new()
		var prof := CombatProfile.new()
		prof.base_stats = {"crit_chance": 0.0, "cooldown": float(it["cd"])}
		var rules: Array[AbilityRule] = []
		for _k in (2 if bool(it.get("twice", false)) else 1):
			rules.append(shared if shared != null else rule())
		prof.rules = rules
		def.combat = prof
		var inst := ItemInstance.create(def)
		inst.uid = int(it["uid"])
		board.place(inst, Vector2i(i, 0), 0)
	var inp := CompileInput.new()
	var b := CombatantBaseline.new()
	b.base_stats = {"max_hp": float(OWN_MAX), "max_stamina": stamina, "regen_stamina": 0.0}
	inp.baseline = b
	return BattleCompiler.compile(board, inp)


static func fight(s0: CombatantSpec, s1: CombatantSpec) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var ctx := BattleContext.create(CombatantRuntime.from_spec(s0, 0), CombatantRuntime.from_spec(s1, 1), rng)
	ctx.trace = BattleTrace.new()
	BattleSim.run_context(ctx, HORIZON)
	return read(ctx)


## 逐实例：键 = 侧别|来源 UID|次序键
static func read(ctx: BattleContext) -> Dictionary:
	var inst := {}
	for s in 2:
		for r in (ctx.sides[s] as CombatantRuntime).rules:
			var rt := r as RuleRuntime
			inst["%d|%d|%d" % [s, rt.source_uid, rt.order]] = {"fires": [], "skips": [],
				"uses": int(rt.state.get(UsesCost.KEY, 0)), "ready": int(rt.state.get(CooldownCadence.READY_AT, -1))}
	for en: Dictionary in ctx.trace.entries:
		var kind := String(en["kind"])
		if kind != BattleTrace.RULE_FIRE and kind != BattleTrace.RULE_SKIP:
			continue
		var d: Dictionary = en["data"]
		var k := "%d|%d|%d" % [int(en["side"]), int(d.get("uid", 0)), int(d.get("order", -1))]
		if not inst.has(k):
			continue
		if kind == BattleTrace.RULE_FIRE:
			inst[k]["fires"].append(int(en["t"]))
		else:
			inst[k]["skips"].append("%d:%s" % [int(en["t"]), String(d.get("reason", ""))])
	var res := {}
	for s in 2:
		var who := ctx.sides[s] as CombatantRuntime
		res[s] = {"stamina": who.resources.maximum(BattleStats.RES_STAMINA) - who.resources.current(BattleStats.RES_STAMINA),
			"hp": who.resources.maximum(BattleStats.RES_HP) - who.resources.current(BattleStats.RES_HP)}
	return {"inst": inst, "res": res}


# ---------------------------------------------------------------- 情形

## [名, 0 方物品, 1 方物品, 0 方耐力, 1 方耐力]
static func scenes() -> Array:
	return [
		["两侧同 UID（都是 456）", [{"uid": 456, "cd": 1.0}], [{"uid": 456, "cd": 1.0}], 100.0, 100.0],
		["同件两次登记（一件两条同一定义）", [{"uid": 4561, "cd": 1.0, "twice": true}], [], 100.0, 100.0],
		["不同冷却起点（1 秒 / 1.5 秒 / 0.7 秒）", [{"uid": 4562, "cd": 1.0}, {"uid": 4563, "cd": 1.5}], [{"uid": 4564, "cd": 0.7}], 100.0, 100.0],
		["限次先后耗尽（0.5 秒先用完、1.5 秒后用完）", [{"uid": 4565, "cd": 0.5}, {"uid": 4566, "cd": 1.5}], [], 100.0, 100.0],
		["单侧资源不足（1 方耐力只够 1 次）", [{"uid": 4567, "cd": 1.0}], [{"uid": 4568, "cd": 1.0}], 100.0, 4.0],
	]


## 独立推算：每个实例按自己的冷却排时刻，前 USES 次且付得起的出手，其余跳过（同一方按时刻先后、同刻按次序键扣耐力）
static func expect(items0: Array, items1: Array, st0: float, st1: float) -> Dictionary:
	var out := {}
	var res := {}
	for s in 2:
		var items: Array = items0 if s == 0 else items1
		var left := roundi((st0 if s == 0 else st1) * ONE)
		var evs: Array = []     # [时刻, 次序键]
		var order := s * 100000
		var by := {}
		for it: Dictionary in items:
			for _k in (2 if bool(it.get("twice", false)) else 1):
				var key := "%d|%d|%d" % [s, int(it["uid"]), order]
				by[key] = {"fires": [], "skips": [], "uses": 0, "ready": -1}
				var cd := roundi(float(it["cd"]) * ONE)
				var t := cd
				while t <= roundi(HORIZON * ONE):
					evs.append([t, order, key, cd])
					t += cd
				by[key]["ready"] = t
				order += 1
		evs.sort()
		var spent := 0
		for e: Array in evs:
			var k: String = e[2]
			if int(by[k]["uses"]) >= USES:
				by[k]["skips"].append("%d:cost" % int(e[0]))
			elif left < roundi(PAY * ONE):
				by[k]["skips"].append("%d:cost" % int(e[0]))
			else:
				by[k]["uses"] += 1
				by[k]["fires"].append(int(e[0]))
				left -= roundi(PAY * ONE)
				spent += roundi(PAY * ONE)
		out.merge(by)
		res[s] = {"stamina": spent}
	for s in 2:
		var hits := 0
		for k: String in out:
			if k.begins_with("%d|" % (1 - s)):
				hits += (out[k]["fires"] as Array).size()
		res[s]["hp"] = hits * ONE
	return {"inst": out, "res": res}


static func one(sc: Array) -> Dictionary:
	var shared := rule()
	var before := fingerprint(shared)
	var a := fight(spec(sc[1], shared, sc[3]), spec(sc[2], shared, sc[4]))
	var b := fight(spec(sc[1], null, sc[3]), spec(sc[2], null, sc[4]))
	var w := expect(sc[1], sc[2], sc[3], sc[4])
	var intact := fingerprint(shared) == before
	return {"name": sc[0], "shared": a, "copies": b, "want": w, "intact": intact,
		"same": a == b, "ok": a == b and a == w and intact}


## 次场重建：同一对编译结果（共用定义）连打两场，第二场从头算，与第一场相同
static func rebuild() -> Dictionary:
	var shared := rule()
	var before := fingerprint(shared)
	var s0 := spec([{"uid": 4569, "cd": 0.5}], shared, 100.0)
	var s1 := spec([{"uid": 4570, "cd": 1.0}], shared, 100.0)
	var first := fight(s0, s1)
	var second := fight(s0, s1)
	var w := expect([{"uid": 4569, "cd": 0.5}], [{"uid": 4570, "cd": 1.0}], 100.0, 100.0)
	return {"name": "次场重建（同一份编译结果连打两场）", "first": first, "second": second, "want": w,
		"intact": fingerprint(shared) == before, "ok": first == second and first == w and fingerprint(shared) == before}


static func run_all() -> Dictionary:
	var rows: Array = []
	for sc: Array in scenes():
		rows.append(one(sc))
	return {"rows": rows, "rebuild": rebuild()}


static func look(cfg: Mod456Config) -> Dictionary:
	var why := cfg.why()
	if why != "":
		return {"stopped": why}
	return run_all()
