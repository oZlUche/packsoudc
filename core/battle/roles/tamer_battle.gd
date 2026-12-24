## 驯兽师在战斗里的专属部分（报告 478 的写法）：TAMER-03【磨牙】【换岗】。
## 牌的层数由 [code]core/run/roles/tamer_run.gd[/code] 开战前填好
class_name TamerBattle
extends RoleBattle

## 磨牙：自主出手几次攒一口，这一口每层加百分之几
const GNAW_EVERY := 4
const GNAW_PCT := 40
const GNAW := &"tamer_gnaw"
## 换岗：开战后多久（定点秒）
const SWAP_AT := 10 * StatMath.ONE
const SWAP_EFFECT := "tamer_swap"

#region 牌（开战前填好，场上只读）
## 参战的宠物，靠上的在前，同高靠左的在前
var pets: Array[int] = []
## 【磨牙】【换岗】拿了几张
var gnaw := 0
var swap := 0
#endregion

#region 场上的状态
## 宠物 uid → 自主出手了几次
var bites: Dictionary = {}
var swapped := false
#endregion


func fresh() -> RoleBattle:
	var r := TamerBattle.new()
	r.pets = pets.duplicate()
	r.gnaw = gnaw
	r.swap = swap
	return r


## 磨牙是一条「每件只用一次」的伤害增幅：先全当用过了，攒满四次才还回去
func started(me: CombatantRuntime) -> void:
	if gnaw <= 0:
		return
	var each := {}
	for uid in pets:
		each[uid] = GNAW_PCT * gnaw
		me.amps_used[[GNAW, uid]] = true
	var amp := DamageAmp.for_items(GNAW, each)
	amp.once = true
	me.amps.append(amp)


func fired(rc: RuleContext) -> void:
	var uid := rc.source_uid()
	if gnaw <= 0 or not pets.has(uid):
		return
	bites[uid] = int(bites.get(uid, 0)) + 1
	if int(bites[uid]) % GNAW_EVERY == 0:
		rc.owner.amps_used.erase([GNAW, uid])


#region 换岗
func next_due(ctx: BattleContext, me: CombatantRuntime) -> int:
	if swap <= 0 or swapped or pets.is_empty() or not me.is_alive():
		return -1
	return maxi(SWAP_AT, ctx.now)


## 几张就换几次，每次重新数谁出手最少
func resolve_due(ctx: BattleContext, me: CombatantRuntime) -> void:
	var due := next_due(ctx, me)
	if due < 0 or due > ctx.now:
		return
	swapped = true
	for i in swap:
		var foe := ctx.opponent_of(me)
		var rt := _idlest(ctx, me)
		if rt == null or not me.is_alive() or foe == null or not foe.is_alive():
			return
		ctx.emit(BattleEvent.EFFECT_RESOLVED, me.side, {"effect": SWAP_EFFECT, "uid": rt.source_uid})
		RuleEngine.fire_free(ctx, me, rt)
		ctx.drain()


## 出手最少的那只宠物自己出手的那条规则；只跟着伙伴动的不算
func _idlest(ctx: BattleContext, me: CombatantRuntime) -> RuleRuntime:
	var own := {}
	for rt: RuleRuntime in me.rules:
		if rt.buff == null and pets.has(rt.source_uid) and not own.has(rt.source_uid) and rt.rule != null and rt.rule.trigger.is_self_driven() \
				and not me.stopped_uids.has(rt.source_uid) and not ItemHold.holds(me, rt, ctx.now):
			own[rt.source_uid] = rt
	var count := {}
	for e: BattleEvent in ctx.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == me.side:
			var uid := e.get_int(&"uid")
			count[uid] = int(count.get(uid, 0)) + 1
	var best: RuleRuntime = null
	for uid in pets:
		if own.has(uid) and (best == null or int(count.get(uid, 0)) < int(count.get(best.source_uid, 0))):
			best = own[uid]
	return best
#endregion
