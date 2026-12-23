## 雪橇犬：你身上每有 1 层【寒冷】，它的伤害 +1，最多 +[constant CAP]；按咬中那一刻的层数算。
## [member value] = 开战时身上会有几层（[FoePrepare]），只给敌情看
class_name ColdBite
extends FoeTrick

const CAP := 6
const CHILL := &"chill"


func strike(_ctx: BattleContext, packet: DamagePacket) -> void:
	var extra := mini(CAP, packet.victim.stacks_of(CHILL))
	if extra > 0:
		packet.raw += extra * StatMath.ONE


func describe(spec: CombatantSpec) -> String:
	return UiText.t("trick.cold") % [CAP, spec.trick_value, mini(CAP, spec.trick_value)]
