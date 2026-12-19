## MOD-453：同刻定时规则的顺序与失效条目。
## 原 ScheduleHeap 按（时刻, 次序键）取最小；次序键 = 登记时的 side × 100000 + 当时规则表长度（CombatantRuntime._register）。
## BattleSim._resolve_instant 先到期、再逐条弹出已到时刻的条目：owns_rule 为假（buff 已掉）直接丢，不付费、不出手、不再入堆；
## 出手的由 RuleEngine.fire_scheduled 按新时刻再入堆。
## 这里用通用双方（每件一条冷却型自发规则：耗 1 耐力、对对手造成 1 点固定伤害；buff 也带同样一条），
## 用原 BattleContext / _next_instant / _resolve_instant 逐刻推进，从内部日志读出手序列、付费与伤害，
## 和按（时刻, 次序键）独立排出的序列对照。只读，不改宿主。
class_name Mod453Sched
extends RefCounted

const ONE := StatMath.ONE
const OWN_MAX := 5000
const HORIZON := 3.0


# ---------------------------------------------------------------- 构造

static func rule(cd: float) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var c := CooldownCadence.new()
	c.seconds = cd
	c.use_haste = false
	r.cadence = c
	var pay := ResourceCost.new()
	pay.resource_key = BattleStats.RES_STAMINA
	pay.amount = 1.0
	r.costs = [pay] as Array[Cost]
	var d := DealDamage.new()
	d.damage_stat = &""
	d.amount = 1.0
	r.effects = [d] as Array[CombatEffect]
	return r


static func buff(id: String, cd: float, dur: float = 0.0) -> BuffDef:
	var b := BuffDef.new()
	b.id = StringName(id)
	b.duration_sec = dur
	b.stackable = dur <= 0.0     # 只有不可叠层的才会过期（原 BuffDef 的规矩）
	b.rules = [rule(cd)] as Array[AbilityRule]
	return b


static func _spec(id: String, cds: Array) -> CombatantSpec:
	var board := GridInventory.new(Vector2i(maxi(1, cds.size()), 1), 0, false)
	for i in cds.size():
		var def := ItemDef.new()
		def.id = StringName("%s_%d" % [id, i])
		def.shape = ItemShape.new()
		var prof := CombatProfile.new()
		prof.base_stats = {"crit_chance": 0.0}
		prof.rules = [rule(float(cds[i]))] as Array[AbilityRule]
		def.combat = prof
		board.place(ItemInstance.create(def), Vector2i(i, 0), 0)
	var inp := CompileInput.new()
	var b := CombatantBaseline.new()
	b.base_stats = {"max_hp": float(OWN_MAX), "max_stamina": 100.0, "regen_stamina": 0.0}
	inp.baseline = b
	return BattleCompiler.compile(board, inp)


## 双方各几件（每件的冷却秒数）；不设加时，没有规则就是空堆
static func context(cds0: Array, cds1: Array) -> BattleContext:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var ctx := BattleContext.create(CombatantRuntime.from_spec(_spec("mod453_a", cds0), 0),
		CombatantRuntime.from_spec(_spec("mod453_b", cds1), 1), rng)
	ctx.trace = BattleTrace.new()
	return ctx


static func side(ctx: BattleContext, s: int) -> CombatantRuntime:
	return ctx.sides[s] as CombatantRuntime


## 原推进：下一个时刻（原 _next_instant）→ 原 _resolve_instant。没有下一刻返回 -1
static func step(ctx: BattleContext) -> int:
	var t := BattleSim._next_instant(ctx)
	if t < 0:
		return -1
	ctx.now = maxi(ctx.now, t)
	BattleSim._resolve_instant(ctx)
	return t


## 推进到 [param upto]（定点）为止，每刻之后回调 [param after]（可空）
static func run_to(ctx: BattleContext, upto: int, after: Callable = Callable()) -> void:
	while true:
		var t := BattleSim._next_instant(ctx)
		if t < 0 or t > upto:
			return
		step(ctx)
		if after.is_valid():
			after.call(ctx)


# ---------------------------------------------------------------- 读

static func label_of(d: Dictionary) -> String:
	return String(d["buff"]) if d.has("buff") else "uid%d" % int(d.get("uid", 0))


## 内部日志里的出手：[时刻, 方, 标签, 次序键]；跳过（RULE_SKIP）另数
static func fires(ctx: BattleContext) -> Dictionary:
	var out: Array = []
	var skips := 0
	for en: Dictionary in ctx.trace.entries:
		if String(en["kind"]) == BattleTrace.RULE_FIRE:
			var d: Dictionary = en["data"]
			out.append([int(en["t"]), int(en["side"]), label_of(d), int(d["order"])])
		elif String(en["kind"]) == BattleTrace.RULE_SKIP:
			skips += 1
	return {"fires": out, "skips": skips}


