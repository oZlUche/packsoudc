## MOD-424：伤害前后事件的方向与来源筛选。
## 对照原事件独立列出承受方、造成方、来源实例、途径与门槛，逐条订阅分开记：是否订阅、独立判定是否命中（第一条挡下的条件）、
## 宿主 DamageTrigger.matches 的结果、内部日志里是否发动。不重算伤害，不派发。
class_name Mod424Damage
extends RefCounted

const K := preload("res://core/run/mod_424/mod424_keys.gd")
const SUBS: Array[StringName] = [BattleEvent.DAMAGE, BattleEvent.BEFORE_DAMAGE]


## 途径与它从哪来：新载荷 route / 旧载荷只有 direct / 都没有
static func route_of(ev: BattleEvent) -> Dictionary:
	if ev.payload.has("route"):
		return {"route": int(ev.payload["route"]), "from": "route"}
	if ev.payload.has("direct"):
		return {"route": DamagePacket.Route.ATTACK if bool(ev.payload["direct"]) else DamagePacket.Route.EFFECT, "from": "direct"}
	return {"route": DamagePacket.Route.EFFECT, "from": "none"}


## 事件本身的几项：承受方、造成方、来源实例、途径、点数
static func facts(ev: BattleEvent) -> Dictionary:
	var r := route_of(ev)
	return {"victim": ev.side, "dealer": int(ev.payload.get("source_side", -1)), "uid": int(ev.payload.get("uid", 0)),
		"route": r["route"], "route_from": r["from"], "amount": int(ev.payload.get("amount", 0)), "type": String(ev.payload.get("type", ""))}


## 订阅了没有：受伤后只订 DAMAGE，受伤前只订 BEFORE_DAMAGE
static func subscribed(trig: Trigger, ev: BattleEvent) -> bool:
	return trig.subscribed_events().has(ev.name)


## 独立判定：{hit, why}。owner_side / owner_uid 是规则主人
static func expect(owner_side: int, owner_uid: int, rule: AbilityRule, ev: BattleEvent) -> Dictionary:
	var trig := rule.trigger as DamageTrigger
	if not subscribed(trig, ev):
		return {"hit": false, "why": "not_subscribed"}
	var f := facts(ev)
	var p := ev.payload
	if trig is OnBeforeDamage and bool(p.get("pure", false)):
		var immune := false
		for fx in rule.effects:
			if fx is ModifyDamage and (fx as ModifyDamage).cancel:
				immune = true
		if not immune:
			return {"hit": false, "why": "pure"}
	if trig is OnDamage and (trig as OnDamage).crit_only and not bool(p.get("crit", false)):
		return {"hit": false, "why": "crit"}
	var victim: int = f["victim"]
	var dealer: int = f["dealer"]
	match trig.direction:
		DamageTrigger.Direction.TAKEN:
			if victim != owner_side:
				return {"hit": false, "why": "dir"}
		DamageTrigger.Direction.FOE_TAKEN:
			if victim < 0 or victim == owner_side:
				return {"hit": false, "why": "dir"}
		_:
			if dealer != owner_side:
				return {"hit": false, "why": "dir"}
			if victim == owner_side:
				return {"hit": false, "why": "self_hit"}
	if trig.own_only and int(f["uid"]) != owner_uid:
		return {"hit": false, "why": "own_only"}
	if trig.landed_only and bool(p.get("cancelled", false)):
		return {"hit": false, "why": "cancelled"}
	if trig.blocked_only and (int(p.get("block", 0)) <= 0 or int(f["route"]) != DamagePacket.Route.ATTACK):
		return {"hit": false, "why": "blocked"}
	match trig.source_filter:
		DamageTrigger.SourceFilter.SELF:
			if dealer != owner_side:
				return {"hit": false, "why": "source"}
		DamageTrigger.SourceFilter.ENEMY:
			if dealer < 0 or dealer == owner_side:
				return {"hit": false, "why": "source"}
		DamageTrigger.SourceFilter.NONE:
			if dealer >= 0:
				return {"hit": false, "why": "source"}
	var want := {DamageTrigger.RouteFilter.ATTACK: DamagePacket.Route.ATTACK, DamageTrigger.RouteFilter.DOT: DamagePacket.Route.DOT,
		DamageTrigger.RouteFilter.REACTION: DamagePacket.Route.REACTION, DamageTrigger.RouteFilter.EFFECT: DamagePacket.Route.EFFECT}
	var rf := int(trig.route_filter)
	if rf == DamageTrigger.RouteFilter.DEFAULT and trig.damage_type == &"" and int(f["route"]) != DamagePacket.Route.ATTACK:
		return {"hit": false, "why": "route"}
	if want.has(rf) and int(f["route"]) != int(want[rf]):
		return {"hit": false, "why": "route"}
	if trig.damage_type != &"":
		if String(f["type"]) != String(trig.damage_type):
			return {"hit": false, "why": "type"}
	elif rf == DamageTrigger.RouteFilter.DEFAULT and not bool(p.get("provokes", true)):
		return {"hit": false, "why": "provokes"}
	if int(f["amount"]) < StatMath.from_float(trig.min_amount):
		return {"hit": false, "why": "amount"}
	return {"hit": true, "why": "ok"}


