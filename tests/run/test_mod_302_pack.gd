extends RefCounted
## MOD-302：战利品容器扩高与未装入清单。空板与有旋转旧物的板；恰好装满、加高一格、到两倍上限仍放不下、同名多件、缺定义、
## 跨批显式 base_height；每批对照原 LootPacker.add 的新旧实例落点、未装入、返回板；读回重算容量不重发；查询不占正式编号。

const K := preload("res://core/run/mod_302/mod302_keys.gd")
const M := preload("res://core/run/mod_302/mod302_pack.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode")


## 找一个 1×1 的和一个 1×N（N ≥ 2）的长条
static func _shapes(items: ItemDatabase) -> Dictionary:
	var one := &""
	var bar := &""
	var ids := items.ids()
	Ids.sort(ids)
	for id in ids:
		var d := items.get_def(id)
		if d == null or d.is_bag:
			continue
		if one == &"" and d.cell_count() == 1:
			one = id
		if bar == &"" and d.cell_count() >= 2 and d.cell_count() <= 3:
			var g := GridInventory.new(Vector2i(1, d.cell_count()), 0, false)
			if g.try_add(ItemInstance.create_preview(d, 0, 1), true):
				bar = id
	return {"one": one, "bar": bar}


static func _many(id: StringName, n: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for i in n:
		out.append(id)
	return out


## 原 add 的结果：{size, left, new: [[id, at, rot]...] 按 uid 序, old: snapshot, same_board}
static func _real(board: GridInventory, ids: Array[StringName], items: ItemDatabase, base_height: int = -1) -> Dictionary:
	var before := {}
	for raw in board.items():
		before[(raw as ItemInstance).uid] = true
	var r := LootPacker.add(board, ids, items, base_height)
	var out_board: GridInventory = r["board"]
	var fresh: Array = []
	var olds: Array = []
	var all := out_board.items()
	all.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	for raw in all:
		var inst := raw as ItemInstance
		var row := [String(inst.def.id), [inst.origin.x, inst.origin.y], inst.rotation]
		if before.has(inst.uid):
			olds.append({"uid": inst.uid, "id": row[0], "at": row[1], "rot": row[2]})
		else:
			fresh.append(row)
	return {"size": [out_board.size.x, out_board.size.y], "left": Array(r["left"]).map(func(s: StringName) -> String: return String(s)),
		"new": fresh, "old": olds, "same_board": out_board == board, "board": out_board}


static func _mine(p: Dictionary) -> Array:
	var out: Array = []
	for row in p["rows"]:
		if row.get("why", "") == "placed":
			out.append([row["id"], row["at"], row["rot"]])
	return out


static func _check(t: TestCase, p: Dictionary, r: Dictionary, label: String) -> void:
	t.eq(p["size"], r["size"], "%s：大小相同 %s" % [label, r["size"]])
	t.eq(p["left"], r["left"], "%s：未装入相同" % label)
	t.eq(_mine(p), r["new"], "%s：新件落点、朝向逐件相同" % label)
	t.eq(p["old_after"], r["old"], "%s：旧物位置、朝向、编号相同" % label)
	t.eq(p["new_board"], not r["same_board"], "%s：是否换新容器相同（%s）" % [label, p["new_board"]])
	t.check(p["uid_next_same"], "%s：查询不占正式编号" % label)


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-302 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var c := _content()
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "on"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.plan(GridInventory.new(Vector2i(2, 2)), [] as Array[StringName], c.items, -1, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(M.plan(null, [] as Array[StringName], c.items)["why"], "no_board", "没有板")


static func run_empty(t: TestCase) -> void:
	t.begin("MOD-302 · 空板：恰好装满、加高一格、到两倍上限仍放不下、同名多件、缺定义")
	var c := _content()
	var sh := _shapes(c.items)
	t.check(sh["one"] != &"" and sh["bar"] != &"", "找到 1×1 与长条（%s / %s）" % [sh["one"], sh["bar"]])
	var one: StringName = sh["one"]
	# 恰好装满 2×2
	var full := M.plan_pack(_many(one, 4), Vector2i(2, 2), c.items)
	_check(t, full, _real(GridInventory.new(Vector2i(2, 2)), _many(one, 4), c.items, 2), "恰好装满")
	t.eq([full["grew"], full["left"], full["rounds"]], [0, [], 1], "不加高、无剩余、一轮")
	# 多一件：加高一格
	var plus := M.plan_pack(_many(one, 5), Vector2i(2, 2), c.items)
	_check(t, plus, _real(GridInventory.new(Vector2i(2, 2)), _many(one, 5), c.items, 2), "多一件")
	t.eq([plus["heights"], plus["rows"][4]["round"]], [[2, 3], 2], "加高一格，第五件第二轮放下")
	# 到两倍上限仍放不下：2×1，最高 2
	var over := M.plan_pack(_many(one, 5), Vector2i(2, 1), c.items)
	_check(t, over, _real(GridInventory.new(Vector2i(2, 1)), _many(one, 5), c.items, 1), "两倍上限")
	t.eq([over["heights"], over["left"].size()], [[1, 2], 1], "加到 2 停，剩一件")
	t.eq(over["rows"][4]["why"], "left", "剩下的是第五件")
	# 同名多件 + 缺定义
	var ids: Array[StringName] = [one, &"no_such_item", one, sh["bar"], one]
	var mix := M.plan_pack(ids, Vector2i(3, 2), c.items)
	_check(t, mix, _real(GridInventory.new(Vector2i(3, 2)), ids, c.items, 2), "同名多件 + 缺定义")
	t.eq(mix["rows"][1], {"index": 1, "id": "no_such_item", "why": "no_def"}, "缺定义：只记 no_def，不占位")
	var placed := 0
	for row in mix["rows"]:
		if row.get("why", "") == "placed" and row["id"] == String(one):
			placed += 1
	t.eq(placed, 3, "同名三件各自落位")


static func run_old(t: TestCase) -> void:
	t.begin("MOD-302 · 有旋转旧物的板：旧物原位原朝向、编号不变；跨批显式 base_height；读回重算容量不重发")
	var c := _content()
	var sh := _shapes(c.items)
	var bar := c.items.get_def(sh["bar"])
	var one: StringName = sh["one"]
	var board := GridInventory.new(Vector2i(3, 2), 7, false)
	var old := ItemInstance.create(bar, 1)
	var ok := board.place(old, Vector2i(0, 0), 1)
	if not ok:
		ok = board.try_add(old, true)
	t.check(ok, "旧物放上（朝向 %d）" % old.rotation)
	var keep := board.to_dict()
	var p := M.plan(board, _many(one, 6), c.items)
	t.eq(board.to_dict(), keep, "查询不动原板")
	t.check(p["old_kept"], "旧物原位原朝向")
	t.eq(p["board_id"], 7, "容器标识保留")
	var copy := M.copy_of(board, c.items)
	var r := _real(copy, _many(one, 6), c.items)
	_check(t, p, r, "旋转旧物")
	# 第二批：显式 base_height = 2（上限 4）与不给（按当前高度算上限）对比
	var b1: GridInventory = r["board"]
	var h := b1.size.y
	var many := _many(one, 12)
	var p2 := M.plan(b1, many, c.items, 2)
	_check(t, p2, _real(M.copy_of(b1, c.items), many, c.items, 2), "第二批 base_height 2")
	t.check(int(p2["size"][1]) <= 4, "显式 base_height 2：最高 4（%d）" % p2["size"][1])
	var p3 := M.plan(b1, many, c.items)
	_check(t, p3, _real(M.copy_of(b1, c.items), many, c.items), "第二批不给 base_height")
	t.eq(p3["base_height"], h, "不给：按当前高度 %d 算" % h)
	t.check(p3["left"].size() <= p2["left"].size(), "上限放宽：剩得不比显式的多（%d / %d）" % [p3["left"].size(), p2["left"].size()])
	# 读回重算容量
	var uid0 := ItemInstance._next_uid
	var back := GridInventory.from_dict(JSON.parse_string(JSON.stringify(b1.to_dict())), c.items)
	t.eq(M.capacity(back), M.capacity(b1), "读回重算容量相同 %s" % [M.capacity(b1)])
	t.eq(ItemInstance._next_uid, uid0, "读回不重发编号")
	var uids: Array = []
	for raw in back.items():
		uids.append((raw as ItemInstance).uid)
	uids.sort()
	var uids0: Array = []
	for raw in b1.items():
		uids0.append((raw as ItemInstance).uid)
	uids0.sort()
	t.eq(uids, uids0, "读回实例编号相同")