## 双方各付了几点耐力、各挨了几次伤害（原值）
static func money(ctx: BattleContext) -> Dictionary:
	var paid := [0, 0]
	var hits := [0, 0]
	for e in ctx.log:
		var ev := e as BattleEvent
		if ev.name == BattleEvent.DAMAGE:
			hits[ev.side] += 1
	for s in 2:
		var who := side(ctx, s)
		@warning_ignore("integer_division")
		paid[s] = (who.resources.maximum(BattleStats.RES_STAMINA) - who.resources.current(BattleStats.RES_STAMINA)) / ONE
	return {"paid": paid, "hits": hits}


# ---------------------------------------------------------------- 独立推算

## 条目：{label, side, order, start, cd, until}。until = 该实例失效的时刻（掉了 / 到期；−1 = 一直在）。
## 失效时刻 ≤ 出手时刻的不出手（到期先于出手；净化在那一刻之前）。按（时刻, 次序键）排，同键的按 label 排并标记「同键」
static func model(entries: Array, upto: int) -> Dictionary:
	var out: Array = []
	for e: Dictionary in entries:
		var t := int(e["start"]) + roundi(float(e["cd"]) * ONE)
		while t <= upto:
			if int(e["until"]) >= 0 and int(e["until"]) <= t:
				break
			out.append([t, int(e["side"]), String(e["label"]), int(e["order"])])
			t += roundi(float(e["cd"]) * ONE)
	out.sort_custom(func(a: Array, b: Array) -> bool:
		if a[0] != b[0]:
			return a[0] < b[0]
		if a[3] != b[3]:
			return a[3] < b[3]
		return a[2] < b[2])
	var ties := 0
	for i in range(1, out.size()):
		if out[i][0] == out[i - 1][0] and out[i][3] == out[i - 1][3]:
			ties += 1
	return {"fires": out, "ties": ties}


static func _paid_of(f: Array) -> Array:
	var p := [0, 0]
	for x: Array in f:
		p[int(x[1])] += 1
	return p


