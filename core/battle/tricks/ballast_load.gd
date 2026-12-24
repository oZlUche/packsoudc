## 压舱工（MAP07-B）：开战时，按对面背包里最重一件的重量，每点得 [constant PER] 点【护甲】，最多 [constant CAP]。
## [member value] = 最重那件多重，一局那边称好（[FoePrepare]）
class_name BallastLoad
extends FoeTrick

const PER := 5
const CAP := 60

var _done := false


static func armor_of(weight: int) -> int:
	return clampi(weight * PER, 0, CAP)


func due() -> int:
	return -1 if _done or value <= 0 else 0


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_done = true
	var gain := armor_of(value) * StatMath.ONE
	owner.add_max(BattleStats.RES_ARMOR, gain)
	note(ctx, side, {"amount": gain})


func describe(spec: CombatantSpec) -> String:
	var rule := UiText.t("trick.ballast") % [PER, CAP]
	if spec.trick_value <= 0:
		return rule + UiText.t("trick.ballast_none")
	return rule + UiText.t("trick.ballast_now") % ["".join(PackedStringArray(spec.trick_names)), spec.trick_value, armor_of(spec.trick_value)]


func line(e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.ballast_hit") % StatMath.to_int(e.get_int(&"amount"))
