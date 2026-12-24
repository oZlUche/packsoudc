## 扫雪的（FOE-NEW-01，设计稿 docs/plans/2026-12-24-six-more-foes.md）：每 [constant EVERY] 扫一下，
## 对手身上的增益各掉一层，他自己的【寒冷】全部清掉。系统标记和护住的层数扫不动
class_name SnowSweep
extends FoeTrick

const EVERY := 5 * StatMath.ONE
const CHILL := &"chill"

var _next := EVERY


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_next += EVERY
	if owner.dead:
		return
	var foe := ctx.opponent_of(owner)
	var ids: Array[StringName] = []
	for b: BuffInstance in foe.buffs:
		if not b.def.system and not b.def.is_debuff:
			ids.append(b.def.id)
	var swept := 0
	for buff in ids:
		swept += _take(ctx, foe, buff, 1)
	var thawed := _take(ctx, owner, CHILL, owner.stacks_of(CHILL))
	if swept > 0 or thawed > 0:
		note(ctx, side, {"swept": swept, "thawed": thawed})


static func _take(ctx: BattleContext, who: CombatantRuntime, buff: StringName, n: int) -> int:
	var gone := who.remove_buff_stacks(buff, n)
	if gone > 0:
		ctx.emit(BattleEvent.STATUS_UNSTACKED, who.side, {"buff": String(buff), "delta": -gone, "stacks": who.stacks_of(buff), "reason": "swept"})
	return gone


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.sweep") % StatMath.to_int(EVERY)


func line(e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.sweep_hit") % e.get_int(&"swept") if e.get_int(&"swept") > 0 else UiText.t("trick.sweep_self")
