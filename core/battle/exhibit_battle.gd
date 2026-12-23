## COLLECTOR-02 展柜组合的战斗结算（docs/plans/2026-12-19-collector-catalog.md 01–12）。
##
## 数值在开战前锁定进 [member CombatantSpec.exhibit]（[code]core/run/roles/collector_catalog.gd[/code]），这里只按表结算：
## - 定时（主循环 [method next_due] / [method resolve_due]）：开场的铁壁，连弩台（攻城锤先削甲），回春香
## - 受伤（[DamageResolver]）：替身衣在扣护甲前减伤（[method guard]）；落血之后碎晶炮、封瓮、猎宴、留声机、磨牙罐（[method after_land]）
## - 治疗（[method CombatantRuntime.heal]）：提神袋（[method on_heal]）
## - 开局排时间轮前：快拔套缩短柜外武器的首次等待（[method quickdraw]）
## 展柜的伤害一律是物理、效果途径（不暴击、不触发武器事件、不吃格挡也不触发反伤），逐次向下取整到整点，正常过护甲。
## 每场的计数、待发与冷却都在 [member CombatantRuntime.exhibit_state]，开战时是空的
extends RefCounted

const ORIGIN := "card:card_collector_opening"
const ORIGIN_CATALOG := "card:card_collector_catalog"
const ORIGIN_WEALTH := "card:card_collector_wealth"
const ORIGIN_THROW := "card:card_collector_throw"
const INCENSE_FIRST := 4000


static func _on(rt: CombatantRuntime, key: String) -> Dictionary:
	if rt == null or rt.exhibit.is_empty():
		return {}
	var v: Variant = rt.exhibit.get(key, null)
	return v as Dictionary if v is Dictionary else {}


static func _ms(ms: int) -> int:
	return StatMath.from_float(float(ms) / 1000.0)


## 定点数向下取整到整点
static func _whole(v: int) -> int:
	@warning_ignore("integer_division")
	return maxi(0, v / StatMath.ONE) * StatMath.ONE


## 定点量 × 百分点，向下取整到整点
static func _pct_whole(v: int, pct: int) -> int:
	@warning_ignore("integer_division")
	return _whole(v * pct / 100)


static func _origin(key: String) -> String:
	return ORIGIN if ["crossbow", "wall", "incense", "decoy", "cannon", "feast"].has(key) else ORIGIN_CATALOG


#region 定时
## 下一个要结算的时刻（没有就 -1）
static func next_due(ctx: BattleContext) -> int:
	var best := -1
	for raw in ctx.sides:
		var rt := raw as CombatantRuntime
		if rt == null or rt.exhibit.is_empty() or not rt.is_alive():
			continue
		var st := rt.exhibit_state
		if not st.has("opened"):
			return ctx.now
		for k in ["volley_at", "incense_at"]:
			if st.has(k) and (best < 0 or int(st[k]) < best):
				best = maxi(int(st[k]), ctx.now)
	return best


## 结算这一刻到期的：开场一次（铁壁、首轮连弩），之后连弩台每轮、回春香每周期
static func resolve_due(ctx: BattleContext) -> void:
	for raw in ctx.sides:
		var rt := raw as CombatantRuntime
		if rt == null or rt.exhibit.is_empty() or not rt.is_alive():
			continue
		var target := ctx.opponent_of(rt)
		var st := rt.exhibit_state
		if not st.has("opened"):
			st["opened"] = true
			var wall := _on(rt, "wall")
			if not wall.is_empty():
				preload("res://core/battle/damage/damage_resolver.gd")._expand_resource(rt, BattleStats.RES_ARMOR, int(wall["armor"]) * StatMath.ONE, &"exhibit_wall")
			_open_wealth(ctx, rt, target)
			if not _on(rt, "crossbow").is_empty():
				st["volley_at"] = ctx.now
			if not _on(rt, "incense").is_empty():
				st["incense_at"] = ctx.now + _ms(INCENSE_FIRST)
		if st.has("volley_at") and int(st["volley_at"]) <= ctx.now and _alive(rt, target):
			var bow := _on(rt, "crossbow")
			st["volley_at"] = int(st["volley_at"]) + _ms(int(bow["every_ms"]))
			_ram(ctx, rt, target)
			for _i in int(bow["arrows"]):
				if not _alive(rt, target):
					break
				DamageResolver.deal(ctx, target, int(bow["dmg"]) * StatMath.ONE, DamageTypes.PHYSICAL, rt.side, 0, DamagePacket.Route.EFFECT, _origin("crossbow"))
				ctx.drain()
		if st.has("incense_at") and int(st["incense_at"]) <= ctx.now and rt.is_alive():
			var inc := _on(rt, "incense")
			st["incense_at"] = int(st["incense_at"]) + _ms(int(inc["every_ms"]))
			rt.heal(ctx, int(inc["heal"]) * StatMath.ONE)
			ctx.drain()


