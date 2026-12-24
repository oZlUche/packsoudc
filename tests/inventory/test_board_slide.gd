extends RefCounted
## MAP07-A 背包滑动的位置：最多两格、碰到东西和边就停、从最低的先挪；塞满、只空一格、异形物、跨包物、根须、护送夹袋、钉住的都对得上；原来那块一格不动。


static func _def(id: String, rows: Array, tags: Array[StringName] = [], bag := false) -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.shape = ItemShape.from_ascii(rows)
	d.tags = tags
	d.is_bag = bag
	return d


## 按图摆一块棋盘：每个字母是一件，`.` 空着。[param bags] 同样写法，每个字母一只包
static func _board(rows: Array, bags: Array) -> GridInventory:
	var g := GridInventory.new(Vector2i((bags[0] as String).length(), bags.size()), 1, true)
	for m in [[bags, true], [rows, false]]:
		for key: String in _letters(m[0]):
			g.place(ItemInstance.create(_def(key, _cut(m[0], key), [], m[1]), 0), _corner(m[0], key), 0)
	return g


static func _letters(rows: Array) -> Array[String]:
	var out: Array[String] = []
	for row: String in rows:
		for ch in row:
			if ch != "." and not out.has(ch):
				out.append(ch)
	return out


static func _corner(rows: Array, key: String) -> Vector2i:
	var at := Vector2i(99, 99)
	for y in rows.size():
		for x in (rows[y] as String).length():
			if rows[y][x] == key:
				at = Vector2i(mini(at.x, x), mini(at.y, y))
	return at


static func _cut(rows: Array, key: String) -> Array:
	var lo := _corner(rows, key)
	var hi := Vector2i.ZERO
	for y in rows.size():
		for x in (rows[y] as String).length():
			if rows[y][x] == key:
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	var out := []
	for y in range(lo.y, hi.y + 1):
		var line := ""
		for x in range(lo.x, hi.x + 1):
			line += "1" if rows[y][x] == key else "0"
		out.append(line)
	return out


static func _picture(g: GridInventory) -> Array:
	var out := []
	for y in g.size.y:
		var line := ""
		for x in g.size.x:
			var uid := g.cell_uid(Vector2i(x, y))
			line += "." if uid == GridInventory.EMPTY_UID else "*" if uid == GridInventory.ROOT_UID else String(g.get_item(uid).def.id)
		out.append(line)
	return out


static func _slides(t: TestCase, rows: Array, bags: Array, left: Array, right: Array, msg: String, setup: Callable = Callable()) -> void:
	var g := _board(rows, bags)
	if setup.is_valid():
		setup.call(g)
	var was := _picture(g)
	t.eq(_picture(BoardSlide.board_of(g, BoardSlide.LEFT, 2)), left, msg + " · 左倾")
	t.eq(_picture(BoardSlide.board_of(g, BoardSlide.RIGHT, 2)), right, msg + " · 右倾")
	t.check(BoardSlide.board_of(g, BoardSlide.FLAT, 2) == g, msg + " · 放平就是原来那块")
	t.eq(_picture(g), was, msg + " · 原来的不动")


static func run(t: TestCase) -> void:
	t.begin("MAP07-A 滑动：最多两格，碰到东西和边就停，形状、行、包都不变")
	_slides(t, ["...a..."], ["xxxxxxx"], [".a....."], [".....a."], "空行滑两格")
	_slides(t, [".a.b.c."], ["xxxxxxx"], ["ab.c..."], ["...a.bc"], "三件")
	_slides(t, ["aabbcc", "dddddd"], ["xxxxxx", "xxxxxx"], ["aabbcc", "dddddd"], ["aabbcc", "dddddd"], "塞满")
	_slides(t, ["ab.cd"], ["xxxxx"], ["abcd."], [".abcd"], "只空一格")
	_slides(t, [".aa.", ".a.b", ".aab"], ["xxxx", "xxxx", "xxxx"], ["aa..", "a.b.", "aab."], [".aa.", ".a.b", ".aab"], "异形物咬着走")
	_slides(t, ["..aa.."], ["xxxyyy"], ["aa...."], ["....aa"], "跨包物")
	_slides(t, ["..a..", "..a..", "....."], ["xxx..", "xxxyy", "..xyy"], ["a....", "a....", "....."], ["..a..", "..a..", "....."], "没有包的格是边")
	_slides(t, ["..a..."], ["xxxxxx"], ["*a...."], ["*...a."], "根须挡着", func(g: GridInventory) -> void: g.add_root(Vector2i(0, 0)))
	_slides(t, [".a.b."], ["xxxxx"], [".ab.."], [".a..b"], "钉住的不动，也挡着别人", func(g: GridInventory) -> void: g.get_item(g.cell_uid(Vector2i(1, 0))).set_stone(true))


