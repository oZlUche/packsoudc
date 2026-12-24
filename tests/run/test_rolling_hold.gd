extends RefCounted
## HIDDEN-07 晃货舱：站在最底层低舷上等船变平才开门；提示；怎么滑、滑出舱口；预览和实际一致；
## 200 间的三组数字；压完、中途走、背包满；存读不反悔、坏档当没有；别的图没有

const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "rolling_hold"
const SEEDS := 200
const HULK := &"stranded_hulk"


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("stranded_hulk", ["characters", "events", "loadouts", "difficulties", "carry"])


static func _start(c: TestSupport.Content, seed_ := 1) -> RunState:
	var f := S.flow(c, PREFIX)
	f.meta.grant_unlock(&"main:stranded_hulk")
	var rs := f.begin(c.chapter, null, seed_)
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	rs.hunters = null
	return rs


static func _copy(r: RunState) -> RunState:
	return RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, r.items, r.enemies, r.sets)


## 第一个满足 [param side] 的最底层普通点
static func _bottom(rs: RunState, side: int) -> int:
	for id in rs.map.node_ids():
		var n := rs.map.get_node(id)
		if int(n.layout.get("row", -1)) == int(rs.map.layout_meta["rows"]) - 1 and signi(int(n.layout.get("side", 0))) == side and n.type != &"core":
			return id
	return -1


## 站到 [param id] 上，行动钟放到 [param total]
static func _stand(rs: RunState, id: int, total: int) -> void:
	rs.travel.current_id = id
	rs.map.get_node(id).state = MapNode.State.VISITED
	rs.travel.clock.total = total
	CountdownModule.of(rs).evaluate_status()


## 直接开好一间，人在里面
static func _inside(rs: RunState) -> void:
	_stand(rs, _bottom(rs, BoardSlide.LEFT), HullModule.of(rs).rule.period - 1)
	rs.travel.wait(1)
	RollingHold.enter(rs)


## 一间摆好的：[param boxes] = 每只 [x, y, w, h]
static func _room(boxes: Array, pillars: Array[int], side: int, at: int) -> Dictionary:
	var out: Array[Dictionary] = []
	for b: Array in boxes:
		out.append({"x": b[0], "y": b[1], "w": b[2], "h": b[3], "got": false})
	return {"boxes": out, "pillars": pillars, "hatches": [at, at, at, at] as Array[int], "side": side}


static func _at(boxes: Array[Dictionary]) -> Array:
	var out := []
	for b in boxes:
		if b.got:
			out.append("出")
		else:
			out.append([b.x, b.y])
	return out


static func run_open(t: TestCase) -> void:
	t.begin("HIDDEN-07 · 最底层低舷上等到船从歪变平才露出门；高舷、上层、首领点、变歪、路过都不算；每局一次")
	var c := _content()
	var rs := _start(c)
	var hull := HullModule.of(rs)
	var p := hull.rule.period
	var low := _bottom(rs, BoardSlide.LEFT)
	t.check(low >= 0 and not rs.to_dict().has("rolling_hold"), "没碰到之前存档不多键")
	for miss: Array in [[_bottom(rs, BoardSlide.RIGHT), p - 1, "高舷"], [rs.map.entry_ids[0], p - 1, "最上层"], [low, p * 2 - 1, "从平变歪"], [low, p * 3 - 1, "这次低的是右舷"], [low, 0, "还没变"], [rs.map.goal_ids[0], p - 1, "首领点"]]:
		_stand(rs, miss[0], miss[1])
		rs.travel.wait(1)
		t.check(not RollingHold.found(rs), "%s：没有门" % miss[2])
	_stand(rs, low, p - 1)
	rs.travel.clock.spend(1)
	t.check(not RollingHold.found(rs), "走路那一步变平不算")
	_stand(rs, low, p - 2)
	rs.travel.wait(3)
	t.check(RollingHold.found(rs) and int(rs.rolling_hold.node) == low, "一口气待过去也算，开在脚下")
	t.eq([RollingHold.news(rs), RollingHold.news(rs)], [&"open", &""], "只说一次")
	var was := rs.rolling_hold.duplicate(true)
	_stand(rs, _bottom(rs, BoardSlide.RIGHT), p * 3 - 1)
	rs.travel.wait(1)
	t.eq(rs.rolling_hold, was, "这一局不再有第二个")
	t.check(not RollingHold.can_enter(rs), "不在门口进不去")
	rs.travel.current_id = low
	t.eq([RollingHold.can_enter(_copy(rs)), _copy(rs).rolling_hold], [true, was], "回来、读档都还在")
	S.cleanup(PREFIX)