## COLLECTOR-05 持金流开场：先【金甲】，再【财大气粗】的物理伤害，再【一掷千金】的真实伤害；目标倒下就停
static func _open_wealth(ctx: BattleContext, rt: CombatantRuntime, target: CombatantRuntime) -> void:
	var w := _on(rt, "wealth")
	if w.is_empty():
		return
	if int(w["armor"]) > 0:
		preload("res://core/battle/damage/damage_resolver.gd")._expand_resource(rt, BattleStats.RES_ARMOR, int(w["armor"]) * StatMath.ONE, &"exhibit_gilded")
	if int(w["physical"]) > 0 and _alive(rt, target):
		DamageResolver.deal(ctx, target, int(w["physical"]) * StatMath.ONE, DamageTypes.PHYSICAL, rt.side, 0, DamagePacket.Route.EFFECT, ORIGIN_WEALTH)
		ctx.drain()
	if int(w["stake"]) > 0 and _alive(rt, target):
		var p := DamagePacket.create(DamageTypes.PHYSICAL, int(w["stake"]) * StatMath.ONE, target, rt.side, 0, DamagePacket.Route.EFFECT)
		p.pure = true
		p.origin = ORIGIN_THROW
		DamageResolver.resolve(ctx, p)
		ctx.drain()


## 攻城锤：每轮连弩台射击前削去敌人现有护甲（只削护甲，不扣生命），削到零算破甲（磨牙罐）
static func _ram(ctx: BattleContext, rt: CombatantRuntime, target: CombatantRuntime) -> void:
	var ram := _on(rt, "ram")
	if ram.is_empty() or target == null or not target.resources.has(BattleStats.RES_ARMOR):
		return
	var cur := target.resources.current(BattleStats.RES_ARMOR)
	var take := mini(cur, int(ram["strip"]) * StatMath.ONE)
	if take <= 0:
		return
	target.resources.change(BattleStats.RES_ARMOR, -take, BattleEvent.REASON_ABSORBED)
	ctx.drain()
	if target.resources.current(BattleStats.RES_ARMOR) == 0:
		_grind(ctx, rt, target)


static func _alive(a: CombatantRuntime, b: CombatantRuntime) -> bool:
	return a != null and b != null and a.is_alive() and b.is_alive()
#endregion


#region 受伤
## 替身衣：首次受到敌方直接攻击（算到扣护甲之前还有伤害）时按比例减伤。完全挡下的不算、留着
## COLLECTOR-03 雇佣护卫：这一战敌方第一次直接命中（还有伤害）整下挡掉。被格挡完全挡下的、持续伤害、没打中的都不算
static func guard(victim: CombatantRuntime, packet: DamagePacket, amount: int) -> int:
	if amount > 0 and packet.is_attack() and packet.source_side >= 0 and packet.source_side != victim.side \
			and not _on(victim, "escort").is_empty() and not victim.exhibit_state.has("escort_used"):
		victim.exhibit_state["escort_used"] = true
		return 0
	var decoy := _on(victim, "decoy")
	if decoy.is_empty() or amount <= 0 or not packet.is_attack() or packet.source_side < 0 or packet.source_side == victim.side:
		return amount
	if victim.exhibit_state.has("decoy_used"):
		return amount
	victim.exhibit_state["decoy_used"] = true
	return maxi(0, amount - StatMath.mul(amount, StatMath.from_percent(clampi(int(decoy["pct"]), 0, 100))))


