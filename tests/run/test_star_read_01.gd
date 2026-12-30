## STAR-READ-01 星轨看得懂（docs/plans/2026-12-24-roads-you-can-build.md「三」）：空心星标的格子放上去一定成；标成补得上的，真有地方放、放了就成；
## 不是占星师的，头一次摆成之前什么都不给；每条线多打了多少算得对
extends RefCounted

const Astro := preload("res://tests/run/test_astro_more_01.gd")
const Lines := preload("res://tests/run/test_star_lines_01.gd")
const Items := preload("res://core/inventory/star_items.gd")
const LAYOUTS := 500


static func _strip(run: RunState) -> void:
	for it: ItemInstance in run.board.items():
		if not it.def.is_bag:
			run.board.remove(it.uid)


static func _has(run: RunState, id: String) -> bool:
	return StarHint.formed(run).any(func(h: Dictionary) -> bool: return h["id"] == id)


## 只占一格、算这种元素的头一件
static func _tiny(run: RunState, letter: String) -> StringName:
	for id: StringName in run.items.ids(true):
		var def := run.items.get_def(id)
		if not def.is_bag and def.cell_count() == 1 and Items.letter_of(def) == letter:
			return id
	return &""


## 真放一遍：有没有一种放法压住那一格就成
static func _really(run: RunState, it: ItemInstance, star: Dictionary) -> bool:
	for turn in 4:
		for c in it.def.cells_rotated(turn):
			if run.board.can_place_item(it, star["cell"] - c, turn) and run.board.place(it, star["cell"] - c, turn):
				var ok: bool = run.board.bag_of(it.uid) == star["plate"] and _has(run, star["id"])
				run.board.remove(it.uid)
				if ok:
					return true
	return false


static func run_random(t: TestCase) -> void:
	t.begin("随机 %d 种摆法：每颗空心星，三种认法的一格小件放上去都成；补得上的标得准" % LAYOUTS)
	var r := Astro._start(t, [])
	var small := {"A": [], "B": [], "C": [], "D": []}
	var pool: Array[ItemDef] = []
	for id: StringName in r.items.ids(true):
		var def := r.items.get_def(id)
		var letter := Items.letter_of(def)
		if def.is_bag or letter == "" or def.shape == null:
			continue
		pool.append(def)
		if def.cell_count() == 1:
			small[letter].append(def)
	pool.sort_custom(func(a: ItemDef, b: ItemDef) -> bool: return String(a.id) < String(b.id))
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	var seen := {"stars": 0, "turn": 0, "borrow": 0, "god": 0, "fits": 0, "wrong": []}
	for i in LAYOUTS:
		_strip(r)
		var borrow := i % 4 == 1
		var god := i % 4 == 2
		LevelModule.of(r).taken[String(StarColumns.BORROW)] = int(borrow)
		LevelModule.of(r).taken[String(StarGods.GOD)] = int(god)
		if borrow:
			r.board.place(ItemInstance.create(pool[rng.randi() % pool.size()]), Vector2i(4, 0))
		if i % 5 == 0 or god:     # 照一条次序摆，空出一枚
			var order: String = StarHint.known(r)[rng.randi() % StarHint.known(r).size()]
			var skip := rng.randi() % order.length()
			for x in order.length():
				if x != skip:
					r.board.place(ItemInstance.create(small[order[x]][0]), Vector2i(mini(x, 3), int(x == 4)))
		for n in rng.randi_range(1, 5):
			var def: ItemDef = pool[rng.randi() % pool.size()]
			if rng.randf() < 0.6:
				var row: Array = small[StarHint.LETTERS[rng.randi() % 4]]
				if not row.is_empty():
					def = row[rng.randi() % row.size()]
			var it := ItemInstance.create(def)
			var at := Vector2i(rng.randi() % 4, 0) if n < 4 else Vector2i(3, 1)
			if r.board.can_place_item(it, at, 0):
				r.board.place(it, at, 0)
		var tried := ItemInstance.create(pool[rng.randi() % pool.size()])
		for star in StarHint.near(r):
			seen["stars"] += 1
			seen["turn"] += int(star["cell"] == Vector2i(3, 1))
			seen["borrow"] += int(borrow and not StarColumns.tail(r, star["plate"]).is_empty())
			seen["god"] += int(god and StarGods.ORDERS.has(star["id"]))
			for def: ItemDef in small[star["letter"]]:
				var it := ItemInstance.create(def)
				if not r.board.place(it, star["cell"], 0) or not _has(r, star["id"]):
					seen["wrong"].append([i, star, def.id])
				r.board.remove(it.uid)
			var says := StarHint.fills(r, tried, star)
			seen["fits"] += int(says)
			if says != _really(r, tried, star) and says:
				seen["wrong"].append([i, star, tried.def.id, "fits"])
	t.eq(seen["wrong"], [], "没有标错的")
	t.check(seen["stars"] > 300 and seen["turn"] > 5 and seen["borrow"] > 20 and seen["god"] > 5 and seen["fits"] > 20, "都碰到了：%s" % seen)
	t.check(small.keys().all(func(l: String) -> bool: return not small[l].is_empty()), "四种都有一格的小件")
	Astro._end(r)


