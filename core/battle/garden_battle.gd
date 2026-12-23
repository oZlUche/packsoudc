## GARDENER-03 园丁的战斗结算（docs/plans/2026-12-18-gardener-cards.md 06M05、06P07、06P08）。
##
## 开战前按摆法锁进 [member CombatantSpec.garden]（[code]core/run/roles/gardener_cards.gd[/code]），这里只按它结算：
## - `graft` {武器 uid: [{id, group}…]}：武器每次自己出手（到点或被驱动）触发当前那一项，再轮到下一项；落空也轮，出手失败不轮。
##   主食返还这一下实际耗的耐力 30%；蔬菜得到实际直接伤害 20% 的护甲；水果治疗 15%；药材存 30% 的毒，之后三秒每秒发作一份
## - `thorn` 百分点：每场第一次被敌方直接攻击打掉护甲，按掉的护甲反击一次
## - `prune` {武器 uid: 百分点}：首次出手的等待缩短
## 每场的计数在 [member CombatantRuntime.garden_state]，开战时是空的
extends RefCounted

const EFFECT := "garden_graft"
const ORIGIN_GRAFT := "card:card_gardener_graft"
const ORIGIN_THORN := "card:card_gardener_thorn"
const STAPLE_PCT := 30
const VEG_PCT := 20
const FRUIT_PCT := 15
const HERB_PCT := 30
const HERB_TICKS := 3


#region 嫁接
## 这一下出手轮不轮得到嫁接
static func grafts(owner: CombatantRuntime, rc: RuleContext) -> bool:
	return rc.kind in [RuleEngine.KIND_AUTO, RuleEngine.KIND_CALL] and rc.runtime.buff == null \
		and (owner.garden.get("graft", {}) as Dictionary).has(rc.source_uid())


## 效果结算之前：开始记这一下打出的直接伤害
static func begin(owner: CombatantRuntime, rc: RuleContext) -> void:
	owner.garden_state["tally"] = {"uid": rc.source_uid(), "seq": rc.fire_seq, "sum": 0}


## 效果结算之后：触发当前那一项，轮到下一项
static func finish(ctx: BattleContext, owner: CombatantRuntime, rc: RuleContext, paid: int) -> void:
	var st := owner.garden_state
	var dealt := int((st.get("tally", {}) as Dictionary).get("sum", 0))
	st.erase("tally")
	var uid := rc.source_uid()
	var row: Array = owner.garden["graft"][uid]
	var steps: Dictionary = st.get_or_add("step", {})
	var at := int(steps.get(uid, 0))
	steps[uid] = (at + 1) % row.size()
	if not owner.is_alive():
		return
	var entry: Dictionary = row[at]
	var got := 0
	match String(entry["group"]):
		"staple":
			if owner.resources.has(BattleStats.RES_STAMINA):
				got = owner.resources.change(BattleStats.RES_STAMINA, _pct(paid, STAPLE_PCT), BattleEvent.REASON_REGEN) if paid > 0 else 0
		"veg":
			got = _pct(dealt, VEG_PCT)
			DamageResolver._expand_resource(owner, BattleStats.RES_ARMOR, got, &"gardener_graft")
		"fruit":
			var hp := owner.resources.current(BattleStats.RES_HP)
			if dealt > 0:
				owner.heal(ctx, _pct(dealt, FRUIT_PCT))
			got = owner.resources.current(BattleStats.RES_HP) - hp
		_:
			got = _pct(dealt, HERB_PCT)
			if got > 0:
				var pools: Array = st.get_or_add("poison", [])
				pools.append({"at": ctx.now + StatMath.ONE, "left": got, "ticks": HERB_TICKS})
	if got > 0:
		ctx.emit(BattleEvent.EFFECT_RESOLVED, owner.side, {"effect": EFFECT, "uid": uid, "crop": entry["id"], "group": entry["group"], "fp": got})


static func _pct(v: int, pct: int) -> int:
	@warning_ignore("integer_division")
	return maxi(0, v * pct / 100)


