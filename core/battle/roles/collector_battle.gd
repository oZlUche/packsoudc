## 收藏家在战斗里的专属部分：展柜组合的结算（报告 478；docs/plans/2026-12-19-collector-catalog.md 01–24）。
##
## 数值在开战前锁定进 [member exhibit]（[code]core/run/roles/collector_catalog.gd[/code]），这里只按表结算：
## - 定时（[method next_due] / [method resolve_due]）：开场的铁壁，连弩台（攻城锤先削甲），回春香
## - 受伤：替身衣在扣护甲前减伤（[method shield]）；落血之后碎晶炮、封瓮、猎宴、留声机、磨牙罐（[method landed]）
## - 治疗：提神袋、藤编甲（[method healed]）；开局排时间轮前：快拔套缩短柜外武器的首次等待（[method opening]）
## - 武器自主发动之后：发条盒（[method fired]）。狩猎旗是一条 [DamageAmp]，[method arm] 时给
## 展柜的伤害一律是物理、效果途径（不暴击、不触发武器事件、不吃格挡也不触发反伤），逐次向下取整到整点，正常过护甲
class_name CollectorBattle
extends RoleBattle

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


## 这一场亮着的组合 → 数值（开战前填好）
var exhibit: Dictionary = {}
## 场上的计数、待发与冷却，开战时是空的
var state: Dictionary = {}


## [CombatantSpec] 或 [CombatantRuntime] 上的那一份；没有就现放一份
static func of(holder: RefCounted) -> CollectorBattle:
	var role := holder.get("role") as CollectorBattle
	if role == null:
		role = CollectorBattle.new()
		holder.set("role", role)
	return role


## 只看不放：亮着的组合（不是收藏家、一条都没亮 = 空）
static func lit(holder: RefCounted) -> Dictionary:
	var role := holder.get("role") as CollectorBattle
	return role.exhibit if role != null else {}


## 开战前把亮着的组合装上
static func arm(spec: CombatantSpec, values: Dictionary) -> void:
	of(spec).exhibit = values
	var flag: Dictionary = values.get("banner", {})
	if not flag.is_empty():     # 狩猎旗：打下去之前敌人生命低于一半，柜外武器的直接伤害提高
		var amp := DamageAmp.make(&"banner", int(flag["pct"]), DamageAmp.When.FOE_UNDER_HALF)
		amp.tag = &"weapon"
		spec.amps.append(amp)


func fresh() -> RoleBattle:
	var r := CollectorBattle.new()
	r.exhibit = exhibit.duplicate(true)
	return r


func _on(key: String) -> Dictionary:
	var v: Variant = exhibit.get(key, null)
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
func next_due(ctx: BattleContext, me: CombatantRuntime) -> int:
	if exhibit.is_empty() or not me.is_alive():
		return -1
	if not state.has("opened"):
		return ctx.now
	var best := -1
	for k in ["volley_at", "incense_at", "antidote_at", "chime_at", "shot_at"]:
		if state.has(k) and (best < 0 or int(state[k]) < best):
			best = maxi(int(state[k]), ctx.now)
	return best


