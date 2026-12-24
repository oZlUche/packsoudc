## 编译时只留实物编号与格位关系。战斗和回放都不回读背包。
extends RefCounted


static func prepare(board: GridInventory, inside: Array[int], spec: CombatantSpec) -> void:
	var cards := MechanistBattle.of(spec).cards
	if int(cards.get("train", 0)) == 0:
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
		if int(cards.get("loss", 0)) > 0:
			efficiency = 1.0 - (1.0 - efficiency) * pow(0.8, int(cards.loss))
		graph[it.uid] = {"pos": pos, "edges": [], "relay": efficiency if relay else 0.0}
	for p: Vector2i in occupied:
		var uid: int = occupied[p]
		for delta: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			var other: int = occupied.get(p + delta, uid)
			if other != uid and not inside.has(other) and not graph[uid].edges.has(other):
				graph[uid].edges.append(other)
	cards["network"] = graph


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
	if int(cards.get("parallel", 0)) == 1:
		_send_parallel(cards, graph, sources, gain, fire)
	elif int(cards.get("series", 0)) == 1:
		_send_series(cards, graph, sources, gain, fire)
	else:
		_send_plain(cards, graph, sources, gain, fire)


static func _send_plain(cards: Dictionary, graph: Dictionary, sources: Array[int], gain: float, fire: Callable) -> void:
	var open: Array[Dictionary] = []
	var done := {}
	for uid in sources:
		if graph.has(uid):
			open.append({"id": uid, "power": 1.0, "parts": 0, "left": int(cards.get("cogs", 0)), "pos": graph[uid].pos, "from": -1})
	while not open.is_empty():
		open.sort_custom(_earlier)
		var path: Dictionary = open.pop_front()
		var uid: int = path.id
		if done.has(uid):
			continue
		done[uid] = true
		if cards.has("preview"):
			cards.preview[uid] = {"from": path.from, "power": path.power, "left": path.left}
		var entry: Dictionary = graph[uid]
		if entry.relay > 0 and cards.get("materials", {}).has(uid):
			if not sources.has(uid):
				fire.call(uid, path.power * gain)
			path.power *= entry.relay
			path.parts += 1
		elif not sources.has(uid):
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
				open.append({"id": next, "power": path.power, "parts": path.parts, "left": path.left, "pos": graph[next].pos, "from": uid})


static func _send_series(cards: Dictionary, graph: Dictionary, sources: Array[int], gain: float, fire: Callable) -> void:
	var open: Array[Dictionary] = []
	var done := {}
	var trace: Dictionary = cards.get("preview", {})
	for uid in sources:
		if graph.has(uid):
			open.append({"id": uid, "power": 1.0, "parts": 0, "left": int(cards.get("cogs", 0)), "pos": graph[uid].pos, "from": -1})
	while not open.is_empty():
		open.sort_custom(_earlier)
		var path: Dictionary = open.pop_front()
		var uid: int = path.id
		if done.has(uid):
			continue
		done[uid] = true
		if cards.has("preview"):
			trace[uid] = {"from": path.from, "power": path.power, "left": path.left, "inputs": {path.from: path.power}}

		var entry: Dictionary = graph[uid]
		if entry.relay > 0 and cards.get("materials", {}).has(uid):
			if not sources.has(uid):
				fire.call(uid, path.power * gain * (1.0 + 0.5 * int(path.parts)))
			path.power *= entry.relay
			path.parts += 1
		elif not sources.has(uid):
			if entry.relay > 0:
				path.power *= entry.relay
				path.parts += 1
			else:
				var series_bonus := 1.0 + 0.5 * int(path.parts)
				if not fire.call(uid, path.power * series_bonus * gain) or path.left <= 0:
					continue
				path.left -= 1
				path.power *= 0.8
		for next: int in entry.edges:
			if not done.has(next):
				open.append({"id": next, "power": path.power, "parts": path.parts, "left": path.left, "pos": graph[next].pos, "from": uid})


static func _send_parallel(cards: Dictionary, graph: Dictionary, sources: Array[int], gain: float, fire: Callable) -> void:
	var open: Array[Dictionary] = []
	var done := {}
	var trace: Dictionary = cards.get("preview", {})
	for uid in sources:
		if graph.has(uid):
			open.append({"id": uid, "power": 1.0, "parts": 0, "left": int(cards.get("cogs", 0)), "pos": graph[uid].pos, "from": -1})
	while not open.is_empty():
		open.sort_custom(_earlier)
		var path: Dictionary = open.pop_front()
		var uid: int = path.id
		if done.has(uid):
			continue
		var total: float = path.power
		var seen_from := {path.from: true}
		for queued in open:
			if queued.id == uid:
				var from: int = queued.get("from", -1)
				if not seen_from.has(from):
					seen_from[from] = true
					total += queued.power * 0.6
		done[uid] = true
		if cards.has("preview"):
			trace[uid] = {"from": path.from, "power": path.power, "left": path.left, "inputs": {path.from: path.power}}
			for other in open:
				if other.id == uid and other.from != path.from:
					trace[uid].inputs[other.from] = other.power * 0.6

		var entry: Dictionary = graph[uid]
		if entry.relay > 0 and cards.get("materials", {}).has(uid):
			if not sources.has(uid):
				fire.call(uid, total * gain)
			path.power *= entry.relay
			path.parts += 1
		elif not sources.has(uid):
			if entry.relay > 0:
				path.power *= entry.relay
				path.parts += 1
			else:
				if not fire.call(uid, total * gain) or path.left <= 0:
					continue
				path.left -= 1
				path.power *= 0.8
		for next: int in entry.edges:
			if not done.has(next):
				open.append({"id": next, "power": path.power, "parts": path.parts, "left": path.left, "pos": graph[next].pos, "from": uid})