static func run_hint(t: TestCase) -> void:
	t.begin("HIDDEN-07 · 在最底层歪着的时候搜索过一次，给一句提示；放平、上层不给；说过不再说，读档也不再说")
	var rs := _start(_content())
	var low := rs.map.get_node(_bottom(rs, BoardSlide.RIGHT))
	RollingHold.searched(rs, low, BoardSlide.FLAT)
	RollingHold.searched(rs, rs.map.get_node(rs.map.entry_ids[0]), BoardSlide.LEFT)
	t.eq([RollingHold.news(rs), rs.rolling_hold.is_empty()], [&"", true], "放平、上层：没有")
	RollingHold.searched(rs, low, BoardSlide.LEFT)
	t.eq([RollingHold.news(_copy(rs)), RollingHold.news(rs), RollingHold.news(rs), RollingHold.news(_copy(rs))], [&"hint", &"hint", &"", &""], "欠着的读档还在，说过就没了")
	RollingHold.searched(rs, low, BoardSlide.LEFT)
	t.eq(RollingHold.news(rs), &"", "每局一次")
	_inside(rs)
	t.check(RollingHold.inside(rs), "给过提示照样找得到门")
	S.cleanup(PREFIX)


static func run_slide(t: TestCase) -> void:
	t.begin("HIDDEN-07 · 一起滑：碰到墙、柱子、别的箱子才停；整只对着开着的舱口才滑出去，前面的出去了后面的跟上")
	var far := [[0, 0, 1, 1], [2, 0, 1, 1], [0, 2, 1, 2], [4, 4, 2, 1], [2, 2, 2, 2]]
	var room := _room(far, [5 + 2 * 6] as Array[int], 3, 0)
	t.eq(_at(RollingHold.slide(room, 3)), ["出", "出", [2, 2], [4, 4], [3, 2]], "往右：头一排两只先后滑出去，大的停在柱子前，长的停在大的前")
	t.eq(_at(RollingHold.slide(room, 2)), [[0, 0], [1, 0], [0, 2], [0, 4], [1, 2]], "往左：没有开的舱口，挨着停")
	t.eq(_at(RollingHold.slide(_room(far, [] as Array[int], 3, 1), 3))[4], [4, 2], "只对上一半的大箱子出不去")
	t.eq(_at(RollingHold.slide(_room(far, [] as Array[int], 3, 2), 3))[4], "出", "整只对上：出去")
	t.eq(_at(room.boxes), far.map(func(b: Array) -> Variant: return [b[0], b[1]]), "只是看看，不改舱室")


