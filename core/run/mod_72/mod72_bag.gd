## MOD-72 背包：马库斯这一趟背包的只读描述与回背包时的改动（旋转、挪位、卸下、装回、同名换件、换趟）。
## 件和位置取 L2-09 原演练的布局（[method P07MarcusFormationPractice.board_of]），本层只多记：哪些件卸下了、哪些件被
## 同名新件换过（新件是新实例，UID 不同）、布局修订号 rev（每次改动 +1）与趟号 trip。改动只认原布局里的件名：
## 装回只能装回卸下的那件，不能多装一件。全部是可存成 JSON 的字典。
class_name Mod72Bag
extends RefCounted

const P := preload("res://core/run/faith/p07_marcus_formation_practice.gd")

const CHAR := "marcus"
## 卸下的件在原演练里放到棋盘外（放不上 = 不在背包）
const AWAY := Vector2i(-99, -99)
## 同名新件的 UID：原件 UID + 换过次数 × 此数（与原演练件、敌方件都不重）
const SWAP_STEP := 100_000

const X_OK := ""
const X_UNKNOWN := "unknown"     # 原布局没有这件
const X_BLOCKED := "blocked"     # 放不下（越界或压到别的件）
const X_NOT_ON := "not_on"       # 不在背包里（已卸下）
const X_ALREADY := "already"     # 已在背包里（装回不能多装一件）


static func fresh(layout: String = "line", fight: int = 1, trip: int = 1) -> Dictionary:
	return {"char": CHAR, "trip": trip, "rev": 0, "layout": layout, "fight": fight, "moves": {}, "off": [], "swaps": {}}


## 原布局的件名（排好序）
static func names(bag: Dictionary) -> Array[String]:
	var rows: Dictionary = P.LAYOUTS.get(String(bag.get("layout", "line")), P.LAYOUTS["line"])
	var out: Array[String] = []
	for k in rows:
		out.append(String(k))
	out.sort()
	return out


## 交给原演练的 moves（卸下的件放到棋盘外）
static func practice_moves(bag: Dictionary) -> Dictionary:
	var out := {}
	var mv: Dictionary = bag.get("moves", {})
	for k in mv:
		var row: Array = mv[k]
		out[String(k)] = [Vector2i(int(row[0][0]), int(row[0][1])), int(row[1])]
	for k in bag.get("off", []):
		out[String(k)] = [AWAY, 0]
	return out


## 背包里的件：{件名: {uid, def, at [x, y], rot, swaps}}（只列放上了的）
static func items(bag: Dictionary) -> Dictionary:
	var built := P.board_of(String(bag.get("layout", "line")), int(bag.get("fight", 1)), practice_moves(bag))
	var rows: Dictionary = P.LAYOUTS.get(String(bag.get("layout", "line")), P.LAYOUTS["line"])
	var mv: Dictionary = bag.get("moves", {})
	var out := {}
	for k in built["keys"]:
		var key := String(k)
		var n := int((bag.get("swaps", {}) as Dictionary).get(key, 0))
		var at: Array = [int((rows[key][1] as Vector2i).x), int((rows[key][1] as Vector2i).y)]
		var rot := int(rows[key][2])
		if mv.has(key):
			at = [int(mv[key][0][0]), int(mv[key][0][1])]
			rot = int(mv[key][1])
		out[key] = {"uid": int(built["keys"][k]) + n * SWAP_STEP, "def": String(rows[key][0]), "at": at, "rot": rot, "swaps": n}
	return out


## 件数（不算军功牌）
static func count(bag: Dictionary) -> int:
	return items(bag).size()


## 某 UID 在背包里的件名（"" = 不在）
static func key_of_uid(bag: Dictionary, uid: int) -> String:
	var its := items(bag)
	for k in its:
		if int(its[k]["uid"]) == uid:
			return String(k)
	return ""


static func _bump(bag: Dictionary) -> void:
	bag["rev"] = int(bag.get("rev", 0)) + 1


## 挪位或旋转（放不下 = 不动）
static func move(bag: Dictionary, key: String, at: Vector2i, rot: int) -> String:
	if not names(bag).has(key):
		return X_UNKNOWN
	if (bag.get("off", []) as Array).has(key):
		return X_NOT_ON
	var mv: Dictionary = (bag.get("moves", {}) as Dictionary).duplicate(true)
	mv[key] = [[at.x, at.y], rot]
	var test := bag.duplicate(true)
	test["moves"] = mv
	if not items(test).has(key):
		return X_BLOCKED
	bag["moves"] = mv
	_bump(bag)
	return X_OK


## 原地旋转
static func turn(bag: Dictionary, key: String, rot: int) -> String:
	var its := items(bag)
	if not its.has(key):
		return X_NOT_ON if names(bag).has(key) else X_UNKNOWN
	var at: Array = its[key]["at"]
	return move(bag, key, Vector2i(int(at[0]), int(at[1])), rot)


static func unequip(bag: Dictionary, key: String) -> String:
	if not names(bag).has(key):
		return X_UNKNOWN
	if not items(bag).has(key):
		return X_NOT_ON
	(bag["off"] as Array).append(key)
	_bump(bag)
	return X_OK


## 装回卸下的那件（同一实例、原位置）；不在卸下表里的不能装（不凭空多一件）
static func equip(bag: Dictionary, key: String) -> String:
	if not names(bag).has(key):
		return X_UNKNOWN
	var off: Array = bag.get("off", [])
	if not off.has(key):
		return X_ALREADY
	var test := bag.duplicate(true)
	(test["off"] as Array).erase(key)
	if not items(test).has(key):
		return X_BLOCKED
	off.erase(key)
	_bump(bag)
	return X_OK


## 同名换件：原位换上一件同名新件（新实例，UID 不同）
static func swap(bag: Dictionary, key: String) -> String:
	if not names(bag).has(key):
		return X_UNKNOWN
	if not items(bag).has(key):
		return X_NOT_ON
	var sw: Dictionary = bag["swaps"]
	sw[key] = int(sw.get(key, 0)) + 1
	_bump(bag)
	return X_OK


static func next_trip(bag: Dictionary) -> void:
	bag["trip"] = int(bag.get("trip", 1)) + 1
