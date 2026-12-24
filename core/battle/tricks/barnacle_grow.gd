## 长满藤壶的箱子（FOE-NEW-01）：不出手。每 [constant EVERY] 长一格藤壶（`data/buffs/barnacle`，每层【格挡】+3）；
## 每满 [constant CRACK] 裂开一次，对手受 [constant DAMAGE]（护甲照挡、格挡不挡），藤壶全掉，重新长
class_name BarnacleGrow
extends FoeTrick

const EVERY := 6 * StatMath.ONE
const CRACK := 30 * StatMath.ONE
const DAMAGE := 60
const BUFF := &"barnacle"
## 伤害出处（字在 `meter.fx.barnacle`）
const ORIGIN := "fx:barnacle"

var _next := EVERY


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_next += EVERY
	if owner.dead:
		return
	if ctx.now % CRACK == 0:
		var gone := owner.remove_buff_stacks(BUFF, owner.stacks_of(BUFF))
		if gone > 0:
			ctx.emit(BattleEvent.STATUS_UNSTACKED, side, {"buff": String(BUFF), "delta": -gone, "stacks": 0, "reason": "cracked"})
		note(ctx, side, {"damage": DAMAGE})
		DamageResolver.deal(ctx, ctx.opponent_of(owner), DAMAGE * StatMath.ONE, DamageTypes.PHYSICAL, side, 0, DamagePacket.Route.EFFECT, ORIGIN)
		return
	var added := owner.apply_buff(load(ContentPaths.asset_file("buffs", String(BUFF))) as BuffDef, 1, ctx.now)
	if added > 0:
		ctx.emit(BattleEvent.STATUS_STACKED, side, {"buff": String(BUFF), "delta": added, "stacks": owner.stacks_of(BUFF)})


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.barnacle") % [StatMath.to_int(EVERY), StatMath.to_int(CRACK), DAMAGE]


func line(_e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.barnacle_hit") % DAMAGE
