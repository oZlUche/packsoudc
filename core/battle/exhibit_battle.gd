## COLLECTOR-02 / 08 展柜组合的战斗结算（docs/plans/2026-12-19-collector-catalog.md 01–24）。
##
## 数值在开战前锁定进 [member CombatantSpec.exhibit]（[code]core/run/roles/collector_catalog.gd[/code]），这里只按表结算：
## - 定时（主循环 [method next_due] / [method resolve_due]）：开场的铁壁，连弩台（攻城锤先削甲），回春香
## - 受伤（[DamageResolver]）：替身衣在扣护甲前减伤（[method guard]）；落血之后碎晶炮、封瓮、猎宴、留声机、磨牙罐（[method after_land]）
## - 治疗（[method CombatantRuntime.heal]）：提神袋（[method on_heal]）
## - 开局排时间轮前：快拔套缩短柜外武器的首次等待（[method quickdraw]）
## 展柜的伤害一律是物理、效果途径（不暴击、不触发武器事件、不吃格挡也不触发反伤），逐次向下取整到整点，正常过护甲。
## COLLECTOR-08（图录Ⅱ、Ⅲ与悬赏令）接在同一批入口上，另加两处：武器自主发动之后（发条盒 [method on_fire]）、
## 直接伤害进管线时（狩猎旗 [method banner]）。
## 每场的计数、待发与冷却都在 [member CombatantRuntime.exhibit_state]，开战时是空的
extends RefCounted

const ORIGIN := "card:card_collector_opening"
const ORIGIN_CATALOG := "card:card_collector_catalog"
const ORIGIN_WEALTH := "card:card_collector_wealth"
const ORIGIN_THROW := "card:card_collector_throw"
const INCENSE_FIRST := 4000
## COLLECTOR-08 悬赏令：射手第几毫秒射箭；每发占敌人开场最大生命的百分比
const ORIGIN_BOUNTY := "card:card_collector_bounty"
const SHOTS_AT := [1000, 3000, 5000]
const SHOT_PCT := 12
const POISON := &"poison"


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
		for k in ["volley_at", "incense_at", "antidote_at", "chime_at", "shot_at"]:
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
			_open_late(ctx, rt, target)
		if st.has("volley_at") and int(st["volley_at"]) <= ctx.now and _alive(rt, target):
			var bow := _on(rt, "crossbow")
			st["volley_at"] = int(st["volley_at"]) + _ms(int(bow["every_ms"]))
			var scatter := st.has("prism_ready")
			st.erase("prism_ready")
			_ram(ctx, rt, target)
			for _i in int(bow["arrows"]):
				if not _alive(rt, target):
					break
				DamageResolver.deal(ctx, target, int(bow["dmg"]) * StatMath.ONE, DamageTypes.PHYSICAL, rt.side, 0, DamagePacket.Route.EFFECT, _origin("crossbow"))
				ctx.drain()
			if scatter and _alive(rt, target):     # 散射镜：碎晶炮开过火，这一轮多一箭
				_hit(ctx, rt, target, int(bow["dmg"]) + int(_on(rt, "prism").get("extra", 0)), "prism")
				ctx.drain()
		if st.has("incense_at") and int(st["incense_at"]) <= ctx.now and rt.is_alive():
			var inc := _on(rt, "incense")
			st["incense_at"] = int(st["incense_at"]) + _ms(int(inc["every_ms"]))
			_incense(ctx, rt, int(inc["heal"]) * StatMath.ONE)
			ctx.drain()
		_resolve_late(ctx, rt, target)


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
	if packet.route == DamagePacket.Route.DOT:
		return _hush(victim, packet, amount)
	if amount <= 0 or not packet.is_attack() or packet.source_side < 0 or packet.source_side == victim.side:
		return amount
	var decoy := _on(victim, "decoy")
	if not decoy.is_empty() and not victim.exhibit_state.has("decoy_used"):
		victim.exhibit_state["decoy_used"] = true
		amount = maxi(0, amount - StatMath.mul(amount, StatMath.from_percent(clampi(int(decoy["pct"]), 0, 100))))
	return _rivet(victim, packet, amount)


