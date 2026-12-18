## MOD-238 多种元素印并存时的反应选择与消耗：只读。沿原 ReactionResolver（strongest_other → find → _resolve：N = min(已有, 新来)、
## _consume 按身上顺序扣、扣不到保底以下；余量照常叠、不再反应）把一次施加前后的印与反应拆开列。
## - [method marks]：一方身上的印（按元素合计 + 逐个状态 {buff, element, stacks, guard}）
## - [method predict]：给 [param victim] 加 [param n] 层 [param def] 之前，原规则会选哪种旧印（含同层平局与按 ELEMENTS 顺序的依据）、
##   N、逐个状态计入几层 / 实际扣几层、余量。只读，不扣、不发事件。没有原始依据（不是印、对方已死、反应中）就写原因，不猜。
## - [method observe]：照原入口跑一次施加（[param run_it]），前后各拍一次印，从这次发出的事件取实际 N、实际扣层与余量；核只反应一次。
## - [method from_log]：从一场战斗的日志重建每次反应（施印方顺序互换的实战对照用）。
## 不接管图鉴、不重抽效果、不改反应表与战斗。
class_name Mod238Marks
extends RefCounted

const K_REACT := "react"
const K_STACK := "stack"            # 没有异色印：照常叠（同元素就是加层）
const K_NO_TABLE := "no_table"      # 有异色印，但这对元素表里没反应：照常叠
const K_NOT_MARK := "not_mark"      # 状态不带元素：不问反应
const K_REACTING := "reacting"      # 反应结算中施加：不再反应
const K_DEAD := "dead"
const K_IMMUNE := "immune"

const BASIS_ONLY := "only"               # 只有一种异色印
const BASIS_MOST := "most"               # 层数最多
const BASIS_ORDER := "tie_elements_order"  # 同层并列，按 ReactionResolver.ELEMENTS 的顺序取前者


static func marks(who: CombatantRuntime) -> Dictionary:
	var by_el := {}
	var rows: Array = []
	for b in who.buffs:
		var inst := b as BuffInstance
		if inst.def.element == &"":
			continue
		by_el[String(inst.def.element)] = int(by_el.get(String(inst.def.element), 0)) + inst.stacks
		rows.append({"buff": String(inst.def.id), "element": String(inst.def.element), "stacks": inst.stacks, "guard": inst.guard})
	return {"by_element": by_el, "rows": rows}


static func predict(ctx: BattleContext, victim: CombatantRuntime, def: BuffDef, n: int) -> Dictionary:
	var out := {"buff": String(def.id) if def != null else "", "incoming": String(def.element) if def != null else "", "n": n}
	if def == null or def.element == &"":
		out["kind"] = K_NOT_MARK
		return out
	if victim.is_immune(def.id):
		out["kind"] = K_IMMUNE
		return out
	if victim.dead:
		out["kind"] = K_DEAD
		return out
	if ctx != null and ctx.reacting > 0:
		out["kind"] = K_REACTING
		return out
	var counts := {}
	var most := 0
	for e in ReactionResolver.ELEMENTS:
		if e == def.element:
			continue
		var c := ReactionResolver.mark_stacks(victim, e)
		if c > 0:
			counts[String(e)] = c
			most = maxi(most, c)
	var present := ReactionResolver.strongest_other(victim, def.element)
	out["others"] = counts
	if present == &"":
		out["kind"] = K_STACK
		out["leftover"] = n
		return out
	var tied: Array = []
	for e in ReactionResolver.ELEMENTS:
		if int(counts.get(String(e), 0)) == most:
			tied.append(String(e))
	out["present"] = String(present)
	out["tied"] = tied
	out["basis"] = BASIS_ONLY if counts.size() == 1 else (BASIS_ORDER if tied.size() > 1 else BASIS_MOST)
	var reaction := ReactionResolver.find(present, def.element)
	if reaction == null:
		out["kind"] = K_NO_TABLE
		out["leftover"] = n
		return out
	var big := mini(ReactionResolver.mark_stacks(victim, present), n)
	out["kind"] = K_REACT
	out["reaction"] = String(reaction.id)
	out["N"] = big
	out["leftover"] = n - big
	var left := big
	var deduct: Array = []
	for b in victim.buffs:
		var inst := b as BuffInstance
		if inst.def.element != present or left <= 0:
			continue
		var counted := mini(left, inst.stacks)
		var real := mini(counted, maxi(0, inst.stacks - inst.guard))
		deduct.append({"buff": String(inst.def.id), "counted": counted, "actual": real, "guard": inst.guard})
		left -= counted
	out["deduct"] = deduct
	return out


