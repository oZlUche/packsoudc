## MOD-422：出手事件的监听范围与实际响应者。
## 从已编译的连结图（CombatantRuntime.item_links）、双方 uid 与标签独立重建每条 ITEM_FIRED 的监听清单：
## 逐条订阅记独立判定与原因、宿主 OnItemFired.matches 的结果、内部日志里是否真的出手。
## 只读：不派发、不调用邻件；宿主判定只在新建的 RuleContext 上调 matches，不碰规则状态。
class_name Mod422Fired
extends RefCounted

const K := preload("res://core/run/mod_422/mod422_keys.gd")


## 独立判定：{hit, why}。why 是第一条挡下的条件，命中时为 ok
static func expect(ctx: BattleContext, rt: RuleRuntime, event: BattleEvent) -> Dictionary:
	var trig := rt.rule.trigger as OnItemFired
	var owner := ctx.sides[rt.owner_side] as CombatantRuntime
	var own := event.side == rt.owner_side
	var uid := int(event.payload.get("uid", 0))
	var mine := rt.source_uid
	if rt.born > event.seq:
		return {"hit": false, "why": "born_after"}
	if own != trig.same_side:
		return {"hit": false, "why": "side"}
	if trig.self_only:
		if mine != 0 and uid == mine:
			return {"hit": true, "why": "ok"}
		return {"hit": false, "why": "not_self"}
	if not trig.include_self and uid == mine:
		if own:
			return {"hit": false, "why": "self"}
		if mine != 0:
			return {"hit": true, "why": "self_other_side"}     # 对侧碰巧同 uid：按理该听（宿主只比 uid，会挡）
	if not trig.source_uids.is_empty() and not trig.source_uids.has(uid):
		return {"hit": false, "why": "uid_list"}
	if trig.source == OnItemFired.Source.LINKED:
		if not own:
			return {"hit": false, "why": "linked_other_side"}
		if mine == 0:
			return {"hit": false, "why": "linked_no_owner"}
		var linked: Array = owner.item_links.get(mine, [])
		if not linked.has(uid):
			return {"hit": false, "why": "not_linked"}
	if not trig.source_tags.is_empty():
		var shooter := ctx.sides[event.side] as CombatantRuntime
		var tags: Array = shooter.item_tags.get(uid, [])
		var any := false
		for tag in trig.source_tags:
			if tags.has(tag):
				any = true
		if not any:
			return {"hit": false, "why": "tag"}
	return {"hit": true, "why": "ok"}


## 宿主判定：新建上下文，只调 matches
static func host(ctx: BattleContext, rt: RuleRuntime, event: BattleEvent) -> bool:
	var rc := RuleContext.create(ctx, ctx.sides[rt.owner_side], rt)
	rc.event = event
	return rt.rule.trigger.matches(rc, event)


## 内部日志里的出手事件，按派发序号还原（每条事件都记一条 EVENT，第 n 条就是序号 n）
static func fired_events(trace: BattleTrace) -> Array[BattleEvent]:
	var out: Array[BattleEvent] = []
	var seq := 0
	for e in trace.entries:
		if String(e["kind"]) != BattleTrace.EVENT:
			continue
		var d: Dictionary = e["data"]
		if String(d["name"]) == String(BattleEvent.ITEM_FIRED):
			var ev := BattleEvent.make(BattleEvent.ITEM_FIRED, int(e["t"]), int(e["side"]), d["payload"])
			ev.seq = seq
			out.append(ev)
		seq += 1
	return out


## 实际响应：父事件序号 → [{side, order, uid}]（只认带父事件的出手与按消耗跳过）
static func responses(trace: BattleTrace) -> Dictionary:
	var out := {}
	for e in trace.entries:
		var kind := String(e["kind"])
		if kind != BattleTrace.RULE_FIRE and kind != BattleTrace.RULE_SKIP:
			continue
		var d: Dictionary = e["data"]
		if not d.has("parent"):
			continue
		(out.get_or_add(int(d["parent"]), []) as Array).append({"side": int(e["side"]), "order": int(d.get("order", -1)), "uid": int(d.get("uid", 0)),
			"fired": kind == BattleTrace.RULE_FIRE, "reason": String(d.get("reason", ""))})
	return out


