## 提鸟笼的：对面的非武器道具每发动一次，笼里的鸟叫一声，他的武器立刻多打一下（不耗耐力、不动冷却）；鸟每 [constant EVERY] 最多叫一次。
## 常驻加成没有出手事件，不算。[member CombatantSpec.trick_names] = 此刻包里会吵到鸟的几件（[FoePrepare]），只给敌情看
class_name CageSong
extends FoeTrick

const EVERY := StatMath.ONE

## 叫了、还没打出去的那一刻（-1 = 没有）；下一次最早什么时候再叫
var _call := -1
var _rest := 0


func item_fired(ctx: BattleContext, fired_side: int, _uid: int, weapon: bool) -> void:
	if fired_side == side or weapon or ctx.now < _rest or _call >= 0:
		return
	_call = ctx.now
	_rest = ctx.now + EVERY


func due() -> int:
	return _call


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_call = -1
	note(ctx, side, {})
	for rt: RuleRuntime in owner.rules.duplicate():
		if rt.buff == null and rt.rule != null and rt.rule.cadence is CooldownCadence and owner.tags_of(rt.source_uid).has(&"weapon"):
			RuleEngine.fire_free(ctx, owner, rt)
			return


func describe(spec: CombatantSpec) -> String:
	var now := UiText.t("trick.cage_none")
	if not spec.trick_names.is_empty():
		now = UiText.t("trick.cage_now") % UiText.t("strip.list_sep").join(PackedStringArray(spec.trick_names))
	return UiText.t("trick.cage") % StatMath.to_int(EVERY) + now


func line(_e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.cage_call")