## 落血之后：[param victim] 刚从 [param hp_before] 扣到现在
static func after_land(ctx: BattleContext, victim: CombatantRuntime, packet: DamagePacket, hp_before: int) -> void:
	if victim == null or packet == null:
		return
	var hp_now := victim.resources.current(BattleStats.RES_HP)
	var lost := hp_before - hp_now
	var max_hp := victim.resources.maximum(BattleStats.RES_HP)
	var foe := ctx.opponent_of(victim)
	# 自己挨打：先碎晶炮（补甲 + 反击），再封瓮
	if not victim.exhibit.is_empty() and lost > 0 and victim.is_alive():
		var cannon := _on(victim, "cannon")
		if not cannon.is_empty():
			preload("res://core/battle/damage/damage_resolver.gd")._expand_resource(victim, BattleStats.RES_ARMOR, lost, &"exhibit_cannon")
			var shot := _pct_whole(lost, int(cannon["pct"]))
			if shot > 0 and _alive(victim, foe):
				DamageResolver.deal(ctx, foe, shot, DamageTypes.PHYSICAL, victim.side, 0, DamagePacket.Route.EFFECT, _origin("cannon"))
		var urn := _on(victim, "urn")
		if not urn.is_empty() and victim.is_alive() and not victim.exhibit_state.has("urn_done") and hp_before * 2 > max_hp and hp_now * 2 <= max_hp:
			victim.exhibit_state["urn_done"] = true
			victim.heal(ctx, int(urn["heal"]) * StatMath.ONE)
	# 敌人挨打：留声机、猎宴、磨牙罐（看出手的这一方的展柜）
	if foe == null or foe.exhibit.is_empty() or not foe.is_alive():
		return
	if lost > 0 and victim.is_alive():
		var echo := _on(foe, "echo")
		if not echo.is_empty() and not foe.exhibit_state.has("echo_done") and packet.is_attack() and packet.source_side == foe.side and packet.source_uid != 0:
			foe.exhibit_state["echo_done"] = true
			var back := _pct_whole(lost, int(echo["pct"]))
			if back > 0:
				DamageResolver.deal(ctx, victim, back, DamageTypes.PHYSICAL, foe.side, 0, DamagePacket.Route.EFFECT, _origin("echo"))
	if lost > 0 and victim.is_alive() and not foe.exhibit_state.has("feast_done") and hp_before * 2 > max_hp and hp_now * 2 <= max_hp:
		var feast := _on(foe, "feast")
		if not feast.is_empty():
			foe.exhibit_state["feast_done"] = true
			DamageResolver.deal(ctx, victim, int(feast["dmg"]) * StatMath.ONE, DamageTypes.PHYSICAL, foe.side, 0, DamagePacket.Route.EFFECT, _origin("feast"))
	if packet.absorbed > 0 and victim.is_alive() and victim.resources.current(BattleStats.RES_ARMOR) == 0:
		_grind(ctx, foe, victim)


## 磨牙罐：敌方护甲每次被击破，造成一次伤害，每 3 秒至多一次
static func _grind(ctx: BattleContext, rt: CombatantRuntime, target: CombatantRuntime) -> void:
	var grind := _on(rt, "grind")
	if grind.is_empty() or not _alive(rt, target):
		return
	var st := rt.exhibit_state
	if st.has("grind_at") and ctx.now < int(st["grind_at"]):
		return
	st["grind_at"] = ctx.now + _ms(int(grind["gap_ms"]))
	DamageResolver.deal(ctx, target, int(grind["dmg"]) * StatMath.ONE, DamageTypes.PHYSICAL, rt.side, 0, DamagePacket.Route.EFFECT, _origin("grind"))
#endregion


## 提神袋：每次实际恢复生命时回耐力，每 2 秒至多一次（满血治疗没有实际恢复，不算）
static func on_heal(ctx: BattleContext, rt: CombatantRuntime, actual: int) -> void:
	var flask := _on(rt, "flask")
	if flask.is_empty() or actual <= 0 or ctx == null or not rt.resources.has(BattleStats.RES_STAMINA):
		return
	var st := rt.exhibit_state
	if st.has("flask_at") and ctx.now < int(st["flask_at"]):
		return
	st["flask_at"] = ctx.now + _ms(int(flask["gap_ms"]))
	rt.resources.change(BattleStats.RES_STAMINA, int(flask["stamina"]) * StatMath.ONE, BattleEvent.REASON_REGEN)


## 快拔套：柜外武器各自首次发动的等待缩短（展品不参战，本来就不在规则里）。在开局排时间轮之前调
static func quickdraw(ctx: BattleContext, rt: CombatantRuntime) -> void:
	var qd := _on(rt, "quickdraw")
	if qd.is_empty():
		return
	var keep := 100 - clampi(int(qd["pct"]), 0, 100)
	for raw in rt.rules:
		var rrt := raw as RuleRuntime
		if rrt.source_uid == 0 or rrt.rule == null or not rrt.rule.is_valid() or rt.stopped_uids.has(rrt.source_uid) or not rrt.rule.trigger.is_self_driven():
			continue
		if not rt.tags_of(rrt.source_uid).has(&"weapon") or not rrt.rule.cadence is CooldownCadence:
			continue
		var t := int(rrt.state.get(CooldownCadence.READY_AT, rrt.rule.cadence.next_time(RuleContext.create(ctx, rt, rrt), 0)))
		if t == Cadence.NEVER:
			continue
		rrt.state[CooldownCadence.READY_AT] = maxi(0, roundi(float(t) * float(keep) / 100.0))
