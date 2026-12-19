## MOD-464：批量拾取时首选与备用容器的分流。
## 原 InventoryService.transfer_all_prefer(from, first, fallback)：先包后件 —— _take_order(from, true) 里的包（大的先）逐个去 first / fallback，
## 带东西的包摘下来（_take_bag_apart）包先走、包上的东西并进余件；余件按占格数从大到小逐件试 first，放不下进 fallback，两边都收不下的留在 from
## （摘下的包上的东西回不去就 admit 回 from）。返回 {board, storage} 按件数。
## 这里只用通用战利品与临时容器（棋盘 / 地上），拾取前给每件定 UID，拾取后按 UID 查它在哪个容器，重建去向，
## 和手算的去向对照；同占格数并列的只记实际次序（看到达次序），不认定谁该先。不做返营结算，只读，不改宿主。
class_name Mod464Take
extends RefCounted

const WPN := &"mod464_wpn"
const JUNK := &"mod464_junk"
const DOT := [Vector2i(0, 0)]
const DOM := [Vector2i(0, 0), Vector2i(1, 0)]
const SQ2 := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]


static func piece(id: String, cells: Array, tag: StringName = JUNK, bag: bool = false) -> ItemDef:
	var def := ItemDef.new()
	def.id = StringName(id)
	def.shape = ItemShape.new()
	var cs: Array[Vector2i] = []
	for c: Vector2i in cells:
		cs.append(c)
	def.shape.cells = cs
	def.tags = [tag] as Array[StringName]
	def.is_bag = bag
	return def


## 通用战利品：标签 → UID（借预览入口造实例、改成固定小号，不占正式号）
static func loot(name: String, cells: Array, uid: int, tag: StringName = JUNK, bag: bool = false) -> ItemInstance:
	var inst := ItemInstance.create_preview(piece("mod464_" + name, cells, tag, bag), 0, 1)
	inst.uid = uid
	inst.set_meta(&"mod464_label", name)
	return inst


static func label(inst: ItemInstance) -> String:
	return String(inst.get_meta(&"mod464_label", "?"))


static func stash(cap: int = 0, id: int = 65) -> ItemStash:
	return ItemStash.new(id, cap)


static func grid(size: Vector2i, tags: Array = [], needs_bag: bool = false, id: int = 63) -> GridInventory:
	var g := GridInventory.new(size, id, needs_bag)
	var t: Array[StringName] = []
	for x in tags:
		t.append(StringName(String(x)))
	g.only_tags = t
	return g


static func _stash_of(labels: Array) -> ItemStash:
	var s := stash(0, 64)
	var i := 0
	for spec: Array in labels:
		s.admit(loot(spec[0], spec[1], 46400 + i, spec[2] if spec.size() > 2 else JUNK))
		i += 1
	return s


# ---------------------------------------------------------------- 情形

## 每个情形：{name, from, first, fallback, want:{board, storage, remain}（标签集合）, tie: 同占格数的并列组（只记实际次序）}
static func scene(name: String) -> Dictionary:
	match name:
		"首选仅容一件":
			return {"from": _stash_of([["A", DOM], ["B", DOT], ["C", DOT], ["D", DOT]]), "first": grid(Vector2i(1, 1)), "fallback": stash(),
				"want": {"board": 1, "board_in": ["B", "C", "D"], "storage": ["A"], "storage_extra": 2, "remain": []}}
		"首选筛标签":
			return {"from": _stash_of([["W1", DOM, WPN], ["W2", DOT, WPN], ["J1", DOT], ["J2", DOM]]), "first": grid(Vector2i(4, 2), [WPN]), "fallback": stash(),
				"want": {"board": ["W1", "W2"], "storage": ["J1", "J2"], "remain": []}}
		"备用已满":
			var fb := stash(1)
			fb.admit(loot("old", DOT, 46490))
			return {"from": _stash_of([["A", DOM], ["B", DOT], ["C", DOT]]), "first": grid(Vector2i(1, 1)), "fallback": fb,
				"want": {"board": 1, "board_in": ["B", "C"], "storage": [], "remain": ["A"], "remain_extra": 1}}
		"两边都拒":
			return {"from": _stash_of([["A", DOM], ["B", DOT]]), "first": grid(Vector2i(4, 2), [WPN]), "fallback": grid(Vector2i(4, 2), ["mod464_none"]),
				"want": {"board": [], "storage": [], "remain": ["A", "B"]}}
		"带内容的包和散件混排":
			var f := grid(Vector2i(6, 2), [], true, 61)
			f.loose_cells = true
			f.place(loot("P", SQ2, 46410, JUNK, true), Vector2i(0, 0), 0)
			f.place(loot("p1", DOT, 46411), Vector2i(0, 0), 0)
			f.place(loot("p2", DOM, 46412), Vector2i(0, 1), 0)
			f.place(loot("L1", DOT, 46413), Vector2i(4, 0), 0)
			f.place(loot("L2", DOM, 46414), Vector2i(4, 1), 0)
			return {"from": f, "first": grid(Vector2i(2, 2), [], true), "fallback": stash(),
				"want": {"board": ["P", "p2", "L2"], "storage": ["p1", "L1"], "remain": []}}
		"无首选":
			return {"from": _stash_of([["A", DOM], ["B", DOT]]), "first": null, "fallback": stash(),
				"want": {"board": [], "storage": ["A", "B"], "remain": []}}
	return {}


