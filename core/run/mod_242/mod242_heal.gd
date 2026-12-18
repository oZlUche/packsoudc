## MOD-242：直接治疗、持续回复和实际阻疗的只读拆分。照 CombatantRuntime.heal / heal_kept 的口径算，
## 但不调用它们、不改身上任何东西：一口治疗拆成「真回上 / 溢出（缺血装不下）/ 被截（其中本来真能回上的部分）」，
## 身上每个阻疗状态的作用范围（所有治疗 + 每秒回血，还是只截带某些标签的道具治疗）单列。不读角色专属牌。
class_name Mod242Heal
extends RefCounted

const K := preload("res://core/run/mod_242/mod242_keys.gd")


## 身上每个阻疗状态：{buff, percent, tags, heals: all | tagged, regen, echo}，按登记顺序
static func scope(rt: CombatantRuntime) -> Array:
	var out: Array = []
	for b in rt.buffs:
		var d := (b as BuffInstance).def
		if d.heal_cut <= 0:
			continue
		var tags: Array = Array(d.heal_cut_tags).map(func(t: StringName) -> String: return String(t))
		out.append({"buff": String(d.id), "percent": clampi(d.heal_cut, 0, 100), "tags": tags,
			"heals": "all" if tags.is_empty() else "tagged", "regen": tags.is_empty(), "echo": String(d.heal_echo)})
	return out


## 一口 [param amount]（定点）、来源标签 [param tags] 的治疗打到 [param rt] 身上会怎样。关了只给开关结果
static func plan(rt: CombatantRuntime, amount: int, tags: Array = [], cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	var out := {"on": k["on"], "why": k["why"]}
	if not bool(k["on"]):
		return out
	var room := maxi(0, rt.resources.maximum(BattleStats.RES_HP) - rt.resources.current(BattleStats.RES_HP))
	var left := maxi(0, amount)
	var cuts: Array = []
	var skipped: Array = []
	if rt.dead:
		left = 0
	for s in scope(rt):
		if left <= 0:
			break
		if s["heals"] == "tagged" and not (s["tags"] as Array).any(func(t: String) -> bool: return tags.has(StringName(t)) or tags.has(t)):
			skipped.append(s["buff"])
			continue
		var cut := mini(left, StatMath.mul(left, StatMath.from_percent(int(s["percent"]))))
		var lost := mini(left, room) - mini(left - cut, room)
		cuts.append({"buff": s["buff"], "cut": cut, "lost": lost})
		left -= cut
	var healed := mini(left, room)
	var blocked := 0
	var blocked_real := 0
	for c in cuts:
		blocked += int(c["cut"])
		blocked_real += int(c["lost"])
	out.merge({"asked": maxi(0, amount), "room": room, "dead": rt.dead, "cuts": cuts, "skipped": skipped,
		"after_cut": left, "healed": healed, "overflow": left - healed, "blocked": blocked, "blocked_real": blocked_real})
	return out


## 每秒回血：还剩几成（与 heal_kept 同口径）和打折后的速率；只截道具治疗的状态不算
static func regen(rt: CombatantRuntime, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	var out := {"on": k["on"], "why": k["why"]}
	if not bool(k["on"]):
		return out
	var kept := StatMath.ONE
	var by: Array = []
	for s in scope(rt):
		if bool(s["regen"]):
			kept = StatMath.mul(kept, StatMath.ONE - StatMath.from_percent(int(s["percent"])))
			by.append(s["buff"])
	var rate := rt.stat(BattleStats.regen_of_resource(BattleStats.RES_HP), 0)
	out.merge({"kept": maxi(0, kept), "by": by, "rate": rate, "rate_after": StatMath.mul(rate, maxi(0, kept)) if rate > 0 else 0})
	return out


## 原日志里一方的治疗合计：直接治疗（reason heal）、每秒回血（regen）、被阻（heal_cut，按状态分）
static func from_log(p_log: Array, side: int) -> Dictionary:
	var out := {"heal": 0, "heal_events": 0, "regen": 0, "blocked": {}}
	for e in p_log:
		var ev := e as BattleEvent
		if ev == null or ev.side != side:
			continue
		if ev.name == BattleEvent.RESOURCE_CHANGED and String(ev.payload.get("key", "")) == String(BattleStats.RES_HP) and ev.get_int(&"delta") > 0:
			var why := String(ev.payload.get("reason", ""))
			if why == String(BattleEvent.REASON_HEAL):
				out["heal"] = int(out["heal"]) + ev.get_int(&"delta")
				out["heal_events"] = int(out["heal_events"]) + 1
			elif why == String(BattleEvent.REASON_REGEN):
				out["regen"] = int(out["regen"]) + ev.get_int(&"delta")
		elif ev.name == BattleEvent.EFFECT_RESOLVED and String(ev.payload.get("effect", "")) == CombatantRuntime.HEAL_CUT_EFFECT:
			var b := String(ev.payload.get("buff", ""))
			(out["blocked"] as Dictionary)[b] = int((out["blocked"] as Dictionary).get(b, 0)) + ev.get_int(&"amount")
	return out
