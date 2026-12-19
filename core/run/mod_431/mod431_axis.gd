## MOD-431：正负轴门槛与实际付层。
## 原 OnAxisAtLeast 在每条 axis_shifted 上按合计 / 内容层 / 系统层取层比门槛；AxisCondition 看合计层（可看对手、可取反）只判不扣；
## AxisCost 不查够不够、只扣自己的内容层（可透支到反向）。这里用测试配置的通用道具（轴 damage_dealt，不带 buff 的轴层），
## 单次探针直接调原入口：门槛 matches、条件 can_pay、整条规则经原 RuleEngine._settle 付款，记付前付后内容层 / 系统层与是否出手；
## 固定种子战斗里一件每秒给自己 +1 层，另一件听门槛，按原战斗记录数响应次数与每次付前付后层数。只读，不改宿主。
class_name Mod431Axis
extends RefCounted

const AXIS := &"damage_dealt"
const PUSH := &"mod431_push"
const LISTEN := &"mod431_listen"


# ---------------------------------------------------------------- 构造

static func trig(stacks: int, on_self: bool = true, layer: int = OnAxisAtLeast.Layer.TOTAL) -> OnAxisAtLeast:
	var t := OnAxisAtLeast.new()
	t.axis = AXIS
	t.stacks = stacks
	t.on_self = on_self
	t.layer = layer as OnAxisAtLeast.Layer
	return t


## ["cost", n] = AxisCost；["cond", n, on_self, negate] = AxisCondition
static func costs_of(specs: Array) -> Array[Cost]:
	var out: Array[Cost] = []
	for s: Array in specs:
		if String(s[0]) == "cost":
			var c := AxisCost.new()
			c.axis = AXIS
			c.stacks = int(s[1])
			out.append(c)
		else:
			var a := AxisCondition.new()
			a.axis = AXIS
			a.stacks = int(s[1])
			a.on_self = bool(s[2]) if s.size() > 2 else true
			a.negate = bool(s[3]) if s.size() > 3 else false
			out.append(a)
	return out


static func rule(trigger: Trigger, cadence: Cadence, specs: Array, effects: Array) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = trigger
	r.cadence = cadence
	r.costs = costs_of(specs)
	var te: Array[CombatEffect] = []
	for e in effects:
		te.append(e)
	r.effects = te
	return r


static func hit() -> DealDamage:
	var e := DealDamage.new()
	e.damage_stat = &""
	e.amount = 1.0
	return e


static func push_self(n: int = 1) -> ShiftAxis:
	var e := ShiftAxis.new()
	e.axis = AXIS
	e.delta = n
	e.target = ShiftAxis.Target.SELF
	return e


static func every(sec: float) -> CooldownCadence:
	var c := CooldownCadence.new()
	c.seconds = sec
	return c


static func item(id: StringName, rules: Array) -> ItemDef:
	var def := ItemDef.new()
	def.id = id
	def.shape = ItemShape.new()
	def.tags = [&"weapon"] as Array[StringName]
	var prof := CombatProfile.new()
	var typed: Array[AbilityRule] = []
	for r in rules:
		typed.append(r)
	prof.rules = typed
	def.combat = prof
	return def


static func _spec(defs: Array) -> Dictionary:
	var board := GridInventory.new(Vector2i(maxi(1, defs.size()), 1), 0, false)
	var uids: Array = []
	for i in defs.size():
		var inst := ItemInstance.create(defs[i] as ItemDef)
		board.place(inst, Vector2i(i, 0), 0)
		uids.append(inst.uid)
	var inp := CompileInput.new()
	var b := CombatantBaseline.new()
	b.base_stats = {"max_hp": 100000.0, "max_stamina": 20.0, "regen_stamina": 0.0, "max_mana": 20.0}
	inp.baseline = b
	return {"spec": BattleCompiler.compile(board, inp), "uids": uids}


static func context(mine: Array, seed_value: int = 7) -> Dictionary:
	var me := _spec(mine)
	var foe := _spec([])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me["spec"], 0), CombatantRuntime.from_spec(foe["spec"], 1), rng)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	return {"ctx": ctx, "uids": me["uids"]}


static func layers(who: CombatantRuntime) -> Dictionary:
	return {"content": who.axis_stacks(AXIS), "system": who.axis_system(AXIS), "total": who.axis_total(AXIS)}


## 直接设层（不发事件），content / system 是目标层数
static func set_layers(who: CombatantRuntime, content: int, system: int) -> void:
	who.shift_axis(AXIS, content - who.axis_stacks(AXIS), false)
	who.shift_axis(AXIS, system - who.axis_system(AXIS), true)


# ---------------------------------------------------------------- 单次探针

## 门槛：给 [param side]（0 自己 / 1 对手）设好层数，造一条那一边的 axis_shifted，看原 matches
static func probe_trigger(stacks: int, layer: int, on_self: bool, content: int, system: int, side: int = -1) -> Dictionary:
	var t := trig(stacks, on_self, layer)
	var made := context([item(LISTEN, [rule(t, Always.new(), [], [hit()])])])
	var ctx: BattleContext = made["ctx"]
	var at := side if side >= 0 else (0 if on_self else 1)
	var who := ctx.sides[at] as CombatantRuntime
	set_layers(who, content, system)
	var owner := ctx.sides[0] as CombatantRuntime
	var rt := RuleEngine._own_rule(owner, int(made["uids"][0]))
	var rc := RuleContext.create(ctx, owner, rt)
	var e := BattleEvent.make(BattleEvent.AXIS_SHIFTED, 0, at, {"axis": String(AXIS), "delta": 1})
	return {"stacks": stacks, "layer": layer, "on_self": on_self, "side": at, "layers": layers(who), "match": t.matches(rc, e)}


