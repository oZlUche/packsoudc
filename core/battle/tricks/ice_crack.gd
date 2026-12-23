## 听冰人：两边的武器合计每出手 [constant EVERY] 次，脚下的冰裂一次，双方各受 [constant DAMAGE]：护甲照挡、格挡不挡、不算谁打的。
## 数到几写在他状态栏的「冰面」上。同一下两边都倒，算他的对手赢
class_name IceCrack
extends FoeTrick

const EVERY := 12
const DAMAGE := 25
const MARK := &"foe_ice"
## 伤害出处（字在 `meter.fx.ice_crack`）
const ORIGIN := "fx:ice_crack"

static var _mark: BuffDef = null
var count := 0
var _crack := -1


func item_fired(ctx: BattleContext, _fired_side: int, _uid: int, weapon: bool) -> void:
	if not weapon:
		return
	count += 1
	if count % EVERY == 0:
		_crack = ctx.now
		hide_mark(ctx, ctx.sides[side], MARK)
	else:
		show_mark(ctx, ctx.sides[side], mark_def())


func due() -> int:
	return _crack


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_crack = -1
	var foe := ctx.opponent_of(owner)
	note(ctx, side, {"damage": DAMAGE})
	for who: CombatantRuntime in [foe, owner]:
		DamageResolver.deal(ctx, who, DAMAGE * StatMath.ONE, DamageTypes.PHYSICAL, -1, 0, DamagePacket.Route.EFFECT, ORIGIN)
	if not foe.is_alive() and not owner.is_alive():
		ctx.tie_to = foe.side


static func mark_def() -> BuffDef:
	if _mark == null:
		_mark = make_mark(MARK, "trick.ice_mark", "trick.ice")
		_mark.description = _mark.description % [EVERY, DAMAGE]
		_mark.descriptions = {"en": UiText.TEXT["trick.ice"]["en"] % [EVERY, DAMAGE]}
	return _mark


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.ice") % [EVERY, DAMAGE]


func line(_e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.ice_hit") % DAMAGE
