extends RefCounted
## HIDDEN-06 根下人家：几格老根开门、只给提示、开不了的点；五件的来源、摆法、几刀拿得到；砍一刀、露一半拿不走、
## 行动钟只剩 1 点、修枝刀多一刀；走了就合上；存读不反悔、坏档当没有；别的图没有

const S := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/run/test_map06_roots.gd")
const PREFIX := "root_house"
const SEEDS := 200


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("tangled_wood", ["characters", "events", "loadouts", "difficulties", "carry"])


static func _start(c: TestSupport.Content, seed_ := 1) -> RunState:
	var f := S.flow(c, PREFIX)
	f.meta.grant_unlock(&"main:tangled_wood")
	var rs := f.begin(c.chapter, null, seed_)
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	rs.hunters = null
	return rs


static func _copy(r: RunState) -> RunState:
	return RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, r.items, r.enemies, r.sets)


## 背包里长一片 [param n] 格老根，再拔掉
static func _pull(rs: RunState, n: int, age := 6) -> Dictionary:
	var bag := R._clear(rs)
	for c in bag.slice(0, n):
		rs.board.add_root(c, age)
	return RootModule.of(rs).pull(bag[0])


## 直接开好一间，人在里面
static func _inside(rs: RunState) -> void:
	_pull(rs, 5)
	RootHouse.enter(rs)


static func run_open(t: TestCase) -> void:
	t.begin("HIDDEN-06 · 5 格老根露出洞口；3、4 格只给提示；2 格、没老的什么都没有；每局一次")
	var c := _content()
	var rs := _start(c)
	t.check(not rs.to_dict().has("root_house") and RootHouse.pulled(rs, 2) == &"", "没开之前存档不多键")
	t.eq(R._clear(rs).size() >= 5, true, "包够大")
	t.eq(_pull(rs, 2)["house"], &"", "2 格")
	t.eq([_pull(rs, 3)["house"], _pull(rs, 4)["house"], rs.root_house.is_empty()], [&"hint", &"hint", true], "3、4 格：提示")
	t.eq([_pull(rs, 6, 2)["house"], rs.root_house.is_empty()], [&"", true], "6 格都没老：不算")
	var out := _pull(rs, 5)
	t.eq([out["house"], out["knots"], out["ok"]], [&"open", 1, true], "5 格：露出洞口，根结照给")
	t.eq([int(rs.root_house.node), RootHouse.can_enter(rs), RootHouse.inside(rs)], [rs.travel.current_id, true, false], "开在脚下")
	var was := rs.root_house.duplicate(true)
	t.eq([_pull(rs, 5)["house"], rs.root_house], [&"", was], "这一局不再有第二个")
	rs = _start(c)
	rs.current_node().type = &"core"
	t.eq([RootHouse.pulled(rs, 5), rs.root_house.is_empty()], [&"hint", true], "首领点：只给提示")
	rs.current_node().type = &"extract"
	t.eq([RootHouse.pulled(rs, 7), rs.root_house.is_empty()], [&"hint", true], "撤离点：只给提示")
	rs.current_node().type = &"rest"
	var bag := R._clear(rs)
	for p in bag.slice(0, 5):
		rs.board.add_root(p, 6)
	t.eq([RootModule.of(rs).pull_all()["house"], RootHouse.can_enter(rs)], [&"open", true], "休息点一次拔光也算")
	S.cleanup(PREFIX)


static func run_grow(t: TestCase) -> void:
	t.begin("HIDDEN-06 · 一路不拔的进得去；够 3 格老根就拔的进不去")
	var c := _content()
	for patient: bool in [true, false]:
		var rs := _start(c)
		R._clear(rs)
		var m := RootModule.of(rs)
		var opened := -1
		for step in c.chapter.step_limit:
			R._step(rs)
			for one: Array[Vector2i] in m.clusters():
				var old := one.filter(m.is_old).size()
				if opened < 0 and old >= (RootHouse.OPEN_OLD if patient else RootHouse.HINT_OLD):
					if m.pull(one[0]).get("house", &"") == &"open":
						opened = step + 1
		print("HIDDEN-06 %s：第 %d 步开门（一局 %d 步）" % ["一路养着" if patient else "够换就拔", opened, c.chapter.step_limit])
		t.eq(opened > 0, patient, "一路养着" if patient else "够换就拔")
	S.cleanup(PREFIX)


