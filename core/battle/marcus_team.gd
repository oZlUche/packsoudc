extends RefCounted

## 每场每侧独立。成功付款后只登记一次，伤害修正留在本次自主出手上下文。
static func fire(owner: CombatantRuntime, rc: RuleContext, uid: int, paid: int, rt = null) -> Dictionary:
	var team := owner.marcus_team
	var tags := owner.tags_of(uid)
	var category := int(tags.has(&"melee")) - int(tags.has(&"ranged"))
	if category != 0 and category == -int(team.get("category", 0)):
		rc.amps = [DamageAmp.make(&"marcus_combined", 10 * int(team.combined), DamageAmp.When.ALWAYS, DamageAmp.At.SWING)]
	var changed: bool = team.has("last") and team.last != uid
	team.last = uid
	team.category = category

	if changed and paid > 0:
		var fit := int(team.get("fit", 0))
		var fit_refund := 0
		if fit > 0:
			fit_refund = roundi(paid * 0.05 * mini(5, fit))
		var formation_refund := 0
		if team.get("formation", false):
			formation_refund = roundi(paid * 0.25)
		var total_refund := fit_refund + formation_refund
		if total_refund > 0:
			var stamina_max := owner.resources.maximum(BattleStats.RES_STAMINA)
			var stamina_now := owner.resources.current(BattleStats.RES_STAMINA)
			owner.resources.change(BattleStats.RES_STAMINA, mini(total_refund, stamina_max - stamina_now), (&"marcus_team" if team.get("formation", false) else &"marcus_fit"))

	var out := {}
	if int(team.get("rotation", 0)) > 0:
		var seen: Array = team.get("seen", [])
		if seen.size() < 3 and not seen.has(uid):
			seen.append(uid)
			team.seen = seen
			var regen := owner.base.ensure(BattleStats.REGEN_STAMINA)
			if not team.has("initial"):
				team.initial = regen.base
			regen.base = team.initial + roundi(int(team.initial) * 0.03 * mini(3, int(team.rotation)) * seen.size())
			owner.mark_dirty()

	if team.get("relay", false):
		var slots: Array = team.get("relay_slots", [])
		slots.append({"uid": uid, "rt": rt})
		if slots.size() > 3:
			slots.remove_at(0)
		team.relay_slots = slots
		if slots.size() == 3:
			var distinct := true
			var seen_ids := {}
			for slot in slots:
				var slot_uid := int(slot.get("uid", 0))
				if seen_ids.has(slot_uid):
					distinct = false
					break
				seen_ids[slot_uid] = true
			if distinct:
				out["relay_uid"] = int(slots[0].get("uid", 0))
				out["relay_rt"] = slots[0].get("rt")
				if int(team.get("rotation_relay", 0)) > 0:
					out["relay_followers"] = [slots[1].get("rt"), slots[2].get("rt")]
				team.erase("relay_slots")
	return out