## 照原入口跑一次施加。[param run_it] 无参，里面调原 ApplyStatus.give / ApplyStatus.apply。关记录时只跑、返回空表
static func observe(ctx: BattleContext, victim: CombatantRuntime, def: BuffDef, n: int, run_it: Callable, cfg: Mod238Config = null) -> Dictionary:
	if cfg != null and cfg.why() != "":
		run_it.call()
		return {}
	var before := marks(victim)
	var pred := predict(ctx, victim, def, n)
	var from := ctx.log.size()
	run_it.call()
	var after := marks(victim)
	var reactions: Array = []
	var unstacked: Array = []
	var stacked: Array = []
	for i in range(from, ctx.log.size()):
		var ev := ctx.log[i] as BattleEvent
		if ev.side != victim.side and ev.name != BattleEvent.EFFECT_RESOLVED:
			continue
		if ev.name == BattleEvent.EFFECT_RESOLVED and String(ev.payload.get("effect", "")) == ReactionResolver.EFFECT and ev.side == victim.side:
			reactions.append({"reaction": String(ev.payload.get("reaction", "")), "N": int(ev.payload.get("stacks", 0)),
				"elements": (ev.payload.get("elements", []) as Array).duplicate()})
		elif ev.name == BattleEvent.STATUS_UNSTACKED and String(ev.payload.get("reason", "")) == ReactionResolver.REASON:
			unstacked.append({"buff": String(ev.payload.get("buff", "")), "delta": int(ev.payload.get("delta", 0)), "left": int(ev.payload.get("stacks", 0))})
		elif ev.name == BattleEvent.STATUS_STACKED:
			stacked.append({"buff": String(ev.payload.get("buff", "")), "delta": int(ev.payload.get("delta", 0)), "stacks": int(ev.payload.get("stacks", 0))})
	# 余量：原 before_status 返回 n − N，give 再叠上。反应效果自己叠的同种印（爆燃的灼伤、凝毒补的保底中毒）在它前面，
	# 所以余量 > 0 时取这种印的最后一笔加层；余量为 0 时这次施加不再加层
	var real_n := int((reactions[0] as Dictionary)["N"]) if not reactions.is_empty() else 0
	var tail := 0
	if n - real_n > 0 and not stacked.is_empty() and String((stacked.back() as Dictionary)["buff"]) == String(def.id):
		tail = int((stacked.back() as Dictionary)["delta"])
	return {"before": before, "after": after, "predict": pred, "reactions": reactions, "unstacked": unstacked,
		"stacked": stacked, "leftover_added": tail, "once": reactions.size() <= 1}


## 从一场的日志重建 [param side] 挨的每次反应：{seq, reaction, present, incoming, N, unstacked（紧挨在它前面的反应扣层）}
static func from_log(ctx: BattleContext, side: int = 1) -> Array:
	var out: Array = []
	var pending: Array = []
	for e in ctx.log:
		var ev := e as BattleEvent
		if ev.side != side:
			continue
		if ev.name == BattleEvent.STATUS_UNSTACKED and String(ev.payload.get("reason", "")) == ReactionResolver.REASON:
			pending.append({"buff": String(ev.payload.get("buff", "")), "delta": int(ev.payload.get("delta", 0)), "left": int(ev.payload.get("stacks", 0))})
			continue
		if ev.name == BattleEvent.EFFECT_RESOLVED and String(ev.payload.get("effect", "")) == ReactionResolver.EFFECT:
			var els: Array = ev.payload.get("elements", [])
			out.append({"seq": ev.seq, "time": ev.time, "reaction": String(ev.payload.get("reaction", "")),
				"present": String(els[0]) if els.size() > 0 else "", "incoming": String(els[1]) if els.size() > 1 else "",
				"N": int(ev.payload.get("stacks", 0)), "unstacked": pending.duplicate()})
		pending.clear()
	return out
