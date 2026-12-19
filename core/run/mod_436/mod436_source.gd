## MOD-436：按层效果的取值来源与优先级。
## 原 RuleContext.source_stacks 依次看：反应量（> 0）→ 规则来源状态的当前层 → 「状态被施加」事件的增量（缺省 1、非正按 1）→ 1。
## 这里把四个候选值设成互不相同（反应 7、状态 5、增量 3、缺省 1），在构造的上下文上直接跑实际的四种按层效果
## （DealDamage / ShiftAxis / ApplyStatus / ChangeResource 都开 per_stack），按结果反推采用的量，与独立的优先表对照；
## 再在固定种子战斗里走能真实出现的组合：状态规则、施加事件触发的道具规则、状态规则听施加事件、普通道具规则、真实反应（不改配方）。只读，不改宿主。
class_name Mod436Source
extends RefCounted

const R_VAL := 7
const B_VAL := 5
const D_VAL := 3
const AXIS := &"crit_damage"
const PROBE := &"mod436_probe"
const AURA := &"mod436_aura"
const MARK := &"mod436_mark"
const SEED := 5


# ---------------------------------------------------------------- 构造

static func buff(id: StringName, rules: Array = []) -> BuffDef:
	var b := BuffDef.new()
	b.id = id
	b.stackable = true
	var tr_: Array[AbilityRule] = []
	for r in rules:
		tr_.append(r)
	b.rules = tr_
	return b


static func per_stack_effects(probe_def: BuffDef) -> Array:
	var d := DealDamage.new()
	d.damage_stat = &""
	d.amount = 1.0
	d.per_stack = true
	var s := ShiftAxis.new()
	s.axis = AXIS
	s.delta = 1
	s.per_stack = true
	s.target = ShiftAxis.Target.OPPONENT
	var a := ApplyStatus.new()
	a.buff = probe_def
	a.stacks = 1
	a.per_stack = true
	a.target = ApplyStatus.Target.OPPONENT
	var c := ChangeResource.new()
	c.resource_key = &"stamina"
	c.amount = -1.0
	c.per_stack = true
	c.target = ChangeResource.Target.SELF
	return [d, s, a, c]


static func hit_per_stack() -> DealDamage:
	var d := DealDamage.new()
	d.damage_stat = &""
	d.amount = 1.0
	d.per_stack = true
	return d


static func every(sec: float) -> CooldownCadence:
	var c := CooldownCadence.new()
	c.seconds = sec
	return c


static func rule(trigger: Trigger, cadence: Cadence, effects: Array) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = trigger
	r.cadence = cadence
	var te: Array[CombatEffect] = []
	for e in effects:
		te.append(e)
	r.effects = te
	return r


static func give(buff_def: BuffDef, n: int, on_self: bool) -> ApplyStatus:
	var a := ApplyStatus.new()
	a.buff = buff_def
	a.stacks = n
	a.target = ApplyStatus.Target.SELF if on_self else ApplyStatus.Target.OPPONENT
	return a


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
	b.base_stats = {"max_hp": 100000.0, "max_stamina": 100.0, "regen_stamina": 0.0, "max_mana": 20.0}
	inp.baseline = b
	return {"spec": BattleCompiler.compile(board, inp), "uids": uids}


static func context(mine: Array, seed_value: int = SEED) -> Dictionary:
	var me := _spec(mine)
	var foe := _spec([])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me["spec"], 0), CombatantRuntime.from_spec(foe["spec"], 1), rng)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	return {"ctx": ctx, "uids": me["uids"]}


# ---------------------------------------------------------------- 独立优先表