## 宿主判定：新建上下文，只调 matches（未订阅的不调）
static func host(ctx: BattleContext, rt: RuleRuntime, ev: BattleEvent) -> bool:
	if not subscribed(rt.rule.trigger, ev):
		return false
	var rc := RuleContext.create(ctx, ctx.sides[rt.owner_side], rt)
	rc.event = ev
	return rt.rule.trigger.matches(rc, ev)


## 构造项：一条事件 × 一组规则（[side, uid, rule]），只比独立与宿主
static func judge(ctx: BattleContext, ev: BattleEvent, rules: Array) -> Array:
	var out: Array = []
	for r in rules:
		var rt := RuleRuntime.create(r[2], int(r[1]), null, int(r[0]))
		var x := expect(int(r[0]), int(r[1]), r[2], ev)
		out.append({"side": r[0], "uid": r[1], "sub": subscribed((r[2] as AbilityRule).trigger, ev), "expect": x["hit"], "why": x["why"],
			"host": host(ctx, rt, ev)})
	return out


## 内部日志还原受伤前后事件（第 n 条 EVENT = 序号 n）。受伤前那条日志不带途径，标 partial
static func events(trace: BattleTrace) -> Array[BattleEvent]:
	var out: Array[BattleEvent] = []
	var seq := 0
	for e in trace.entries:
		if String(e["kind"]) != BattleTrace.EVENT:
			continue
		var d: Dictionary = e["data"]
		var n := StringName(String(d["name"]))
		if SUBS.has(n):
			var ev := BattleEvent.make(n, int(e["t"]), int(e["side"]), (d["payload"] as Dictionary).duplicate())
			ev.seq = seq
			out.append(ev)
		seq += 1
	return out


## 实战：每条受伤前后事件 × 每条伤害类订阅，各按自己的序号记。
## 受伤后：独立、宿主、实际三方对照。受伤前：内部日志不带途径、provokes、真实，也不记是改类型那遍还是正式那遍 ——
## 途径、阶段与独立判定都标未知，只记实际是否发动（日志里看得到的），不按同一包有几条去推哪一遍、该不该发动
static func table(ctx: BattleContext) -> Dictionary:
	var fired := {}
	for e in ctx.trace.entries:
		if String(e["kind"]) == BattleTrace.RULE_FIRE and (e["data"] as Dictionary).has("parent"):
			(fired.get_or_add(int(e["data"]["parent"]), {}) as Dictionary)[int(e["data"].get("order", -1))] = true
	var rts: Array = []
	for n in SUBS:
		for s in ctx.subscribers_of(n):
			if (s as RuleRuntime).rule.trigger is DamageTrigger:
				rts.append(s)
	var rows: Array = []
	var bad: Array = []
	var before_seqs: Array = []
	for ev in events(ctx.trace):
		var before := ev.name == BattleEvent.BEFORE_DAMAGE
		if before:
			before_seqs.append(ev.seq)
		for s in rts:
			var rt := s as RuleRuntime
			if not subscribed(rt.rule.trigger, ev):
				continue
			var acted := (fired.get(ev.seq, {}) as Dictionary).has(rt.order)
			var row := {"seq": ev.seq, "name": String(ev.name), "side": rt.owner_side, "uid": rt.source_uid, "acted": acted}
			if before:
				row.merge({"route": "unknown" if not ev.payload.has("route") else str(ev.payload["route"]), "pass": "unknown", "expect": null, "why": "unknown"})
			else:
				var x := expect(rt.owner_side, rt.source_uid, rt.rule, ev)
				row.merge({"route": str(route_of(ev)["route"]), "expect": x["hit"], "why": x["why"], "host": host(ctx, rt, ev)})
				if row["host"] != x["hit"] or acted != x["hit"]:
					bad.append(row)
			rows.append(row)
	return {"rows": rows, "bad": bad, "before_seqs": before_seqs}


static func detail(ctx: BattleContext, raw: Variant = {}) -> Dictionary:
	var k := K.resolve(raw)
	if not k["on"]:
		return k
	var t := table(ctx)
	t["on"] = true
	return t
