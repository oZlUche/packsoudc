## 灯水母（MAP07-B）：每 [constant EVERY] 回复 [constant HEAL] 点生命；这一段里挨到 [constant STOP] 点以上伤害，那一次就不回。
## 伤害按减伤、格挡算完的量，持续伤害也算。还差多少写在它状态栏的「止住还差」上
class_name LampMend
extends FoeTrick

const EVERY := 4 * StatMath.ONE
const HEAL := 14 * StatMath.ONE
const STOP := 40 * StatMath.ONE
const MARK := &"foe_mend_left"

static var _mark: BuffDef = null
var _next := EVERY
var _taken := 0


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_next += EVERY
	var enough := _taken >= STOP
	_taken = 0
	hide_mark(ctx, owner, MARK)
	if owner.dead or enough:
		return
	var got := owner.heal(ctx, HEAL)
	if got > 0:
		note(ctx, side, {"amount": got})


func hurt(ctx: BattleContext, owner: CombatantRuntime, amount: int) -> void:
	if _taken >= STOP:
		return
	_taken += amount
	if _taken >= STOP:
		hide_mark(ctx, owner, MARK)
		note(ctx, side, {"stopped": true})
		return
	var left := ceili(float(STOP - _taken) / StatMath.ONE)
	if owner.stacks_of(MARK) > 0:
		owner.decay_buff(ctx, owner.find_buff(MARK), left)
		return
	var added := owner.apply_buff(mark_def(), left, ctx.now)
	ctx.emit(BattleEvent.STATUS_STACKED, owner.side, {"buff": String(MARK), "delta": added, "stacks": owner.stacks_of(MARK)})


static func mark_def() -> BuffDef:
	if _mark == null:
		_mark = make_mark(MARK, "trick.mend_mark", "trick.mend_mark_note")
	return _mark


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.mend") % [StatMath.to_int(EVERY), StatMath.to_int(HEAL), StatMath.to_int(EVERY), StatMath.to_int(STOP)]


func line(e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.mend_stop") if e.payload.has("stopped") else UiText.t("trick.mend_hit") % StatMath.to_int(e.get_int(&"amount"))
