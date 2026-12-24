## TAMER-03（小学舌鸫）：伙伴出手后，记住它最近一次直接伤害的百分之几；自己的 [EchoPeck] 之后照这个数打。
## 只写在伙伴格的受益规则里（触发用 [member OnItemFired.from_giver]）。伙伴自己也是学舌的就不学；它没打出过直接伤害也不记
class_name LearnHit
extends CombatEffect

## 记在 [EchoPeck] 那条规则自己的战斗状态里（定点）
const LESSON := &"lesson"

@export var percent: int = 40


func apply(ctx: RuleContext) -> void:
	var from := ctx.runtime.giver
	if from == 0 or not _pecks(ctx.owner, from).is_empty():
		return
	var hit := _last_hit(ctx, from)
	if hit <= 0:
		return
	for rt in _pecks(ctx.owner, ctx.source_uid()):
		rt.state[LESSON] = StatMath.mul(hit, StatMath.from_percent(percent))


## 那件道具打在对手身上的最近一次直接伤害（扣格挡、护甲之前的数）
static func _last_hit(ctx: RuleContext, uid: int) -> int:
	var past := ctx.battle.log
	for i in range(past.size() - 1, -1, -1):
		var e := past[i] as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.side != ctx.owner.side and e.get_int(&"source_side") == ctx.owner.side \
				and e.get_int(&"uid") == uid and bool(e.payload.get("direct", false)):
			return e.get_int(&"raw")
	return 0


static func _pecks(owner: CombatantRuntime, uid: int) -> Array[RuleRuntime]:
	var out: Array[RuleRuntime] = []
	for rt: RuleRuntime in owner.rules:
		if rt.source_uid == uid and rt.buff == null and rt.rule != null and rt.rule.effects.any(func(e: Effect) -> bool: return e is EchoPeck):
			out.append(rt)
	return out


func describe() -> String:
	return UiText.t("fx.learn_hit") % percent


## 151：估值 —— 只改自己那一啄的数，不单独估
func estimated_value(_ctx: PowerContext) -> float:
	return 0.0