const NAMES := ["首选仅容一件", "首选筛标签", "备用已满", "两边都拒", "带内容的包和散件混排", "无首选"]


# ---------------------------------------------------------------- 读

static func where(conts: Array) -> Dictionary:
	var out := {}     # 标签 → [容器序号…]
	for i in conts.size():
		var c: ItemContainer = conts[i]
		if c == null:
			continue
		for it in c.items():
			var lb := label(it as ItemInstance)
			if not out.has(lb):
				out[lb] = []
			(out[lb] as Array).append(i)
	return out


static func _arrivals(c: ItemContainer, sink: Array) -> void:
	if c is GridInventory:
		(c as GridInventory).placed.connect(func(i: ItemInstance) -> void: sink.append(label(i)))


static func one(name: String, sc: Dictionary = {}) -> Dictionary:
	if sc.is_empty():
		sc = scene(name)
	var from: ItemContainer = sc["from"]
	var first: ItemContainer = sc["first"]
	var fb: ItemContainer = sc["fallback"]
	var before := where([from, first, fb])
	var board_order: Array = []
	if first != null:
		_arrivals(first, board_order)
	var first_dot_before := first.can_admit(piece("probe", DOT)) if first != null else false
	var res := InventoryService.transfer_all_prefer(from, first, fb)
	var after := where([from, first, fb])
	var got := {"board": [], "storage": [], "remain": []}
	var unique := true
	for lb: String in after:
		var at: Array = after[lb]
		if at.size() != 1:
			unique = false
		var was: Array = before.get(lb, [])
		if was == [0] or was.is_empty():
			got[["remain", "board", "storage"][int(at[0])]].append(lb)
	for k: String in got:
		(got[k] as Array).sort()
	var stash_order: Array = []
	if fb != null:
		for it in fb.items():
			if (before.get(label(it as ItemInstance), []) as Array) == [0]:
				stash_order.append(label(it as ItemInstance))
	var lost := 0
	for lb: String in before:
		if not after.has(lb):
			lost += 1
	var w: Dictionary = sc["want"]
	var ok := unique and lost == 0 and int(res["board"]) == (got["board"] as Array).size() and int(res["storage"]) == (got["storage"] as Array).size()
	ok = ok and _match(got["board"], w["board"], w.get("board_in", [])) and _match_extra(got["storage"], w["storage"], int(w.get("storage_extra", 0)), w.get("board_in", []), got["board"]) \
		and _match_extra(got["remain"], w["remain"], int(w.get("remain_extra", 0)), w.get("board_in", []), got["board"])
	return {"name": name, "res": res, "got": got, "want": w, "unique": unique, "lost": lost, "board_order": board_order,
		"stash_order": stash_order, "first_dot_before": first_dot_before, "ok": ok, "from": from, "first": first, "fallback": fb}


## 期望是标签集合，或「从这几个里恰有 n 个」
static func _match(got: Array, want: Variant, pool: Array) -> bool:
	if want is int:
		return got.size() == int(want) and (pool.is_empty() or got.all(func(x: String) -> bool: return pool.has(x)))
	var w: Array = (want as Array).duplicate()
	w.sort()
	return got == w


## 期望集合 + 并列组里没进首选的那几个
static func _match_extra(got: Array, want: Variant, extra: int, pool: Array, board: Array) -> bool:
	if want is int:
		return got.size() == int(want)
	var w: Array = (want as Array).duplicate()
	if extra > 0:
		for x: String in pool:
			if not board.has(x):
				w.append(x)
	w.sort()
	return got == w and (extra == 0 or w.size() == (want as Array).size() + extra)


## 再次拾取：备用已满那一场之后腾空备用（只拿走预先放的那件），再拾一次 —— 只数这一次新搬的
static func again() -> Dictionary:
	var r1 := one("备用已满")
	var fb: ItemStash = r1["fallback"]
	fb.remove(46490)
	var sc := {"from": r1["from"], "first": r1["first"], "fallback": fb, "want": {"board": [], "storage": 1, "remain": 1}}
	var left: Array = (r1["got"]["remain"] as Array).duplicate()
	var r2 := one("再次拾取", sc)
	var ok: bool = bool(r1["ok"]) and int(r2["res"]["board"]) == 0 and int(r2["res"]["storage"]) == 1 and (r2["got"]["remain"] as Array).size() == 1 \
		and bool(r2["unique"]) and int(r2["lost"]) == 0 and left.has((r2["got"]["storage"] as Array)[0]) and left.has((r2["got"]["remain"] as Array)[0])
	r2["ok"] = ok
	r2["first_round"] = r1
	return r2


static func run_all() -> Dictionary:
	var rows: Array = []
	for n: String in NAMES:
		rows.append(one(n))
	return {"rows": rows, "again": again()}


static func look(cfg: Mod464Config) -> Dictionary:
	var why := cfg.why()
	if why != "":
		return {"stopped": why}
	return run_all()
