## 缆鼠（MAP07-B）：每咬中一下，对面失去 [constant EACH] 点耐力，见底为止
class_name StaminaGnaw
extends FoeTrick

const EACH := 3


func landed(ctx: BattleContext, packet: DamagePacket) -> void:
	var lost := -packet.victim.resources.change(BattleStats.RES_STAMINA, -EACH * StatMath.ONE, EFFECT)
	if lost > 0:
		note(ctx, packet.victim.side, {"amount": lost})


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.gnaw") % EACH


func line(e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.gnaw_hit") % StatMath.to_int(e.get_int(&"amount"))