static func run_bags(t: TestCase) -> void:
	t.begin("MAP07-A 滑动：不收它的包是边；护送夹袋里的能滑出去，外面的能滑进来；共用同一份状态")
	var g := GridInventory.new(Vector2i(6, 2), 1, true)
	var picky := _def("p", ["11", "11"], [], true)
	picky.bag_accept_tags = [&"remedy"] as Array[StringName]
	g.place(ItemInstance.create(picky, 0), Vector2i(0, 0), 0)
	g.place(ItemInstance.create(_def("x", ["11", "11"], [], true), 0), Vector2i(2, 0), 0)
	g.place(ItemInstance.create(load("res://data/items/escort_pouch.tres"), 0), Vector2i(4, 0), 0)
	var a := ItemInstance.create(_def("a", ["1"]), 0)
	var r := ItemInstance.create(_def("r", ["1"], [&"remedy"]), 0)
	var e := ItemInstance.create(_def("e", ["1"]), 0)
	t.check(g.place(a, Vector2i(3, 0), 0) and g.place(r, Vector2i(3, 1), 0) and g.place(e, Vector2i(5, 1), 0), "摆好")
	t.eq(_picture(BoardSlide.board_of(g, BoardSlide.LEFT, 2)), ["..a...", ".r.e.."], "左倾：不收的停在外面，收的进去；夹袋里的滑出来")
	var right := BoardSlide.board_of(g, BoardSlide.RIGHT, 2)
	t.eq(_picture(right), [".....a", "....re"], "右倾：滑进夹袋")
	t.eq(right.bag_of(a.uid), right.bag_at(Vector2i(5, 0)), "归到新的包")
	t.check(right.get_item(a.uid) != a and is_same(right.get_item(a.uid).state, a.state), "位置分开，状态是同一份")
	t.eq(BoardSlide.moved(g, BoardSlide.RIGHT, 2), {a.uid: 2, r.uid: 1}, "滑了几格")
	t.eq([a.origin, r.origin, e.origin], [Vector2i(3, 0), Vector2i(3, 1), Vector2i(5, 1)], "真背包不动")


## 给图上字母 [param key] 那件配上滑动规则
static func _holds(key: String, how: StringName) -> Callable:
	return func(g: GridInventory) -> void:
		for inst: ItemInstance in g.items():
			if inst.def.id == StringName(key):
				inst.def.slide_hold = how


static func run_rope(t: TestCase) -> void:
	t.begin("MAP07-E 油缆：它自己和贴边挨着的不滑，斜对角照滑；照开战前的位置算")
	_slides(t, ["..ra..."], ["xxxxxxx"], ["..ra..."], ["..ra..."], "横着挨", _holds("r", &"beside"))
	_slides(t, ["..a..", "..r..", "..b.."], ["xxxxx", "xxxxx", "xxxxx"], ["..a..", "..r..", "..b.."], ["..a..", "..r..", "..b.."], "上下挨", _holds("r", &"beside"))
	_slides(t, ["...a...", "..r....", "...b..."], ["xxxxxxx", "xxxxxxx", "xxxxxxx"], [".a.....", "..r....", ".b....."], [".....a.", "..r....", ".....b."], "斜对角照滑", _holds("r", &"beside"))
	_slides(t, ["..aa...", "...a...", "...r..."], ["xxxxxxx", "xxxxxxx", "xxxxxxx"], ["..aa...", "...a...", "...r..."], ["..aa...", "...a...", "...r..."], "大件只要有一格挨着", _holds("r", &"beside"))
	_slides(t, ["..r..a.."], ["xxxxxxxx"], ["..ra...."], ["..r....a"], "隔着的滑过来挨上，也挡得住", _holds("r", &"beside"))
	_slides(t, ["..rab..."], ["xxxxxxxx"], ["..rab..."], ["..ra..b."], "只拴挨着的，不往下传", _holds("r", &"beside"))


static func run_net(t: TestCase) -> void:
	t.begin("MAP07-E 货网：里面的不滑，外面的也滑不进去；跨着网边的算在网里")
	_slides(t, [".b..a...c"], ["xxxnnnyyy"], ["b...a.c.."], ["..b.a...c"], "网里网外", _holds("n", &"inside"))
	_slides(t, ["..aa.."], ["xxxnnn"], ["..aa.."], ["..aa.."], "跨着网边", _holds("n", &"inside"))
	_slides(t, ["..aa.."], ["xxxyyy"], ["aa...."], ["....aa"], "普通包照滑")
