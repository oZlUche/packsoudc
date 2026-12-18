## MOD-335：同刻排程与失效规则的实际出手 —— 只读跟踪。
## 从 [ScheduleHeap] 的时刻与次序键到 [method BattleSim._resolve_instant]，逐条还原自发规则的弹出次序、归属检查、
## 过期跳过（惰性删除）、实际触发与再次排期，并把出手后没轮到的同刻条目记成「结局截断」。
## 跑法和 [method BattleSim.run_context] 一样：同一批函数、同一个顺序；只在弹出那一段多记一行。不调冷却、不改战斗流程。
## 为读出跳过原因，跟踪那一场挂着 [BattleTrace]（它不碰战斗状态，开不开同一场逐条一样）
class_name Mod335ScheduleTrace
extends RefCounted

## 一次弹出的去向
const FIRED := "fired"        # 出手了（付得起，效果放了）
const STALE := "stale"        # 失效：规则已不在所属单位的规则表里（buff 掉了、到期了），弹出丢弃
const SKIP := "skip"          # 触发失败：弹出时频率说还没好（理论上不该有），重新入堆
const FAILED := "failed"      # 触发失败：付不起（耐力、条件）或规则不完整，冷却照走
const CUT := "cut"            # 结局截断：同一刻有人倒下（或到了每刻步数上限），堆里已到时刻的这条没轮到
## 每方次序键的跨度（[member RuleRuntime.order] = side × 100000 + 登记序号）
const SIDE_SPAN := 100000


## 跑一场并逐条记下弹出。返回 {"result": BattleResult, "rows": Array[Dictionary], "trace": BattleTrace}
static func run(a: CombatantSpec, b: CombatantSpec, rng: RandomNumberGenerator,
		time_limit_sec: float = BattleSim.DEFAULT_TIME_LIMIT, overtime: OvertimeRules = null) -> Dictionary:
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)
	ctx.overtime = OvertimeRules.or_default(overtime)
	var out := run_context(ctx, time_limit_sec)
	(out["result"] as BattleResult).passives = [a.passives.duplicate(), b.passives.duplicate()]
	return out


## 用现成的上下文跑（测试注入初始状态用）。和 [method BattleSim.run_context] 逐步对应
static func run_context(ctx: BattleContext, time_limit_sec: float = BattleSim.DEFAULT_TIME_LIMIT) -> Dictionary:
	if ctx.trace == null:
		ctx.trace = BattleTrace.new()
	var rows: Array[Dictionary] = []
	var limit := StatMath.from_float(time_limit_sec)
	for rt in ctx.sides:
		(rt as CombatantRuntime).resources.reset_regen_clock(ctx.now)
	var result := BattleResult.new()
	result.initial = ctx.snapshot()
	result.initial["cooldowns"] = [ctx.initial_cooldowns(0), ctx.initial_cooldowns(1)]
	var pre_hp: Array[int] = [0, 0]
	ctx.trace.record(ctx.now, -1, BattleTrace.SNAPSHOT, {"label": "开战", "state": ctx.snapshot()})
	ctx.trace.next_snapshot = ctx.now + BattleTrace.SNAPSHOT_EVERY
	ctx.emit(BattleEvent.BATTLE_START, -1, {})
	ctx.drain()
	while BattleSim._both_alive(ctx) and ctx.now < limit:
		var next := BattleSim._next_instant(ctx)
		if next < 0 or next > limit:
			break
		BattleSim._trace_snapshots(ctx, next)
		ctx.now = maxi(ctx.now, next)
		pre_hp = [BattleSim._hp(ctx, 0), BattleSim._hp(ctx, 1)]
		resolve_instant(ctx, rows)
	if ctx.now > limit:
		ctx.now = limit
	for rt in ctx.sides:
		(rt as CombatantRuntime).settle_regen(ctx.now)
	result.winner = BattleSim._winner(ctx, pre_hp)
	result.duration = ctx.now
	result.log = ctx.log
	result.buffs = ctx.seen_buffs
	result.final = ctx.snapshot()
	ctx.trace.record(ctx.now, -1, BattleTrace.SNAPSHOT, {"label": "结束", "state": result.final, "winner": result.winner})
	ctx.emit(BattleEvent.BATTLE_END, -1, {"winner": result.winner})
	ctx.drain()
	return {"result": result, "rows": rows, "trace": ctx.trace}


