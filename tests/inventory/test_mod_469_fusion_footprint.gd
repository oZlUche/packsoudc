## MOD-469：合成产物在原占格内落位与向外延伸（[Mod469FusionFootprint]）。
## 材料拿掉后的盘上独立枚举「完全在并集内」与「盖住被压件一格」的全部解，和 Fusion.landing / covering 的返回比；
## 非矩形缺左上、两片离散、首件旋转、交换顺序、并列锚点、邻格已占、边界；复制盘实放，原盘不动。
extends RefCounted

const S := preload("res://tests/support.gd")
const F := preload("res://core/run/mod_469/mod469_fusion_footprint.gd")


static func _def(id: String, rows: Array) -> ItemDef:
	return S.block_def(StringName(id), rows)


## 在 [param board] 上放一件，返回实例
static func _put(board: GridInventory, def: ItemDef, at: Vector2i, rot: int = 0) -> ItemInstance:
	var inst := ItemInstance.create(def, rot)
	var ok := board.place(inst, at, rot)
	assert(ok)
	return inst


## 拿掉几件（按给的顺序），返回 freed
static func _free(board: GridInventory, items: Array) -> Array:
	var out := []
	for it in items:
		out.append(board.remove((it as ItemInstance).uid))
	return out


static func _wall(board: GridInventory, cells: Array) -> void:
	var dot := _def("m469_dot", ["1"])
	for c in cells:
		_put(board, dot, c)


static func run_notch(t: TestCase) -> void:
	t.begin("MOD-469 · 成品左上缺格（01/11）：2×2 旧格里只有一个解；3×3 旧格里 4 个，首选是最左上")
	var out := _def("m469_notch", ["01", "11"])
	var board := GridInventory.new(Vector2i(6, 5), 1)
	var sq := _put(board, _def("m469_sq", ["11", "11"]), Vector2i(1, 1))
	var c := F.check(board, _free(board, [sq]), out)
	t.eq([c["kind"], c["landing"], c["inside"].size()], ["inside", {"origin": Vector2i(1, 1), "rot": 0}, 4], "原点 (1,1)；四个朝向各一个解")
	t.check(bool(c["ok"]) and bool(c["landing_is_top_left"]), "对上，且就是最左上")
	board = GridInventory.new(Vector2i(6, 5), 1)
	var big := _put(board, _def("m469_big", ["111", "111", "111"]), Vector2i(0, 0))
	c = F.check(board, _free(board, [big]), out)
	var rot0: Array = c["inside"].filter(func(s): return int(s["rot"]) == 0).map(func(s): return s["origin"])
	t.eq(rot0, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], "朝向 0 并列 4 个原点")
	t.eq([c["landing"]["origin"], c["landing_is_top_left"], c["ok"]], [Vector2i(0, 0), true, true], "格遍历次序给出的就是最左上")


static func run_split(t: TestCase) -> void:
	t.begin("MOD-469 · 两片离散（中间隔一格）：3 格长条落不进并集；改盖被压件一格往空格里伸")
	var out := _def("m469_bar3", ["111"])
	var board := GridInventory.new(Vector2i(6, 3), 1)
	var two := _def("m469_bar2", ["11"])
	var a := _put(board, two, Vector2i(0, 0))
	var b := _put(board, two, Vector2i(3, 0))
	var c := F.check(board, _free(board, [a, b]), out)
	t.eq([c["kind"], c["inside"].size()], ["cover", 0], "并集里没有解")
	t.eq(c["covering"], {"origin": Vector2i(0, 0), "rot": 0}, "盖住 (0,0)(1,0) 往右伸到 (2,0)")
	t.check(bool(c["ok"]), "对上")
	var best: Dictionary = c["cover"][0]
	t.eq([best["overlap"], best["outside"]], [2, 1], "盖住 2 格、伸出 1 格")


static func run_first_rot_and_swap(t: TestCase) -> void:
	t.begin("MOD-469 · 首件朝向优先：竖放的在前 → 成品竖着落；交换顺序 → 横着落")
	var out := _def("m469_pair", ["11"])
	var two := _def("m469_bar2", ["11"])
	var got := []
	for order in [0, 1]:
		var board := GridInventory.new(Vector2i(5, 4), 1)
		var v := _put(board, two, Vector2i(0, 0), 1)
		var h := _put(board, two, Vector2i(1, 0), 0)
		var freed := _free(board, [v, h] if order == 0 else [h, v])
		var c := F.check(board, freed, out)
		got.append([c["landing"]["rot"], c["landing"]["origin"], c["ok"]])
	t.eq(got, [[1, Vector2i(0, 0), true], [0, Vector2i(0, 0), true]], "顺序换了，朝向跟着首件换")


