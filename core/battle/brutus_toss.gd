extends RefCounted

const INTERVAL := 4 * StatMath.ONE
const MAX_CHAIN_LEVEL := 5

static func compile(run: RunState, layers: int) -> Dictionary:
	var out := {"layers": clampi(layers, 0, MAX_CHAIN_LEVEL), "items": []}
	if run == null:
		return out
	var board = run.board
	if board == null:
		return out
	var candidates: Array = []
	var index := 0
	for inst: ItemInstance in board.items():
		if not preload("res://core/run/brutus_road.gd")._is_cargo(run, inst):
			index += 1
			continue
		var weight := int(ItemWeight.of(inst.def))
		candidates.append({
			"uid": inst.uid,
			"weight": weight,
			"index": index,
			"x": inst.origin.x,
			"y": inst.origin.y,
		})
		index += 1
	candidates.sort_custom(func(a, b):
		if int(a["weight"]) != int(b["weight"]):
			return int(a["weight"]) > int(b["weight"])
		if int(a["y"]) != int(b["y"]):
			return int(a["y"]) < int(b["y"])
		if int(a["x"]) != int(b["x"]):
			return int(a["x"]) < int(b["x"])
		return int(a["index"]) < int(b["index"])
	)
	var items: Array = []
	for c in candidates:
		items.append({"uid": int(c["uid"]), "weight": int(c["weight"])})
	out["items"] = items
	return out

static func next_due(ctx: BattleContext) -> int:
	if ctx == null:
		return -1
	var best := -1
	for rt in ctx.sides:
		var owner := rt as CombatantRuntime
		if owner == null or not owner.is_alive() or not _has_remaining(owner):
			continue
		var due := _due(owner, ctx.now)
		if due >= 0 and (best < 0 or due < best):
			best = due
	return best

static func resolve_due(ctx: BattleContext, hit: Callable) -> void:
	if ctx == null or not hit.is_valid():
		return
	for rt in ctx.sides:
		var owner := rt as CombatantRuntime
		if owner == null or not owner.is_alive() or not _has_remaining(owner):
			continue
		if _due(owner, ctx.now) > ctx.now:
			continue
		var target := ctx.opponent_of(owner)
		if target == null or not target.is_alive():
			continue
		var layers := clampi(int(owner.toss.get("layers", 0)), 0, MAX_CHAIN_LEVEL)
		var total := 1
		var st_now := _state(owner)
		var left := _items(owner).size() - int(st_now.get("idx", 0))
		if layers > 0 and left > 1:
			var chance := layers * 20
			var rolled := ctx.roll("brutus_toss_chain", 1, 100)
			if rolled <= chance:
				total = 2
		for i in range(total):
			if not owner.is_alive() or not target.is_alive():
				break
			var weight := _take_next(owner)
			if weight < 0:
				break
			var damage := StatMath.mul(weight * StatMath.ONE, StatMath.from_percent(200))
			hit.call(target, owner.side, damage)
		var st := _state(owner)
		st["next_at"] = ctx.now + INTERVAL

static func _state(rt: CombatantRuntime) -> Dictionary:
	var toss: Dictionary = rt.toss
	if not toss.has("__state"):
		toss["__state"] = {"idx": 0}
	var st: Variant = toss["__state"]
	if not (st is Dictionary):
		st = {"idx": 0}
		toss["__state"] = st
	return st

static func _items(rt: CombatantRuntime) -> Array:
	if rt == null or not (rt.toss is Dictionary):
		return []
	var raw: Variant = rt.toss.get("items", [])
	if raw is Array:
		return raw
	return []

static func _has_remaining(rt: CombatantRuntime) -> bool:
	if rt == null or not (rt.toss is Dictionary):
		return false
	var items := _items(rt)
	if items.is_empty():
		return false
	var st := _state(rt)
	var idx := int(st.get("idx", 0))
	return idx >= 0 and idx < items.size()

static func _due(rt: CombatantRuntime, now: int) -> int:
	var st := _state(rt)
	if not st.has("next_at"):
		st["next_at"] = now + INTERVAL
	return maxi(int(st["next_at"]), now)

static func _take_next(rt: CombatantRuntime) -> int:
	var items := _items(rt)
	var st := _state(rt)
	var idx := int(st.get("idx", 0))
	if idx < 0 or idx >= items.size():
		return -1
	st["idx"] = idx + 1
	var entry: Variant = items[idx]
	if entry is Dictionary:
		return int((entry as Dictionary).get("weight", 0))
	return 0
