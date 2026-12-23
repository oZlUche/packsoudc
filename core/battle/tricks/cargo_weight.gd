## 背尸人：你身上每有一件材料，他的伤害多 [constant PER] %，最多 [constant CAP] %。
## [member value] = 开战那一刻的百分数，一局那边数好（[FoePrepare]）；战斗里不再变
class_name CargoWeight
extends FoeTrick

const PER := 4
const CAP := 40


static func percent_of(count: int) -> int:
	return mini(CAP, PER * maxi(0, count))


func strike(_ctx: BattleContext, packet: DamagePacket) -> void:
	if value > 0:
		packet.raw = StatMath.mul(packet.raw, StatMath.ONE + StatMath.from_percent(value))


func describe(spec: CombatantSpec) -> String:
	return UiText.t("trick.cargo") % [PER, CAP, spec.trick_value]