## 结算这一刻到期的：开场一次（铁壁、首轮连弩），之后连弩台每轮、回春香每周期
func resolve_due(ctx: BattleContext, rt: CombatantRuntime) -> void:
	if exhibit.is_empty() or not rt.is_alive():
		return
	var target := ctx.opponent_of(rt)
	if not state.has("opened"):
		state["opened"] = true
		var wall := _on("wall")
		if not wall.is_empty():
			preload("res://core/battle/damage/damage_resolver.gd").expand_resource(rt, BattleStats.RES_ARMOR, int(wall["armor"]) * StatMath.ONE, &"exhibit_wall")
		_open_wealth(ctx, rt, target)
		if not _on("crossbow").is_empty():
			state["volley_at"] = ctx.now
		if not _on("incense").is_empty():
			state["incense_at"] = ctx.now + _ms(INCENSE_FIRST)
		_open_late(ctx, target)
	if state.has("volley_at") and int(state["volley_at"]) <= ctx.now and _alive(rt, target):
		var bow := _on("crossbow")
		state["volley_at"] = int(state["volley_at"]) + _ms(int(bow["every_ms"]))
		var scatter := state.has("prism_ready")
		state.erase("prism_ready")
		_ram(ctx, rt, target)
		for _i in int(bow["arrows"]):
			if not _alive(rt, target):
				break
			DamageResolver.deal(ctx, target, int(bow["dmg"]) * StatMath.ONE, DamageTypes.PHYSICAL, rt.side, 0, DamagePacket.Route.EFFECT, _origin("crossbow"))
			ctx.drain()
		if scatter and _alive(rt, target):     # 散射镜：碎晶炮开过火，这一轮多一箭
			_hit(ctx, rt, target, int(bow["dmg"]) + int(_on("prism").get("extra", 0)), "prism")
			ctx.drain()
	if state.has("incense_at") and int(state["incense_at"]) <= ctx.now and rt.is_alive():
		var inc := _on("incense")
		state["incense_at"] = int(state["incense_at"]) + _ms(int(inc["every_ms"]))
		_incense(ctx, rt, int(inc["heal"]) * StatMath.ONE)
		ctx.drain()
	_resolve_late(ctx, rt, target)


## COLLECTOR-05 持金流开场：先【金甲】，再【财大气粗】的物理伤害，再【一掷千金】的真实伤害；目标倒下就停
func _open_wealth(ctx: BattleContext, rt: CombatantRuntime, target: CombatantRuntime) -> void:
	var w := _on("wealth")
	if w.is_empty():
		return
	if int(w["armor"]) > 0:
		preload("res://core/battle/damage/damage_resolver.gd").expand_resource(rt, BattleStats.RES_ARMOR, int(w["armor"]) * StatMath.ONE, &"exhibit_gilded")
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
func _ram(ctx: BattleContext, rt: CombatantRuntime, target: CombatantRuntime) -> void:
	var ram := _on("ram")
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
func shield(_ctx: BattleContext, victim: CombatantRuntime, packet: DamagePacket, amount: int) -> int:
	if exhibit.is_empty():
		return amount
	if amount > 0 and packet.is_attack() and packet.source_side >= 0 and packet.source_side != victim.side \
			and not _on("escort").is_empty() and not state.has("escort_used"):
		state["escort_used"] = true
		return 0
	if packet.route == DamagePacket.Route.DOT:
		return _hush(victim, packet, amount)
	if amount <= 0 or not packet.is_attack() or packet.source_side < 0 or packet.source_side == victim.side:
		return amount
	var decoy := _on("decoy")
	if not decoy.is_empty() and not state.has("decoy_used"):
		state["decoy_used"] = true
		amount = maxi(0, amount - StatMath.mul(amount, StatMath.from_percent(clampi(int(decoy["pct"]), 0, 100))))
	return _rivet(victim, packet, amount)


func landed(ctx: BattleContext, me: CombatantRuntime, victim: CombatantRuntime, packet: DamagePacket, hp_before: int, hp_now: int) -> void:
	if exhibit.is_empty():
		return
	if me == victim:
		_was_hit(ctx, me, packet, hp_before, hp_now)
	elif me.is_alive():
		_has_hit(ctx, me, victim, packet, hp_before, hp_now)