## 落血之后：[param victim] 刚从 [param hp_before] 扣到现在
static func after_land(ctx: BattleContext, victim: CombatantRuntime, packet: DamagePacket, hp_before: int) -> void:
	if victim == null or packet == null:
		return
	var hp_now := victim.resources.current(BattleStats.RES_HP)
	var lost := hp_before - hp_now
	var max_hp := victim.resources.maximum(BattleStats.RES_HP)
	var foe := ctx.opponent_of(victim)
	# 自己挨打：先重盾座，再碎晶炮（补甲 + 反击），再兽牙串，最后封瓮
	if not victim.exhibit.is_empty() and packet.absorbed > 0:
		_pavise(victim)
	if not victim.exhibit.is_empty() and lost > 0 and victim.is_alive():
		var cannon := _on(victim, "cannon")
		if not cannon.is_empty():
			preload("res://core/battle/damage/damage_resolver.gd")._expand_resource(victim, BattleStats.RES_ARMOR, lost, &"exhibit_cannon")
			var shot := _pct_whole(lost, int(cannon["pct"]))
			if shot > 0 and _alive(victim, foe):
				if not _on(victim, "prism").is_empty():
					victim.exhibit_state["prism_ready"] = true     # 待发至多一箭
				DamageResolver.deal(ctx, foe, shot, DamageTypes.PHYSICAL, victim.side, 0, DamagePacket.Route.EFFECT, _origin("cannon"))
		if not _on(victim, "fang").is_empty():
			victim.exhibit_state["fang_ready"] = true     # 兽牙串：不积累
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
			var smoke := _on(foe, "smoke")
			if not smoke.is_empty() and _alive(foe, victim):     # 熏肉架只跟着这一次追击
				foe.heal(ctx, int(smoke["heal"]) * StatMath.ONE)
	_fang(ctx, foe, victim, packet)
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


## 提神袋：每次实际恢复生命时回耐力，每 2 秒至多一次（满血治疗没有实际恢复，不算）；藤编甲同样听这一次
static func on_heal(ctx: BattleContext, rt: CombatantRuntime, actual: int) -> void:
	_flask(ctx, rt, actual)
	_wicker(ctx, rt, actual)


static func _flask(ctx: BattleContext, rt: CombatantRuntime, actual: int) -> void:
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


#region COLLECTOR-08 图录Ⅱ、Ⅲ 与悬赏令
## 展柜打的一下：物理、效果途径，[param points] 是整点
static func _hit(ctx: BattleContext, rt: CombatantRuntime, target: CombatantRuntime, points: int, key: String) -> void:
	DamageResolver.deal(ctx, target, points * StatMath.ONE, DamageTypes.PHYSICAL, rt.side, 0, DamagePacket.Route.EFFECT, _origin(key))


static func _armor(rt: CombatantRuntime, points: int, reason: StringName) -> void:
	preload("res://core/battle/damage/damage_resolver.gd")._expand_resource(rt, BattleStats.RES_ARMOR, points * StatMath.ONE, reason)


## 这一击是不是 [param rt] 的柜外武器直接打的（展品不参战，进不了战斗，所以只看标签）
static func _by_weapon(rt: CombatantRuntime, packet: DamagePacket) -> bool:
	return packet.is_attack() and packet.source_side == rt.side and packet.source_uid != 0 and rt.tags_of(packet.source_uid).has(&"weapon")


## 开场：排好解毒囊、百宝钟和射手的头一次，记下敌人开场的最大生命（悬赏令按它算）
static func _open_late(ctx: BattleContext, rt: CombatantRuntime, target: CombatantRuntime) -> void:
	var st := rt.exhibit_state
	for key in ["antidote", "chime"]:
		var v := _on(rt, key)
		if not v.is_empty():
			st[key + "_at"] = ctx.now + _ms(int(v["every_ms"]))
	if target != null and int(_on(rt, "bounty").get("n", 0)) > 0:
		st["shots"] = 0
		st["shot_at"] = ctx.now + _ms(SHOTS_AT[0])
		st["foe_max"] = target.resources.maximum(BattleStats.RES_HP)


