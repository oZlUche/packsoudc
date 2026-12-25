## 跨在几只包上的东西算哪只包的（作者 12-24：穿带改成默认效果）：压得最多的那只，一样多算上面的，再一样算左边的。
## 什么形状、几只包都行；只算一处；换个地方、存读都不用重新弄；自有规矩的包不收
extends RefCounted

const Fold := preload("res://tests/ui/test_tech_fold_01.gd")
const EMPTY := GridInventory.EMPTY_UID


static func _item(cells: Array, id: String = "pole", w: int = 4) -> ItemInstance:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.shape = ItemShape.new()
	d.shape.cells.assign(cells.map(func(c: Array) -> Vector2i: return Vector2i(c[0], c[1])))
	d.weight = w
	return ItemInstance.create(d)


## 两只包左右贴着：[棋盘, 左包 (0,0), 右包]
static func _pair(left: StringName = &"bag_leather", right: StringName = &"bag_leather") -> Array:
	var got := Fold._board(Fold._db(), left, Vector2i.ZERO)
	var r := ItemInstance.create(Fold._db().get_def(right))
	(got[0] as GridInventory).place(r, Vector2i((got[1] as ItemInstance).def.shape.size_rotated(0).x, 0), 0)
	return got + [r]


static func run_most(t: TestCase) -> void:
	t.begin("跨着两只包：压得多的那只；挪一格就跟着换；整件在里面的照旧；格子上它还是跨着的")
	var p := _pair()
	var g: GridInventory = p[0]
	var a: ItemInstance = p[1]
	var b: ItemInstance = p[2]
	var pole := _item([[0, 0], [1, 0], [2, 0]])
	for row: Array in [[0, a], [1, a], [2, b], [3, b]]:
		t.check(g.place(pole, Vector2i(row[0], 0), 0), "放在第 %d 列" % row[0])
		var other: ItemInstance = b if row[1] == a else a
		t.eq([g.bag_of(pole.uid), g.contents_of((row[1] as ItemInstance).uid), g.contents_of(other.uid)],
			[(row[1] as ItemInstance).uid, [pole.uid] as Array[int], [] as Array[int]], "只算一处")
		g.remove(pole.uid)
	g.place(pole, Vector2i(1, 0), 0)
	var said := UiText.t("tip.across") % Names.of_item(a)
	t.check(String(ItemTooltip.describe_full(pole, g)["text"]).contains(said), "悬浮窗写算在哪只包里")
	t.eq([g.whole_in(pole.uid), g.packed_in(a.uid), g.straddlers_of(a.uid)], [EMPTY, [] as Array[int], [pole.uid] as Array[int]], "拿起包只带走整件在里面的")
	var back := GridInventory.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())), Fold._db())
	t.check(back != null, "存读")


static func run_ties(t: TestCase) -> void:
	t.begin("一样多：算上面的，再一样算左边的；和先放哪只包无关；L 形、方块、三只包都行")
	var db := Fold._db()
	for flip: bool in [false, true]:
		var g := GridInventory.new(Vector2i(8, 8), 1, true)
		var spots := {"tl": Vector2i(0, 0), "tr": Vector2i(3, 0), "bl": Vector2i(0, 3), "br": Vector2i(3, 3)}
		var bags := {}
		var order := spots.keys()
		if flip:
			order.reverse()
		for k: String in order:
			bags[k] = ItemInstance.create(db.get_def(&"bag_leather"))
			t.check(g.place(bags[k], spots[k], 0), "包 %s" % k)
		for row: Array in [
				[[[0, 0], [1, 0]], Vector2i(2, 0), "tl", "左右各一格：左"],
				[[[0, 0], [0, 1]], Vector2i(1, 2), "tl", "上下各一格：上"],
				[[[0, 0], [1, 0], [0, 1], [1, 1]], Vector2i(2, 2), "tl", "方块压着四只：左上"],
				[[[1, 0], [0, 1]], Vector2i(2, 2), "tr", "右上、左下各一格：先看上"],
				[[[0, 0], [0, 1], [1, 1]], Vector2i(2, 2), "tl", "L 形压着三只，各一格"],
				[[[0, 0], [0, 1], [1, 1], [2, 1]], Vector2i(2, 2), "br", "L 形压着三只，右下两格"]]:
			var it := _item(row[0])
			t.check(g.place(it, row[1], 0), row[3])
			t.eq(g.bag_of(it.uid), (bags[row[2]] as ItemInstance).uid, row[3])
			g.remove(it.uid)


static func run_bonus(t: TestCase) -> void:
	t.begin("吃它的加成：压着百宝囊多的那半重量减半，挪到另一只多就不减")
	var p := _pair(&"treasure_satchel")
	var g: GridInventory = p[0]
	var edge := (p[1] as ItemInstance).def.shape.size_rotated(0).x
	var ore := _item([[0, 0], [1, 0], [2, 0]], "bar", 10)
	t.check(g.place(ore, Vector2i(edge - 2, 0), 0), "两格在百宝囊")
	t.eq(ItemWeight.of_in(ore, g), 5, "减半")
	g.remove(ore.uid)
	t.check(g.place(ore, Vector2i(edge - 1, 0), 0), "一格在百宝囊")
	t.eq(ItemWeight.of_in(ore, g), 10, "不减")


static func run_shut_out(t: TestCase) -> void:
	t.begin("自有规矩的包不收跨着的：压得再多也算另一只；两只都不收就哪只都不算")
	var db := Fold._db()
	for id: StringName in [&"mirror_pack", &"rift_bag", &"shuttle_case", &"well_bag", &"sacrifice_box"]:
		t.check(not BagStrap.bag_def_ok(db.get_def(id)), "%s 不收" % id)
	for id: StringName in [&"bag_leather", &"bag_small", &"treasure_satchel", &"fanny_pack", &"checker_bag", &"lone_king_pack"]:
		t.check(BagStrap.bag_def_ok(db.get_def(id)), "%s 收" % id)
	var g := GridInventory.new(Vector2i(10, 8), 1, true)
	var odd := ItemInstance.create(db.get_def(&"mirror_pack"))
	var plain := ItemInstance.create(db.get_def(&"bag_leather"))
	g.place(odd, Vector2i.ZERO, 0)
	var w := odd.def.shape.size_rotated(0).x
	g.place(plain, Vector2i(w, 0), 0)
	var pole := _item([[0, 0], [1, 0], [2, 0]])
	t.check(g.place(pole, Vector2i(w - 2, 0), 0), "两格在镜面背囊")
	t.eq(g.bag_of(pole.uid), plain.uid, "算皮革包的")
