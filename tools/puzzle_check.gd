## PUZZLE-01 试阵台小题的验证。改过道具数值以后跑一遍，会说哪几道失效：
##
##   godot --headless --path . -s res://tools/puzzle_check.gd            每道：标准答案打得成、错的那种打不成、少一件就打不成
##   godot --headless --path . -s res://tools/puzzle_check.gd -- find near_1   把这一道的摆法穷举出来，按打得多好排（出题、改题用）
##
## 退出码：有失效的题就是 1。
extends SceneTree

const SHOW := 14
## 摆法多于这么多种就停下来说一声（换小一点的背包）
const LAYOUT_MAX := 3000000

var items := ItemDatabase.new()


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	items.load_dir()
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and args[0] == "find":
		for id in args.slice(1):
			show_find(BenchPuzzles.find(id))
		quit()
		return
	var bad := 0
	for p: Dictionary in BenchPuzzles.all():
		if args.is_empty() or args.has(p["id"]):
			var why := check(p, items)
			bad += int(not why.is_empty())
			print("%s %s%s" % ["✓" if why.is_empty() else "✗", p["id"], "" if why.is_empty() else "：" + "；".join(why)])
	print("共 %d 道失效" % bad)
	quit(1 if bad > 0 else 0)


## 这一道哪里不对（空 = 好的）
static func check(p: Dictionary, db: ItemDatabase, deep: bool = true) -> Array[String]:
	var out: Array[String] = []
	for id: String in (p["items"] as Array) + (p["foe"].get("items", []) as Array).map(func(e: Dictionary) -> String: return e["id"]):
		if db.get_def(StringName(id)) == null:
			return ["没有这件道具：" + id] as Array[String]
	for pair in [["answer", true], ["trap", false]]:
		var rows: Array = p[pair[0]]
		var board := BenchPuzzles.laid(p, rows, db)
		if BenchPuzzles.used(board) != rows.size():
			out.append("%s 摆不下" % pair[0])
			continue
		for s in 3:
			if bool(BenchPuzzles.fight(p, board, db, s)["ok"]) != pair[1]:
				out.append("%s%s（种子 %d）" % ["标准答案打不成" if pair[1] else "该输的摆法打成了", "", s])
				break
	if (p["answer"] as Array).size() != int(p["par"]):
		out.append("标准件数 %d，答案用了 %d 件" % [p["par"], (p["answer"] as Array).size()])
	if deep and out.is_empty():
		for row: Dictionary in outcomes(p, db, int(p["par"]) - 1):
			if row["ok"]:
				out.append("用 %d 件就打得成：%s" % [row["n"], row["rows"]])
				break
	return out


## 每一种摆法（邻接关系一样的只留一个）打出来怎样：[{ok, n, score, rows, kinds}]，好的在前。最多摆 [param most] 件
static func outcomes(p: Dictionary, db: ItemDatabase, most: int = 99) -> Array:
	var pool := BenchPuzzles.samples(p, db)
	var board := BenchPuzzles.board_of(p, db)
	var places: Array = []
	for inst in pool:
		places.append(_places(inst, board, not (p.get("bags", []) as Array).is_empty()))
	var seen := {}
	var chosen: Array = []
	chosen.resize(pool.size())
	_walk(0, 0, 0, places, chosen, seen, most, [0])
	var out: Array = []
	for key: String in seen:
		var rows: Array = []
		for i in pool.size():
			var c: Variant = seen[key][i]
			if c != null:
				rows.append({"i": i, "at": [c["at"].x, c["at"].y], "rot": c["rot"]})
		var laid := BenchPuzzles.laid(p, rows, db)
		var r := BenchPuzzles.fight(p, laid, db)
		out.append({"ok": r["ok"], "n": rows.size(), "score": _score(p, r), "rows": rows})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] > b["score"])
	return out


## 打倒：打掉多少生命和护甲，打倒了再按快慢加；撑住：撑了几秒，撑满再加剩下的生命
static func _score(p: Dictionary, r: Dictionary) -> float:
	var res := r["result"] as BattleResult
	var at := 1 if p["goal"] == BenchPuzzles.BEAT else 0
	var hurt := 0.0
	for e in res.log:
		if e.name == BattleEvent.DAMAGE and e.side == at:
			hurt += StatMath.to_float(absi(e.get_int(&"amount")))
	if at == 1:
		return hurt + (1000.0 * (float(p["seconds"]) - r["seconds"]) if r["ok"] else 0.0)
	return r["seconds"] + (1000.0 - hurt * 0.1 if r["ok"] else 0.0)