## 自己挨打：先重盾座，再碎晶炮（补甲 + 反击），再兽牙串，最后封瓮
func _was_hit(ctx: BattleContext, me: CombatantRuntime, packet: DamagePacket, hp_before: int, hp_now: int) -> void:
	var lost := hp_before - hp_now
	var max_hp := me.resources.maximum(BattleStats.RES_HP)
	var foe := ctx.opponent_of(me)
	if packet.absorbed > 0:
		_pavise(me)
	if lost <= 0 or not me.is_alive():
		return
	var cannon := _on("cannon")
	if not cannon.is_empty():
		preload("res://core/battle/damage/damage_resolver.gd").expand_resource(me, BattleStats.RES_ARMOR, lost, &"exhibit_cannon")
		var shot := _pct_whole(lost, int(cannon["pct"]))
		if shot > 0 and _alive(me, foe):
			if not _on("prism").is_empty():
				state["prism_ready"] = true     # 待发至多一箭
			DamageResolver.deal(ctx, foe, shot, DamageTypes.PHYSICAL, me.side, 0, DamagePacket.Route.EFFECT, _origin("cannon"))
	if not _on("fang").is_empty():
		state["fang_ready"] = true     # 兽牙串：不积累
	var urn := _on("urn")
	if not urn.is_empty() and me.is_alive() and not state.has("urn_done") and hp_before * 2 > max_hp and hp_now * 2 <= max_hp:
		state["urn_done"] = true
		me.heal(ctx, int(urn["heal"]) * StatMath.ONE)


## 敌人挨打：留声机、猎宴、兽牙串、磨牙罐
func _has_hit(ctx: BattleContext, me: CombatantRuntime, victim: CombatantRuntime, packet: DamagePacket, hp_before: int, hp_now: int) -> void:
	var lost := hp_before - hp_now
	var max_hp := victim.resources.maximum(BattleStats.RES_HP)
	if lost > 0 and victim.is_alive():
		var echo := _on("echo")
		if not echo.is_empty() and not state.has("echo_done") and packet.is_attack() and packet.source_side == me.side and packet.source_uid != 0:
			state["echo_done"] = true
			var back := _pct_whole(lost, int(echo["pct"]))
			if back > 0:
				DamageResolver.deal(ctx, victim, back, DamageTypes.PHYSICAL, me.side, 0, DamagePacket.Route.EFFECT, _origin("echo"))
	if lost > 0 and victim.is_alive() and not state.has("feast_done") and hp_before * 2 > max_hp and hp_now * 2 <= max_hp:
		var feast := _on("feast")
		if not feast.is_empty():
			state["feast_done"] = true
			DamageResolver.deal(ctx, victim, int(feast["dmg"]) * StatMath.ONE, DamageTypes.PHYSICAL, me.side, 0, DamagePacket.Route.EFFECT, _origin("feast"))
			var smoke := _on("smoke")
			if not smoke.is_empty() and _alive(me, victim):     # 熏肉架只跟着这一次追击
				me.heal(ctx, int(smoke["heal"]) * StatMath.ONE)
	_fang(ctx, me, victim, packet)
	if packet.absorbed > 0 and victim.is_alive() and victim.resources.current(BattleStats.RES_ARMOR) == 0:
		_grind(ctx, me, victim)


## 磨牙罐：敌方护甲每次被击破，造成一次伤害，每 3 秒至多一次
func _grind(ctx: BattleContext, rt: CombatantRuntime, target: CombatantRuntime) -> void:
	var grind := _on("grind")
	if grind.is_empty() or not _alive(rt, target):
		return
	if state.has("grind_at") and ctx.now < int(state["grind_at"]):
		return
	state["grind_at"] = ctx.now + _ms(int(grind["gap_ms"]))
	DamageResolver.deal(ctx, target, int(grind["dmg"]) * StatMath.ONE, DamageTypes.PHYSICAL, rt.side, 0, DamagePacket.Route.EFFECT, _origin("grind"))
#endregion


## 提神袋：每次实际恢复生命时回耐力，每 2 秒至多一次（满血治疗没有实际恢复，不算）；藤编甲同样听这一次
func healed(ctx: BattleContext, rt: CombatantRuntime, actual: int) -> void:
	_flask(ctx, rt, actual)
	_wicker(ctx, rt, actual)