## 同键并列的允许顺序不同：按时刻、次序键分组后比集合
static func same_up_to_ties(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	var ka := a.map(func(x: Array) -> String: return "%d|%d|%d|%s" % [x[0], x[3], x[1], x[2]])
	var kb := b.map(func(x: Array) -> String: return "%d|%d|%d|%s" % [x[0], x[3], x[1], x[2]])
	ka.sort()
	kb.sort()
	if ka != kb:
		return false
	for i in a.size():
		if a[i][0] != b[i][0] or a[i][3] != b[i][3]:
			return false
	return true


static func _row(name: String, ctx: BattleContext, want: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var got := fires(ctx)
	var m := money(ctx)
	var w_paid := _paid_of(want["fires"])
	var exact: bool = got["fires"] == want["fires"]
	var ok: bool = (exact or (int(want["ties"]) > 0 and same_up_to_ties(got["fires"], want["fires"]))) \
		and int(got["skips"]) == 0 and m["paid"] == w_paid and m["hits"] == [w_paid[1], w_paid[0]]
	var r := {"name": name, "got": got["fires"], "want": want["fires"], "ties": want["ties"], "exact": exact,
		"paid": m["paid"], "want_paid": w_paid, "hits": m["hits"], "heap": ctx.schedule.size(), "now": ctx.now, "ok": ok}
	r.merge(extra, true)
	if extra.has("ok_extra"):
		r["ok"] = ok and bool(extra["ok_extra"])
	return r


static func _fp(sec: float) -> int:
	return roundi(sec * ONE)


# ---------------------------------------------------------------- 情形

## 双方同刻多件：0 方两件、1 方两件，冷却都 1 秒
static func both_sides() -> Dictionary:
	var ctx := context([1.0, 1.0], [1.0, 1.0])
	var ent: Array = []
	for s in 2:
		var who := side(ctx, s)
		for rt in who.rules:
			ent.append({"label": "uid%d" % (rt as RuleRuntime).source_uid, "side": s, "order": (rt as RuleRuntime).order, "start": 0, "cd": 1.0, "until": -1})
	run_to(ctx, _fp(HORIZON))
	return _row("双方同刻各两件（冷却 1 秒）", ctx, model(ent, _fp(HORIZON)))


## 改变入堆次序：同样四个条目按全部 24 种次序入堆，弹出次序；再造两条时刻与次序键都相同的，换入堆次序
static func push_orders() -> Dictionary:
	var rts: Array = []
	var keys := [[_fp(1.0), 100001], [_fp(1.0), 0], [_fp(0.5), 100000], [_fp(1.0), 1]]
	for i in keys.size():
		var rt := RuleRuntime.create(null, i + 1)
		rt.order = int(keys[i][1])
		rts.append(rt)
	var seen := {}
	for perm: Array in _perms([0, 1, 2, 3]):
		var h := ScheduleHeap.new()
		for i: int in perm:
			h.push(int(keys[i][0]), rts[i])
		var popped: Array = []
		while not h.is_empty():
			popped.append((h.pop()[ScheduleHeap.RULE] as RuleRuntime).source_uid)
		seen[str(popped)] = true
	var tie_seen := {}
	for n in [2, 3]:
		for perm2: Array in _perms(range(n)):
			var h2 := ScheduleHeap.new()
			for i: int in perm2:
				var r2 := RuleRuntime.create(null, i + 1)
				r2.order = 7
				h2.push(_fp(1.0), r2)
			var p2: Array = []
			while not h2.is_empty():
				p2.append((h2.pop()[ScheduleHeap.RULE] as RuleRuntime).source_uid)
			tie_seen["%d:%s<-%s" % [n, str(p2), str(perm2)]] = p2
	var distinct_tie := {}
	for k: String in tie_seen:
		distinct_tie["%s|%s" % [k.split(":")[0], str(tie_seen[k])]] = true
	return {"name": "改变入堆次序", "distinct": seen.keys(), "want": "[3, 2, 4, 1]", "tie_orders": tie_seen,
		"tie_distinct": distinct_tie.size(), "ok": seen.size() == 1 and seen.has("[3, 2, 4, 1]")}


static func _perms(a: Array) -> Array:
	if a.size() <= 1:
		return [a.duplicate()]
	var out: Array = []
	for i in a.size():
		var rest := a.duplicate()
		var x: Variant = rest.pop_at(i)
		for p: Array in _perms(rest):
			out.append([x] + p)
	return out


## 提前净化：0 方一件（冷却 0.5）+ buff X（冷却 1，0 秒施加）；0.5 秒那一刻之后解除 X
static func early_cleanse() -> Dictionary:
	var ctx := context([0.5], [])
	var me := side(ctx, 0)
	me.apply_buff(buff("mod453_x", 1.0), 1, 0)
	var x_order := (me.rules[me.rules.size() - 1] as RuleRuntime).order
	var heap_after_apply := ctx.schedule.size()
	var cut := {"done": false, "heap": -1}
	run_to(ctx, _fp(HORIZON), func(c: BattleContext) -> void:
		if not cut["done"] and c.now >= _fp(0.5):
			side(c, 0).remove_buff_stacks(&"mod453_x", 1)
			cut["done"] = true
			cut["heap"] = c.schedule.size())
	var item_rt := me.rules[0] as RuleRuntime
	var ent := [{"label": "uid%d" % item_rt.source_uid, "side": 0, "order": item_rt.order, "start": 0, "cd": 0.5, "until": -1},
		{"label": "mod453_x", "side": 0, "order": x_order, "start": 0, "cd": 1.0, "until": _fp(0.5)}]
	return _row("提前净化（0.5 秒解除，原定 1 秒）", ctx, model(ent, _fp(HORIZON)),
		{"heap_after_apply": heap_after_apply, "heap_at_cut": cut["heap"], "ok_extra": ctx.schedule.size() == 1})


## 恰在到期时出手：buff 时长 = 冷却（1 秒）不出手（先到期）；时长多一个最小单位照出手；同刻的道具规则照出手
static func expire_exact(extra: int) -> Dictionary:
	var ctx := context([1.0], [])
	var me := side(ctx, 0)
	var dur := 1.0 + float(extra) / float(ONE)
	me.apply_buff(buff("mod453_y", 1.0, dur), 1, 0)
	var y_order := (me.rules[me.rules.size() - 1] as RuleRuntime).order
	var until := (me.find_buff(&"mod453_y") as BuffInstance).expires_at
	run_to(ctx, _fp(HORIZON))
	var item_rt := me.rules[0] as RuleRuntime
	var ent := [{"label": "uid%d" % item_rt.source_uid, "side": 0, "order": item_rt.order, "start": 0, "cd": 1.0, "until": -1},
		{"label": "mod453_y", "side": 0, "order": y_order, "start": 0, "cd": 1.0, "until": until}]
	return _row("buff 时长 1 秒%s，冷却 1 秒" % ("" if extra == 0 else " + %d 个最小单位" % extra), ctx, model(ent, _fp(HORIZON)),
		{"expires_at": until})


## 移除后同 ID 重挂：0 秒挂 X（冷却 1），0.5 秒解除并立刻重挂同 ID；旧实例原定 1 秒的条目丢弃，新实例 1.5、2.5 出手
static func reattach() -> Dictionary:
	var ctx := context([0.5], [])
	var me := side(ctx, 0)
	me.apply_buff(buff("mod453_x", 1.0), 1, 0)
	var old_rt := me.rules[me.rules.size() - 1] as RuleRuntime
	var info := {"done": false, "new_order": -1, "new_rt": null}
	run_to(ctx, _fp(HORIZON), func(c: BattleContext) -> void:
		if not info["done"] and c.now >= _fp(0.5):
			var who := side(c, 0)
			who.remove_buff_stacks(&"mod453_x", 1)
			who.apply_buff(buff("mod453_x", 1.0), 1, c.now)
			var nrt := who.rules[who.rules.size() - 1] as RuleRuntime
			info["new_order"] = nrt.order
			info["new_rt"] = nrt
			info["done"] = true)
	var item_rt := me.rules[0] as RuleRuntime
	var ent := [{"label": "uid%d" % item_rt.source_uid, "side": 0, "order": item_rt.order, "start": 0, "cd": 0.5, "until": -1},
		{"label": "mod453_x", "side": 0, "order": old_rt.order, "start": 0, "cd": 1.0, "until": _fp(0.5)},
		{"label": "mod453_x", "side": 0, "order": int(info["new_order"]), "start": _fp(0.5), "cd": 1.0, "until": -1}]
	var old_state: int = int(old_rt.state.get(CooldownCadence.READY_AT, -1))
	var new_rt: RuleRuntime = info["new_rt"]
	return _row("移除后同 ID 重挂（0.5 秒解除并重挂）", ctx, model(ent, _fp(HORIZON)),
		{"old_ready": old_state, "old_owned": me.owns_rule(old_rt), "new_owned": me.owns_rule(new_rt),
		"ok_extra": int(old_state) == _fp(1.0) and not me.owns_rule(old_rt) and me.owns_rule(new_rt)})


## 次序键重号：0 方一件 + 依次挂 X、Y（各冷却 1）；解除 X 后再挂 Z —— Z 登记时规则表长度回落，次序键与 Y 相同
static func reused_order() -> Dictionary:
	var ctx := context([1.0], [])
	var me := side(ctx, 0)
	me.apply_buff(buff("mod453_x", 1.0), 1, 0)
	me.apply_buff(buff("mod453_y", 1.0), 1, 0)
	me.remove_buff_stacks(&"mod453_x", 1)
	me.apply_buff(buff("mod453_z", 1.0), 1, 0)
	var orders := {}
	for rt in me.rules:
		var r := rt as RuleRuntime
		orders[String(r.buff.def.id) if r.buff != null else "uid%d" % r.source_uid] = r.order
	run_to(ctx, _fp(HORIZON))
	var ent: Array = []
	for k: String in orders:
		ent.append({"label": k, "side": 0, "order": int(orders[k]), "start": 0, "cd": 1.0, "until": -1})
	return _row("解除后再挂：次序键与在场的重号", ctx, model(ent, _fp(HORIZON)),
		{"orders": orders, "dup": int(orders.get("mod453_y", -1)) == int(orders.get("mod453_z", -2))})


## 空堆：原堆空时取顶 −1、弹出空；没有任何规则的双方下一刻 −1；只剩一条被净化的条目，丢掉后也是 −1
static func empty() -> Dictionary:
	var h := ScheduleHeap.new()
	var bare := context([], [])
	var only := context([], [])
	side(only, 0).apply_buff(buff("mod453_x", 1.0), 1, 0)
	var before := only.schedule.size()
	side(only, 0).remove_buff_stacks(&"mod453_x", 1)
	var t1 := step(only)
	var after := only.schedule.size()
	var t2 := step(only)
	var r := {"name": "空堆", "peek": h.peek_time(), "pop": h.pop(), "size": h.size(), "bare_next": BattleSim._next_instant(bare),
		"only_before": before, "only_step": t1, "only_after": after, "only_next": t2, "only_fires": fires(only)["fires"]}
	r["ok"] = r["peek"] == -1 and (r["pop"] as Array).is_empty() and r["size"] == 0 and r["bare_next"] == -1 \
		and before == 1 and t1 == _fp(1.0) and after == 0 and t2 == -1 and (r["only_fires"] as Array).is_empty()
	return r


static func run_all() -> Dictionary:
	return {"rows": [both_sides(), early_cleanse(), expire_exact(0), expire_exact(1), reattach(), reused_order()],
		"push": push_orders(), "empty": empty()}


static func look(cfg: Mod453Config) -> Dictionary:
	var why := cfg.why()
	if why != "":
		return {"stopped": why}
	return run_all()
