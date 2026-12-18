## MOD-206：撤离带回的实物回到棋盘时的去向核对。与 [method MetaState.absorb] 撤离分支同一顺序：
## 券进券夹 → 收下的重新编号（[method MetaState._adopt]）→ 包先铺 → 放回原位 / 改位 → 包架 → 仓库救援（加页）→ 旧板并进新板。
## plan 在局外与物品的副本上走一遍，逐件给去向（原 uid → 新 uid）；有放不下的（lost / old_lost）就是去向不全，不许提交。
## commit 在真局外上照同一顺序走，逐件核对与预览一致；凭据变了 changed，结算过 duplicate，不重编已接收件。
## 只到带回棋盘生成为止；图鉴、资金、补偿、保险箱不归这里。
class_name Mod206Board
extends RefCounted


static func _size(result: RunResult) -> Vector2i:
	return result.board_size if result.board_size.x > 0 and result.board_size.y > 0 else RunState.BOARD_SIZE


## 凭据：局外 uid 游标、券夹、仓库、包架、旧板，加上这次带回的件
static func stamp(meta: MetaState, result: RunResult) -> String:
	var carried: Array = []
	for inst in result.carried:
		carried.append((inst as ItemInstance).to_dict())
	var parts := [meta._next_uid, meta.tickets, meta.warehouse.to_dict() if meta.warehouse != null else {},
		meta.rack.to_save() if meta.rack != null else {}, meta.board.to_dict() if meta.board != null else {}, carried, result.run_id]
	return JSON.stringify(parts).md5_text()


## 照原版顺序走一遍（会改 [param meta] 与 [param carried] 里的件）；返回逐件去向
static func _run(meta: MetaState, carried: Array, size: Vector2i) -> Dictionary:
	var rows: Array = []
	var kept: Array[ItemInstance] = []
	var by_inst := {}
	for inst in carried:
		var i := inst as ItemInstance
		var row := {"uid": i.uid, "def": String(i.def.id), "new_uid": -1, "dest": "", "from": [i.origin.x, i.origin.y], "rot": i.rotation}
		rows.append(row)
		if meta.pocket(i):
			row["dest"] = "ticket"
			continue
		if meta._adopt(i):
			row["new_uid"] = i.uid
			kept.append(i)
			by_inst[i] = row
		else:
			row["dest"] = "not_kept"
	var with_bags := kept.any(func(k: ItemInstance) -> bool: return BagRack.holds(k.def))
	kept.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.def.is_bag and not b.def.is_bag)
	var back := GridInventory.new(size, MetaState.BOARD_ID, with_bags)
	back.begin_batch()
	for inst in kept:
		var row: Dictionary = by_inst[inst]
		var pages := meta.warehouse.page_count()
		if back.place(inst, inst.origin, inst.rotation):
			row["dest"] = "origin"
		elif back.try_add(inst, true):
			row["dest"] = "moved"
		elif BagRack.holds(inst.def) and meta.rack.insert(inst):
			row["dest"] = "rack"
		elif MetaState.keeps(inst.def) and meta.warehouse.rescue(inst) >= 0:
			row["dest"] = "warehouse"
			row["pages_added"] = meta.warehouse.page_count() - pages
		else:
			row["dest"] = "lost"
		row["to"] = [inst.origin.x, inst.origin.y]
		row["to_rot"] = inst.rotation
	back.end_batch()
	var old: Array = []
	if meta.board != null and meta.board.item_count() > 0:
		var before: Array = meta.board.items().map(func(o: ItemInstance) -> Array: return [o.uid, String(o.def.id)])
		InventoryService.transfer_all(meta.board, back)
		for pair in before:
			var still := meta.board.has_item(int(pair[0]))
			old.append({"uid": int(pair[0]), "def": pair[1], "dest": "old_lost" if still else "old_merged"})
	meta.board = back if back.item_count() > 0 else null
	var lost := rows.filter(func(r: Dictionary) -> bool: return r["dest"] == "lost").size() \
		+ old.filter(func(r: Dictionary) -> bool: return r["dest"] == "old_lost").size()
	return {"rows": rows, "old": old, "complete": lost == 0, "lost": lost, "next_uid": meta._next_uid}


## 预览：在副本上走一遍，局外与带回的件都不动
static func plan(meta: MetaState, result: RunResult, items: ItemDatabase, cfg: Variant = {}) -> Dictionary:
	var key := Mod206Keys.resolve(cfg)
	var out := {"stamp": stamp(meta, result), "duplicate": result.run_id != "" and meta.settled_runs.has(result.run_id),
		"assist": bool(key["on"]), "assist_why": String(key["why"]), "notice": []}
	var copy := MetaState.from_dict(JSON.parse_string(JSON.stringify(meta.to_dict())), items, meta.rules)
	var carried: Array = []
	for inst in result.carried:
		carried.append(ItemInstance.from_dict((inst as ItemInstance).to_dict(), items))
	out.merge(_run(copy, carried, _size(result)))
	if bool(key["on"]):
		for r in out["rows"] + out["old"]:
			if r["dest"] in ["moved", "rack", "warehouse", "lost", "old_lost"]:
				out["notice"].append({"def": r["def"], "dest": r["dest"]})
	return out


## 提交：凭据不同 changed；结算过 duplicate；去向不全 incomplete（什么都不动）；走完逐件核对与预览一致
static func commit(meta: MetaState, result: RunResult, p: Dictionary) -> Dictionary:
	var out := {"ok": false, "why": "", "rows": []}
	if String(p.get("stamp", "")) != stamp(meta, result):
		out["why"] = "changed"
		return out
	if bool(p.get("duplicate", false)):
		out["why"] = "duplicate"
		return out
	if not bool(p.get("complete", false)):
		out["why"] = "incomplete"
		return out
	var done := _run(meta, result.carried, _size(result))
	out["rows"] = done["rows"]
	out["ok"] = JSON.stringify([done["rows"], done["old"]]) == JSON.stringify([p["rows"], p["old"]])
	if not bool(out["ok"]):
		out["why"] = "diverged"
	return out