## 到点的解毒囊、百宝钟、射手
static func _resolve_late(ctx: BattleContext, rt: CombatantRuntime, target: CombatantRuntime) -> void:
	var st := rt.exhibit_state
	if st.has("antidote_at") and int(st["antidote_at"]) <= ctx.now and rt.is_alive():
		var pouch := _on(rt, "antidote")
		st["antidote_at"] = int(st["antidote_at"]) + _ms(int(pouch["every_ms"]))
		var gone := rt.remove_buff_stacks(POISON, int(pouch["stacks"]))
		if gone > 0:
			ctx.emit(BattleEvent.STATUS_UNSTACKED, rt.side, {"buff": String(POISON), "delta": -gone, "stacks": rt.stacks_of(POISON), "reason": "exhibit"})
			ctx.drain()
	if st.has("chime_at") and int(st["chime_at"]) <= ctx.now and rt.is_alive():
		var clock := _on(rt, "chime")
		st["chime_at"] = int(st["chime_at"]) + _ms(int(clock["every_ms"]))
		_chime(ctx, rt, int(clock["pct"]))
	if st.has("shot_at") and int(st["shot_at"]) <= ctx.now and _alive(rt, target):
		var n := int(st["shots"]) + 1
		st["shots"] = n
		if n < mini(int(_on(rt, "bounty")["n"]), SHOTS_AT.size()):
			st["shot_at"] = int(st["shot_at"]) + _ms(SHOTS_AT[n] - SHOTS_AT[n - 1])
		else:
			st.erase("shot_at")
		var dmg := _pct_whole(int(st["foe_max"]), SHOT_PCT)
		if dmg > 0:
			DamageResolver.deal(ctx, target, dmg, DamageTypes.PHYSICAL, rt.side, 0, DamagePacket.Route.EFFECT, ORIGIN_BOUNTY)
			ctx.drain()


## 百宝钟：柜外武器正在走的等待缩短剩余的几成。只挪时刻，到点照样要付耐力和弹药
static func _chime(ctx: BattleContext, rt: CombatantRuntime, pct: int) -> void:
	for raw in rt.rules:
		var rrt := raw as RuleRuntime
		if rrt.buff != null or rrt.source_uid == 0 or rrt.rule == null or not rrt.rule.is_valid() or rt.stopped_uids.has(rrt.source_uid) \
				or not rrt.rule.trigger.is_self_driven() or not rrt.rule.cadence is CooldownCadence or not rt.tags_of(rrt.source_uid).has(&"weapon"):
			continue
		var left := int(rrt.state.get(CooldownCadence.READY_AT, ctx.now)) - ctx.now
		if left <= 0:
			continue
		var ready := ctx.schedule.advance_time(rrt, StatMath.mul(left, StatMath.from_percent(clampi(pct, 0, 100))), ctx.now)
		if ready >= 0:
			rrt.state[CooldownCadence.READY_AT] = ready


## 回春香：溢出的那部分由药瓮转成护甲（被状态截走的治疗不算溢出）
static func _incense(ctx: BattleContext, rt: CombatantRuntime, amount: int) -> void:
	var room := maxi(0, rt.resources.maximum(BattleStats.RES_HP) - rt.resources.current(BattleStats.RES_HP))
	var over := StatMath.mul(amount, rt.heal_kept()) - room
	rt.heal(ctx, amount)
	var salve := _on(rt, "salve")
	@warning_ignore("integer_division")
	var points := mini(maxi(0, over) / StatMath.ONE, int(salve.get("cap", 0)))
	if points > 0 and rt.is_alive():
		_armor(rt, points, &"exhibit_salve")