static func run_lay(t: TestCase) -> void:
	t.begin("HIDDEN-06 · %d 个种子：五件、都在地板里、不重叠、单独挖不超过 5 刀、5 刀最多拿四件" % SEEDS)
	var rs := _start(_content())
	var most := {}
	var worth := 0.0
	var haul := 0.0
	var tiers := {}
	var bad: Array[String] = []
	for s in SEEDS:
		rs.run_seed = 5000 + s
		var items: Array = RootHouse._make(rs, 0)["items"]
		var taken := {}
		var sets: Array = []
		for one: Dictionary in items:
			var cells := RootHouse.cells_of(rs, one)
			sets.append(cells)
			for p in cells:
				if taken.has(p) or not Rect2i(Vector2i.ZERO, RootHouse.SIZE).has_point(p):
					bad.append("%d 重叠或出界" % s)
				taken[p] = true
			if not RootHouse.coverable(cells, RootHouse.CUTS):
				bad.append("%d %s 单独也挖不出" % [s, one.id])
			var def := rs.items.get_def(StringName(String(one.id)))
			if int(one.n) == 1:
				tiers[def.rarity] = int(tiers.get(def.rarity, 0)) + 1
				if def.rarity < int(RootHouse.FLOOR[[&"armor", &"guard", &"weapon", &"", &"trinket"][items.find(one)]]):
					bad.append("%d %s 稀有度不够" % [s, one.id])
			worth += ItemValue.of(def) * int(one.n)
		if items.size() != 5 or String(items[3].id) != "root_knot" or int(items[3].n) != 2:
			bad.append("%d 不是五件" % s)
		var best := 0
		var rich := 0
		for sub in range(1, 1 << sets.size()):
			var need: Array = []
			var n := 0
			var value := 0
			for i in sets.size():
				if sub & (1 << i):
					need.append_array(sets[i])
					n += 1
					value += ItemValue.of(rs.items.get_def(StringName(String(items[i].id)))) * int(items[i].n)
			if (n > best or value > rich) and RootHouse.coverable(need, RootHouse.CUTS):
				best = maxi(best, n)
				rich = maxi(rich, value)
		haul += rich
		most[best] = int(most.get(best, 0)) + 1
	t.eq(bad, [] as Array[String], "全部合规")
	t.check(not most.has(5) and int(most.get(4, 0)) > SEEDS * 0.8, "5 刀最多拿几件：%s" % [most])
	print("HIDDEN-06 5 刀最多拿几件 %s　稀有度 %s　五件平均值 %.0f　最好拿法平均 %.0f" % [most, tiers, worth / SEEDS, haul / SEEDS])
	t.check(haul / SEEDS >= 300.0 and haul / SEEDS <= 400.0, "最好拿法平均 300～400：%.0f" % (haul / SEEDS))
	S.cleanup(PREFIX)