static func run_rooms(t: TestCase) -> void:
	t.begin("HIDDEN-07 · %d 个种子：都摆得下、6 次内至少拿两只、平均三只左右、五只全拿不到两成、最好走法值 120～300" % SEEDS)
	var rs := _start(_content())
	var bad: Array[String] = []
	var most := {}
	var sum := 0
	var worth := 0.0
	for s in SEEDS:
		rs.run_seed = 7000 + s
		var room := RollingHold._make(rs, 0)
		var taken := {}
		for i: int in room.pillars:
			@warning_ignore("integer_division")
			taken[Vector2i(i % 6, i / 6)] = true
		for box: Dictionary in room.boxes:
			for cell in RollingHold._cells(Vector2i(box.x, box.y), Vector2i(box.w, box.h)):
				if taken.has(cell) or not Rect2i(Vector2i.ZERO, RollingHold.SIZE).has_point(cell):
					bad.append("%d 重叠或出界" % s)
				taken[cell] = true
		for k in [2, 4]:
			if rs.items.get_def(StringName(String(room.goods[k].id))).rarity < RollingHold.FLOOR:
				bad.append("%d 稀有度不够" % s)
		var n := 0
		var rich := 0
		for mask: int in RollingHold.reachable(room, RollingHold.PUSHES):
			var count := 0
			var value := 0
			for i in 5:
				if mask & (1 << i):
					count += 1
					value += RollingHold.value_of(rs, room.goods[i])
			n = maxi(n, count)
			rich = maxi(rich, value)
		most[n] = int(most.get(n, 0)) + 1
		sum += n
		worth += rich
	t.eq(bad, [] as Array[String], "全部合规")
	print("HIDDEN-07 最多拿几只 %s　平均 %.2f　最好走法平均值 %.0f" % [most, float(sum) / SEEDS, worth / SEEDS])
	t.check(most.keys().min() >= 2, "每间至少两只：%s" % [most])
	t.check(absf(float(sum) / SEEDS - 3.0) <= 0.5, "平均三只左右：%.2f" % (float(sum) / SEEDS))
	t.check(int(most.get(5, 0)) < SEEDS * 0.2, "五只全拿不到两成")
	t.check(worth / SEEDS >= 120.0 and worth / SEEDS <= 300.0, "最好走法平均 120～300：%.0f" % (worth / SEEDS))
	S.cleanup(PREFIX)


static func run_push(t: TestCase) -> void:
	t.begin("HIDDEN-07 · 压一下：1 点行动钟、停的位置和预览一样、东西落地、钱进钱包；没东西会动不能压；6 次用完；走了就关上")
	var rs := _start(_content())
	_inside(rs)
	rs.rolling_hold.merge(_room([[0, 0, 1, 1], [2, 0, 1, 1], [0, 3, 1, 2], [2, 1, 2, 1], [3, 2, 2, 2]], [11, 17, 23] as Array[int], 3, 0), true)
	t.check(not RollingHold.can_push(rs, 0) or RollingHold.slide(rs.rolling_hold, 0) != rs.rolling_hold.boxes, "能压就一定有东西会动")
	var see := RollingHold.slide(rs.rolling_hold, 3)
	var clock := rs.travel.clock.total
	var ground := rs.storage.items().size()
	var again := _copy(rs)
	t.eq([again.rolling_hold, RollingHold.inside(again)], [rs.rolling_hold, true], "存读后箱子、柱子、次数一样，人还在里面")
	var got := RollingHold.push(rs, 3).map(func(i: ItemInstance) -> StringName: return i.def.id)
	t.eq(got, [&"tarred_rope", &"tarred_rope", &"ship_nail", &"ship_nail"] if got[0] == &"tarred_rope" else [&"ship_nail", &"ship_nail", &"tarred_rope", &"tarred_rope"], "两只小的滑出去")
	t.eq([rs.rolling_hold.boxes, rs.travel.clock.total - clock, RollingHold.pushes_left(rs), rs.storage.items().size() - ground], [see, 1, 5, 4], "位置和预览一样，1 点，四件落地")
	t.eq([_copy(rs).rolling_hold, int(rs.tally.get("hold_crates", 0))], [rs.rolling_hold, 2], "存读一样，记着拿到两只")
	t.check(not RollingHold.can_push(rs, 3) and RollingHold.push(rs, 3).is_empty() and RollingHold.pushes_left(rs) == 5, "没有一只会动：压不了，不扣次数")
	rs.rolling_hold.side = 1
	rs.rolling_hold.hatches = [0, 0, 0, 0] as Array[int]
	rs.rolling_hold.boxes[3].merge({"x": 0, "y": 0, "w": 1, "h": 2}, true)
	var coins := rs.wallet.balance
	RollingHold.push(rs, 1)
	t.eq([rs.rolling_hold.boxes[3].got, rs.wallet.balance - coins], [true, RollingHold.COINS], "40 金进钱包")
	rs.rolling_hold.pushes = RollingHold.PUSHES
	t.check(range(4).all(func(d: int) -> bool: return not RollingHold.can_push(rs, d)), "6 次用完")
	t.check(RollingHold.leave(rs) and not RollingHold.can_enter(rs) and not RollingHold.enter(rs), "走了门就关上")
	t.check(not _copy(rs).rolling_hold.is_empty() and _copy(rs).rolling_hold.done, "读档不反悔")
	S.cleanup(PREFIX)