## [method BattleSim._resolve_instant] 的同一套步骤，弹出那一段逐条记进 [param rows]
static func resolve_instant(ctx: BattleContext, rows: Array[Dictionary]) -> void:
	for rt in ctx.sides:
		(rt as CombatantRuntime).settle_regen(ctx.now)
	for rt in ctx.sides:
		if (rt as CombatantRuntime).settle_undying(ctx.now):
			ctx.emit(BattleEvent.DIED, (rt as CombatantRuntime).side, {})
	BattleSim._resolve_system(ctx)
	for rt in ctx.sides:
		var owner := rt as CombatantRuntime
		for buff in owner.expire_buffs(ctx.now):
			ctx.emit(BattleEvent.STATUS_UNSTACKED, owner.side, {
				"buff": String(buff.def.id), "delta": -buff.stacks, "stacks": 0, "reason": "expired",
			})
			for e in buff.def.on_expire:
				(e as Effect).apply(RuleContext.create(ctx, owner, RuleRuntime.create(null, 0, buff, owner.side)))
	ctx.drain()
	var steps := 0
	while steps < BattleSim.MAX_STEPS_PER_INSTANT:
		var t := ctx.schedule.peek_time()
		if t < 0 or t > ctx.now:
			break
		var entry := ctx.schedule.pop()
		var rt2 := entry[ScheduleHeap.RULE] as RuleRuntime
		var owner2 := ctx.sides[rt2.owner_side] as CombatantRuntime
		var row := _row(ctx, entry)
		if not owner2.owns_rule(rt2):
			row["kind"] = STALE
			rows.append(row)
			continue
		var mark := ctx.trace.entries.size()
		var logged := ctx.log.size()
		var fired := RuleEngine.fire_scheduled(ctx, owner2, rt2)
		var reason := _reason(ctx.trace, mark, rt2)
		row["kind"] = FIRED if fired else (SKIP if reason == "cadence" else FAILED)
		row["reason"] = "" if fired else (reason if reason != "" else "invalid")
		row["next"] = queued_at(ctx.schedule, rt2)
		row["item_fired"] = _fired_event(ctx.log, logged, rt2)
		ctx.drain()
		steps += 1
		rows.append(row)
		if not BattleSim._both_alive(ctx):
			_cut(ctx, rows, "death")
			break
	if steps > 0:
		ctx.trace.record(ctx.now, -1, BattleTrace.SCHEDULE, {"rules": steps, "heap": ctx.schedule.size()})
	if steps >= BattleSim.MAX_STEPS_PER_INSTANT:
		_cut(ctx, rows, "steps")
		push_warning("BattleSim: 同一时刻结算超过 %d 次，疑似零冷却规则" % BattleSim.MAX_STEPS_PER_INSTANT)


## 这条规则现在在堆里排在哪一刻（不在 = -1）。只读堆的内部数组
static func queued_at(heap: ScheduleHeap, rt: RuleRuntime) -> int:
	var best := -1
	for item in heap._items:
		if item[ScheduleHeap.RULE] == rt and (best < 0 or int(item[ScheduleHeap.T]) < best):
			best = int(item[ScheduleHeap.T])
	return best


## 按给的先后把 [时刻, 次序键] 推进一个新堆，再全部弹出：返回弹出的 [时刻, 次序键]（只用来核堆序，不进战斗）
static func pop_order(pairs: Array) -> Array:
	var h := ScheduleHeap.new()
	for p in pairs:
		var rt := RuleRuntime.new()
		rt.order = int(p[1])
		h.push(int(p[0]), rt)
	var out: Array = []
	while not h.is_empty():
		var e := h.pop()
		out.append([int(e[ScheduleHeap.T]), int(e[ScheduleHeap.ORDER])])
	return out