func _flask(ctx: BattleContext, rt: CombatantRuntime, actual: int) -> void:
	var flask := _on("flask")
	if flask.is_empty() or actual <= 0 or ctx == null or not rt.resources.has(BattleStats.RES_STAMINA):
		return
	if state.has("flask_at") and ctx.now < int(state["flask_at"]):
		return
	state["flask_at"] = ctx.now + _ms(int(flask["gap_ms"]))
	rt.resources.change(BattleStats.RES_STAMINA, int(flask["stamina"]) * StatMath.ONE, BattleEvent.REASON_REGEN)


## 快拔套：柜外武器各自首次发动的等待缩短（展品不参战，本来就不在规则里）
func opening(ctx: BattleContext, rt: CombatantRuntime) -> void:
	var qd := _on("quickdraw")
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
	preload("res://core/battle/damage/damage_resolver.gd").expand_resource(rt, BattleStats.RES_ARMOR, points * StatMath.ONE, reason)


## 这一击是不是 [param rt] 的柜外武器直接打的（展品不参战，进不了战斗，所以只看标签）
static func _by_weapon(rt: CombatantRuntime, packet: DamagePacket) -> bool:
	return packet.is_attack() and packet.source_side == rt.side and packet.source_uid != 0 and rt.tags_of(packet.source_uid).has(&"weapon")


## 开场：排好解毒囊、百宝钟和射手的头一次，记下敌人开场的最大生命（悬赏令按它算）
func _open_late(ctx: BattleContext, target: CombatantRuntime) -> void:
	for key in ["antidote", "chime"]:
		var v := _on(key)
		if not v.is_empty():
			state[key + "_at"] = ctx.now + _ms(int(v["every_ms"]))
	if target != null and int(_on("bounty").get("n", 0)) > 0:
		state["shots"] = 0
		state["shot_at"] = ctx.now + _ms(SHOTS_AT[0])
		state["foe_max"] = target.resources.maximum(BattleStats.RES_HP)


## 到点的解毒囊、百宝钟、射手
func _resolve_late(ctx: BattleContext, rt: CombatantRuntime, target: CombatantRuntime) -> void:
	if state.has("antidote_at") and int(state["antidote_at"]) <= ctx.now and rt.is_alive():
		var pouch := _on("antidote")
		state["antidote_at"] = int(state["antidote_at"]) + _ms(int(pouch["every_ms"]))
		var gone := rt.remove_buff_stacks(POISON, int(pouch["stacks"]))
		if gone > 0:
			ctx.emit(BattleEvent.STATUS_UNSTACKED, rt.side, {"buff": String(POISON), "delta": -gone, "stacks": rt.stacks_of(POISON), "reason": "exhibit"})
			ctx.drain()
	if state.has("chime_at") and int(state["chime_at"]) <= ctx.now and rt.is_alive():
		var clock := _on("chime")
		state["chime_at"] = int(state["chime_at"]) + _ms(int(clock["every_ms"]))
		_chime(ctx, rt, int(clock["pct"]))
	if state.has("shot_at") and int(state["shot_at"]) <= ctx.now and _alive(rt, target):
		var n := int(state["shots"]) + 1
		state["shots"] = n
		if n < mini(int(_on("bounty")["n"]), SHOTS_AT.size()):
			state["shot_at"] = int(state["shot_at"]) + _ms(SHOTS_AT[n] - SHOTS_AT[n - 1])
		else:
			state.erase("shot_at")
		var dmg := _pct_whole(int(state["foe_max"]), SHOT_PCT)
		if dmg > 0:
			DamageResolver.deal(ctx, target, dmg, DamageTypes.PHYSICAL, rt.side, 0, DamagePacket.Route.EFFECT, ORIGIN_BOUNTY)
			ctx.drain()


