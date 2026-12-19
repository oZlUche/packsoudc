## MOD-406：战斗账（battle_summary）里「出手过的道具」与战斗类型，从逐件出手记录独立重建；
## 再独立算 DistinctItemsFiredDeed（按定义 id 去重、标签筛、每场上限）与 BattleDeed（输赢、按类型）的得分，与原 gain 对照。
## 只读事件，不改成长进账。
class_name Mod406Deeds
extends RefCounted


## 一场的出手：{per_uid: {uid → 次数}, rows: [{uid, id, tags, cells, count, on_board}], total, enemy_fires, ids}
static func fired(result: BattleResult, board: GridInventory) -> Dictionary:
	var per := {}
	var order: Array = []
	var total := 0
	var enemy := 0
	if result != null:
		for ev in result.log:
			var e := ev as BattleEvent
			if e == null or e.name != BattleEvent.ITEM_FIRED:
				continue
			if e.side != 0:
				enemy += 1
				continue
			var uid := int(e.payload.get("uid", 0))
			if not per.has(uid):
				order.append(uid)
			per[uid] = int(per.get(uid, 0)) + 1
			total += 1
	var rows: Array = []
	var ids := {}
	for uid in order:
		var inst: ItemInstance = board.get_item(int(uid)) if board != null else null
		var def: ItemDef = inst.def if inst != null else null
		var tags: Array = []
		if def != null:
			for t in def.tags:
				tags.append(String(t))
		var id := String(def.id) if def != null else ""
		rows.append({"uid": uid, "id": id, "tags": tags, "cells": def.cell_count() if def != null else 0, "count": int(per[uid]), "on_board": inst != null})
		if id != "":
			ids[id] = int(ids.get(id, 0)) + 1
	return {"per_uid": per, "rows": rows, "total": total, "enemy_fires": enemy, "ids": ids}


## 战斗类型：猎手战记 hunter，其余按脚下点的有效类型（与原接线同一规则，独立写）
static func node_type(last_battle_type: String, node: MapNode) -> String:
	if last_battle_type == String(HunterSystem.TYPE):
		return "hunter"
	return String(NodeEvents.effective_type(node)) if node != null else ""


## 不同种类出手：独立算 {kinds, counted, skipped: [{id, why}], raw, got}
static func distinct(tag: StringName, amount: int, cap: int, rows: Array) -> Dictionary:
	var kinds := {}
	var skipped: Array = []
	for r in rows:
		var id := String(r.get("id", ""))
		if int(r.get("count", 0)) <= 0:
			skipped.append({"id": id, "why": "zero"})
			continue
		if id == "":
			skipped.append({"id": id, "why": "no_id"})
			continue
		if tag != &"" and not (r.get("tags", []) as Array).has(String(tag)):
			skipped.append({"id": id, "why": "tag"})
			continue
		kinds[id] = true
	var raw := amount * kinds.size()
	return {"kinds": kinds.keys(), "raw": raw, "got": mini(raw, cap) if cap > 0 else raw, "capped": cap > 0 and raw > cap, "skipped": skipped}


## 战斗本身：独立算
static func battle(won_only: bool, by_type: Dictionary, amount: int, won: bool, type: String) -> Dictionary:
	if won_only and not won:
		return {"got": 0, "why": "lost"}
	if by_type.is_empty():
		return {"got": amount, "why": "flat"}
	if not by_type.has(type):
		return {"got": 0, "why": "type_missing"}
	return {"got": int(by_type[type]), "why": "by_type"}


## 一场完整对照
static func compare(result: BattleResult, board: GridInventory, won: bool, type: String, deeds: Array) -> Dictionary:
	var mine := fired(result, board)
	var host := RunState.battle_summary(result, won, board, StringName(type))
	var host_rows: Array = host["fired_items"]
	var my_rows: Array = (mine["rows"] as Array).map(func(r): return {"id": r["id"], "tags": r["tags"], "cells": r["cells"], "count": r["count"]})
	var a := host_rows.map(func(r): return JSON.stringify(r))
	var b := my_rows.map(func(r): return JSON.stringify(r))
	a.sort()
	b.sort()
	var gains: Array = []
	for d in deeds:
		var want := 0
		if d is DistinctItemsFiredDeed:
			want = int(distinct((d as DistinctItemsFiredDeed).tag, d.amount, (d as DistinctItemsFiredDeed).cap, host_rows)["got"])
		elif d is BattleDeed:
			want = int(battle((d as BattleDeed).won_only, (d as BattleDeed).by_type, d.amount, won, type)["got"])
		var got: int = (d as FaithDeed).gain(&"battle", host)
		gains.append({"deed": (d as Resource).get_script().get_global_name(), "mine": want, "host": got, "same": want == got})
	return {"mine": mine, "host": host, "rows_same": a == b and int(host["fired_total"]) == int(mine["total"]) and String(host["node_type"]) == type,
		"gains": gains, "same": a == b and gains.all(func(g): return bool(g["same"]))}


static func look(result: BattleResult, board: GridInventory, won: bool, type: String, deeds: Array, cfg: Variant = {}) -> Dictionary:
	var why := Mod406Config.from(cfg).why()
	if why != "":
		return {"why": why, "summary": RunState.battle_summary(result, won, board, StringName(type))}
	var r := compare(result, board, won, type, deeds)
	r["why"] = ""
	return r