static func _places(inst: ItemInstance, board: GridInventory, strict: bool) -> Array:
	var out: Array = []
	var known := {}
	for rot in 4:
		var cells := inst.def.cells_rotated(rot)
		for y in board.size.y:
			for x in board.size.x:
				var at := Vector2i(x, y)
				if not board.can_place_def(inst.def, at, rot):
					continue
				var one := {"at": at, "rot": rot, "cells": _mask(cells, at, board), "gives": _marks(inst.def, inst.def.adjacency.grant_cells if inst.def.adjacency != null else [], at, rot, board),
					"takes": _marks(inst.def, inst.def.adjacency.receive_cells if inst.def.adjacency != null else [], at, rot, board), "spot": ""}
				one["near"] = _around(one["cells"], board)
				if inst.def.id == RuleBreakers.RING:
					one["gives"] = 1 << ((at.y + 1) * board.size.x + at.x + 1)
				if strict:
					one["spot"] = str(one["cells"])
				var key := "%d/%d/%d" % [one["cells"], one["gives"], one["takes"]]
				if not known.has(key):
					known[key] = true
					out.append(one)
	return out


static func _mask(cells: Array[Vector2i], at: Vector2i, board: GridInventory) -> int:
	var m := 0
	for c in cells:
		var q := c + at
		if board.in_bounds(q):
			m |= 1 << (q.y * board.size.x + q.x)
	return m


static func _marks(def: ItemDef, marks: Array, at: Vector2i, rot: int, board: GridInventory) -> int:
	var cells: Array[Vector2i] = []
	for m: Vector2i in marks:
		cells.append(def.shape.transform_point(m, rot))
	return _mask(cells, at, board)


static func _around(cells: int, board: GridInventory) -> int:
	var m := 0
	for y in board.size.y:
		for x in board.size.x:
			if cells & (1 << (y * board.size.x + x)):
				for d in RuleBreakers.DIRS:
					if board.in_bounds(Vector2i(x, y) + d):
						m |= 1 << ((y + d.y) * board.size.x + x + d.x)
	return m & ~cells


static func _walk(i: int, full: int, n: int, places: Array, chosen: Array, seen: Dictionary, most: int, count: Array) -> void:
	if count[0] > LAYOUT_MAX:
		return
	if i == places.size():
		count[0] += 1
		if count[0] > LAYOUT_MAX:
			push_warning("摆法太多，没穷举完")
		if n > 0:
			var bits := 0
			var spots := ""
			for a in chosen.size():
				if chosen[a] == null:
					continue
				bits = bits * 31 + a + 1
				spots += chosen[a]["spot"]
				for b in chosen.size():
					if a != b and chosen[b] != null:
						var link := int((chosen[a]["gives"] & chosen[b]["cells"]) != 0) + 2 * int((chosen[a]["takes"] & chosen[b]["cells"]) != 0) \
							+ 4 * int((chosen[a]["near"] & chosen[b]["cells"]) != 0)
						bits = bits * 31 + link
			var key := "%d:%s" % [bits, spots]
			if not seen.has(key):
				seen[key] = chosen.duplicate()
		return
	chosen[i] = null
	_walk(i + 1, full, n, places, chosen, seen, most, count)
	if n < most:
		for one: Dictionary in places[i]:
			if one["cells"] & full == 0:
				chosen[i] = one
				_walk(i + 1, full | one["cells"], n + 1, places, chosen, seen, most, count)
		chosen[i] = null


func show_find(p: Dictionary) -> void:
	var began := Time.get_ticks_msec()
	var all := outcomes(p, items)
	var good := all.filter(func(r: Dictionary) -> bool: return r["ok"])
	var least := 99
	for r: Dictionary in good:
		least = mini(least, r["n"])
	print("== %s：%d 种摆法，%d 种打得成，最少 %d 件（写着 %s），%d ms" % [p["id"], all.size(), good.size(), least, p.get("par"), Time.get_ticks_msec() - began])
	var last := -1.0
	var shown := 0
	for r: Dictionary in all:
		if shown < SHOW and absf(r["score"] - last) > 0.05:
			last = r["score"]
			shown += 1
			print("%s %.1f  %d 件  %s" % ["✓" if r["ok"] else "·", r["score"], r["n"], picture(p, r["rows"], items)])
	for r: Dictionary in good:
		if r["n"] == least:
			print("最少：%s  %s" % [picture(p, r["rows"], items), JSON.stringify(r["rows"])])
			break
	for r: Dictionary in all:
		if not r["ok"]:
			print("最像的错法：%s  %s" % [picture(p, r["rows"], items), JSON.stringify(r["rows"])])
			break


## 一行画出摆法：每件一个字，空格是点
static func picture(p: Dictionary, rows: Array, db: ItemDatabase) -> String:
	var board := BenchPuzzles.laid(p, rows, db)
	var lines: Array[String] = []
	for y in board.size.y:
		var line := ""
		for x in board.size.x:
			var uid := board.cell_uid(Vector2i(x, y))
			line += "." if uid <= 0 else char(65 + uid - BenchPuzzles.UID)
		lines.append(line)
	var names: Array[String] = []
	for r: Dictionary in rows:
		names.append("%s=%s%d" % [char(65 + int(r["i"])), db.get_def(StringName(p["items"][int(r["i"])])).display_name, int(r["rot"])])
	return "%s  %s" % ["|".join(lines), " ".join(names)]
