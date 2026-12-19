extends RefCounted
## MOD-465：缺格变更前后的可用格与空格统计。测试自己记一份禁用位置、包格与物品格（不读宿主格表），逐格独立重建后对照。

const K := preload("res://core/run/mod_465/mod465_keys.gd")
const M := preload("res://core/run/mod_465/mod465_cells.gd")


static func _def(id: String, rows: Array, bag: bool = false) -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.shape = ItemShape.from_ascii(rows)
	d.is_bag = bag
	return d


static func _abs(origin: Vector2i, rows: Array) -> Array:
	var out: Array = []
	for y in rows.size():
		for x in String(rows[y]).length():
			if String(rows[y])[x] == "1":
				out.append(origin + Vector2i(x, y))
	return out


## 一块盘 + 测试自己的记账
static func _env(sz: Vector2i, requires_bag: bool, loose: bool = false) -> Dictionary:
	var g := GridInventory.new(sz, 1, requires_bag)
	g.loose_cells = loose
	return {"g": g, "p": {"size": sz, "requires_bag": requires_bag, "loose": loose, "blocked": [], "bags": [], "items": []}}


static func _put(e: Dictionary, rows: Array, at: Vector2i, bag: bool = false) -> bool:
	var g: GridInventory = e["g"]
	var it := ItemInstance.create(_def("m465_bag" if bag else "m465_it", rows, bag))
	var ok := g.place(it, at)
	if ok:
		(e["p"]["bags" if bag else "items"] as Array).append(_abs(at, rows))
	return ok


static func _block(e: Dictionary, c: Vector2i, on: bool) -> bool:
	var g: GridInventory = e["g"]
	var ok := g.set_blocked(c, on)
	var bl: Array = e["p"]["blocked"]
	if ok and on and not bl.has(c):
		bl.append(c)
	elif ok and not on:
		bl.erase(c)
	return ok


static func _same(t: TestCase, label: String, e: Dictionary) -> Dictionary:
	var m := M.rebuild(e["p"])
	t.eq(M.diff(e["g"], m), [], label + "：逐格禁用 / 可用 / 空闲与两个计数都与重建一致（可用 %d，空闲 %d）" % [int(m["usable"]), int(m["free"])])
	return m


## 真放一件 1 格的：落点 = 重建的第一个空闲格
static func _next(t: TestCase, label: String, e: Dictionary) -> void:
	var m := M.rebuild(e["p"])
	var g: GridInventory = e["g"]
	var it := ItemInstance.create(_def("m465_dot", ["1"]))
	var ok := g.try_add(it)
	t.eq([ok, it.origin if ok else Vector2i(-1, -1)], [m["first"].x >= 0, m["first"]], label + "：下一次真实放入落在重建的第一个空闲格 %s" % str(m["first"]))
	if ok:
		(e["p"]["items"] as Array).append([it.origin])


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-465 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: {}}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var e := _env(Vector2i(2, 1), false)
	t.eq(M.detail(e["g"], M.rebuild(e["p"]), {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(M.detail(e["g"], M.rebuild(e["p"]))["diff"], [], "缺键：照常出明细")


static func run_free(t: TestCase) -> void:
	t.begin("MOD-465 · 自由盘：越界、空格禁用再恢复、有物品时拒绝、重复设置、增行")
	var e := _env(Vector2i(3, 2), false)
	var g: GridInventory = e["g"]
	var n := [0]
	g.changed.connect(func() -> void: n[0] += 1)
	_same(t, "初始", e)
	t.eq([_block(e, Vector2i(3, 0), true), _block(e, Vector2i(-1, 0), true), n[0]], [false, false, 0], "越界：拒绝，不发信")
	t.eq(_block(e, Vector2i(0, 0), true), true, "空格 (0,0) 禁用")
	_same(t, "禁用 (0,0) 后", e)
	_next(t, "禁用后放入", e)
	t.eq([_block(e, Vector2i(1, 0), true), g.cell_uid(Vector2i(1, 0)) != GridInventory.EMPTY_UID], [false, true], "有物品的格不能禁用：拒绝，物品还在")
	_same(t, "拒绝后", e)
	var before: int = n[0]
	t.eq([_block(e, Vector2i(0, 0), true), n[0] - before], [true, 1], "重复禁用同一格：仍返回真，也照样发一次信（状态没变）")
	t.eq(_block(e, Vector2i(0, 0), false), true, "恢复 (0,0)")
	_same(t, "恢复后", e)
	_next(t, "恢复后放入", e)
	_block(e, Vector2i(2, 1), true)
	g.grow_rows(1)
	e["p"]["size"] = Vector2i(3, 3)
	_same(t, "增一行后（原禁用格位置不变，新行全可用）", e)
	var back := GridInventory.from_dict(g.to_dict(), _db())
	e["g"] = back
	_same(t, "读回后", e)


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	for d in [_def("m465_it", ["1"]), _def("m465_dot", ["1"]), _def("m465_bag", ["11"], true)]:
		db.register(d)
	return db


static func run_bag(t: TestCase) -> void:
	t.begin("MOD-465 · 要求包覆盖的盘：无包、放包、包格禁用被拒、包外格禁用、读回")
	var e := _env(Vector2i(3, 2), true)
	var m0 := _same(t, "无包", e)
	t.eq([m0["usable"], m0["free"]], [0, 0], "要求包覆盖、一个包都没有：可用 0、空闲 0")
	t.eq(_put(e, ["11"], Vector2i(0, 0), true), true, "放一个 2×1 的包到 (0,0)")
	_same(t, "放包后", e)
	t.eq(_block(e, Vector2i(1, 0), true), false, "包压着的格不能禁用")
	t.eq(_block(e, Vector2i(2, 0), true), true, "包外的空格可以禁用")
	_same(t, "禁用包外格后", e)
	_next(t, "包里放一件", e)
	_next(t, "包里再放一件", e)
	var full := _same(t, "包满后", e)
	t.eq(full["free"], 0, "包满：空闲 0")
	_next(t, "满了再放", e)
	var back := GridInventory.from_dict(e["g"].to_dict(), _db())
	e["g"] = back
	_same(t, "读回后（禁用格、包与物品都还原）", e)


static func run_loose(t: TestCase) -> void:
	t.begin("MOD-465 · 散格模式：要求包但每个不禁用的格都可用")
	var e := _env(Vector2i(3, 1), true, true)
	var m := _same(t, "散格初始", e)
	t.eq([m["usable"], m["free"]], [3, 3], "不放包也全可用")
	_block(e, Vector2i(1, 0), true)
	_same(t, "散格禁用中间", e)
	_next(t, "散格放入", e)
	_next(t, "散格再放（跳过禁用格）", e)
