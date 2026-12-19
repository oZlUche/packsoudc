## MOD-459：批量购入前的容量试算与实放件数。
## 原 GridInventory.room_for(def, limit)：在一份格子副本上照 try_add（find_first_fit：行优先、每格先 rot0 再试其他朝向）一件件试放，
## 数到放不下或到上限；每试一件先用 ItemInstance.create 取一个正式号，再改成试算号（ROOM_UID_BASE + n）。
## 这里固定起始格表、物品与上限，另起一块同样的棋盘按自己的行列 / 朝向扫描逐件实放，记每件落点与第一件放不下的序号；
## 再在第三块同样的棋盘上用原 try_add 实放对照；原容器只看占格、件数、置入序号与信号有没有变；
## 正式号的推进在本进程里按试算前后差记，另由工具用两个隔离进程成对比。只读，不改宿主，不做交易。
class_name Mod459Fit
extends RefCounted


# ---------------------------------------------------------------- 构造

static func piece(id: String, cells: Array, tags: Array = ["mod459_goods"]) -> ItemDef:
	var def := ItemDef.new()
	def.id = StringName(id)
	def.shape = ItemShape.new()
	var cs: Array[Vector2i] = []
	for c: Vector2i in cells:
		cs.append(c)
	def.shape.cells = cs
	var t: Array[StringName] = []
	for x in tags:
		t.append(StringName(String(x)))
	def.tags = t
	return def


