extends RefCounted

## 173 §3.2 的只读对照。用固定的有序样本逐件登记预期，不调用宿主或遍历宿主的根表。
const ROOTS_META := ["warehouse", "board"]
const ROOTS_RUN := ["board", "storage", "modules.node_storage", "modules.safe", "pending_loot", "events.search_haul"]
const IDS := ["gambeson", "sniper", "unknown_523", "", "blood_flesh", "strength_sigil", "shortsword"]


static func item(uid: int, id: String) -> Dictionary:
	return {"uid": uid, "def": id, "origin": [1, 2], "rot": 0, "seq": uid, "state": {}}


static func sample(in_run: bool, enabled := true, details := true) -> Dictionary:
	var rng := RunRNG.new(523)
	rng.next(&"loot")
	rng.next(&"hunter")
	rng.next(&"loot")
	var save := {"funds": 31, "wallet": {"balance": 19}, "rng": rng.to_dict(),
		"enemy": {"board": [item(7001, "sniper")]},
		"map": {"nodes": [{"content": {"board": [item(7002, "gambeson")]}}]}}
	if in_run:
		save.warehouse = [item(7003, "sniper")]
	else:
		save.storage = [item(7004, "sniper")]
	var roots: Array = ROOTS_RUN if in_run else ROOTS_META
	var rows := []
	var refunded := []
	var replaced := []
	var dropped := []
	var total := 0
	for i in roots.size():
		var source: String = roots[i]
		var holder := save
		var keys := source.split(".")
		if keys.size() == 2:
			if not holder.has(keys[0]):
				holder[keys[0]] = {}
			holder = holder[keys[0]]
		var box := {"items": [], "spots": []}
		holder[keys[-1]] = {"7": box} if source == "modules.node_storage" else box
		if source == "modules.safe":
			holder.safe = {"inventory": box}
		var path := source + (".7" if source == "modules.node_storage" else ".inventory" if source == "modules.safe" else "")
		var base := 100 * (i + 1)
		for j in IDS.size():
			var id: String = IDS[j]
			var obj := item(base + j, id)
			obj.state.fake = item(9000 + base + j, "sniper")
			box.items.append(obj)
			box.spots.append([i, j])
			var price := 12 if j == 0 else 300 if j == 1 else 0
			var after := id
			if enabled:
				match j:
					0, 1, 2:
						after = ""
						refunded.append({"id": id, "value": price, "from": source})
					4:
						after = "eel_cut"
						replaced.append({"id": id, "to": after, "from": source})
					5:
						after = ""
						dropped.append({"id": id, "from": source})
				total += price
			if details:
				rows.append([path + ".items[%d]" % j, obj.uid, id, after, price if enabled else 0])
		# 非物品字典不截断子树。缺 origin 的外壳仍然可以包含一件独立物品。
		box.extra = [[{"uid": base + 7, "def": "sniper", "child": [item(base + 8, "smg")]},
			{"origin": [0, 0], "def": "sniper"}]]
		if enabled:
			refunded.append({"id": "smg", "value": 24, "from": source})
			total += 24
		if details:
			rows.append([path + ".extra[0][0].child[0]", base + 8, "smg", "" if enabled else "smg", 24 if enabled else 0])
	var expected := save.duplicate(true)
	if enabled:
		for root in roots:
			var box: Dictionary = container(expected, root)
			for slot in [0, 1, 2, 5]:
				box.items[slot].def = ""
			box.items[4].def = "eel_cut"
			box.extra[0][0].child[0].def = ""
	return {"input": save, "expected": expected, "trace": rows, "total": total,
		"refunded": refunded, "replaced": replaced, "dropped": dropped}


static func container(save: Dictionary, root: String) -> Dictionary:
	match root:
		"modules.node_storage": return save.modules.node_storage["7"]
		"modules.safe": return save.modules.safe.inventory
		"events.search_haul": return save.events.search_haul
	return save[root]
