## 数数的人：你的武器每打中他 [constant EVERY] 次，最后那一次不算伤害。只数武器命中，流血、中毒、反应不数。
## 数到几写在他状态栏的「数到」上
class_name FourthHit
extends FoeTrick

const EVERY := 4
const MARK := &"foe_tally"

static var _mark: BuffDef = null
var count := 0


func shrug(ctx: BattleContext, packet: DamagePacket) -> bool:
	if not packet.is_attack() or packet.source_uid == 0 or packet.raw <= 0:
		return false
	count += 1
	if count < EVERY:
		show_mark(ctx, packet.victim, mark_def())
		return false
	count = 0
	hide_mark(ctx, packet.victim, MARK)
	note(ctx, side, {"nth": EVERY})
	return true


static func mark_def() -> BuffDef:
	if _mark == null:
		_mark = make_mark(MARK, "trick.tally_mark", "trick.tally")
		_mark.description = _mark.description % [EVERY, EVERY]
		_mark.descriptions = {"en": UiText.TEXT["trick.tally"]["en"] % [EVERY, EVERY]}
	return _mark


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.tally") % [EVERY, EVERY]


func line(_e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.tally_hit") % EVERY
