## WOOD-BOSS-03（有年轮的木墩）：增益格上点亮的那几件武器合起来，下一次命中的那一下伤害加 [member percent] %。
## 没用掉的不叠；谁先命中算谁的
class_name SwellNext
extends CombatEffect

@export var percent: int = 100


func apply(ctx: RuleContext) -> void:
	var owner := ctx.owner
	var uids: Array = (owner.item_push.get(ctx.source_uid(), {}) as Dictionary).get("uids", []) if owner != null else []
	if uids.is_empty():
		return
	var id_ := StringName("swell_%d" % ctx.source_uid())
	if not owner.amps.any(func(a: DamageAmp) -> bool: return a.id == id_):
		var give := {}
		for uid: int in uids:
			give[uid] = percent
		var amp := DamageAmp.for_items(id_, give)
		amp.once = true
		amp.shared = true
		owner.amps.append(amp)
	owner.amps_used.erase([id_, 0])


func describe() -> String:
	return UiText.t("fx.swell_next") % percent


func estimated_value(_ctx: PowerContext) -> float:
	return 0.0
