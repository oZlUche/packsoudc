## STAR-TUNE-01（docs/plans/2026-12-24-star-lines.md「第一轮实测以后的加强」）：不带元素的武器看轻重算火、算风；
## 经尺读完上排拐下去一格，只给五枚的线用；以前成形的线一条不少
extends RefCounted

const Astro := preload("res://tests/run/test_astro_more_01.gd")
const Bags := preload("res://tests/run/test_star_opening.gd")
const Core := preload("res://core/run/star_core_state.gd")
const Grid := preload("res://core/run/star_grid.gd")
const Items := preload("res://core/inventory/star_items.gd")
## 磨刀石两格，别的一格
const PIECE := {"A": &"whetstone", "B": &"bandage", "C": &"steam_vent", "D": &"swift_darts"}


static func run_weight(t: TestCase) -> void:
	t.begin("轻重：3 重以下算风，更重的算火；带元素的、名单上的、盾照旧")
	var db := TestSupport.load_content().items as ItemDatabase
	for row: Array in [[&"antler_pike", "C"], [&"broadsword", "C"], [&"pruning_knife", "D"], [&"belaying_pin", "D"], [&"foreman_pick", "C"], [&"shortbow", "C"], [&"poisoned_knife", "C"],
		[&"shortsword", "D"], [&"knife", "D"], [&"frost_wand", "B"], [&"kite_shield", "A"]]:
		var def := db.get_def(row[0])
		t.eq(Items.letter_of(def), row[1], "%s：%d 重" % [row[0], ItemWeight.of(def)])
	var blade := db.get_def(&"broadsword").duplicate() as ItemDef
	for row: Array in [[8, "C"], [4, "C"], [3, "D"]]:
		blade.id = &"plain_blade"
		blade.weight = row[0]
		t.eq(Items.letter_of(blade), row[1], "%d 重" % row[0])
	blade.weight = 8
	blade.tags = [&"weapon", &"ice", &"fire"] as Array[StringName]
	t.eq(Items.letter_of(blade), "", "两种元素：不落到轻重那一条")
	blade.tags = [&"trinket"] as Array[StringName]
	t.eq(Items.letter_of(blade), "", "不是武器：不看轻重")


static func run_kept(t: TestCase) -> void:
	t.begin("旧摆法：两种旧认法下成形的线，现在一条不少，也没有变短")
	var db := TestSupport.load_content().items as ItemDatabase
	var core := Core.new()
	core.borrow(1)
	var pool: Array[StringName] = [&"whetstone", &"round_shield", &"bandage", &"salve", &"knife", &"antidote_kit", &"flame_fang", &"frost_fang", &"ember_box", &"broadsword", &"pruning_knife", &"short_knife", &"poisoned_knife", &"mine_mattock"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var seen := [0, 0]
	var cut := [0, 0]
	for n in 1500:
		var g := GridInventory.new(Vector2i(4, 5), RunState.BOARD_ID, true)
		var bag := Bags._bag(4, 2)
		g.place(bag, Vector2i.ZERO)
		for x in 4:
			var it := ItemInstance.create(db.get_def(pool[rng.randi_range(0, pool.size() - 1)]))
			if g.can_place_item(it, Vector2i(x, 0), 0):
				g.place(it, Vector2i(x, 0))
		var line: Dictionary = Grid.read(g, bag.uid, "ruler", core.elements, {})[0]
		for i in 2:
			var was: Dictionary = core._match(line["before"][i] if line.has("before") else line, core.recipes, g)
			if was.is_empty():
				continue
			seen[i] += 1
			cut[i] += int(Core._length(core._match(line, core.recipes, g)) < Core._length(was))
			t.check(Core._length(core.match_line(line, core.recipes, g)) >= Core._length(was), "%s → %s" % [was["id"], line["text"]])
	t.check(seen.min() > 50 and cut.min() > 0, "两种旧认法成形的 %s 条，其中 %s 条中间夹了后来才认得的" % [seen, cut])


static func run_turn(t: TestCase) -> void:
	t.begin("拐弯：占星师的星轨仪不用借星，第五枚放在最右边那格的正下方就读得到；四枚以下只读上排")
	var r := Astro._start(t, [])
	for order: String in ["ABCDA", "ADCBA"]:
		_lay(t, r, order.left(4), order[4])
		t.eq(_ids(r), [order], order)
		t.eq(r.compile_player(true).stars.lines[0]["uids"].size(), 5, "五件都亮")
		t.check(StarLinesFill.laid_out(r).has(order), "开关里有它")
	_lay(t, r, "ADB", "D")
	t.eq(_ids(r), [], "四枚的线不拐弯")
	_lay(t, r, "BAC", "B")
	t.eq(_ids(r), [], "三枚的也不拐")
	_lay(t, r, "BBAC", "B")
	var line: Dictionary = r.compile_player(true).stars.lines[0]
	t.eq([line["id"], line["extra"]], ["BB", {}], "拐弯那枚不给短线加成")
	_lay(t, r, "ABCD", "A")
	r.star_core.set_enabled("ABCDA", false)
	t.eq(_ids(r), [], "停用就不读")
	r.star_core.set_enabled("ABCDA", true)
	Astro._end(r)
	t.begin("借星接在拐弯以后；拐弯那格放着用不上的，照旧只读上排加借来的那一枚")
	r = Astro._start(t, [StarColumns.BORROW])
	_lay(t, r, "BABC", "D")
	Astro._put(t, r, PIECE["A"], Vector2i(4, 0))
	t.eq(_ids(r), ["ABCDA"], "水 地水火 风 地：后五枚成线")
	_lay(t, r, "ABCD", "C")
	Astro._put(t, r, PIECE["A"], Vector2i(4, 0))
	t.eq(_ids(r), ["ABCDA"], "拐弯那枚是火：跳过它")
	Astro._end(r)


static func _lay(t: TestCase, r: RunState, top: String, turn: String) -> void:
	for it: ItemInstance in r.board.items():
		if not it.def.is_bag:
			r.board.remove(it.uid)
	for x in top.length():
		Astro._put(t, r, PIECE[top[x]], Vector2i(x, 0))
	Astro._put(t, r, PIECE[turn], Vector2i(2, 1) if turn == "A" else Vector2i(3, 1), 1 if turn == "A" else 0)


static func _ids(r: RunState) -> Array:
	var spec := r.compile_player(true)
	return spec.stars.lines.map(func(l: Dictionary) -> String: return l["id"]) if spec.stars != null else []


static func run_drawn(t: TestCase) -> void:
	t.begin("弯线画在哪两格：跟着盘转")
	var c := TestSupport.load_content()
	var g := GridInventory.new(Vector2i(6, 6), RunState.BOARD_ID, true)
	var bag := ItemInstance.create(c.items.get_def(&"bag_star_ruler"))
	t.check(g.place(bag, Vector2i(1, 1), 0), "横放")
	t.eq(Grid.turn_of(bag, "ruler"), [Vector2i(4, 1), Vector2i(4, 2), Vector2i.RIGHT], "右上到右下，往右鼓")
	g.remove(bag.uid)
	t.check(g.place(bag, Vector2i(1, 1), 1), "竖放")
	var turn := Grid.turn_of(bag, "ruler")
	t.eq([(turn[1] - turn[0]).length_squared(), bag.cells().has(turn[0] - bag.origin), bag.cells().has(turn[1] - bag.origin)], [1, true, true], "还在盘上，两格相邻")
	t.eq(Grid.turn_of(bag, "fork"), [], "别的型号不拐")