## 按冷却跳过的记录不带父事件：按「方 : 规则次序 : 时刻」计数，留给同一刻命中却没出手的那几行认领
static func cadence_skips(trace: BattleTrace) -> Dictionary:
	var out := {}
	for e in trace.entries:
		var d: Dictionary = e["data"]
		if String(e["kind"]) == BattleTrace.RULE_SKIP and String(d.get("reason", "")) == "cadence" and not d.has("parent"):
			var key := "%d:%d:%d" % [int(e["side"]), int(d.get("order", -1)), int(e["t"])]
			out[key] = int(out.get(key, 0)) + 1
	return out


## 一场（已打完、带内部日志）的监听清单：每条出手事件 × 每条订阅
static func table(ctx: BattleContext) -> Dictionary:
	var rows: Array = []
	var resp := responses(ctx.trace)
	var subs: Array = ctx.subscribers_of(BattleEvent.ITEM_FIRED).duplicate()
	var bad: Array = []
	var why := {}
	var cad := cadence_skips(ctx.trace)
	var blocked := {}
	var pending := {}
	for ev in fired_events(ctx.trace):
		var got: Array = resp.get(ev.seq, [])
		for s in subs:
			var rt := s as RuleRuntime
			if not (rt.rule.trigger is OnItemFired):
				continue
			var x := expect(ctx, rt, ev)
			var h := host(ctx, rt, ev) if rt.born <= ev.seq else false
			var acted := false
			var cost_skip := false
			for g in got:
				if int(g["side"]) == rt.owner_side and int(g["order"]) == rt.order:
					if bool(g["fired"]):
						acted = true
					elif String(g["reason"]) == "cost":
						cost_skip = true
			# 命中却没出手：先认带父事件的消耗跳过；冷却跳过不带父事件，留到第二遍按同一刻同一条规则认领
			var block := ""
			var key := "%d:%d:%d" % [rt.owner_side, rt.order, ev.time]
			if h and not acted and cost_skip:
				block = "cost"
			var row := {"seq": ev.seq, "from_side": ev.side, "from_uid": int(ev.payload.get("uid", 0)), "side": rt.owner_side,
				"uid": rt.source_uid, "order": rt.order, "expect": x["hit"], "why": x["why"], "host": h, "acted": acted, "blocked": block}
			rows.append(row)
			why[x["why"]] = int(why.get(x["why"], 0)) + 1
			if h and not acted and block == "":
				(pending.get_or_add(key, []) as Array).append(row)
	# 第二遍：同一刻同一条规则只有一行待认领，且有冷却跳过 → 唯一归因；两行以上 → 不能唯一归因，只记合计（行标 cadence_shared）
	var totals: Array = []
	for key in pending:
		var cands: Array = pending[key]
		var have := int(cad.get(key, 0))
		if have <= 0:
			continue
		if cands.size() == 1:
			cands[0]["blocked"] = "cadence"
			cad[key] = have - 1
		else:
			var used := mini(have, cands.size())
			for r in cands:
				r["blocked"] = "cadence_shared"
			cad[key] = have - used
			var parts: PackedStringArray = String(key).split(":")
			totals.append({"side": int(parts[0]), "order": int(parts[1]), "t": int(parts[2]), "rows": cands.size(), "skips": have})
	for row in rows:
		var block := String(row["blocked"])
		if block != "":
			blocked[block] = int(blocked.get(block, 0)) + 1
		if row["expect"] != row["host"] or (row["acted"] != row["host"] and block == ""):
			bad.append(row)
	var left := 0
	for k in cad:
		left += int(cad[k])
	return {"rows": rows, "bad": bad, "why": why, "blocked": blocked, "cadence_unclaimed": left, "cadence_totals": totals}


## 某条事件上真的响应的 [side, uid]，按日志顺序
static func acted_on(t: Dictionary, seq: int) -> Array:
	var out: Array = []
	for r in t["rows"]:
		if int(r["seq"]) == seq and r["acted"]:
			out.append([r["side"], r["uid"]])
	return out


## 出手序列：[[side, uid], ...]（按序号）与次数
static func fire_list(ctx: BattleContext) -> Array:
	var out: Array = []
	for ev in fired_events(ctx.trace):
		out.append([ev.side, int(ev.payload.get("uid", 0))])
	return out


static func detail(ctx: BattleContext, raw: Variant = {}) -> Dictionary:
	var k := K.resolve(raw)
	if not k["on"]:
		return k
	var t := table(ctx)
	t["on"] = true
	t["why_on"] = k["why"]
	return t
