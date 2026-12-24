## 掏鸟窝的（ELITE-04，设计稿 docs/plans/2026-12-24-elites-and-hunters-4.md）：你每回复生命，他也回复实际回上的 [constant SHARE]%。
## 只认真回到身上的量，满血时溢出的不算。治疗当下就分；每秒回血攒到整秒分一次，免得一点一点往外冒
class_name NestRob
extends FoeTrick

const SHARE := 50

var _owed := 0
var _next := -1
var _told := false


func foe_healed(ctx: BattleContext, amount: int, direct: bool) -> void:
	_owed += StatMath.mul(amount, StatMath.from_percent(SHARE))
	if direct:
		_next = ctx.now
		_told = true
	elif _next < 0:
		@warning_ignore("integer_division")
		_next = (ctx.now / StatMath.ONE + 1) * StatMath.ONE


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	var got := owner.heal(ctx, _owed)
	if _told and got > 0:
		note(ctx, side, {"healed": got})
	_owed = 0
	_next = -1
	_told = false


## 这件道具发动时会给自己回血
static func heals(it: CompiledItem) -> bool:
	for rule in it.rules:
		for e in rule.effects:
			if e is HealMissing:
				return true
			var change := e as ChangeResource
			if change != null and change.target != CombatEffect.Target.OPPONENT and change.resource_key == BattleStats.RES_HP and (change.amount > 0.0 or change.amount == 0.0 and change.percent_of_damage > 0):
				return true
			var shift := e as ShiftAxis
			if shift != null and shift.target != CombatEffect.Target.OPPONENT and shift.axis == BattleStats.REGEN_HP and shift.delta > 0:
				return true
	return false


func describe(spec: CombatantSpec) -> String:
	var now := UiText.t("trick.nest_now") % UiText.t("strip.list_sep").join(PackedStringArray(spec.trick_names)) if not spec.trick_names.is_empty() else UiText.t("trick.nest_none")
	return UiText.t("trick.nest") % SHARE + now


func line(e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.nest_hit") % StatMath.to_int(e.get_int(&"healed"))