## 两场的回放事件和胜方是否逐条一致：返回 {"same", "winner": [a, b], "events": [a, b], "first_diff": 第一处不同的下标（-1 = 没有）}
static func compare(a: BattleResult, b: BattleResult) -> Dictionary:
	var at := -1
	var n := mini(a.log.size(), b.log.size())
	for i in n:
		var x := a.log[i]
		var y := b.log[i]
		if x.name != y.name or x.time != y.time or x.side != y.side or x.payload != y.payload:
			at = i
			break
	if at < 0 and a.log.size() != b.log.size():
		at = n
	return {"same": at < 0 and a.winner == b.winner and a.duration == b.duration, "winner": [a.winner, b.winner],
		"events": [a.log.size(), b.log.size()], "first_diff": at}


## 各去向几条
static func counts(rows: Array[Dictionary]) -> Dictionary:
	var out := {FIRED: 0, STALE: 0, SKIP: 0, FAILED: 0, CUT: 0}
	for r in rows:
		out[String(r["kind"])] = int(out.get(String(r["kind"]), 0)) + 1
	return out


## 同一时刻弹出了不止一条的那些时刻：{时刻: [行…]}
static func same_instant(rows: Array[Dictionary]) -> Dictionary:
	var by := {}
	for r in rows:
		var k := int(r["t"])
		if not by.has(k):
			by[k] = []
		(by[k] as Array).append(r)
	var out := {}
	for k in by:
		if (by[k] as Array).size() > 1:
			out[k] = by[k]
	return out


## 一行的固定部分：排定时刻、弹出时刻、次序键、所属一方、次序键里的那一方、来源物品、来源 buff
static func _row(ctx: BattleContext, entry: Array) -> Dictionary:
	var rt := entry[ScheduleHeap.RULE] as RuleRuntime
	@warning_ignore("integer_division")
	var key_side := int(entry[ScheduleHeap.ORDER]) / SIDE_SPAN
	return {"t": int(entry[ScheduleHeap.T]), "now": ctx.now, "order": int(entry[ScheduleHeap.ORDER]), "side": rt.owner_side,
		"key_side": key_side, "uid": rt.source_uid, "buff": String(rt.buff.def.id) if rt.buff != null and rt.buff.def != null else "",
		"kind": "", "reason": "", "next": -1, "item_fired": false}


## 这次 fire_scheduled 记下的那一条出手 / 跳过的原因（出手 = 空）
static func _reason(trace: BattleTrace, from: int, rt: RuleRuntime) -> String:
	for i in range(from, trace.entries.size()):
		var e := trace.entries[i]
		var kind := String(e["kind"])
		if (kind == BattleTrace.RULE_FIRE or kind == BattleTrace.RULE_SKIP) and int(e["side"]) == rt.owner_side \
				and int((e["data"] as Dictionary).get("order", -1)) == rt.order:
			return "" if kind == BattleTrace.RULE_FIRE else String((e["data"] as Dictionary).get("reason", ""))
	return ""


## 这次出手有没有发出来源物品的出手事件
static func _fired_event(events: Array[BattleEvent], from: int, rt: RuleRuntime) -> bool:
	if rt.source_uid == 0:
		return false
	for i in range(from, events.size()):
		var e := events[i]
		if e.name == BattleEvent.ITEM_FIRED and e.side == rt.owner_side and e.get_int(&"uid") == rt.source_uid:
			return true
	return false


## 堆里已到时刻、没轮到的条目记成截断（不弹出，只读）
static func _cut(ctx: BattleContext, rows: Array[Dictionary], why: String) -> void:
	var left: Array = []
	for item in ctx.schedule._items:
		if int(item[ScheduleHeap.T]) <= ctx.now:
			left.append(item)
	left.sort_custom(func(x: Array, y: Array) -> bool: return ScheduleHeap._less(x, y))
	for item in left:
		var row := _row(ctx, item)
		row["kind"] = CUT
		row["reason"] = why
		rows.append(row)
