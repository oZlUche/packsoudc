## 捞货的（HUNTER-03）：你背包里每空一格，他的伤害多 1，最多多 [constant CAP]。
## [member value] = 开战那一刻多几点，一局那边数好（[FoePrepare]）；战斗里不再变
class_name HollowPack
extends FoeTrick

const CAP := 10


static func bonus_of(free: int) -> int:
	return clampi(free, 0, CAP)


func strike(_ctx: BattleContext, packet: DamagePacket) -> void:
	packet.raw += value * StatMath.ONE


func describe(spec: CombatantSpec) -> String:
	return UiText.t("trick.hollow") % [CAP, spec.trick_value]
