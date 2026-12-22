extends RefCounted

## 每场每侧独立。成功付款后只登记一次，伤害修正留在本次自主出手上下文。
static func fire(owner: CombatantRuntime, rc: RuleContext, uid: int, paid: int) -> void:
	var team := owner.marcus_team
	var tags := owner.tags_of(uid)
	var category := int(tags.has(&"melee")) - int(tags.has(&"ranged"))
	if category != 0 and category == -int(team.get("category", 0)):
		rc.marcus_bonus = 10 * int(team.combined)
	var changed: bool = team.has("last") and team.last != uid
	team.last = uid
	team.category = category
	if changed and paid > 0 and team.fit > 0:
		owner.resources.change(BattleStats.RES_STAMINA, roundi(paid * 0.05 * mini(5, team.fit)), &"marcus_fit")
	if team.rotation <= 0:
		return
	var seen: Array = team.get("seen", [])
	if seen.size() >= 3 or seen.has(uid):
		return
	seen.append(uid)
	team.seen = seen
	var regen := owner.base.ensure(BattleStats.REGEN_STAMINA)
	if not team.has("initial"):
		team.initial = regen.base
	regen.base = team.initial + roundi(int(team.initial) * 0.03 * mini(3, team.rotation) * seen.size())
	owner.mark_dirty()