static func run_nearest(t: TestCase) -> void:
	t.begin("最多画两颗，离成形最近的在前；拐弯那一格和借星各一次；说明里三段各归各的")
	var r := Astro._start(t, [])
	var hint := StarHint.watching(r)
	t.eq(hint.stars(), [] as Array[Dictionary], "空盘什么都不画")
	for x in 4:
		Astro._put(t, r, _tiny(r, "ABCD"[x]), Vector2i(x, 0))
	var star: Dictionary = hint.stars()[0]
	t.eq([star["id"], star["cell"], star["letter"], star["at"]], ["ABCDA", Vector2i(3, 1), "A", 4], "五枚的差拐弯那格一枚地")
	t.check(hint.stars().size() <= StarHint.SHOWN, "不超过两颗")
	var stone := ItemInstance.create(r.items.get_def(_tiny(r, "A")))
	var drug := ItemInstance.create(r.items.get_def(Lines.OF["B"]))
	t.eq([hint.fits(stone), hint.fits(drug)], [[0] as Array[int], [] as Array[int]], "地补得上，水补不上")
	r.board.place(stone, Vector2i(3, 1))
	var page := StarHint.page(r)
	t.eq([page[0].map(func(h: Dictionary) -> String: return h["id"]), page[2].has("ABCDA")], [["ABCDA"], false], "成了的只在第一段")
	t.eq(page[0].size() + page[1].size() + page[2].size(), StarHint.Numbers.IDS.size(), "三段加起来一条不多、一条不少")
	_strip(r)
	LevelModule.of(r).taken[String(StarColumns.BORROW)] = 1
	Astro._put(t, r, &"bandage", Vector2i(4, 0))
	t.check(hint.stars().any(func(s: Dictionary) -> bool: return s["id"] == "BB"), "借来的水在线尾，盘里再差一枚水")
	r.star_core.set_enabled("BB", false)
	t.check(not StarHint.near(r).any(func(s: Dictionary) -> bool: return s["id"] == "BB"), "停用的不标")
	r.star_core.set_enabled("BB", true)
	Astro._end(r)


static func run_hidden(t: TestCase) -> void:
	t.begin("别的角色：摆成之前不给看，碰巧摆成一次以后一直给")
	var r := Astro._start(t, [])
	r.character_id = &"marcus"
	r.meta = MetaState.new()
	Astro._put(t, r, &"bandage", Vector2i(0, 0))
	var hint := StarHint.watching(r)
	t.eq([StarHint.learned(r), hint.stars().size(), StarHint.near(r).is_empty()], [false, 0, false], "差一枚，但是不画")
	var second := Astro._put(t, r, &"bandage", Vector2i(1, 0))
	t.check(StarHint.learned(r), "摆成了")
	r.board.remove(second)
	t.eq([StarHint.learned(r), hint.stars().size()], [true, 1], "拆掉以后也看得见")
	Astro._end(r)


