## FUSE-01（挂浆刀）：紧挨着的那瓶药剂起一次作用。药剂自己的次数、冷却都不动，也不算药剂出手。挨着哪瓶看 [TwoInOne]
class_name SipRemedy
extends CombatEffect

const EFFECT := "sip_remedy"


func apply(ctx: RuleContext) -> void:
	var owner := ctx.owner
	var uid := int((owner.breakers.get(TwoInOne.SIP, {}) as Dictionary).get(ctx.source_uid(), 0)) if owner != null else 0
	if uid == 0 or owner.stopped_uids.has(uid):
		return
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, owner.side, {"effect": EFFECT, "uid": ctx.source_uid(), "target": uid})
	for rt: RuleRuntime in owner.rules.duplicate():
		if rt.source_uid != uid or rt.buff != null or rt.rule == null or not rt.rule.is_valid():
			continue
		var sip := RuleContext.create(ctx.battle, owner, rt)
		sip.kind = RuleEngine.KIND_EXTRA
		sip.parent = ctx.parent
		sip.root = ctx.root
		sip.fire_seq = ctx.fire_seq
		for e in rt.rule.effects:
			(e as Effect).apply(sip)


func describe() -> String:
	return UiText.t("fx.sip_remedy")


## 151：估值 —— 看挨着哪瓶，不单独估
func estimated_value(_ctx: PowerContext) -> float:
	return 0.0