## 卡面口径独立算：反应 > 0 用反应；规则来自状态用状态当前层；「状态被施加」事件用增量（缺失按 1，非正按 1）；否则 1
static func expect(c: Dictionary) -> Dictionary:
	if int(c.get("reaction", 0)) > 0:
		return {"value": int(c["reaction"]), "from": "reaction"}
	if c.has("buff"):
		return {"value": int(c["buff"]), "from": "buff"}
	if String(c.get("event", "")) == String(BattleEvent.STATUS_APPLIED):
		if not c.has("delta"):
			return {"value": 1, "from": "delta_missing"}
		return {"value": maxi(1, int(c["delta"])), "from": "delta" if int(c["delta"]) > 0 else "delta_nonpositive"}
	return {"value": 1, "from": "default"}


## 一个量 n 在四种效果上应得：伤害 n 点（n ≤ 0 不打）、对手轴 +n（0 不动）、对手探针状态 max(1,1)*n 层（≤ 0 不加）、自己耐力 −n
static func effect_expect(n: int) -> Dictionary:
	return {"damage": maxi(0, n), "axis": n, "status": maxi(0, n), "stamina": -n}


# ---------------------------------------------------------------- 构造探针

## [param c] = {reaction?, buff?, event?, delta?}；在新上下文上跑四种按层效果 [param times] 次，读结果反推量
static func probe(c: Dictionary, times: int = 1) -> Dictionary:
	var probe_buff := buff(PROBE)
	var holder := item(&"mod436_holder", [])
	var made := context([holder])
	var ctx: BattleContext = made["ctx"]
	var me := ctx.sides[0] as CombatantRuntime
	var foe := ctx.sides[1] as CombatantRuntime
	var inst: BuffInstance = null
	if c.has("buff"):
		var src := buff(AURA)
		me.apply_buff(src, maxi(1, int(c["buff"])), ctx.now)
		inst = me.find_buff(AURA)
		inst.stacks = int(c["buff"])     # 构造：允许 0 层
	var rt := RuleRuntime.create(rule(OnSchedule.new(), every(1.0), per_stack_effects(probe_buff)), 0 if inst != null else int(made["uids"][0]), inst, 0)
	var rc := RuleContext.create(ctx, me, rt)
	var fresh_reaction := rc.reaction_stacks
	if c.has("reaction"):
		rc.reaction_stacks = int(c["reaction"])
	if c.has("event"):
		var payload := {"buff": String(MARK), "source_side": 0}
		if c.has("delta"):
			payload["delta"] = c["delta"]
		rc.event = BattleEvent.make(StringName(String(c["event"])), ctx.now, 1, payload)
	var rows: Array = []
	for i in times:
		var axis0 := foe.axis_stacks(AXIS)
		var st0 := foe.stacks_of(PROBE)
		var sta0 := me.resources.current(&"stamina")
		var mark := ctx.trace.entries.size()
		var stacks_seen := rc.source_stacks()
		for e in rt.rule.effects:
			(e as CombatEffect).apply(rc)
		var dmg := 0
		for k in range(mark, ctx.trace.entries.size()):
			var en: Dictionary = ctx.trace.entries[k]
			if String(en["kind"]) == BattleTrace.EVENT and String(en["data"]["name"]) == String(BattleEvent.DAMAGE) and int(en["side"]) == 1:
				dmg += int(en["data"]["payload"]["raw"])
		@warning_ignore("integer_division")
		rows.append({"source_stacks": stacks_seen, "damage": dmg / StatMath.ONE, "axis": foe.axis_stacks(AXIS) - axis0,
			"status": foe.stacks_of(PROBE) - st0, "stamina": (me.resources.current(&"stamina") - sta0) / StatMath.ONE})
	return {"case": c, "rows": rows, "fresh_reaction": fresh_reaction, "used": _used(rows[0]), "kept_reaction": rc.reaction_stacks}


## 由结果反推：四种效果各自给出的量（对不上就是 null）
static func _used(row: Dictionary) -> Variant:
	var n := -int(row["stamina"])
	if int(row["axis"]) == n and int(row["damage"]) == maxi(0, n) and (int(row["status"]) == n or n <= 0):
		return n
	return null


