## 【合相】三件同在一条星轨上时，中间那件药的治疗：每战第一次有效时多回几成，之后照常。
## 只由 [StarColumns] 开战前编进去，不写在道具数据里
class_name FirstHealMore
extends ChangeResource

@export var more: int = 0


static func wrap(from: ChangeResource, p_more: int) -> FirstHealMore:
	var e := FirstHealMore.new()
	_copy(from, e)
	e.more = p_more
	return e


static func _copy(from: ChangeResource, to: ChangeResource) -> void:
	to.target = from.target
	to.resource_key = from.resource_key
	to.amount = from.amount
	to.per_stack = from.per_stack
	to.loss_type = from.loss_type
	to.percent_of_damage = from.percent_of_damage


func apply(ctx: RuleContext) -> void:
	var role := ctx.owner.role as AstrologerBattle
	var uid := ctx.source_uid()
	if role == null or role.rung.has(uid) \
			or not resolve_targets(ctx, target).any(func(who: CombatantRuntime) -> bool: return not who.dead and AstrologerBattle.hurt_now(who)):
		super.apply(ctx)
		return
	role.rung[uid] = true
	var louder := ChangeResource.new()
	_copy(self, louder)
	louder.amount = roundf(amount * (100 + more) / 100.0)
	louder.apply(ctx)