## 条件：设好自己 / 对手的层数，看原 can_pay
static func probe_condition(stacks: int, on_self: bool, negate: bool, content: int, system: int) -> Dictionary:
	var made := context([item(LISTEN, [rule(OnSchedule.new(), every(1.0), [["cond", stacks, on_self, negate]], [hit()])])])
	var ctx: BattleContext = made["ctx"]
	var who := ctx.sides[0 if on_self else 1] as CombatantRuntime
	set_layers(who, content, system)
	var owner := ctx.sides[0] as CombatantRuntime
	var rt := RuleEngine._own_rule(owner, int(made["uids"][0]))
	var rc := RuleContext.create(ctx, owner, rt)
	return {"stacks": stacks, "on_self": on_self, "negate": negate, "layers": layers(who), "pass": (rt.rule.costs[0] as Cost).can_pay(rc)}


## 整条规则经原 _settle 走一次：付前付后层数、出手与否、拦下的那笔、扣层发了几条 axis_shifted
static func probe_settle(specs: Array, content: int, system: int) -> Dictionary:
	var made := context([item(LISTEN, [rule(OnSchedule.new(), every(1.0), specs, [hit()])])])
	var ctx: BattleContext = made["ctx"]
	var owner := ctx.sides[0] as CombatantRuntime
	set_layers(owner, content, system)
	var rt := RuleEngine._own_rule(owner, int(made["uids"][0]))
	var rc := RuleContext.create(ctx, owner, rt)
	var before := layers(owner)
	var fired := RuleEngine._settle(ctx, owner, rt, rc, null)
	var after := layers(owner)
	var skip := ""
	var shifts := 0
	for e in ctx.trace.entries:
		if String(e["kind"]) == BattleTrace.RULE_SKIP:
			skip = String((e["data"] as Dictionary).get("cost", {}).get("cost", ""))
		elif String(e["kind"]) == BattleTrace.EVENT and String(e["data"]["name"]) == String(BattleEvent.AXIS_SHIFTED):
			shifts += 1
	var paid := int(before["content"]) - int(after["content"])
	return {"specs": specs, "before": before, "after": after, "fired": fired, "skip": skip, "paid": paid, "shifts": shifts,
		"system_kept": before["system"] == after["system"],
		"reversed": (int(before["content"]) >= 0 and int(after["content"]) < 0) or (int(before["content"]) <= 0 and int(after["content"]) > 0)}


# ---------------------------------------------------------------- 固定种子战斗

## 一件每 [param every_sec] 秒给自己 +1 内容层；一件听门槛（Always），付 [param specs]，出手打 1 点。读原记录逐条 axis_shifted
static func fight(threshold: int, layer: int = OnAxisAtLeast.Layer.TOTAL, specs: Array = [], sec: float = 6.0, cfg: Variant = {}) -> Dictionary:
	var pusher := item(PUSH, [rule(OnSchedule.new(), every(1.0), [], [push_self(1)])])
	var listener := item(LISTEN, [rule(trig(threshold, true, layer), Always.new(), specs, [hit()])])
	var made := context([pusher, listener])
	var ctx: BattleContext = made["ctx"]
	var luid := int(made["uids"][1])
	BattleSim.run_context(ctx, sec)
	var fires := 0
	var skips := 0
	var events: Array = []
	for e in ctx.trace.entries:
		var k := String(e["kind"])
		var d: Dictionary = e["data"]
		if k == BattleTrace.EVENT and String(d["name"]) == String(BattleEvent.AXIS_SHIFTED) and int(e["side"]) == 0:
			var p: Dictionary = d["payload"]
			events.append({"t": int(e["t"]), "delta": int(p["delta"]), "content": int(p["stacks"]), "system": int(p["system_stacks"])})
		elif int(e["side"]) == 0 and int(d.get("uid", -1)) == luid:
			if k == BattleTrace.RULE_FIRE:
				fires += 1
			elif k == BattleTrace.RULE_SKIP:
				skips += 1
	var overflow := ctx.log.filter(func(ev: BattleEvent) -> bool: return ev.name == BattleEvent.DISPATCH_OVERFLOW).size()
	var out := {"why": Mod431Config.from(cfg).why(), "threshold": threshold, "layer": layer, "specs": specs, "fires": fires, "skips": skips, "overflow": overflow,
		"end": layers(ctx.sides[0] as CombatantRuntime)}
	if out["why"] != "":
		return out
	out["events"] = events
	out["expect"] = expect_fires(events, threshold, layer)
	return out


## 独立预期：每条自己身上的 axis_shifted，按事件里记的层数（取层方式同原门槛）达标就算一次响应
static func expect_fires(events: Array, threshold: int, layer: int) -> int:
	var n := 0
	for ev: Dictionary in events:
		var have := int(ev["content"]) + int(ev["system"])
		if layer == OnAxisAtLeast.Layer.CONTENT:
			have = int(ev["content"])
		elif layer == OnAxisAtLeast.Layer.SYSTEM:
			have = int(ev["system"])
		if (have <= threshold) if threshold < 0 else (have >= maxi(1, threshold)):
			n += 1
	return n


static func look(cfg: Variant = {}) -> Dictionary:
	return fight(2, OnAxisAtLeast.Layer.TOTAL, [], 6.0, cfg)
