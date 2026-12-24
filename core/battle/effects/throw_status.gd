## FLASK-01：和 [ApplyStatus] 一样施加，只是对手免疫时写一笔「无效」（平时免疫不出声，扔出去的东西没了得说清楚）
class_name ThrowStatus
extends ApplyStatus


func apply(ctx: RuleContext) -> void:
	var foe := ctx.opponent()
	if buff != null and foe != null and target == Target.OPPONENT and (foe.is_immune(buff.id) or foe.has_element_aura(buff.element)):
		FlaskToss.note(ctx, FlaskToss.VOID_STATUS, {"buff": String(buff.id)})
	super.apply(ctx)