## 构造矩阵：反应 正 / 零 / 负，状态来源 / 道具来源，增量 正 / 缺 / 零 / 负，非施加事件；名字 → case
static func cases() -> Array:
	var A := String(BattleEvent.STATUS_APPLIED)
	var S := String(BattleEvent.STATUS_STACKED)
	var D := String(BattleEvent.DAMAGE)
	return [
		["全部候选，反应正（只能构造）", {"reaction": R_VAL, "buff": B_VAL, "event": A, "delta": D_VAL}, false],
		["反应正，无状态无事件（真实反应的上下文）", {"reaction": R_VAL}, true],
		["反应零，状态来源 + 施加事件", {"reaction": 0, "buff": B_VAL, "event": A, "delta": D_VAL}, true],
		["反应负（只能构造）", {"reaction": -2, "buff": B_VAL, "event": A, "delta": D_VAL}, false],
		["反应正 + 施加事件（只能构造）", {"reaction": R_VAL, "event": A, "delta": D_VAL}, false],
		["状态来源，无事件", {"buff": B_VAL}, true],
		["状态来源，非施加事件", {"buff": B_VAL, "event": S, "delta": D_VAL}, true],
		["状态来源 0 层（只能构造）", {"buff": 0, "event": A, "delta": D_VAL}, false],
		["道具来源 + 施加事件", {"event": A, "delta": D_VAL}, true],
		["道具来源 + 施加事件缺增量（只能构造）", {"event": A}, false],
		["道具来源 + 施加事件增量 0（只能构造）", {"event": A, "delta": 0}, false],
		["道具来源 + 施加事件增量负（只能构造）", {"event": A, "delta": -4}, false],
		["道具来源 + 非施加事件带增量", {"event": S, "delta": D_VAL}, true],
		["道具来源 + 受伤事件", {"event": D, "delta": D_VAL}, true],
		["道具来源，无事件（缺省）", {}, true],
	]


static func run_probes() -> Array:
	var out: Array = []
	for c: Array in cases():
		var p := probe(c[1], 2)
		var want := expect(c[1])
		var eff := effect_expect(int(want["value"]))
		var rows_ok := true
		for i in (p["rows"] as Array).size():
			var r: Dictionary = p["rows"][i]
			# 量 ≤ 0：探针状态还不在身上时原 BuffInstance.create 至少给 1 层（第一次 +1），已在身上时加 0
			var st_want := int(eff["status"]) if int(want["value"]) > 0 else (1 if i == 0 else 0)
			rows_ok = rows_ok and int(r["source_stacks"]) == int(want["value"]) and int(r["damage"]) == int(eff["damage"]) \
				and int(r["axis"]) == int(eff["axis"]) and int(r["status"]) == st_want and int(r["stamina"]) == int(eff["stamina"])
		out.append({"name": c[0], "case": c[1], "reachable": c[2], "want": want, "used": p["used"], "rows": p["rows"],
			"fresh_reaction": p["fresh_reaction"], "kept_reaction": p["kept_reaction"], "ok": rows_ok})
	return out


# ---------------------------------------------------------------- 固定种子战斗

## 按原记录把每条 RULE_FIRE 之后、下一条 RULE_FIRE 之前我方打出的伤害（raw）归给这条规则；键 = "uid:N" 或 "buff:id"
static func _by_rule(ctx: BattleContext) -> Dictionary:
	var out: Dictionary = {}
	var key := ""
	for e in ctx.trace.entries:
		var k := String(e["kind"])
		var d: Dictionary = e["data"]
		if k == BattleTrace.RULE_FIRE and int(e["side"]) == 0:
			key = ("buff:" + String(d["buff"])) if d.has("buff") else ("uid:%d" % int(d.get("uid", 0)))
			if not out.has(key):
				out[key] = []
			continue
		if k == BattleTrace.EVENT and String(d["name"]) == String(BattleEvent.DAMAGE) and int(e["side"]) == 1 and key != "":
			var p: Dictionary = d["payload"]
			if p.has("reaction"):
				continue
			@warning_ignore("integer_division")
			(out[key] as Array).append(int(p["raw"]) / StatMath.ONE)
	return out


