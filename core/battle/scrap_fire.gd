class_name ScrapFire
extends RefCounted

static var INTERVAL := 3 * StatMath.ONE

static func next_due(ctx: BattleContext) -> int:
	var best := -1
	for rt in ctx.sides:
		var owner := rt as CombatantRuntime
		if not owner.is_alive() or not _has_ammo(owner):
			continue
		var mode := String(owner.launcher.get("mode", ""))
		if mode != "normal" and mode != "salvo":
			continue
		var due := _next_due(owner, ctx.now)
		if due >= 0 and (best < 0 or due < best):
			best = due
	return best

static func resolve_due(ctx: BattleContext, deal: Callable) -> void:
	for rt in ctx.sides:
		var owner := rt as CombatantRuntime
		if not owner.is_alive() or not _has_ammo(owner):
			continue
		var mode := String(owner.launcher.get("mode", ""))
		if mode != "normal" and mode != "salvo":
			continue
		if _next_due(owner, ctx.now) > ctx.now:
			continue
		var target := ctx.opponent_of(owner)
		if target == null or not target.is_alive():
			continue
		if mode == "salvo":
			var ammo: Array = owner.launcher.get("ammo", [])
			for e in ammo:
				if not target.is_alive() or not owner.is_alive():
					break
				if not (e is Dictionary):
					continue
				var entry := e as Dictionary
				var units: Array = entry.get("units", [])
				if units.is_empty():
					continue
				var unit_uid := int(units.pop_front())
				owner.fired.append(unit_uid)
				var damage := StatMath.mul(int(entry.get("damage", 0)), StatMath.from_percent(75))
				deal.call(target, owner.side, damage)
		else:
			var take := _take_one(owner)
			if take.is_empty():
				continue
			var entry := take.entry as Dictionary
			deal.call(target, owner.side, int(entry.get("damage", 0)))
		var st := _state(owner.launcher)
		st["next_at"] = ctx.now + INTERVAL

static func guard_reduce(rt: CombatantRuntime, amount: int) -> Dictionary:
	var out := {"amount": amount, "counter": 0, "uid": 0}
	if amount <= 0 or not _has_ammo(rt):
		return out
	var launcher: Dictionary = rt.launcher
	if String(launcher.get("mode", "")) != "guard":
		return out
	var peek := _peek_next(rt)
	if peek.is_empty():
		return out
	var cap := int((peek.entry as Dictionary).get("damage", 0))
	if cap <= 0:
		return out
	var take := _take_one(rt)
	if take.is_empty():
		return out
	var blocked := mini(amount, cap)
	out["amount"] = amount - blocked
	out["counter"] = blocked
	out["uid"] = int(take.uid)
	return out

static func _has_ammo(rt: CombatantRuntime) -> bool:
	if rt == null or not (rt.launcher is Dictionary):
		return false
	var launcher: Dictionary = rt.launcher
	var ammo = launcher.get("ammo", [])
	if not (ammo is Array):
		return false
	for e in ammo:
		if not (e is Dictionary):
			continue
		var units = (e as Dictionary).get("units", [])
		if units is Array and units.size() > 0:
			return true
	return false

static func _state(launcher: Dictionary) -> Dictionary:
	if not launcher.has("__scrap_state"):
		launcher["__scrap_state"] = {"idx": 0}
	return launcher["__scrap_state"]

static func _next_due(rt: CombatantRuntime, now: int) -> int:
	var launcher: Dictionary = rt.launcher
	var st := _state(launcher)
	if not st.has("next_at"):
		st["next_at"] = now + INTERVAL
	return maxi(int(st["next_at"]), now)

static func _first_live_entry(rt: CombatantRuntime) -> int:
	var launcher: Dictionary = rt.launcher
	var ammo: Array = launcher.get("ammo", [])
	var st := _state(launcher)
	var idx := int(st.get("idx", 0))
	while idx < ammo.size():
		var entry = ammo[idx]
		if not (entry is Dictionary):
			idx += 1
			continue
		var units = (entry as Dictionary).get("units", [])
		if units is Array and units.size() > 0:
			st["idx"] = idx
			return idx
		idx += 1
	st["idx"] = ammo.size()
	return -1

static func _peek_next(rt: CombatantRuntime) -> Dictionary:
	var idx := _first_live_entry(rt)
	if idx < 0:
		return {}
	var launcher: Dictionary = rt.launcher
	var ammo: Array = launcher.get("ammo", [])
	return {"entry": ammo[idx], "idx": idx}

static func _take_one(rt: CombatantRuntime) -> Dictionary:
	var idx := _first_live_entry(rt)
	if idx < 0:
		return {}
	var launcher: Dictionary = rt.launcher
	var ammo: Array = launcher.get("ammo", [])
	var entry := ammo[idx] as Dictionary
	var units: Array = entry.get("units", [])
	var unit_uid := int(units.pop_front())
	rt.fired.append(unit_uid)
	return {"entry": entry, "uid": unit_uid}
