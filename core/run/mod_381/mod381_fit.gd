## MOD-381：食材仓和锅扩容（原 Canteen.fit / _regrid）前后按 UID 追踪每件的去向。
## 只在副本上调原入口：副本由 [param make] 现建（正常 = 原存档往返的一份）；有差异就从原快照再建一份重跑，核两次结果一致。原件不动。
class_name Mod381Fit
extends RefCounted

const BOXES := ["store", "pot"]


## 正常副本：原食堂存档 → JSON → Canteen.from_dict
static func copier(c: Canteen, db: ItemDatabase) -> Callable:
	var text := JSON.stringify(c.to_dict())
	return func() -> Canteen: return Canteen.from_dict(JSON.parse_string(text), db)


## 两个盘的逐件快照 + 盘大小 + 置入计数
static func snap(c: Canteen) -> Dictionary:
	var rows := {}
	var meta := {}
	for box in BOXES:
		var g := c.get(box) as GridInventory
		meta[box] = {"size": g.size, "place_seq": g.place_seq, "id": g.id, "count": g.item_count()}
		var cells := {}     # 实际占格（按占用表，不按原点字段）
		for y in g.size.y:
			for x in g.size.x:
				var u := g.cell_uid(Vector2i(x, y))
				if u > 0:
					if not cells.has(u):
						cells[u] = []
					(cells[u] as Array).append(Vector2i(x, y))
		for x in g.items():
			var it := x as ItemInstance
			rows[it.uid] = {"box": box, "id": String(it.def.id), "origin": it.origin, "rot": it.rotation, "cid": it.container_id, "seq": it.placed_seq,
				"cells": cells.get(it.uid, [])}
	return {"rows": rows, "grids": meta}


## 独立推算新尺寸：各轴取大，只有某轴变大才换盘
static func want_size(cur: Vector2i, want: Variant) -> Dictionary:
	var w: Vector2i = want if want is Vector2i else cur
	var grows := w.x > cur.x or w.y > cur.y
	return {"grows": grows, "size": Vector2i(maxi(w.x, cur.x), maxi(w.y, cur.y)) if grows else cur}


## 独立推算原位能留住的：按 placed_seq 先后在新尺寸的空盘上原点原朝向占格；越界 / 重叠 / 不是食材的不在留住之列
static func predict(c: Canteen, want: Dictionary) -> Dictionary:
	var out := {}
	for box in BOXES:
		var g := c.get(box) as GridInventory
		var ws := want_size(g.size, want.get(box))
		var stay := {}
		var order: Array = g.items()
		order.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.placed_seq < b.placed_seq)
		var used := {}
		for x in order:
			var it := x as ItemInstance
			if not bool(ws["grows"]):
				stay[it.uid] = true
				continue
			var ok := Canteen.is_ingredient(it.def)
			var cells: Array[Vector2i] = []
			for cell in it.def.cells_rotated(it.rotation):
				var p: Vector2i = it.origin + cell
				cells.append(p)
				if p.x < 0 or p.y < 0 or p.x >= (ws["size"] as Vector2i).x or p.y >= (ws["size"] as Vector2i).y or used.has(p):
					ok = false
			if ok:
				for p in cells:
					used[p] = true
				stay[it.uid] = true
		out[box] = {"grows": ws["grows"], "size": ws["size"], "stay": stay, "order": order.map(func(i): return (i as ItemInstance).uid)}
	return out


