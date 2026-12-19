## MOD-427：状态增层与清空事件的监听边界。
## 按内部日志还原 STATUS_APPLIED / STATUS_UNSTACKED（第 n 条 EVENT = 序号 n），逐条记本次增量、剩余层、施加方、承受方与原因；
## 每条订阅分开记独立判定（第一条挡下的条件）、宿主 matches、实际是否发动、同一条通知是否被重复计入。不改到期与清除。
class_name Mod427Status
extends RefCounted

const K := preload("res://core/run/mod_427/mod427_keys.gd")
const SUBS: Array[StringName] = [BattleEvent.STATUS_APPLIED, BattleEvent.STATUS_UNSTACKED]


static func facts(ev: BattleEvent) -> Dictionary:
	var p := ev.payload
	var out := {"name": String(ev.name), "buff": String(p.get("buff", "")), "victim": ev.side, "delta": int(p.get("delta", 0)),
		"stacks": null, "source": null, "reason": String(p["reason"]) if p.has("reason") else "unknown"}
	if p.has("stacks"):
		out["stacks"] = int(p["stacks"])
	if p.has("source_side"):
		out["source"] = int(p["source_side"])
	return out


static func is_status(trig: Trigger) -> bool:
	return trig is OnStatusApplied or trig is OnStatusRemoved


## 独立判定：{hit, why}
static func expect(owner_side: int, born: int, trig: Trigger, ev: BattleEvent) -> Dictionary:
	if not trig.subscribed_events().has(ev.name):
		return {"hit": false, "why": "not_subscribed"}
	if born > ev.seq:
		return {"hit": false, "why": "born_after"}
	var p := ev.payload
	var buff := String(p.get("buff", ""))
	if trig is OnStatusRemoved:
		var r := trig as OnStatusRemoved
		if r.buff_id == &"":
			return {"hit": false, "why": "empty_filter"}
		if buff != String(r.buff_id):
			return {"hit": false, "why": "buff"}
		if (ev.side == owner_side) != r.on_self:
			return {"hit": false, "why": "side"}
		if int(p.get("stacks", 1)) > 0:
			return {"hit": false, "why": "left" if p.has("stacks") else "no_stacks"}
		return {"hit": true, "why": "ok"}
	var a := trig as OnStatusApplied
	if a.buff_id != &"" and buff != String(a.buff_id):
		return {"hit": false, "why": "buff"}
	if (ev.side == owner_side) != a.on_self:
		return {"hit": false, "why": "side"}
	if a.by_self:
		if not p.has("source_side"):
			return {"hit": false, "why": "no_source"}
		if int(p["source_side"]) != owner_side:
			return {"hit": false, "why": "by_self"}
	if int(p.get("delta", 0)) <= 0:
		return {"hit": false, "why": "delta"}
	return {"hit": true, "why": "ok"}


static func host(ctx: BattleContext, rt: RuleRuntime, ev: BattleEvent) -> bool:
	if not rt.rule.trigger.subscribed_events().has(ev.name):
		return false
	var rc := RuleContext.create(ctx, ctx.sides[rt.owner_side], rt)
	rc.event = ev
	return rt.rule.trigger.matches(rc, ev)


## 构造项：一条事件 × [[side, rule], ...]
static func judge(ctx: BattleContext, ev: BattleEvent, rules: Array) -> Array:
	var out: Array = []
	for r in rules:
		var rt := RuleRuntime.create(r[1], 0, null, int(r[0]))
		var x := expect(int(r[0]), 0, (r[1] as AbilityRule).trigger, ev)
		out.append({"side": r[0], "expect": x["hit"], "why": x["why"], "host": host(ctx, rt, ev)})
	return out


## 内部日志里的状态事件（含 STATUS_STACKED，便于对照增层与刷新）
static func events(trace: BattleTrace) -> Array[BattleEvent]:
	var out: Array[BattleEvent] = []
	var seq := 0
	for e in trace.entries:
		if String(e["kind"]) != BattleTrace.EVENT:
			continue
		var d: Dictionary = e["data"]
		var n := StringName(String(d["name"]))
		if SUBS.has(n) or n == BattleEvent.STATUS_STACKED:
			var ev := BattleEvent.make(n, int(e["t"]), int(e["side"]), (d["payload"] as Dictionary).duplicate())
			ev.seq = seq
			out.append(ev)
		seq += 1
	return out


## 实战：每条增层 / 清空事件 × 每条状态订阅
static func table(ctx: BattleContext) -> Dictionary:
	var fires := {}
	for e in ctx.trace.entries:
		if String(e["kind"]) == BattleTrace.RULE_FIRE and (e["data"] as Dictionary).has("parent"):
			var key := "%d:%d:%d" % [int(e["data"]["parent"]), int(e["side"]), int(e["data"].get("order", -1))]
			fires[key] = int(fires.get(key, 0)) + 1
	var rts: Array = []
	for n in SUBS:
		for s in ctx.subscribers_of(n):
			if is_status((s as RuleRuntime).rule.trigger) and not rts.has(s):
				rts.append(s)
	var rows: Array = []
	var bad: Array = []
	var dup: Array = []
	for ev in events(ctx.trace):
		if not SUBS.has(ev.name):
			continue
		for s in rts:
			var rt := s as RuleRuntime
			if not rt.rule.trigger.subscribed_events().has(ev.name):
				continue
			var x := expect(rt.owner_side, rt.born, rt.rule.trigger, ev)
			var h := host(ctx, rt, ev) if rt.born <= ev.seq else false
			var n := int(fires.get("%d:%d:%d" % [ev.seq, rt.owner_side, rt.order], 0))
			var row := facts(ev)
			row.merge({"seq": ev.seq, "side": rt.owner_side, "uid": rt.source_uid, "expect": x["hit"], "why": x["why"], "host": h, "acted": n > 0})
			rows.append(row)
			if x["hit"] != h or (n > 0) != h:
				bad.append(row)
			if n > 1:
				dup.append(row)
	return {"rows": rows, "bad": bad, "dup": dup}


## 状态流：[[seq, name, side, buff, delta, stacks, reason], ...]
static func flow(ctx: BattleContext, buff: String = "") -> Array:
	var out: Array = []
	for ev in events(ctx.trace):
		var f := facts(ev)
		if buff == "" or f["buff"] == buff:
			out.append([ev.seq, f["name"], f["victim"], f["buff"], f["delta"], f["stacks"], f["reason"]])
	return out


static func detail(ctx: BattleContext, raw: Variant = {}) -> Dictionary:
	var k := K.resolve(raw)
	if not k["on"]:
		return k
	var t := table(ctx)
	t["on"] = true
	return t
