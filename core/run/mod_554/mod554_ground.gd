## MOD-554：当前点地面清单与物品去向。独立算件数（实例数）、个数（摞里一共几个）与两种标价：
## 按件（每件按定义价算一次，不乘摞）与按个（定义价 × 摞数）；定义价 = 写了价就用写的，否则按稀有度每格基价 × 格数。
## 去向逐个 uid 查：脚下地面 / 留在某个点 / 背包 / 不见了。只读。
class_name Mod554Ground
extends RefCounted


static func unit(def: ItemDef) -> int:
	if def == null:
		return 0
	if def.value > 0:
		return def.value
	var tier := clampi(def.rarity, 0, ItemValue.BASE_PER_CELL.size() - 1)
	return int(ItemValue.BASE_PER_CELL[tier]) * def.cell_count()


static func ground(run: RunState, raw: Variant = {}) -> Dictionary:
	var cfg := Mod554Keys.resolve(raw)
	if not cfg.on:
		return {"own": "off", "why": cfg.why}
	var rows: Array = []
	var pieces := 0
	var by_item := 0
	var by_piece := 0
	if run != null and run.storage != null:
		for inst in run.storage.items():
			var i := inst as ItemInstance
			var u := unit(i.def)
			rows.append({"uid": i.uid, "id": String(i.def.id), "stack": i.stack_count(), "unit": u})
			pieces += i.stack_count()
			by_item += u
			by_piece += u * i.stack_count()
	return {"own": "on", "at": run.travel.current_id, "rows": rows, "items": rows.size(), "pieces": pieces, "value_items": by_item, "value_pieces": by_piece}


static func where(run: RunState, uids: Array) -> Dictionary:
	var out := {}
	var kept: Dictionary = {}
	var mod := NodeStorageModule.of(run)
	if mod == null:
		mod = run.ground_kept
	if mod != null:
		kept = mod.nodes
	for uid in uids:
		var u := int(uid)
		var place := "gone"
		if run.storage != null and run.storage.has_item(u):
			place = "here@%d" % run.travel.current_id
		elif run.board != null and run.board.get_item(u) != null:
			place = "bag"
		else:
			for node in kept:
				for inst in kept[node]:
					if (inst as ItemInstance).uid == u:
						place = "kept@%d" % int(node)
		out[u] = place
	return out


## 从一行文字里取出整数（弹窗那一行「N 件，约 V」）
static func ints_in(text: String) -> Array:
	var out: Array = []
	var cur := ""
	for ch in text + " ":
		if ch >= "0" and ch <= "9":
			cur += ch
		elif cur != "":
			out.append(int(cur))
			cur = ""
	return out