## 前后对照：每件 stay / moved / left，及守恒、置入计数
static func compare(before: Dictionary, after: Dictionary, left: Array, pred: Dictionary) -> Dictionary:
	var rows: Array = []
	var left_ids := {}
	var left_cid := {}
	for x in left:
		left_ids[(x as ItemInstance).uid] = true
		left_cid[(x as ItemInstance).uid] = (x as ItemInstance).container_id
	var ok := true
	var b_rows: Dictionary = before["rows"]
	var a_rows: Dictionary = after["rows"]
	var keys := b_rows.keys()
	keys.sort()
	for uid in keys:
		var b: Dictionary = b_rows[uid]
		var fate := "gone"
		if left_ids.has(uid):
			fate = "left"
		elif a_rows.has(uid):
			var a: Dictionary = a_rows[uid]
			var field_same: bool = a["box"] == b["box"] and a["origin"] == b["origin"] and a["rot"] == b["rot"]
			fate = ("stay" if a["cells"] == b["cells"] else "reseated") if field_same else "moved"     # reseated：原点字段没变、实际占格变了
		var expect := "stay" if bool((pred[b["box"]]["stay"] as Dictionary).get(uid, false)) else "moved_or_left"
		var seq_kept := a_rows.has(uid) and int(a_rows[uid]["seq"]) == int(b["seq"])
		var row_ok := (fate == "stay" or fate == "reseated") == (expect == "stay") and fate != "gone" and (fate == "left" or seq_kept)
		ok = ok and row_ok
		rows.append({"uid": int(uid), "id": b["id"], "box": b["box"], "fate": fate, "expect": expect, "seq_kept": seq_kept,
			"from": b["origin"], "to": a_rows[uid]["origin"] if a_rows.has(uid) else null, "ok": row_ok})
	var extra: Array = []
	for uid in a_rows:
		if not b_rows.has(uid):
			extra.append(int(uid))
	var counters := {}
	for box in BOXES:
		var top := 0
		for uid in a_rows:
			if a_rows[uid]["box"] == box:
				top = maxi(top, int(a_rows[uid]["seq"]))
		counters[box] = {"place_seq": int(after["grids"][box]["place_seq"]), "top_seq": top,
			"behind": int(after["grids"][box]["place_seq"]) < top, "size": after["grids"][box]["size"]}
	var conserved := extra.is_empty() and a_rows.size() + left.size() == b_rows.size()
	return {"ok": ok and conserved, "conserved": conserved, "rows": rows, "extra": extra, "left": left_ids.keys(), "left_cid": left_cid, "counters": counters}


## 照原入口在副本上扩容。[param make] 每次建一份新副本
static func run(make: Callable, want: Dictionary) -> Dictionary:
	var c: Canteen = make.call()
	var before := snap(c)
	var pred := predict(c, want)
	var old := {"store": c.store, "pot": c.pot}
	var left: Array = c.fit(want)
	var after := snap(c)
	var cmp := compare(before, after, left, pred)
	var swapped := {}
	var stale := {}
	for box in BOXES:
		swapped[box] = c.get(box) != old[box]
		stale[box] = (old[box] as GridInventory).item_count() if swapped[box] else 0     # 换下来的旧盘里还留着引用
	var out := {"before": before, "after": after, "pred": pred, "cmp": cmp, "swapped": swapped, "stale_old": stale, "canteen": c, "left_n": left.size()}
	var changed := false
	for r in cmp["rows"]:
		changed = changed or r["fate"] != "stay"
	if changed or not bool(cmp["ok"]):
		var again: Canteen = make.call()     # 从原快照重建再跑一遍
		var left2: Array = again.fit(want)
		out["rerun_same"] = _key(snap(again)) == _key(after) and left2.size() == left.size()
	return out


## 两轮存读：扩容后的食堂 to_dict → from_dict 两次，逐件比位置 / 朝向 / 序号与置入计数
static func roundtrip(c: Canteen, db: ItemDatabase) -> Dictionary:
	var s0 := snap(c)
	var one := Canteen.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())), db)
	var two := Canteen.from_dict(JSON.parse_string(JSON.stringify(one.to_dict())), db)
	var s2 := snap(two)
	var s1 := snap(one)
	return {"ok": _key(s0) == _key(s2), "first": _key(s1) == _key(s0), "grids_before": _grids(s0), "grids_one": _grids(s1), "grids_two": _grids(s2),
		"counter_same": _grids(s0) == _grids(s2), "after": s2}


static func _key(s: Dictionary) -> String:
	var rows: Dictionary = s["rows"]
	var keys := rows.keys()
	keys.sort()
	var parts: Array[String] = []
	for k in keys:
		var r: Dictionary = rows[k]
		parts.append("%d:%s:%s:%d,%d:%d:%d" % [int(k), r["box"], r["id"], (r["origin"] as Vector2i).x, (r["origin"] as Vector2i).y, int(r["rot"]), int(r["seq"])])
	return "|".join(parts)


static func _grids(s: Dictionary) -> String:
	var parts: Array[String] = []
	for box in BOXES:
		var g: Dictionary = s["grids"][box]
		parts.append("%s:%d,%d:%d" % [box, (g["size"] as Vector2i).x, (g["size"] as Vector2i).y, int(g["place_seq"])])
	return "|".join(parts)


## 一次的摘要
static func look(make: Callable, want: Dictionary, cfg: Variant = {}) -> Dictionary:
	var why := Mod381Config.from(cfg).why()
	if why != "":
		var c: Canteen = make.call()
		var left: Array = c.fit(want)     # 关：只照原入口在副本上扩
		return {"why": why, "left_n": left.size(), "store": c.store.size, "pot": c.pot.size}
	var r := run(make, want)
	r["why"] = ""
	return r