static func run_full(t: TestCase) -> void:
	t.begin("HIDDEN-07 · 地上堆满了：东西压在这个点上，不丢；行动钟只剩 1 点：压得了这一下，这一局随后结束")
	var rs := _start(_content())
	_inside(rs)
	rs.rolling_hold.merge(_room([[5, 0, 1, 1], [5, 1, 1, 1], [0, 3, 1, 2], [0, 0, 2, 1], [2, 3, 2, 2]], [11, 17, 23] as Array[int], 3, 0), true)
	rs.rolling_hold.pillars = [16, 17, 23] as Array[int]
	var guard := 0
	while guard < 400 and rs.storage.insert(ItemInstance.create(rs.items.get_def(&"knife"))):
		guard += 1
	var cd := CountdownModule.of(rs)
	rs.travel.clock.total += cd.left() - 1
	var ground := rs.storage.items().size()
	var got := RollingHold.push(rs, 3)
	t.eq(got.size(), 4, "四件都给了")
	var kept := rs.storage.items().size() - ground + _ns(rs).stored_at(rs.rolling_hold.node).size()
	t.eq(kept, 4, "一件不丢")
	t.check(rs.is_over() and not RollingHold.leave(rs), "时间到，行动失败")
	S.cleanup(PREFIX)


static func run_bad(t: TestCase) -> void:
	t.begin("HIDDEN-07 · 坏档当没有；别的图没有")
	var c := _content()
	var rs := _start(c)
	_inside(rs)
	var good := rs.rolling_hold.duplicate(true)
	t.eq(RollingHold.read(rs, good), good, "好档原样")
	for bad: Array in [["pushes", 7], ["pushes", 1.5], ["node", 99999], ["inside", 1], ["entered", false], ["done", true], ["side", 4], ["pillars", [0, 0, 1]], ["hatches", [9, 0, 0, 0]], ["boxes", []], ["goods", 3], ["door", 0], ["hint", "x"]]:
		var d := good.duplicate(true)
		d[bad[0]] = bad[1]
		t.eq(RollingHold.read(rs, d), {}, "坏档 %s" % [bad])
	for change: Dictionary in [{"x": 9}, {"w": 3}, {"got": true}]:
		var d := good.duplicate(true)
		d.boxes[4].merge(change, true)
		t.eq(RollingHold.read(rs, d), {}, "坏箱子 %s" % [change])
	var free := TestSupport.load_content("free_mode", ["events", "loadouts"])
	var other := _start(free)
	t.check(HullModule.of(other) == null and RollingHold.read(other, good) == {} and not other.to_dict().has("rolling_hold"), "别的图没有")
	S.cleanup(PREFIX)


## 地上放不下的压在哪：有按点暂存就在那里，没有就在 ground_kept
static func _ns(rs: RunState) -> NodeStorageModule:
	return NodeStorageModule.of(rs) if NodeStorageModule.of(rs) != null else rs.ground_kept