static func run_share(t: TestCase) -> void:
	t.begin("出了多少力：蓄燃多打的那一截、接力追加的整下、细流回的命")
	var res := Lines._fight(Lines._me([["CC", {}]]))
	var m := DamageMeter.of_result(res)
	var hits := Lines._hits(res)
	var want := 0
	for e: BattleEvent in res.log:
		if e.name == BattleEvent.DAMAGE and e.side == 1:
			var lit := Lines._lit(res, "CC").any(func(l: BattleEvent) -> bool: return l.time == e.time and l.get_int(&"target") == e.get_int(&"uid"))
			want += roundi((e.get_int(&"amount") + e.get_int(&"absorbed")) * 40.0 / 140.0) if lit else 0
	t.check(want > 0 and absi(int(m.stars["CC"]["damage"]) - want) <= hits.size() * 2, "蓄燃 %d，照每下的四成倒算 %d" % [m.stars["CC"]["damage"], want])
	t.eq(m.stars["CC"]["times"], Lines._lit(res, "CC").size(), "次数")
	t.eq(m.total, m.kind_total(DamageMeter.ITEM) + m.kind_total(DamageMeter.REACTION) + m.kind_total(DamageMeter.EFFECT), "不另加进合计")
	var plain := DamageMeter.of_result(Lines._fight(Lines._me()))
	var again := DamageMeter.of_result(Lines._fight(Lines._me([["ADCBA", {}]])))
	t.check(int(again.stars["ADCBA"]["damage"]) > 0 and absi(again.total - plain.total - int(again.stars["ADCBA"]["damage"])) <= again.total / 50.0, "接力：%d，两场相差 %d" % [again.stars["ADCBA"]["damage"], again.total - plain.total])
	t.eq([plain.stars, plain.to_dict(func(_k: StringName, key: Variant) -> String: return str(key)).has("stars")], [{}, false], "没有星轨的场次不多写")
	var grid := GridInventory.new(Vector2i(8, 6), 1, false)
	grid.place(ItemInstance.create_preview(TestSupport.load_content().items.get_def(&"knife"), 0, 1), Vector2i.ZERO)
	var foe := BattleCompiler.compile_board(grid, CombatantBaseline.with_hp(3000.0))
	var healed := DamageMeter.of_result(Lines._fight(Lines._me([["BB", {}]]), 12.0, foe))
	t.check(int(healed.stars.get("BB", {}).get("heal", 0)) > 0, "细流回的命")
	for id: String in ["CDC", "DCD", "ABCDA", "CABDC", "CDBAC"]:
		var one := DamageMeter.of_result(Lines._fight(Lines._me([[id, {"C": 1}]]), 20.0))
		t.check(int(one.stars.get(id, {}).get("damage", 0)) > 0 and int(one.stars[id]["damage"]) < one.total, "%s 有份：%s" % [id, one.stars.get(id)])


static func run_root_on_line(t: TestCase) -> void:
	t.begin("CHK-1225-131 · 根须长在星轨仪的线上：当空着，照样读得出线")
	var r := Astro._start(t, [])
	var plate: ItemInstance = r.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"star_ruler")[0]
	r.board.place(ItemInstance.create(r.items.get_def(_tiny(r, "A"))), Vector2i(0, 0))
	var before: Variant = StarGods.own_lines(r)
	var load_ := r.carry_capacity()
	t.check(r.board.bag_at(Vector2i(2, 0)) == plate.uid and r.board.add_root(Vector2i(2, 0)), "长了一格")
	t.eq(str(StarGods.own_lines(r)), str(before), "读出来的和没长时一样")
	t.eq(r.carry_capacity(), load_, "负重上限不变")