static func run_cut(t: TestCase) -> void:
	t.begin("HIDDEN-06 · 砍一刀：扣 1 点行动钟、清 2×2；露一半拿不走，全露出来落到地上；砍完不能再砍")
	var rs := _start(_content())
	_inside(rs)
	# 自己摆一间：1×2 的两块根结在左上，别的挪开
	rs.root_house.items = [{"id": "root_knot", "n": 2, "x": 1, "y": 0, "rot": 0, "got": false}] as Array[Dictionary]
	t.check(rs.in_hideout() and not RootModule.of(rs).can_pull(), "人在屋里：大图上的事都停着")
	t.check(not RootHouse.can_cut(rs, Vector2i(5, 0)) and not RootHouse.can_cut(rs, Vector2i(-1, 0)) and not RootHouse.can_cut(rs, Vector2i(0, 4)) and RootHouse.can_cut(rs, Vector2i(4, 3)), "2×2 不能伸出地板，可以贴边")
	var clock: int = rs.travel.clock.total
	var ground := rs.storage.items().size()
	t.eq(RootHouse.cut(rs, Vector2i(0, 0)), [] as Array[ItemInstance], "只露一半：拿不走")
	t.eq([rs.travel.clock.total - clock, RootHouse.cuts_left(rs), RootHouse.shown(rs, rs.root_house.items[0]), (rs.root_house.open as Array).size()], [1, 4, 1, 4], "一刀 1 点，清 4 格")
	t.check(not RootHouse.can_cut(rs, Vector2i(0, 0)), "砍过的地方不能白砍")
	var again := _copy(rs)
	t.eq([again.root_house, RootHouse.inside(again)], [rs.root_house, true], "存读后地板一样，人还在里面")
	t.eq(RootHouse.cut(rs, Vector2i(1, 0)).map(func(i: ItemInstance) -> StringName: return i.def.id), [&"root_knot", &"root_knot"], "重叠着砍，全露出来")
	t.eq([rs.storage.items().size() - ground, rs.root_house.items[0].got], [2, true], "两块都落到地上")
	for at in [Vector2i(4, 0), Vector2i(4, 2), Vector2i(0, 3)]:
		t.check(RootHouse.can_cut(rs, at), "还能砍")
		RootHouse.cut(rs, at)
	t.eq([RootHouse.cuts_left(rs), RootHouse.can_cut(rs, Vector2i(2, 2)), rs.travel.clock.total - clock], [0, false, 5], "五刀砍完")
	R._clear(rs)
	t.check(rs.board.try_add(ItemInstance.create(rs.items.get_def(&"pruning_knife"))), "带上修枝刀")
	t.eq([RootHouse.cuts_left(rs), RootHouse.can_cut(rs, Vector2i(2, 2))], [1, true], "多一刀")
	RootHouse.cut(rs, Vector2i(2, 2))
	t.eq([RootHouse.cuts_left(rs), _copy(rs).root_house], [0, rs.root_house], "六刀的存档也认")
	t.check(RootHouse.leave(rs) and not RootHouse.inside(rs) and not RootHouse.can_enter(rs) and not RootHouse.enter(rs), "走了就合上")
	t.eq(_copy(rs).root_house, rs.root_house, "合上以后读档不反悔")
	S.cleanup(PREFIX)


static func run_last_tick(t: TestCase) -> void:
	t.begin("HIDDEN-06 · 行动钟只剩 1 点：砍得了这一刀，这一局随后正常结束")
	var rs := _start(_content())
	_inside(rs)
	var cd := CountdownModule.of(rs)
	rs.travel.clock.total += cd.left() - 1
	t.eq([cd.left(), rs.is_over()], [1, false], "只剩 1 点")
	RootHouse.cut(rs, Vector2i(2, 2))
	t.check(rs.is_over() and cd.left() == 0 and int(rs.root_house.cuts) == 1, "砍完时间到，行动失败")
	t.check(not RootHouse.can_cut(rs, Vector2i(0, 0)) and not RootHouse.leave(rs), "结束以后什么都做不了")
	S.cleanup(PREFIX)


static func run_away(t: TestCase) -> void:
	t.begin("HIDDEN-06 · 洞口留着：走开再回来还能进；读档不变；坏档当没有；别的图没有")
	var c := _content()
	var rs := _start(c)
	_pull(rs, 5)
	var home: int = rs.travel.current_id
	var was := rs.root_house.duplicate(true)
	rs.travel.current_id = rs.travel.available_moves()[0]
	t.check(not RootHouse.can_enter(rs) and not RootHouse.enter(rs), "不在洞口上进不去")
	rs.travel.current_id = home
	var again := _copy(rs)
	t.eq([again.root_house, RootHouse.can_enter(again)], [was, true], "回来、读档都还在")
	RootHouse.enter(rs)
	RootHouse.cut(rs, Vector2i(0, 0))
	var good := rs.root_house.duplicate(true)
	t.eq(RootHouse.read(rs, good), good, "好档原样")
	for bad: Array in [["cuts", 9], ["cuts", 0], ["node", 99999], ["node", 1.5], ["inside", 1], ["entered", false], ["done", true], ["open", [0, 0]], ["open", [30]], ["open", []], ["items", [{"id": "nope"}]], ["items", 3]]:
		var d := good.duplicate(true)
		d[bad[0]] = bad[1]
		t.eq(RootHouse.read(rs, d), {}, "坏档 %s" % [bad])
	var cheat := good.duplicate(true)
	cheat.items[0].got = not cheat.items[0].got
	t.eq(RootHouse.read(rs, cheat), {}, "没露全却记成拿到了")
	var free := TestSupport.load_content("free_mode", ["events", "loadouts"])
	var other := _start(free)
	t.check(RootModule.of(other) == null and RootHouse.read(other, good) == {} and not other.to_dict().has("root_house"), "别的图：没有根须也没有洞口")
	S.cleanup(PREFIX)
