## MOD-455：只记录的火焰附魔探针。行为和 [FireEnchant] 完全一样（先记、再调原实现、再记），
## 记下出手件当时的伤害属性、单位伤害属性、原实现选的途径、内部日志位置和每个目标前后生命，交给 [Mod455EnchantCheck] 对照。
class_name Mod455ProbeEnchant
extends FireEnchant

## 每次施加一条：{t, side, uid, item_dmg, unit_dmg, has_item, route, mark, end, targets[{side, hp_before, hp_after, armor_before}]}
var applies: Array[Dictionary] = []


func apply(ctx: RuleContext) -> void:
	var uid := ctx.source_uid()
	var rec := {
		"t": ctx.battle.now, "side": ctx.owner.side, "uid": uid,
		"item_dmg": ctx.item_stat(BattleStats.DAMAGE, 0), "unit_dmg": ctx.owner.stat(BattleStats.DAMAGE, 0),
		"has_item": ctx.owner.item_base.has(uid),
		"route": route_of(ctx, direct_override),
		"mark": ctx.battle.trace.entries.size() if ctx.battle.trace != null else -1,
		"targets": [],
	}
	var victims := resolve_targets(ctx, target)
	for v in victims:
		(rec["targets"] as Array).append({"side": v.side, "hp_before": v.resources.current(BattleStats.RES_HP),
			"armor_before": v.resources.current(BattleStats.RES_ARMOR) if v.resources.has(BattleStats.RES_ARMOR) else 0})
	super.apply(ctx)
	for i in victims.size():
		(rec["targets"][i] as Dictionary)["hp_after"] = victims[i].resources.current(BattleStats.RES_HP)
	rec["end"] = ctx.battle.trace.entries.size() if ctx.battle.trace != null else -1
	applies.append(rec)
