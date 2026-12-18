## MOD-87：L2-10 负重演练的背包实例（样例背包）。原演练只记货键；本层为它携带的每件货建一个真实 [ItemInstance]
## （临时 uid，不动全局 uid 计数），放进一块 [GridInventory]，于是能按实例 uid 与占格认件。取放经本层同步原演练：
## 卸下同步 drop（该货键最后一件才 drop），捡起同步 pick 并建新实例（新 uid）。同名件可另行构造（样例对照用）。
## [method query]：趟、章、版本、货键 → 实例 uid 与占格。
class_name Mod87Bag
extends RefCounted

const M := preload("res://core/run/faith/p07_brutus_load_maps.gd")
const F := preload("res://core/run/faith/p07_brutus_load_fight.gd")

const UID_BASE := 1_960_000_000
const SIZE := Vector2i(12, 12)

var grid: GridInventory = null
## [{uid, key}]（存档也照这份；同一 uid 出现两次 = 坏档，留作证据）
var rows: Array = []
var rev := 0
var next_uid := UID_BASE


static func open(p: P07BrutusLoadPractice) -> Mod87Bag:
	var b := Mod87Bag.new()
	b.grid = GridInventory.new(SIZE, 1, false)
	for k in p.carried():
		b._add(String(k))
	return b


func _make(key: String) -> ItemInstance:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = next_uid
	var inst := ItemInstance.create(F.items().get_def(StringName(String(M.good(key)["id"]))))
	next_uid = ItemInstance._next_uid
	ItemInstance._next_uid = saved
	return inst


func _add(key: String) -> int:
	var inst := _make(key)
	if not F._put(grid, inst):
		return -1
	rows.append({"uid": inst.uid, "key": key})
	rev += 1
	return inst.uid


## 这一 uid 在背包里出现几次（坏档才会 > 1）
func count_of(uid: int) -> int:
	return rows.filter(func(r: Dictionary) -> bool: return int(r["uid"]) == uid).size()


func key_of(uid: int) -> String:
	for r in rows:
		if int(r["uid"]) == uid:
			return String(r["key"])
	return ""


func cells_of(uid: int) -> Array:
	var inst := grid.get_item(uid)
	if inst == null:
		return []
	return inst.absolute_cells(inst.cells()).map(func(c: Vector2i) -> Array: return [c.x, c.y])


## 查询：{trip, chapter, rev, key, rows [{uid, cells}]}
func query(p: P07BrutusLoadPractice, key: String) -> Dictionary:
	var out: Array = []
	for r in rows:
		if String(r["key"]) == key:
			out.append({"uid": int(r["uid"]), "cells": cells_of(int(r["uid"]))})
	return {"trip": Mod78Unload.trip_of(p), "chapter": p.chapter(), "rev": rev, "key": key, "rows": out}


## 同件换位：{ok}
func move(uid: int, at: Vector2i, rot: int = 0) -> bool:
	var inst := grid.get_item(uid)
	if inst == null:
		return false
	var home := inst.origin
	var turn := inst.rotation
	grid.remove(uid)
	if grid.can_place_item(inst, at, rot) and grid.place(inst, at, rot):
		rev += 1
		return true
	grid.place(inst, home, turn)
	return false


## 卸下（同步原演练：该货键最后一件才 drop）
func drop(p: P07BrutusLoadPractice, uid: int) -> String:
	var key := key_of(uid)
	if key == "":
		return P07BrutusLoadPractice.X_NOT_CARRIED
	var left := rows.filter(func(r: Dictionary) -> bool: return String(r["key"]) == key).size()
	if left == 1:
		var why := p.drop(key)
		if why != P07BrutusLoadPractice.X_OK:
			return why
	grid.remove(uid)
	rows = rows.filter(func(r: Dictionary) -> bool: return int(r["uid"]) != uid)
	rev += 1
	return P07BrutusLoadPractice.X_OK


## 捡起（同步原演练 pick；新实例、新 uid）：{why, uid}
func pick(p: P07BrutusLoadPractice, key: String) -> Dictionary:
	var why := p.pick(key)
	if why != P07BrutusLoadPractice.X_OK:
		return {"why": why, "uid": -1}
	return {"why": why, "uid": _add(key)}


## 构造：再放一件同名件（原演练的携带不变；样例对照用）
func add_same(key: String) -> int:
	return _add(key)


## 构造：把 [param uid] 换成同名新件（同位置；样例对照用）
func replace_same(uid: int) -> int:
	var key := key_of(uid)
	var old := grid.get_item(uid)
	if old == null:
		return -1
	var at := old.origin
	var rot := old.rotation
	grid.remove(uid)
	rows = rows.filter(func(r: Dictionary) -> bool: return int(r["uid"]) != uid)
	var inst := _make(key)
	grid.place(inst, at, rot)
	rows.append({"uid": inst.uid, "key": key})
	rev += 1
	return inst.uid


## 实际占的格数（坏档里重复的 uid 只算一次：它只占一份格）
func used_cells() -> int:
	var n := 0
	var seen := {}
	for r in rows:
		if seen.has(int(r["uid"])):
			continue
		seen[int(r["uid"])] = true
		n += cells_of(int(r["uid"])).size()
	return n


func to_dict() -> Dictionary:
	var out: Array = []
	for r in rows:
		var inst := grid.get_item(int(r["uid"]))
		out.append({"uid": int(r["uid"]), "key": String(r["key"]), "at": [inst.origin.x, inst.origin.y] if inst != null else [-1, -1],
			"rot": inst.rotation if inst != null else 0})
	return {"v": 1, "rev": rev, "next": next_uid, "rows": out}


static func from_dict(d: Dictionary) -> Mod87Bag:
	var b := Mod87Bag.new()
	b.grid = GridInventory.new(SIZE, 1, false)
	b.rev = int(d.get("rev", 0))
	b.next_uid = int(d.get("next", UID_BASE))
	for r in d.get("rows", []):
		var uid := int(r["uid"])
		var key := String(r["key"])
		b.rows.append({"uid": uid, "key": key})
		if b.grid.get_item(uid) != null:
			continue     # 同一 uid 第二次出现：只留记录作证据，不再占格
		var inst := ItemInstance.new()
		inst.uid = uid
		inst.def = F.items().get_def(StringName(String(M.good(key)["id"])))
		var at: Array = r.get("at", [0, 0])
		b.grid.place(inst, Vector2i(int(at[0]), int(at[1])), int(r.get("rot", 0)))
	return b