## 藤编甲：每次实际恢复生命时加甲，每 2 秒至多一次
static func _wicker(ctx: BattleContext, rt: CombatantRuntime, actual: int) -> void:
	var wicker := _on(rt, "wicker")
	if wicker.is_empty() or actual <= 0 or ctx == null:
		return
	var st := rt.exhibit_state
	if st.has("wicker_at") and ctx.now < int(st["wicker_at"]):
		return
	st["wicker_at"] = ctx.now + _ms(int(wicker["gap_ms"]))
	_armor(rt, int(wicker["armor"]), &"exhibit_wicker")


## 消音帷：免掉头几次本来会掉血的持续伤害（护甲吃得下的那次不用它）
static func _hush(victim: CombatantRuntime, packet: DamagePacket, amount: int) -> int:
	var hush := _on(victim, "hush")
	var used := int(victim.exhibit_state.get("hush_used", 0))
	if hush.is_empty() or amount <= 0 or used >= int(hush["times"]):
		return amount
	var td := packet.def()
	if td.armor_absorbable and not td.pure and not packet.pure and not packet.penetration and victim.resources.has(BattleStats.RES_ARMOR) \
			and victim.resources.current(BattleStats.RES_ARMOR) >= amount:
		return amount
	victim.exhibit_state["hush_used"] = used + 1
	return 0


## 铆钉带：这一击之前自己还有护甲，就再少几点，最低为零。真实伤害不减
static func _rivet(victim: CombatantRuntime, packet: DamagePacket, amount: int) -> int:
	var rivet := _on(victim, "rivet")
	if rivet.is_empty() or packet.pure or packet.def().pure or not victim.resources.has(BattleStats.RES_ARMOR) or victim.resources.current(BattleStats.RES_ARMOR) <= 0:
		return amount
	return maxi(0, amount - int(rivet["cut"]) * StatMath.ONE)


## 重盾座：自己的护甲第一次被打空，重新立起一份
static func _pavise(victim: CombatantRuntime) -> void:
	var pavise := _on(victim, "pavise")
	if pavise.is_empty() or victim.exhibit_state.has("pavise_done") or not victim.is_alive() or victim.resources.current(BattleStats.RES_ARMOR) > 0:
		return
	victim.exhibit_state["pavise_done"] = true
	_armor(victim, int(pavise["armor"]), &"exhibit_pavise")


## 兽牙串：自己掉过血之后，下一次柜外武器打中追加一下
static func _fang(ctx: BattleContext, rt: CombatantRuntime, target: CombatantRuntime, packet: DamagePacket) -> void:
	if not rt.exhibit_state.has("fang_ready") or packet.final <= 0 or not _by_weapon(rt, packet) or not _alive(rt, target):
		return
	rt.exhibit_state.erase("fang_ready")
	_hit(ctx, rt, target, int(_on(rt, "fang")["dmg"]), "fang")


## 发条盒：柜外武器每自主发动满几次（连带、额外、被调用的不算，一次多段算一次）射一枚飞针
static func on_fire(ctx: BattleContext, rt: CombatantRuntime, uid: int) -> void:
	var box := _on(rt, "clockwork")
	if box.is_empty() or not rt.tags_of(uid).has(&"weapon"):
		return
	var n := int(rt.exhibit_state.get("clockwork_n", 0)) + 1
	rt.exhibit_state["clockwork_n"] = n % int(box["every"])
	var target := ctx.opponent_of(rt)
	if n >= int(box["every"]) and _alive(rt, target):
		_hit(ctx, rt, target, int(box["dmg"]), "clockwork")


## 狩猎旗：打下去之前敌人生命低于一半，柜外武器的直接伤害提高。返回改过的原始值
static func banner(rt: CombatantRuntime, victim: CombatantRuntime, packet: DamagePacket) -> int:
	var flag := _on(rt, "banner")
	if flag.is_empty() or not _by_weapon(rt, packet) or victim.resources.current(BattleStats.RES_HP) * 2 >= victim.resources.maximum(BattleStats.RES_HP):
		return packet.raw
	return StatMath.mul(packet.raw, StatMath.ONE + StatMath.from_percent(int(flag["pct"])))
#endregion
