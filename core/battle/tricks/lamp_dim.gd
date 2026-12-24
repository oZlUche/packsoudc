## 扑灯蛾群（NIGHT-01）：每次命中有 [constant CHANCE]% 机会把提灯扑暗一下。战斗里只记下来，
## 灯在打完以后才暗；白天打没有灯可扑
class_name LampDim
extends FoeTrick

const CHANCE := 10
## 打完以后暗几步
const STEPS := 2


func landed(ctx: BattleContext, packet: DamagePacket) -> void:
	if ctx.rng.randi_range(0, 99) < CHANCE:
		note(ctx, packet.victim.side, {"dim": true})


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.dim") % [CHANCE, STEPS]


func line(_e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.dim_hit")


## 这一场扑暗过没有
static func hit(result: BattleResult) -> bool:
	return result.log.any(func(e: BattleEvent) -> bool:
		return e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"effect") == EFFECT and e.payload.has("dim"))
