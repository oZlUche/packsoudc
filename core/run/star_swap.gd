extends RefCounted

static func exchange(a: MapNode, b: MapNode, meta: Dictionary, free: bool, remaining: int) -> bool:
	if a == null or b == null:
		return false
	if a.id == b.id:
		return false
	if a.type == b.type:
		return false
	if a.tier != b.tier or a.danger != b.danger:
		return false
	if a.state != MapNode.State.UNVISITED or b.state != MapNode.State.UNVISITED:
		return false
	if a.content.has("recharted") or b.content.has("recharted"):
		return false

	var has_credit: bool = meta.has("star_credit")
	if not free and not has_credit and remaining <= 0:
		return false
	var free_use: bool = free or has_credit

	var ac: Dictionary = a.content.duplicate(true)
	var bc: Dictionary = b.content.duplicate(true)
	var at: StringName = a.type
	var bt: StringName = b.type
	var aseed: int = a.content_seed
	var bseed: int = b.content_seed

	if free:
		meta["route_ready"] = false
	elif has_credit:
		meta.erase("star_credit")
	else:
		meta["stars_used"] = int(meta.get("stars_used", 0)) + 1

	bc["recharted"] = true
	if free_use:
		bc["route_free"] = true
	ac["recharted"] = false

	a.type = bt
	a.content_seed = bseed
	a.content = bc
	b.type = at
	b.content_seed = aseed
	b.content = ac
	return true
