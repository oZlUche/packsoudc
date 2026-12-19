## MOD-476：留白词条候选与背包实际容纳能力。
## 原 ItemAffixes.room_possible(def, db, min_free)：逐个可取得的包（不是独一、不是封存；有收货标签时物品 has_any_tag 才算），
## 包占格数 ≥ 物品占格数 + min_free，且物品某个朝向的包围盒 ≤ 包 rot0 的包围盒 → 成立。candidates 在 db 为空时不做这项检查。
## 这里独立枚举每个包的真实占格与物品四向平移，核「整件放入、还剩 min_free 格」；再在独立盘（要包的棋盘、包放在 (0,0)）上用原 can_place_def 复核。
## 分开「包围盒满足」与「真实轮廓可放」，列首个差异、各包排除原因，以及实装通用数据里有没有走到差异。不重做搜索生成或 MOD-367 的战斗加成，不改词条池；只读，不改宿主。
class_name Mod476Room
extends RefCounted

const STAT := "damage"


## 由行串造形状（# = 占格）
static func cells_of(rows: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in rows.size():
		var line := String(rows[y])
		for x in line.length():
			if line[x] == "#":
				out.append(Vector2i(x, y))
	return out


static func make(id: String, rows: Array, bag: bool = false, tags: Array = [], accept: Array = [], material: String = "") -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.shape = ItemShape.new()
	d.shape.cells = cells_of(rows)
	d.is_bag = bag
	var t: Array[StringName] = []
	for x: Variant in tags:
		t.append(StringName(String(x)))
	d.tags = t
	var a: Array[StringName] = []
	for x: Variant in accept:
		a.append(StringName(String(x)))
	d.bag_accept_tags = a
	d.material = material
	if not bag:
		d.combat = CombatProfile.new()
		d.combat.base_stats = {STAT: 5}
	return d


static func rules_for(item_id: String, min_free: int) -> Dictionary:
	return {"items": {item_id: STAT}, "candidates": {"room": {"category": "space", "complex": true, "min_free": min_free, "values": {STAT: 2}}}}


## 验收情形
static func scenes() -> Array:
	return [
		{"name": "矩形", "item": ["##", "##"], "free": 2, "bags": [{"id": "b_rect", "rows": ["###", "###"]}]},
		{"name": "凹形", "item": ["##", "##"], "free": 2, "bags": [{"id": "b_ring", "rows": ["###", "#.#", "###"]}]},
		{"name": "同面积缺关键格", "item": ["###"], "free": 2, "bags": [{"id": "b_zig", "rows": ["##.", "#.#", ".##"]}]},
		{"name": "同面积矩形对照", "item": ["###"], "free": 2, "bags": [{"id": "b_six", "rows": ["###", "###"]}]},
		{"name": "必须旋转", "item": ["###"], "free": 2, "bags": [{"id": "b_tall", "rows": ["#", "#", "#", "#", "#"]}]},
		{"name": "余量恰好", "item": ["#"], "free": 3, "bags": [{"id": "b_sq", "rows": ["##", "##"]}]},
		{"name": "余量差一", "item": ["#"], "free": 4, "bags": [{"id": "b_sq", "rows": ["##", "##"]}]},
		{"name": "标签拒收", "item": ["#"], "free": 2, "bags": [{"id": "b_potion", "rows": ["###", "###"], "accept": ["potion"]}]},
		{"name": "材质准入", "item": ["#"], "free": 2, "material": "herb", "bags": [{"id": "b_herb", "rows": ["###", "###"], "accept": ["herb"]}]},
		{"name": "封存与独一包", "item": ["#"], "free": 2, "bags": [{"id": "b_sealed", "rows": ["###", "###"], "tags": ["sealed"]},
			{"id": "b_unique", "rows": ["###", "###"], "tags": ["unique"]}]},
		{"name": "无数据库", "item": ["#"], "free": 2, "no_db": true, "bags": [{"id": "b_rect", "rows": ["###", "###"]}]},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


# ---------- 独立几何 ----------

## 自己转：(x, y) → (−y, x)，再平移到左上为 (0, 0)；去重后的各朝向
static func rotations(cells: Array) -> Array:
	var out: Array = []
	var cur: Array = cells.duplicate()
	for r in 4:
		var mn := Vector2i(1 << 20, 1 << 20)
		for c: Vector2i in cur:
			mn = Vector2i(mini(mn.x, c.x), mini(mn.y, c.y))
		var norm: Array = cur.map(func(c: Vector2i) -> Vector2i: return c - mn)
		norm.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
		if not out.has(norm):
			out.append(norm)
		cur = cur.map(func(c: Vector2i) -> Vector2i: return Vector2i(-c.y, c.x))
	return out


static func bbox(cells: Array) -> Vector2i:
	var mx := Vector2i(-1, -1)
	for c: Vector2i in cells:
		mx = Vector2i(maxi(mx.x, c.x), maxi(mx.y, c.y))
	return mx + Vector2i.ONE


static func _key(cells: Array) -> String:
	var s: Array = cells.duplicate()
	s.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	return str(s)


## 真实轮廓：整件落在包的格子里的全部落法（绝对格集合键）
static func outline_fits(item_cells: Array, bag_cells: Array) -> Array:
	var bag := {}
	for c: Vector2i in bag_cells:
		bag[c] = true
	var bb := bbox(bag_cells)
	var out: Array = []
	for rc: Array in rotations(item_cells):
		for y in range(0, bb.y):
			for x in range(0, bb.x):
				var ok := true
				var abs_cells: Array = []
				for c: Vector2i in rc:
					var p: Vector2i = c + Vector2i(x, y)
					if not bag.has(p):
						ok = false
						break
					abs_cells.append(p)
				if ok and not out.has(_key(abs_cells)):
					out.append(_key(abs_cells))
	out.sort()
	return out


## 包围盒：物品某朝向的包围盒 ≤ 包的包围盒（原式的重述）
static func bbox_fits(item_cells: Array, bag_cells: Array) -> bool:
	var bb := bbox(bag_cells)
	for rc: Array in rotations(item_cells):
		var ib := bbox(rc)
		if ib.x <= bb.x and ib.y <= bb.y:
			return true
	return false


## 原盘复核：要包的棋盘，包放在 (0,0)，逐个原点、四个朝向问原 can_place_def
static func board_fits(item: ItemDef, bag: ItemDef) -> Array:
	var bb := bbox(Array(bag.shape.cells))
	var g := GridInventory.new(bb, 476, true)
	var bi := ItemInstance.create_preview(bag, 0, 1)
	bi.uid = 47601
	if not g.place(bi, Vector2i.ZERO, 0):
		return ["包放不下"]
	var out: Array = []
	for y in range(-3, bb.y):
		for x in range(-3, bb.x):
			for r in 4:
				if g.can_place_def(item, Vector2i(x, y), r):
					var abs_cells: Array = Array(item.shape.cells_rotated(r)).map(func(c: Vector2i) -> Vector2i: return c + Vector2i(x, y))
					if not out.has(_key(abs_cells)):
						out.append(_key(abs_cells))
	out.sort()
	return out


## 一个包在原式与独立判断下的各项
static func bag_row(item: ItemDef, bag: ItemDef, free: int) -> Dictionary:
	var need := item.shape.cell_count() + free
	var why := ""
	if bag.is_unique():
		why = "独一"
	elif bag.is_sealed():
		why = "封存"
	elif not bag.bag_accept_tags.is_empty() and not item.has_any_tag(bag.bag_accept_tags):
		why = "收货标签不含它（只看标签）"
	elif bag.shape.cell_count() < need:
		why = "占格 %d < 需要 %d" % [bag.shape.cell_count(), need]
	var bb_ok := bbox_fits(Array(item.shape.cells), Array(bag.shape.cells))
	var outline := outline_fits(Array(item.shape.cells), Array(bag.shape.cells))
	var board := board_fits(item, bag)
	var accept_real := bag.bag_accept_tags.is_empty()
	for t in bag.bag_accept_tags:
		if item.has_tag(t):
			accept_real = true
	return {"bag": String(bag.id), "area": bag.shape.cell_count(), "need": need, "why": why, "bbox": bb_ok,
		"outline": outline.size(), "board": board.size(), "geom_same": outline == board if accept_real else board.is_empty(),
		"host_style": why == "" and bb_ok,
		"real": not bag.is_unique() and not bag.is_sealed() and accept_real and bag.shape.cell_count() >= need and not outline.is_empty()}


static func run(s: Dictionary) -> Dictionary:
	var item := make("mod476_item", s["item"], false, [], [], String(s.get("material", "")))
	var bags: Array = []
	for b: Dictionary in s["bags"]:
		bags.append(make("mod476_" + String(b["id"]), b["rows"], true, b.get("tags", []), b.get("accept", [])))
	var db: ItemDatabase = null
	if not bool(s.get("no_db", false)):
		db = ItemDatabase.new()
		db.register(item)
		for b: ItemDef in bags:
			db.register(b)
	var free := int(s["free"])
	var host := ItemAffixes.room_possible(item, db, free)
	var cand := ItemAffixes.candidates(item, db, rules_for(String(item.id), free))
	var rows: Array = []
	var host_style := false
	var real := false
	var geom_bad: Array = []
	for b: ItemDef in bags:
		var r := bag_row(item, b, free)
		rows.append(r)
		host_style = host_style or bool(r["host_style"])
		real = real or bool(r["real"])
		if not bool(r["geom_same"]):
			geom_bad.append(r["bag"])
	if db == null:
		host_style = false
		real = false
	var first := ""
	if host != real:
		for r: Dictionary in rows:
			if bool(r["host_style"]) != bool(r["real"]):
				first = "%s：原式 %s，真实 %s" % [r["bag"], "成立" if bool(r["host_style"]) else "不成立", "成立" if bool(r["real"]) else "不成立"]
				break
	return {"name": s["name"], "host": host, "host_style": host_style, "real": real, "rows": rows, "first": first,
		"cand_ok": (cand["ok"] as Array).has(ItemAffixes.ROOM), "cand_why": String((cand["excluded"] as Dictionary).get(ItemAffixes.ROOM, "")),
		"geom_bad": geom_bad, "model_ok": host == host_style and geom_bad.is_empty()}


# ---------- 实装通用数据 ----------

static func content(db: ItemDatabase, r: Dictionary = ItemAffixes.rules()) -> Dictionary:
	var free := int(((r.get("candidates", {}) as Dictionary).get("room", {}) as Dictionary).get("min_free", 2))
	var bags: Array = []
	for id: Variant in db.all_ids():
		var d := db.get_def(StringName(String(id)))
		if d != null and d.is_bag and d.shape != null:
			bags.append(d)
	var shaped: Array = []
	var gated: Array = []
	for b: ItemDef in bags:
		var bb := bbox(Array(b.shape.cells))
		if b.shape.cell_count() < bb.x * bb.y:
			shaped.append(String(b.id))
		if not b.bag_accept_tags.is_empty():
			gated.append("%s(%s)" % [b.id, ",".join(Array(b.bag_accept_tags).map(func(x: StringName) -> String: return String(x)))])
	var items := 0
	var diffs: Array = []
	var ids := db.all_ids()
	ids.sort()
	for id: Variant in ids:
		var d := db.get_def(StringName(String(id)))
		if d == null or d.shape == null or ItemAffixes.exclusion(d, r) != "":
			continue
		items += 1
		var host := ItemAffixes.room_possible(d, db, free)
		var real := false
		var host_bag := ""
		for b: ItemDef in bags:
			var row := bag_row(d, b, free)
			if bool(row["real"]):
				real = true
			if host_bag == "" and bool(row["host_style"]):
				host_bag = row["bag"]
		if host != real:
			diffs.append({"id": String(d.id), "host": host, "real": real, "via": host_bag})
	return {"free": free, "bags": bags.size(), "items": items, "diffs": diffs, "shaped": shaped, "gated": gated}


static func look(cfg: Mod476Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod476Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run(s))
	return {"rows": rows}
