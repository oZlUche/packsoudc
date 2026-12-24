## 一件道具被停住一会儿：正在走的冷却整个顺延，这段时间里也不会被别的事带动出手。
## 落雷（[ThunderFall]）、司拍（[BeatClash]）都走这里；停到几时记在 [member CombatantRuntime.held]（uid → 时刻，定点）。
class_name ItemHold
extends RefCounted


static func stop(ctx: BattleContext, owner: CombatantRuntime, uid: int, delta: int) -> void:
	owner.held[uid] = maxi(int(owner.held.get(uid, 0)), ctx.now + delta)
	ctx.schedule.delay_item(owner.side, uid, delta)
	if owner.trick != null:
		owner.trick.halted(ctx)


## 这条规则所在的物品正被停着（身上状态自己的规则不算）
static func holds(owner: CombatantRuntime, rt: RuleRuntime, now: int) -> bool:
	if rt.buff != null:
		return false
	if not owner.fallen.is_empty() and (owner.fallen.has(rt.source_uid) or owner.fallen.has(rt.giver)):
		return true     # 掉到冰下的（[IceFall]）
	if owner.away_uid != 0 and now < owner.away_until and (rt.source_uid == owner.away_uid or rt.giver == owner.away_uid):
		return true     # 被抓走的那件，和它挂在邻居身上的规则（[FeatherSnatch]）
	if owner.throws != null and owner.throws.holds(rt):
		return true     # 扔出去还没回来的（[Throws]）
	return not owner.held.is_empty() and now < int(owner.held.get(rt.source_uid, 0))
