## 长苔的铠甲（ELITE-04）：带着护甲开战（`base_stats.max_armor`），每 [constant EVERY] 长回 [constant BACK]，最多长到开战那么多。
## 护甲被打空一次就再也不长；头上的「长苔」跟着消失
class_name MossRegrow
extends FoeTrick

const EVERY := 4 * StatMath.ONE
const BACK := 20 * StatMath.ONE
const MARK := &"foe_moss"

static var _mark: BuffDef = null
var _next := 0


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	if owner.dead:
		_next = -1
		return
	if ctx.now == 0:
		show_mark(ctx, owner, mark_def())
	else:
		owner.resources.change(BattleStats.RES_ARMOR, BACK, BattleEvent.REASON_REGEN)
	_next += EVERY


func hurt(ctx: BattleContext, owner: CombatantRuntime, _amount: int) -> void:
	if _next < 0 or owner.resources.current(BattleStats.RES_ARMOR) > 0:
		return
	_next = -1
	hide_mark(ctx, owner, MARK)
	note(ctx, side, {})


static func mark_def() -> BuffDef:
	if _mark == null:
		_mark = make_mark(MARK, "trick.moss_mark", "trick.moss_mark_note")
		_mark.stackable = false
		_mark.description = _mark.description % [StatMath.to_int(EVERY), StatMath.to_int(BACK)]
		_mark.descriptions = {"en": UiText.TEXT["trick.moss_mark_note"]["en"] % [StatMath.to_int(EVERY), StatMath.to_int(BACK)]}
	return _mark


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.moss") % [StatMath.to_int(EVERY), StatMath.to_int(BACK)]


func line(_e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.moss_off")