## 百宝钟：柜外武器正在走的等待缩短剩余的几成。只挪时刻，到点照样要付耐力和弹药
func _chime(ctx: BattleContext, rt: CombatantRuntime, pct: int) -> void:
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
func _incense(ctx: BattleContext, rt: CombatantRuntime, amount: int) -> void:
	var room := maxi(0, rt.resources.maximum(BattleStats.RES_HP) - rt.resources.current(BattleStats.RES_HP))
	var over := StatMath.mul(amount, rt.heal_kept()) - room
	rt.heal(ctx, amount)
	var salve := _on("salve")
	@warning_ignore("integer_division")
	var points := mini(maxi(0, over) / StatMath.ONE, int(salve.get("cap", 0)))
	if points > 0 and rt.is_alive():
		_armor(rt, points, &"exhibit_salve")


## 藤编甲：每次实际恢复生命时加甲，每 2 秒至多一次
func _wicker(ctx: BattleContext, rt: CombatantRuntime, actual: int) -> void:
	var wicker := _on("wicker")
	if wicker.is_empty() or actual <= 0 or ctx == null:
		return
	if state.has("wicker_at") and ctx.now < int(state["wicker_at"]):
		return
	state["wicker_at"] = ctx.now + _ms(int(wicker["gap_ms"]))
	_armor(rt, int(wicker["armor"]), &"exhibit_wicker")


## 消音帷：免掉头几次本来会掉血的持续伤害（护甲吃得下的那次不用它）
func _hush(victim: CombatantRuntime, packet: DamagePacket, amount: int) -> int:
	var hush := _on("hush")
	var used := int(state.get("hush_used", 0))
	if hush.is_empty() or amount <= 0 or used >= int(hush["times"]):
		return amount
	var td := packet.def()
	if td.armor_absorbable and not td.pure and not packet.pure and not packet.penetration and victim.resources.has(BattleStats.RES_ARMOR) \
			and victim.resources.current(BattleStats.RES_ARMOR) >= amount:
		return amount
	state["hush_used"] = used + 1
	return 0


## 铆钉带：这一击之前自己还有护甲，就再少几点，最低为零。真实伤害不减
func _rivet(victim: CombatantRuntime, packet: DamagePacket, amount: int) -> int:
	var rivet := _on("rivet")
	if rivet.is_empty() or packet.pure or packet.def().pure or not victim.resources.has(BattleStats.RES_ARMOR) or victim.resources.current(BattleStats.RES_ARMOR) <= 0:
		return amount
	return maxi(0, amount - int(rivet["cut"]) * StatMath.ONE)


## 重盾座：自己的护甲第一次被打空，重新立起一份
func _pavise(victim: CombatantRuntime) -> void:
	var pavise := _on("pavise")
	if pavise.is_empty() or state.has("pavise_done") or not victim.is_alive() or victim.resources.current(BattleStats.RES_ARMOR) > 0:
		return
	state["pavise_done"] = true
	_armor(victim, int(pavise["armor"]), &"exhibit_pavise")


## 兽牙串：自己掉过血之后，下一次柜外武器打中追加一下
func _fang(ctx: BattleContext, rt: CombatantRuntime, target: CombatantRuntime, packet: DamagePacket) -> void:
	if not state.has("fang_ready") or packet.final <= 0 or not _by_weapon(rt, packet) or not _alive(rt, target):
		return
	state.erase("fang_ready")
	_hit(ctx, rt, target, int(_on("fang")["dmg"]), "fang")


## 发条盒：柜外武器每自主发动满几次（连带、额外、被调用的不算，一次多段算一次）射一枚飞针
func fired(rc: RuleContext) -> void:
	var ctx := rc.battle
	var rt := rc.owner
	var box := _on("clockwork")
	if box.is_empty() or not rt.tags_of(rc.source_uid()).has(&"weapon"):
		return
	var n := int(state.get("clockwork_n", 0)) + 1
	state["clockwork_n"] = n % int(box["every"])
	var target := ctx.opponent_of(rt)
	if n >= int(box["every"]) and _alive(rt, target):
		_hit(ctx, rt, target, int(box["dmg"]), "clockwork")
#endregion