## 实战组合：
## buff_rule：开战给自己 5 层光环，光环每秒按层打 1 → 每下 5
## delta_rule：一件每秒给对手 3 层印，一件「你给对手施加印时」按层打 1 → 每下 3
## buff_hears_event：光环 5 层自带「你给对手施加印时」按层打 1，一件每秒施加 3 层 → 每下 5（状态层优先于增量）
## plain：普通每秒按层打 1 → 每下 1
static func fight(kind: String, sec: float = 3.5) -> Dictionary:
	var mark := buff(MARK)
	var listen := OnStatusApplied.new()
	listen.buff_id = MARK
	listen.on_self = false
	listen.by_self = true
	var defs: Array = []
	var want := 0
	match kind:
		"buff_rule":
			var aura := buff(AURA, [rule(OnSchedule.new(), every(1.0), [hit_per_stack()])])
			defs = [item(&"mod436_giver", [rule(OnBattleStart.new(), Always.new(), [give(aura, B_VAL, true)])])]
			want = B_VAL
		"delta_rule":
			defs = [item(&"mod436_marker", [rule(OnSchedule.new(), every(1.0), [give(mark, D_VAL, false)])]),
				item(&"mod436_listener", [rule(listen, Always.new(), [hit_per_stack()])])]
			want = D_VAL
		"buff_hears_event":
			var aura2 := buff(AURA, [rule(listen, Always.new(), [hit_per_stack()])])
			defs = [item(&"mod436_giver", [rule(OnBattleStart.new(), Always.new(), [give(aura2, B_VAL, true)])]),
				item(&"mod436_marker", [rule(OnSchedule.new(), every(1.0), [give(mark, D_VAL, false)])])]
			want = B_VAL
		_:
			defs = [item(&"mod436_plain", [rule(OnSchedule.new(), every(1.0), [hit_per_stack()])])]
			want = 1
	var made := context(defs)
	var ctx: BattleContext = made["ctx"]
	BattleSim.run_context(ctx, sec)
	var hits := _by_rule(ctx)
	var all: Array = []
	for k in hits:
		all.append_array(hits[k])
	var ok := not all.is_empty() and all.all(func(x): return int(x) == want)
	return {"kind": kind, "hits": hits, "want": want, "ok": ok}


static func element_mark(element: StringName) -> BuffDef:
	var best: BuffDef = null
	for id in ContentLibrary.buffs():
		var b := ContentLibrary.buffs()[id] as BuffDef
		if b != null and b.element == element and (best == null or String(b.id) < String(best.id)):
			best = b
	return best