const DOMINO := [Vector2i(0, 0), Vector2i(1, 0)]
const ELL := [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
const DOT := [Vector2i(0, 0)]


## 情形表：name, size, bag（盖住的矩形，空 = 不要包）, blocked, pre（先摆的 1×1：格）, only（容器准入标签）, def, limit
static func scenes() -> Array:
	return [
		{"name": "空盘（4×3，横两格，上限 10）", "size": Vector2i(4, 3), "def": DOMINO, "limit": 10},
		{"name": "碎片空格（先摆 4 个单格）", "size": Vector2i(4, 3), "pre": [Vector2i(1, 0), Vector2i(3, 1), Vector2i(0, 2), Vector2i(2, 2)], "def": DOMINO, "limit": 10},
		{"name": "须转向（1×4 竖条，横两格）", "size": Vector2i(1, 4), "def": DOMINO, "limit": 5},
		{"name": "L 形四向（3×3，先摆中心）", "size": Vector2i(3, 3), "pre": [Vector2i(1, 1)], "def": ELL, "limit": 5},
		{"name": "禁用格（4×2，禁 (1,0)(2,1)）", "size": Vector2i(4, 2), "blocked": [Vector2i(1, 0), Vector2i(2, 1)], "def": DOMINO, "limit": 10},
		{"name": "未覆盖（4×2 要包，包只盖左 2×2）", "size": Vector2i(4, 2), "bag": Rect2i(0, 0, 2, 2), "def": DOMINO, "limit": 10},
		{"name": "准入拒绝（容器只收别的标签）", "size": Vector2i(4, 3), "only": ["mod459_other"], "def": DOMINO, "limit": 10},
		{"name": "上限为零", "size": Vector2i(4, 3), "def": DOMINO, "limit": 0},
		{"name": "上限恰为容量（6）", "size": Vector2i(4, 3), "def": DOMINO, "limit": 6},
		{"name": "上限低于容量（3）", "size": Vector2i(4, 3), "def": DOT, "limit": 3},
		{"name": "超过容量（单格，上限 20）", "size": Vector2i(4, 3), "pre": [Vector2i(0, 0)], "def": DOT, "limit": 20},
	]


## 照情形搭一块棋盘（每次新搭，互不相干）。先摆的件用预览号，不占正式号
static func board(sc: Dictionary) -> GridInventory:
	var needs_bag: bool = sc.has("bag")
	var b := GridInventory.new(sc["size"], 7, needs_bag)
	for c: Vector2i in sc.get("blocked", []):
		b.set_blocked(c, true)
	if needs_bag:
		var r: Rect2i = sc["bag"]
		var bag := piece("mod459_bag", _rect_cells(r.size), [])
		bag.is_bag = true
		b.place(_inst(bag, 50900), r.position, 0)
	var only: Array[StringName] = []
	for x in sc.get("only", []):
		only.append(StringName(String(x)))
	b.only_tags = only
	var i := 0
	for c: Vector2i in sc.get("pre", []):
		b.place(_inst(piece("mod459_pre", DOT), 50800 + i), c, 0)
		i += 1
	return b


## 先摆的件：借预览入口造实例（不占正式号），再改成固定的小号，免得和试算号同段
static func _inst(def: ItemDef, uid: int) -> ItemInstance:
	var inst := ItemInstance.create_preview(def, 0, 1)
	inst.uid = uid
	return inst


static func _rect_cells(s: Vector2i) -> Array:
	var out: Array = []
	for y in s.y:
		for x in s.x:
			out.append(Vector2i(x, y))
	return out


static func goods(sc: Dictionary) -> ItemDef:
	return piece("mod459_goods_%d" % (sc["def"] as Array).size(), sc["def"])


# ---------------------------------------------------------------- 独立扫描

## 不同朝向：按原形状转出来的格子（各自减去最小角）去重
static func _rotations(def: ItemDef) -> Array:
	var seen: Array = []
	for rot in 4:
		var cs := def.cells_rotated(rot)
		var mn := Vector2i(1 << 20, 1 << 20)
		for c in cs:
			mn = Vector2i(mini(mn.x, c.x), mini(mn.y, c.y))
		var norm: Array = []
		for c in cs:
			norm.append(c - mn)
		norm.sort()
		if not seen.has(norm):
			seen.append(norm)
	var out: Array = []
	for rot in seen.size():
		out.append(rot)
	return out


## 自己的落点判断：盘内、非禁用、要包时每格都有包、没被占（自己记的占格）、准入标签手写
static func _fits(sc: Dictionary, _b: GridInventory, occ: Dictionary, cells: Array[Vector2i], at: Vector2i) -> bool:
	var sz: Vector2i = sc["size"]
	for c in cells:
		var p := at + c
		if p.x < 0 or p.y < 0 or p.x >= sz.x or p.y >= sz.y:
			return false
		if (sc.get("blocked", []) as Array).has(p) or occ.has(p):
			return false
		if sc.has("bag") and not (sc["bag"] as Rect2i).has_point(p):
			return false
	return true


static func scan(sc: Dictionary) -> Dictionary:
	var def := goods(sc)
	var b := board(sc)
	var occ := {}
	for c: Vector2i in sc.get("pre", []):
		occ[c] = true
	var placed: Array = []
	var limit := int(sc["limit"])
	var admitted := (sc.get("only", []) as Array).is_empty()
	var first_miss := -1
	while admitted and placed.size() < limit:
		var hit: Array = []
		for y in (sc["size"] as Vector2i).y:
			for x in (sc["size"] as Vector2i).x:
				for rot: int in _rotations(def):
					if hit.is_empty() and _fits(sc, b, occ, def.cells_rotated(rot), Vector2i(x, y)):
						hit = [Vector2i(x, y), rot]
		if hit.is_empty():
			first_miss = placed.size() + 1
			break
		for c in def.cells_rotated(int(hit[1])):
			occ[hit[0] + c] = true
		placed.append(hit)
	if not admitted and limit > 0:
		first_miss = 1
	var tries := 0
	if admitted and limit > 0:
		tries = placed.size() + (1 if first_miss > 0 else 0)
	return {"n": placed.size(), "placed": placed, "first_miss": first_miss, "tries": tries}


## 原 try_add 在另一块同样的棋盘上实放（用预览号，不占正式号）
static func real(sc: Dictionary) -> Dictionary:
	var def := goods(sc)
	var b := board(sc)
	var placed: Array = []
	var first_miss := -1
	while placed.size() < int(sc["limit"]):
		var inst := _inst(def, 60000 + placed.size())
		if not b.try_add(inst):
			first_miss = placed.size() + 1
			break
		placed.append([inst.origin, inst.rotation])
	return {"n": placed.size(), "placed": placed, "first_miss": first_miss}


# ---------------------------------------------------------------- 原容器

static func snapshot(b: GridInventory) -> Dictionary:
	var cells := {}
	for y in b.size.y:
		for x in b.size.x:
			var c := Vector2i(x, y)
			cells[c] = [b.cell_uid(c), b.bag_at(c)]
	var uids: Array = []
	for it in b.items():
		uids.append((it as ItemInstance).uid)
	uids.sort()
	return {"cells": cells, "uids": uids, "seq": b.place_seq}


static func one(sc: Dictionary) -> Dictionary:
	var def := goods(sc)
	var b := board(sc)
	var before := snapshot(b)
	var sig := {"placed": 0, "changed": 0}
	b.placed.connect(func(_i: ItemInstance) -> void: sig["placed"] += 1)
	b.changed.connect(func() -> void: sig["changed"] += 1)
	var uid0: int = ItemInstance._next_uid
	var n := b.room_for(def, int(sc["limit"]))
	var advanced: int = ItemInstance._next_uid - uid0
	var after := snapshot(b)
	var temp_leak := false
	for u: int in after["uids"]:
		if not (before["uids"] as Array).has(u):
			temp_leak = true
	var mine := scan(sc)
	var host := real(sc)
	var ok: bool = n == int(mine["n"]) and host["n"] == mine["n"] and host["placed"] == mine["placed"] \
		and host["first_miss"] == mine["first_miss"] and before == after and sig["placed"] == 0 and sig["changed"] == 0 \
		and not temp_leak and advanced == int(mine["tries"])
	return {"name": sc["name"], "limit": sc["limit"], "room_for": n, "mine": mine, "host": host, "advanced": advanced,
		"same_board": before == after, "signals": sig, "temp_leak": temp_leak, "ok": ok}


static func run_all() -> Array:
	var out: Array = []
	for sc: Dictionary in scenes():
		out.append(one(sc))
	return out


## 观察（只进工具）：盘上已有预览号的件（预览号与试算号同段，都从 1 << 30 起）时，试算号撞号，原 place 告警并拒收，试算少数
static func preview_clash() -> Dictionary:
	var sc: Dictionary = scenes()[0]
	var plain := board(sc)
	var b := board(sc)
	var pv := ItemInstance.create_preview(piece("mod459_pre", DOT), 0, 1)
	var pv2 := ItemInstance.create_preview(piece("mod459_pre", DOT), 0, 1)
	pv2.uid = 50001
	b.place(pv, Vector2i(3, 2), 0)
	plain.place(pv2, Vector2i(3, 2), 0)
	return {"preview_uid": pv.uid, "room_base": GridInventory.ROOM_UID_BASE, "with_preview": b.room_for(goods(sc), 10),
		"with_plain_uid": plain.room_for(goods(sc), 10)}


## 隔离进程用：试不试算（limit 件横两格进 4×3 空盘）之后，取一个正式号
static func probe(with_trial: bool, limit: int) -> Dictionary:
	var sc: Dictionary = scenes()[0]
	var tried := 0
	if with_trial:
		tried = board(sc).room_for(goods(sc), limit)
	var inst := ItemInstance.create(goods(sc))
	return {"with": with_trial, "limit": limit, "room_for": tried, "next_uid": inst.uid}


static func look(cfg: Mod459Config) -> Dictionary:
	var why := cfg.why()
	if why != "":
		return {"stopped": why}
	return {"rows": run_all()}
