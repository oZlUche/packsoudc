## INSTR-01：这件乐器响一次（合不合得上由 [Instruments] 管）。五件共用，各填各的那一项；相邻的武器由 [member AdjacencyProfile.grant_link] 在编译时定好
class_name RingInstrument
extends CombatEffect

## 皮鼓：相邻的近战武器下一次直接伤害加百分之几，没用掉的不叠
@export var cheer: int = 0
## 骨笛：回几点耐力
@export var stamina: float = 0.0
## 手铃：对手最快就绪的武器推迟几秒
@export var delay: float = 0.0
## 手铃：同一件隔几秒才会再被手铃推迟
@export var delay_every: float = 1.0
## 芦管：去掉自己身上层数最多的减益的几层
@export var purge: int = 0
## 角琴：相邻的武器剩余等待缩短百分之几
@export var hurry: int = 0


func apply(ctx: RuleContext) -> void:
	if ctx.owner != null:
		Instruments.ring(ctx, self)


## 响一次，做 [param times] 份。返回做了什么，给 [method again] 用
func sound(ctx: RuleContext, times: int) -> Dictionary:
	var did := {}
	if cheer > 0:
		_cheer(ctx, cheer * times)
	if stamina > 0.0:
		_restore(ctx, times)
	if delay > 0.0:
		did["target"] = _delay_soonest(ctx, StatMath.from_float(delay) * times)
	if purge > 0:
		did["buff"] = _purge(ctx, _worst(ctx.owner), purge * times)
	if hurry > 0:
		did["cut"] = _hurry(ctx, hurry * times)
	return did


## 先响的那件合上了，同样的再来一份：还是那把武器、那种减益、那么多秒
func again(ctx: RuleContext, did: Dictionary) -> void:
	if cheer > 0:
		_cheer(ctx, cheer, true)
	if stamina > 0.0:
		_restore(ctx, 1)
	if int(did.get("target", 0)) != 0:
		_delay(ctx, int(did["target"]), StatMath.from_float(delay))
	if did.get("buff", &"") != &"":
		_purge(ctx, did["buff"], purge)
	var cut: Dictionary = did.get("cut", {})
	for uid: int in cut:
		_advance(ctx, uid, int(cut[uid]))


static func _near(ctx: RuleContext) -> Array:
	return (ctx.owner.item_push.get(ctx.source_uid(), {}) as Dictionary).get("uids", [])


## 每面鼓一条「只用一次」的增幅。没用掉的那份留着，取大的；[param more] = 合上补的那份，没用掉就加在上面
func _cheer(ctx: RuleContext, percent: int, more: bool = false) -> void:
	var uids := _near(ctx)
	if uids.is_empty():
		return
	var owner := ctx.owner
	var id_ := StringName("ring_cheer_%d" % ctx.source_uid())
	var had := {}
	for i in range(owner.amps.size() - 1, -1, -1):
		if owner.amps[i].id == id_:
			had = owner.amps[i].by_item
			owner.amps.remove_at(i)
	var amp := DamageAmp.for_items(id_, {})
	amp.once = true
	var top := 0
	for uid: int in uids:
		var left := 0 if owner.amps_used.has([id_, uid]) else int(had.get(uid, 0))
		var give := StatMath.from_percent(percent)
		amp.by_item[uid] = left + give if more else maxi(left, give)
		top = maxi(top, int(amp.by_item[uid]))
		owner.amps_used.erase([id_, uid])
	owner.amps.append(amp)
	Instruments.note(ctx, Instruments.CHEER, {"percent": roundi(StatMath.to_float(top) * 100.0)})


func _restore(ctx: RuleContext, times: int) -> void:
	var gain := ChangeResource.new()
	gain.resource_key = BattleStats.RES_STAMINA
	gain.amount = stamina * times
	gain.apply(ctx)


## 推迟对手最快就绪的武器，返回它的 uid；没有、或者刚被手铃推迟过 = 0
func _delay_soonest(ctx: RuleContext, by: int) -> int:
	var foe := ctx.opponent()
	if foe == null or foe.dead:
		return 0
	var best := WeaponHabits.soonest(foe)
	if best == null:
		return 0
	var uid := best.source_uid
	if foe.rung_at.has(uid) and ctx.battle.now - int(foe.rung_at[uid]) < StatMath.from_float(delay_every):
		return 0
	foe.rung_at[uid] = ctx.battle.now
	_delay(ctx, uid, by)
	return uid


static func _delay(ctx: RuleContext, uid: int, by: int) -> void:
	var foe := ctx.opponent()
	if foe == null or foe.dead:
		return
	ctx.battle.schedule.delay_item(foe.side, uid, by)
	Instruments.note(ctx, Instruments.DELAY, {"target": uid, "fp": by})


## 层数最多的减益；一样多取先挂上的
static func _worst(who: CombatantRuntime) -> StringName:
	var id_ := &""
	var most := 0
	for b: BuffInstance in who.buffs:
		if b.def.is_debuff and not b.def.system and who.stacks_of(b.def.id) > most:
			id_ = b.def.id
			most = who.stacks_of(id_)
	return id_


static func _purge(ctx: RuleContext, id_: StringName, n: int) -> StringName:
	if id_ != &"":
		RemoveStatus._remove(ctx, ctx.owner, id_, mini(n, maxi(1, ctx.owner.stacks_of(id_))))
	return id_


## 返回 uid → 一份是多少（定点），合上时照样再减一份
func _hurry(ctx: RuleContext, percent: int) -> Dictionary:
	var out := {}
	for uid: int in _near(ctx):
		var left := 0
		for rt: RuleRuntime in ctx.owner.rules:
			if rt.source_uid == uid and WeaponHabits.on_cooldown(rt):
				left = maxi(left, int(rt.state.get(CooldownCadence.READY_AT, 0)) - ctx.battle.now)
		if left > 0:
			out[uid] = StatMath.mul(left, StatMath.from_percent(hurry))
			_advance(ctx, uid, StatMath.mul(left, StatMath.from_percent(percent)))
	return out


static func _advance(ctx: RuleContext, uid: int, by: int) -> void:
	var moved := WeaponHabits.hasten(ctx, uid, by)
	if moved > 0:
		Instruments.note(ctx, Instruments.HURRY, {"target": uid, "fp": moved})


func describe() -> String:
	var parts: Array[String] = []
	if cheer > 0:
		parts.append(UiText.t("fx.ring_cheer") % cheer)
	if stamina > 0.0:
		parts.append(EffectSays.gain(Target.SELF, EffectSays.amount(Glossary.resource_name(BattleStats.RES_STAMINA), stamina)))
	if delay > 0.0:
		parts.append(UiText.t("fx.ring_delay") % [TextTemplate.num(delay), TextTemplate.num(delay_every)])
	if purge > 0:
		parts.append(EffectSays.lose(Target.SELF, EffectSays.stacks(UiText.t("says.top_debuff"), purge, true)))
	if hurry > 0:
		parts.append(UiText.t("fx.ring_hurry") % hurry)
	return UiText.t("tip.sep").join(parts)


## 151：估值 —— 只有回耐力那份算得出，别的只挪时刻或看对手，不单独估
func estimated_value(ctx: PowerContext) -> float:
	return stamina * ctx.weights.stamina_weight