static func run_cover_anchor(t: TestCase) -> void:
	t.begin("MOD-469 · 并列锚点（向外延伸）：被压件 1 格在 (2,2)，2 格长条左右都能伸；原实现先让成品第一格压在它上面（往右伸），不是最左上")
	var out := _def("m469_pair", ["11"])
	var board := GridInventory.new(Vector2i(5, 5), 1)
	var one := _put(board, _def("m469_dot", ["1"]), Vector2i(2, 2))
	var c := F.check(board, _free(board, [one]), out)
	t.eq(c["kind"], "cover", "并集只有 1 格，落不进")
	var r0: Array = c["cover"].filter(func(s): return int(s["rot"]) == 0).map(func(s): return s["origin"])
	t.eq(r0, [Vector2i(1, 2), Vector2i(2, 2)], "朝向 0 两个解")
	t.eq([c["covering"]["origin"], c["cover_top_left"]["origin"], c["covering_is_top_left"]], [Vector2i(2, 2), Vector2i(1, 2), false], "原实现取 (2,2)，最左上是 (1,2)")
	t.check(bool(c["ok"]), "仍是可行解，实放对上")


static func run_neighbors(t: TestCase) -> void:
	t.begin("MOD-469 · 邻格已占：右边堵住只能往左伸；四周全堵则无落点")
	var out := _def("m469_pair", ["11"])
	var board := GridInventory.new(Vector2i(5, 5), 1)
	var one := _put(board, _def("m469_dot", ["1"]), Vector2i(2, 2))
	_wall(board, [Vector2i(3, 2)])
	var c := F.check(board, _free(board, [one]), out)
	t.eq([c["covering"]["origin"], c["covering"]["rot"], c["ok"]], [Vector2i(1, 2), 0, true], "右边占了：往左")
	board = GridInventory.new(Vector2i(5, 5), 1)
	one = _put(board, _def("m469_dot", ["1"]), Vector2i(2, 2))
	_wall(board, [Vector2i(1, 2), Vector2i(3, 2), Vector2i(2, 1), Vector2i(2, 3)])
	c = F.check(board, _free(board, [one]), out)
	t.eq([c["kind"], c["cover"].size(), c["ok"]], ["none", 0, true], "四邻全占：无落点")
	t.eq(c["replay"], {}, "无落点不实放")


static func run_edge(t: TestCase) -> void:
	t.begin("MOD-469 · 边界：被压件在右下角，2 格长条只能往左或往上伸")
	var out := _def("m469_pair", ["11"])
	var board := GridInventory.new(Vector2i(4, 3), 1)
	var one := _put(board, _def("m469_dot", ["1"]), Vector2i(3, 2))
	var c := F.check(board, _free(board, [one]), out)
	var all: Array = c["cover"].map(func(s): return [s["rot"], s["origin"]])
	t.eq(all, [[0, Vector2i(2, 2)], [1, Vector2i(3, 1)], [2, Vector2i(2, 2)], [3, Vector2i(3, 1)]], "每个朝向只剩向内的一个")
	t.eq([c["covering"], c["ok"]], [{"origin": Vector2i(2, 2), "rot": 0}, true], "首选朝向 0 往左")


static func run_untouched(t: TestCase) -> void:
	t.begin("MOD-469 · 原盘不动：核前后快照一致，实放在复制盘上")
	var out := _def("m469_notch", ["01", "11"])
	var board := GridInventory.new(Vector2i(6, 5), 1)
	_wall(board, [Vector2i(0, 0), Vector2i(5, 4)])
	var sq := _put(board, _def("m469_sq", ["11", "11"]), Vector2i(2, 1))
	var freed := _free(board, [sq])
	var snap := F.snapshot(board)
	var c := F.check(board, freed, out)
	t.eq(F.snapshot(board), snap, "原盘没变")
	t.eq([c["replay"]["placed"], c["replay"]["same"], board.item_count()], [true, true, 2], "复制盘放得下、格子一致；原盘仍只有两件堵格")
