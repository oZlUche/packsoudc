## 编译时只留实物编号与格位关系。战斗和回放都不回读背包。
extends RefCounted


static func prepare(board: GridInventory, inside: Array[int], spec: CombatantSpec) -> void:
	if int(spec.gear_cards.get("train", 0)) == 0:
		return
	var occupied := {}
	var graph := {}
	for it: ItemInstance in board.items():
		var pos := it.origin + it.cells()[0]
		for c in it.cells():
			var p: Vector2i = it.origin + c
			occupied[p] = it.uid
			if p.y < pos.y or (p.y == pos.y and p.x < pos.x):
				pos = p
		var relay := it.def.id == &"brass_gear"
		var pct := [50, 60, 70, 80, 90, 96][clampi(it.rarity(), 0, 5)] as int
		var efficiency := mini(99, pct + 4 * (mini(4, it.cells().size()) - 1)) / 100.0
		graph[it.uid] = {"pos": pos, "edges": [], "relay": efficiency if relay else 0.0}
	for p: Vector2i in occupied:
		var uid: int = occupied[p]
		for delta: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			var other: int = occupied.get(p + delta, uid)
			if other != uid and not inside.has(other) and not graph[uid].edges.has(other):
				graph[uid].edges.append(other)
	spec.gear_cards["network"] = graph


static func _earlier(a: Dictionary, b: Dictionary) -> bool:
	if a.power != b.power:
		return a.power > b.power
	if a.parts != b.parts:
		return a.parts < b.parts
	if a.pos.y != b.pos.y:
		return a.pos.y < b.pos.y
	return a.pos.x < b.pos.x


## 转出只会衰减，首次出队即最强有效路径；同一实物失付后也不再尝试。
static func send(cards: Dictionary, sources: Array[int], boost: float, fire: Callable) -> void:
	var graph: Dictionary = cards.get("network", {})
	if graph.is_empty() or sources.is_empty():
		return
	var gain := 1.0 + 0.25 * int(cards.get("amplify", 0)) * (boost - 1.0)
	var open: Array[Dictionary] = []
	var done := {}
	for uid in sources:
		if graph.has(uid):
			open.append({"id": uid, "power": 1.0, "parts": 0, "left": int(cards.get("cogs", 0)), "pos": graph[uid].pos})
	while not open.is_empty():
		open.sort_custom(_earlier)
		var path: Dictionary = open.pop_front()
		var uid: int = path.id
		if done.has(uid):
			continue
		done[uid] = true
		var entry: Dictionary = graph[uid]
		if not sources.has(uid):
			if entry.relay > 0:
				path.power *= entry.relay
				path.parts += 1
			else:
				if not fire.call(uid, path.power * gain) or path.left <= 0:
					continue
				path.left -= 1
				path.power *= 0.8
		for next: int in entry.edges:
			if not done.has(next):
				open.append({"id": next, "power": path.power, "parts": path.parts, "left": path.left, "pos": graph[next].pos})
