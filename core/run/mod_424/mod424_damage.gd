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


## 受伤前那条补途径：之后第一条同承受方、同造成方、同来源实例的受伤后事件
static func pair_route(evs: Array[BattleEvent], before: BattleEvent) -> Dictionary:
	for ev in evs:
		if ev.name == BattleEvent.DAMAGE and ev.seq > before.seq and ev.side == before.side \
				and int(ev.payload.get("source_side", -1)) == int(before.payload.get("source_side", -1)) \
				and int(ev.payload.get("uid", 0)) == int(before.payload.get("uid", 0)):
			return {"route": ev.payload.get("route", null), "provokes": ev.payload.get("provokes", true), "pure": ev.payload.get("pure", false), "at": ev.seq}
	return {}


## 受伤前分两遍：跨阵营、非真实的一包先跑一遍「改类型」（只放行出手方带改类型效果的规则），再跑正式一遍（不再放行它们）。
## 内部日志不记是哪一遍，按「同一包配到的受伤前有两条，前一条是改类型那遍」认
static func pass_gate(rule: AbilityRule, pass_kind: String) -> String:
	var conv := false
	for fx in rule.effects:
		if fx is ConvertDamageType:
			conv = true
	conv = conv and (rule.trigger as DamageTrigger).direction == DamageTrigger.Direction.DEALT
	if pass_kind == "convert" and not conv:
		return "convert_pass"
	if pass_kind == "main" and conv:
		return "converter_main"
	return ""


## 实战：每条受伤前后事件 × 每条伤害类订阅。受伤后三方对照；受伤前用配对补的途径对照独立与实际（宿主那一遍要正在结算的包，事后调不了）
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
	var evs := events(ctx.trace)
	var rows: Array = []
	var bad: Array = []
	var unpaired := 0
	var by_at := {}
	for ev in evs:
		if ev.name == BattleEvent.BEFORE_DAMAGE:
			var pr0 := pair_route(evs, ev)
			if not pr0.is_empty():
				(by_at.get_or_add(int(pr0["at"]), []) as Array).append(ev.seq)
	var passes := {}
	for at in by_at:
		var list: Array = by_at[at]
		for i in list.size():
			passes[int(list[i])] = "convert" if list.size() >= 2 and i == 0 else "main"
	for ev in evs:
		var probe := ev
		if ev.name == BattleEvent.BEFORE_DAMAGE:
			var pr := pair_route(evs, ev)
			if pr.is_empty() or pr["route"] == null:
				unpaired += 1
				continue
			probe = BattleEvent.make(ev.name, ev.time, ev.side, ev.payload.duplicate())
			probe.seq = ev.seq
			probe.payload["route"] = pr["route"]
			probe.payload["provokes"] = pr["provokes"]
			if pr["pure"]:
				probe.payload["pure"] = true
		for s in rts:
			var rt := s as RuleRuntime
			if not subscribed(rt.rule.trigger, ev):
				continue
			var x := expect(rt.owner_side, rt.source_uid, rt.rule, probe)
			var gate := pass_gate(rt.rule, String(passes.get(ev.seq, ""))) if ev.name == BattleEvent.BEFORE_DAMAGE else ""
			if gate != "" and x["hit"]:
				x = {"hit": false, "why": gate}
			var acted := (fired.get(ev.seq, {}) as Dictionary).has(rt.order)
			var row := {"seq": ev.seq, "name": String(ev.name), "side": rt.owner_side, "uid": rt.source_uid, "route": int(probe.payload["route"]), "pass": String(passes.get(ev.seq, "")),
				"expect": x["hit"], "why": x["why"], "acted": acted}
			if ev.name == BattleEvent.DAMAGE:
				row["host"] = host(ctx, rt, ev)
				if row["host"] != x["hit"]:
					bad.append(row)
			if acted != x["hit"]:
				bad.append(row)
			rows.append(row)
	return {"rows": rows, "bad": bad, "unpaired": unpaired}


static func detail(ctx: BattleContext, raw: Variant = {}) -> Dictionary:
	var k := K.resolve(raw)
	if not k["on"]:
		return k
	var t := table(ctx)
	t["on"] = true
	return t
