## TAMER-03（小学舌鸫）：照常造成伤害；从伙伴那里学到了（[LearnHit]），就改成打学到的那个数
class_name EchoPeck
extends DealDamage


func deal(ctx: RuleContext, type: StringName, extra_raw: int, mult: int = StatMath.ONE) -> bool:
	var lesson := int(ctx.state().get(LearnHit.LESSON, 0))
	if lesson <= 0:
		return super(ctx, type, extra_raw, mult)
	var foe := ctx.opponent()
	if foe == null or foe.dead:
		return false
	var packet := DamagePacket.create(type, lesson + extra_raw, foe, ctx.owner.side, ctx.source_uid(), route_of(ctx, direct_override), penetration)
	packet.origin = origin_of(ctx)
	packet.fire_seq = ctx.fire_seq
	DamageResolver.resolve(ctx.battle, packet)
	return not packet.cancelled
