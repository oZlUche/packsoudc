## MOD-337 旋转异形包时内容物的局部坐标还原。只读原 GridInventory.to_local / to_global / detach_bag / bag_fit_report / attach_bag_shedding
## 与 ItemShape.cells_rotated / transform_point / untransform_point；不重做换包、移交或准入策略。
##
## 原规则：包的本地坐标系 = 包定义原始 cells 的坐标（rot 0、不平移）；transform_point 把它转到 rot 朝向下、再按每步规范化平移；
## to_local 把内容物每格（相对包 origin）逆变换回本地、取最小角当本地 origin，本地朝向 = 内容物朝向 − 包朝向；to_global 反过来。
## 这里不走 transform_point 的逐步平移，按一次纯旋转 R^r 再减「原始格整体转 r 步后的最小角」独立算，逐格比。
class_name Mod337Local
extends RefCounted


static func _rot(p: Vector2i, steps: int) -> Vector2i:
	var q := p
	for i in posmod(steps, 4):
		q = Vector2i(-q.y, q.x)
	return q


## 包原始格整体纯转 r 步后的最小角（规范化平移量的总和）
static func _shift(shape: ItemShape, r: int) -> Vector2i:
	var cs: Array[Vector2i] = []
	for c in shape.cells:
		cs.append(_rot(c, r))
	return ItemShape.min_of(cs)


## 本地点 → rot 朝向下相对包 origin 的点
static func fwd(shape: ItemShape, p: Vector2i, r: int) -> Vector2i:
	return _rot(p, r) - _shift(shape, r)


static func back(shape: ItemShape, q: Vector2i, r: int) -> Vector2i:
	return _rot(q + _shift(shape, r), -r)


static func _sorted(cs: Array) -> Array:
	var out := cs.duplicate()
	out.sort()
	return out


static func global_cells(inst: ItemInstance, origin: Vector2i = Vector2i(-9999, -9999), rot: int = -1) -> Array:
	var o := inst.origin if origin == Vector2i(-9999, -9999) else origin
	var out: Array = []
	for c in inst.def.cells_rotated(inst.rotation if rot < 0 else rot):
		out.append(o + c)
	return _sorted(out)


## 一件内容物：原 to_local 与独立逆变换比。{orig, mine_origin, mine_rot, cells, same, shape_ok, inside, raw_hit}
static func look(bag: ItemInstance, inst: ItemInstance) -> Dictionary:
	var orig := GridInventory.to_local(bag, inst)
	var mine: Array[Vector2i] = []
	var via_host: Array = []
	for g in global_cells(inst):
		var rel: Vector2i = (g as Vector2i) - bag.origin
		mine.append(back(bag.def.shape, rel, bag.rotation))
		via_host.append(bag.def.shape.untransform_point(rel, bag.rotation))
	var mo := ItemShape.min_of(mine)
	var mr := posmod(inst.rotation - bag.rotation, 4)
	var from_orig: Array = []
	for c in inst.def.cells_rotated(int(orig["rot"])):
		from_orig.append((orig["origin"] as Vector2i) + c)
	var raw := {}
	for c in bag.def.shape.cells:
		raw[c] = true
	var inside := true
	for c in mine:
		inside = inside and raw.has(c)
	return {"uid": inst.uid, "orig": orig, "mine_origin": mo, "mine_rot": mr, "cells": _sorted(mine),
		"same": orig["origin"] == mo and int(orig["rot"]) == mr, "shape_ok": _sorted(from_orig) == _sorted(mine),
		"point_ok": _sorted(via_host) == _sorted(mine), "inside": inside}


## 本地位置在包摆在 origin、朝向 rot 时：原 to_global 与独立正变换比。{orig, mine_origin, mine_rot, cells, same, shape_ok}
static func project(bag: ItemInstance, local: Dictionary, inst: ItemInstance, origin: Vector2i, rot: int) -> Dictionary:
	var orig := GridInventory.to_global(bag, local, inst, origin, rot)
	var mine: Array[Vector2i] = []
	for c in inst.def.cells_rotated(int(local["rot"])):
		mine.append(origin + fwd(bag.def.shape, (local["origin"] as Vector2i) + c, rot))
	var mo := ItemShape.min_of(mine)
	var mr := posmod(int(local["rot"]) + rot, 4)
	var from_orig: Array = []
	for c in inst.def.cells_rotated(int(orig["rot"])):
		from_orig.append((orig["origin"] as Vector2i) + c)
	return {"orig": orig, "mine_origin": mo, "mine_rot": mr, "cells": _sorted(mine), "same": orig["origin"] == mo and int(orig["rot"]) == mr,
		"shape_ok": _sorted(from_orig) == _sorted(mine)}