## 药材的毒：下一份什么时候发作（没有就 -1）
static func next_due(ctx: BattleContext) -> int:
	var best := -1
	for raw in ctx.sides:
		for pool: Dictionary in (raw as CombatantRuntime).garden_state.get("poison", []):
			if best < 0 or int(pool["at"]) < best:
				best = maxi(int(pool["at"]), ctx.now)
	return best


## 每次药材各走各的三份，最后一份带上零头
static func resolve_due(ctx: BattleContext) -> void:
	for raw in ctx.sides:
		var owner := raw as CombatantRuntime
		var pools: Array = owner.garden_state.get("poison", [])
		for pool: Dictionary in pools:
			while int(pool["ticks"]) > 0 and int(pool["at"]) <= ctx.now:
				@warning_ignore("integer_division")
				var part := int(pool["left"]) / int(pool["ticks"])
				pool["left"] = int(pool["left"]) - part
				pool["ticks"] = int(pool["ticks"]) - 1
				pool["at"] = int(pool["at"]) + StatMath.ONE
				var foe := ctx.opponent_of(owner)
				if part > 0 and foe != null and foe.is_alive():
					DamageResolver.deal(ctx, foe, part, DamageTypes.POISON, -1, 0, DamagePacket.Route.DOT, ORIGIN_GRAFT)
					ctx.drain()
		if not pools.is_empty():
			owner.garden_state["poison"] = pools.filter(func(p: Dictionary) -> bool: return int(p["ticks"]) > 0)
#endregion


## 一包伤害落地之后（[param hp_before] = 落血前的生命）：出手方记嫁接要的直接伤害，挨打方结【荆棘】
static func after_land(ctx: BattleContext, victim: CombatantRuntime, packet: DamagePacket, hp_before: int) -> void:
	if not packet.is_attack() or packet.source_side < 0 or packet.source_side == victim.side:
		return
	var foe := ctx.opponent_of(victim)
	if foe == null:
		return
	var tally: Dictionary = foe.garden_state.get("tally", {})
	if not tally.is_empty() and packet.source_uid == int(tally["uid"]) and packet.fire_seq == int(tally["seq"]):
		tally["sum"] = int(tally["sum"]) + packet.absorbed + clampi(-packet.applied, 0, maxi(0, hp_before))
	var thorn := int(victim.garden.get("thorn", 0))
	if thorn > 0 and packet.absorbed > 0 and not victim.garden_state.has("thorned"):
		victim.garden_state["thorned"] = true
		if victim.is_alive() and foe.is_alive():
			DamageResolver.deal(ctx, foe, _pct(packet.absorbed, thorn), DamageTypes.PHYSICAL, victim.side, 0, DamagePacket.Route.EFFECT, ORIGIN_THORN)


## 疏枝：挨着作物的武器各自首次出手的等待缩短。在开局排时间轮之前调
static func prune(ctx: BattleContext, owner: CombatantRuntime) -> void:
	var on: Dictionary = owner.garden.get("prune", {})
	for raw in owner.rules:
		var rt := raw as RuleRuntime
		if not on.has(rt.source_uid) or rt.rule == null or not rt.rule.is_valid() or owner.stopped_uids.has(rt.source_uid) \
				or not rt.rule.trigger.is_self_driven() or not rt.rule.cadence is CooldownCadence:
			continue
		var t := int(rt.state.get(CooldownCadence.READY_AT, rt.rule.cadence.next_time(RuleContext.create(ctx, owner, rt), 0)))
		if t != Cadence.NEVER:
			rt.state[CooldownCadence.READY_AT] = maxi(0, roundi(t * (100 - int(on[rt.source_uid])) / 100.0))


## 战记一行；[param item] = 出手的武器
static func message(e: BattleEvent, item: String) -> String:
	return UiText.t("log.graft_%s" % e.get_name(&"group")) % [item, TextTemplate.num(snappedf(StatMath.to_float(e.get_int(&"fp")), 0.1))]