## 真实反应（不改配方）：开战给对手 [param present_n] 层 [param present] 印，第 1 秒给 [param incoming_n] 层 [param incoming] 印（只一次）；
## 另一件普通每秒按层打 1（看上下文有没有带上反应量）。反应量 N 独立算 = min(已有, 新来)；反应里按层的伤害 = amount × N
static func reaction_fight(present: StringName, incoming: StringName, present_n: int, incoming_n: int, sec: float = 1.5) -> Dictionary:
	var pm := element_mark(present)
	var im := element_mark(incoming)
	var rdef := ReactionResolver.find(present, incoming)
	var out := {"present": String(present), "incoming": String(incoming), "present_mark": String(pm.id) if pm != null else "",
		"incoming_mark": String(im.id) if im != null else "", "reaction": String(rdef.id) if rdef != null else ""}
	if pm == null or im == null or rdef == null:
		out["skipped"] = true
		return out
	var defs := [
		item(&"mod436_present", [rule(OnBattleStart.new(), Always.new(), [give(pm, present_n, false)])]),
		item(&"mod436_incoming", [rule(OnSchedule.new(), every(1.0), [give(im, incoming_n, false)])]),
		item(&"mod436_plain", [rule(OnSchedule.new(), every(0.7), [hit_per_stack()])]),
	]
	var made := context(defs)
	var ctx: BattleContext = made["ctx"]
	BattleSim.run_context(ctx, sec)
	# 每次反应：trace 里的 reaction 一条起，到下一次反应 / 我方下一次出手前，收反应伤害与施加
	var seen: Array = []
	var cur: Dictionary = {}
	for e in ctx.trace.entries:
		var d: Dictionary = e["data"]
		var k := String(e["kind"])
		var name := String(d.get("name", ""))
		if k == BattleTrace.EVENT and name == "reaction":
			cur = {"n": int(d["payload"]["stacks"]), "damage": [], "applied": []}
			seen.append(cur)
		elif k == BattleTrace.RULE_FIRE:
			cur = {}
		elif k == BattleTrace.EVENT and not cur.is_empty():
			var p: Dictionary = d.get("payload", {})
			if name == String(BattleEvent.DAMAGE) and p.has("reaction"):
				(cur["damage"] as Array).append({"type": String(p["type"]), "raw": int(p["raw"])})
			elif name == String(BattleEvent.STATUS_APPLIED):
				(cur["applied"] as Array).append({"buff": String(p["buff"]), "delta": int(p["delta"])})
	# 独立：只新来一次（1.5 秒内只到第 1 秒那一下）；N = min(已有, 新来)；新来扣 N 后的余量照常叠上（施加新来的印）
	var n_want: Array = [mini(present_n, incoming_n)]
	var rows: Array = []
	var all_ok := not seen.is_empty() and seen.size() == n_want.size()
	for i in seen.size():
		var n := int(seen[i]["n"])
		var want := _recipe_expect(rdef, n)
		if incoming_n - n > 0:
			(want["applied"] as Array).append({"buff": String(im.id), "delta": incoming_n - n})
		var ok := i < n_want.size() and n == int(n_want[i]) and _same_bag(seen[i]["damage"], want["damage"]) and _same_bag(seen[i]["applied"], want["applied"])
		all_ok = all_ok and ok
		rows.append({"n": n, "n_want": n_want[i] if i < n_want.size() else null, "damage": seen[i]["damage"], "damage_want": want["damage"],
			"applied": seen[i]["applied"], "applied_want": want["applied"], "ok": ok})
	var plain: Array = _by_rule(ctx).get("uid:%d" % int(made["uids"][2]), [])
	out.merge({"rows": rows, "plain": plain, "ok": all_ok and not plain.is_empty() and plain.all(func(x): return int(x) == 1)})
	return out


## 配方按量 N 应出（余量另加）：直接伤害 amount ×（按层则 N）；施加 max(1, stacks) ×（按层则 N）。读配方，不改
static func _recipe_expect(rdef: ReactionDef, n: int) -> Dictionary:
	var dmg: Array = []
	var applied: Array = []
	for e in rdef.effects_for(n):
		if e is DealDamage and (e as DealDamage).percent <= 0:
			var dd := e as DealDamage
			dmg.append({"type": String(dd.damage_type), "raw": StatMath.from_float(dd.amount) * (n if dd.per_stack else 1)})
		elif e is ApplyStatus and (e as ApplyStatus).buff != null:
			var a := e as ApplyStatus
			applied.append({"buff": String(a.buff.id), "delta": maxi(1, a.stacks) * (n if a.per_stack else 1)})
	return {"damage": dmg, "applied": applied}


static func _same_bag(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	var left := b.duplicate()
	for x in a:
		var i := left.find(x)
		if i < 0:
			return false
		left.remove_at(i)
	return true


## 开关关 / 非布尔：只停明细
static func look(cfg: Mod436Config) -> Dictionary:
	var why := cfg.why()
	if why != "":
		return {"stopped": why}
	return {"probes": run_probes(), "fights": [fight("buff_rule"), fight("delta_rule"), fight("buff_hears_event"), fight("plain")],
		"reaction": reaction_fight(&"bleed", &"fire", 4, 6)}