## 包转 [param steps] 步、落在 [param origin]（缺省原地）：数学上每件内容物去哪（不看能不能放）
static func plan_turn(board: GridInventory, bag_uid: int, steps: int, origin: Vector2i = Vector2i(-9999, -9999)) -> Dictionary:
	var bag := board.get_item(bag_uid)
	var at := bag.origin if origin == Vector2i(-9999, -9999) else origin
	var rot := posmod(bag.rotation + steps, 4)
	var rows: Array = []
	var ok := true
	for uid in board.contents_of(bag_uid):
		var inst := board.get_item(uid)
		var lk := look(bag, inst)
		var pj := project(bag, lk["orig"], inst, at, rot)
		ok = ok and lk["same"] and lk["shape_ok"] and lk["point_ok"] and lk["inside"] and pj["same"] and pj["shape_ok"]
		rows.append({"uid": uid, "id": String(inst.def.id), "from": {"origin": inst.origin, "rot": inst.rotation, "cells": global_cells(inst)},
			"local": lk["orig"], "to": {"origin": pj["orig"]["origin"], "rot": pj["orig"]["rot"], "cells": pj["cells"]}, "look": lk, "project": pj})
	return {"bag": bag_uid, "at": at, "rot": rot, "rows": rows, "math_ok": ok}


## 试算：在 board 的副本上原 detach_bag → bag_fit_report → attach_bag_shedding，按 UID 读回朝向、左上角、格集合，与 plan_turn 比；原棋盘不动。
## {fit, fallen, rows, match, board_untouched, copy}
static func trial(board: GridInventory, db: ItemDatabase, bag_uid: int, steps: int, origin: Vector2i = Vector2i(-9999, -9999)) -> Dictionary:
	var before := board.to_dict()
	var pl := plan_turn(board, bag_uid, steps, origin)
	var copy := GridInventory.from_dict(before, db)
	var payload := copy.detach_bag(bag_uid)
	var fit := copy.bag_fit_report(payload, pl["at"], pl["rot"])
	var res := {"ok": false, "fallen": []}
	if fit["ok"]:
		res = copy.attach_bag_shedding(payload, pl["at"], pl["rot"])
	var match_ := bool(res["ok"])
	var rows: Array = []
	for r in pl["rows"]:
		var got := copy.get_item(int(r["uid"]))
		var row := {"uid": r["uid"], "want": r["to"], "got": {} if got == null else {"origin": got.origin, "rot": got.rotation, "cells": global_cells(got)}}
		row["same"] = got != null and got.origin == r["to"]["origin"] and got.rotation == int(r["to"]["rot"]) and global_cells(got) == r["to"]["cells"]
		match_ = match_ and row["same"]
		rows.append(row)
	var fallen: Array = []
	for f in res["fallen"]:
		fallen.append((f as ItemInstance).uid)
	return {"fit": fit["ok"], "attached": res["ok"], "fallen": fallen, "rows": rows, "match": match_, "math_ok": pl["math_ok"],
		"board_untouched": board.to_dict() == before, "copy": copy}


## 四次转一圈：每次在副本上转一步，看第四次回到原来（朝向、左上角、格集合按 UID）
static func spin_round(board: GridInventory, db: ItemDatabase, bag_uid: int) -> Dictionary:
	var start := {}
	for uid in board.contents_of(bag_uid) + [bag_uid]:
		var it := board.get_item(uid)
		start[uid] = [it.origin, it.rotation, global_cells(it)]
	var cur := board
	var steps: Array = []
	for i in 4:
		var tri := trial(cur, db, bag_uid, 1)
		steps.append({"fit": tri["fit"], "match": tri["match"], "math_ok": tri["math_ok"]})
		if not tri["attached"]:
			return {"steps": steps, "back": false, "stuck_at": i + 1}
		cur = tri["copy"]
	var back_ := true
	for uid in start:
		var it := cur.get_item(uid)
		back_ = back_ and it != null and [it.origin, it.rotation, global_cells(it)] == start[uid]
	return {"steps": steps, "back": back_, "stuck_at": 0}


## 存读：to_dict → from_dict 后按 UID 朝向、左上角、格集合不变
static func reload_same(board: GridInventory, db: ItemDatabase) -> bool:
	var again := GridInventory.from_dict(JSON.parse_string(JSON.stringify(board.to_dict())), db)
	for inst in board.items():
		var it := again.get_item((inst as ItemInstance).uid)
		if it == null or it.origin != inst.origin or it.rotation != inst.rotation or global_cells(it) != global_cells(inst):
			return false
	return true
