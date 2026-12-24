## HIDDEN-03 冰下的路：200 个种子的出现率与配对、每步一级寒意、满级扣体力、预告对得上、箱子二选一、上岸、坏档
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const SEEDS := 200


## 隐藏区重掷要和开局那次一样，所以这里不放后来才换上去的三种搜索点（SEARCH-01）
static func _chapter() -> ChapterDef:
	return preload("res://tests/run/p04_formal.gd").route_chapter(load("res://data/chapters/frozen_ford.tres") as ChapterDef)


static func _start(c: TestSupport.Content, seed_: int, learned := false, on := true) -> RunState:
	var r := RunState.start(_chapter(), seed_, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], CS._character(c, &"marcus"))
	if r == null:
		return null
	r.library_enabled = on
	r.store_enabled = true
	r.ice_road_learned = learned
	r.pick_spawn(r.map.entry_ids[0])
	return r


static func _copy(r: RunState) -> RunState:
	return RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, r.items, r.enemies, r.sets)


static func run_seeds(t: TestCase) -> void:
	t.begin("HIDDEN-03 · 200 个种子：约四分之一有冰下的路，出口在对岸、走得到撤离点，大图一字不变")
	var c := CS._content()
	var hits := 0
	var made := 0
	var odd := []
	var tiers := {}
	for i in SEEDS:
		var r := _start(c, i + 1)
		if r == null:
			continue
		made += 1
		var before := JSON.stringify(r.map.to_dict())
		if IceRoad.offer(r, false) != r.ice_road or JSON.stringify(r.map.to_dict()) != before or not r.loft.is_empty() or not r.library.is_empty():
			odd.append(i + 1)
		if not r.ice_road.is_empty():
			hits += 1
			var n := r.map.get_node(r.ice_road.node)
			var to := r.map.get_node(r.ice_road.to)
			var river: int = r.map.layout_meta.walls[0]
			var sides := [int(n.layout.col) < river, int(to.layout.col) < river]
			if n.type != &"search" or to.type not in [&"search", &"rest", &"shop"] or sides[0] == sides[1] or river in [int(n.layout.col), int(to.layout.col)]:
				odd.append(i + 1)
			var outs := r.map.node_ids().filter(func(id: int) -> bool: return r.map.get_node(id).type == &"extract")
			if LockedStore._path(r, to.id, outs, []).is_empty() or LockedStore._path(r, r.travel.current_id, [n.id], []).is_empty():
				odd.append(i + 1)
			var d := r.items.get_def(StringName(r.ice_road.item))
			tiers[d.rarity] = int(tiers.get(d.rarity, 0)) + 1
			if d.rarity < 2 or d.is_no_random_source() or d.is_unique():
				odd.append(i + 1)
		if i < 24:
			var off := _start(c, i + 1, false, false)
			if JSON.stringify(off.map.to_dict()) != before or not off.ice_road.is_empty():
				odd.append(i + 1)
			off.dispose()
		r.dispose()
	t.eq(made, SEEDS, "都开得了局")
	t.check(hits >= 36 and hits <= 64, "出现 %d / %d，箱子档次 %s" % [hits, SEEDS, tiers])
	t.eq(odd, [], "重掷一样、配对和奖品合法、关着的局地图相同")
	var ruins := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], CS._character(c, &"marcus"))
	ruins.library_enabled = true
	ruins.pick_spawn(ruins.map.entry_ids[0])
	t.check(ruins.ice_road.is_empty() and IceRoad.read(ruins, {"node": 1}).is_empty(), "别的图没有")
	ruins.dispose()


## 有这条路的一局，人已经站在入口、点搜过了
static func _at_door(c: TestSupport.Content, learned := true) -> RunState:
	for i in range(1, 80):
		var r := _start(c, i, learned)
		if r != null and not r.ice_road.is_empty():
			var n := r.map.get_node(r.ice_road.node)
			n.state = MapNode.State.VISITED
			r.travel.current_id = n.id
			r.travel.history.append(n.id)
			r.hunters = null
			return r
		if r != null:
			r.dispose()
	return null


static func _give(r: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(r.items.get_def(id))
	return inst if r.board.try_add(inst) else null


static func _empty(r: RunState) -> void:
	for i in r.board.items().duplicate():
		if MetaState.keeps(i.def):
			r.board.remove(i.uid)


static func run_walk(t: TestCase) -> void:
	t.begin("HIDDEN-03 · 走动：每步一步倒计时、一级寒意，不按三步算；赶紧走少一级；预告和真走一样")
	var c := CS._content()
	for start in [0, 3, 5]:
		var r := _at_door(c, false)
		var chill := ChillModule.of(r)
		var cd := CountdownModule.of(r)
		t.check(not IceRoad.can_enter(r) and IceRoad.notice(r) and not IceRoad.notice(r), "搜完才认出来，只说一次")
		chill.level = start
		chill.steps = 1
		var say := IceRoad.forecast(r, false)
		var open := IceRoad.forecast(r, true)
		t.eq([say.level, say.vitality], [mini(5, start + 2), maxi(0, start + 2 - 5)], "%d 级下去、不开箱" % start)
		t.eq([open.level, open.vitality], [mini(5, start + 3), maxi(0, start + 3 - 5)], "%d 级下去、开箱" % start)
		var left := cd.left()
		var vit := r.vitality.current
		t.check(IceRoad.enter(r) and not r.step_to(r.travel.available_moves()[0]) and not ChillModule.can_open(r), "进去之后大图走不了，也不能生火堆")
		t.eq([chill.level, cd.left()], [start, left], "下去本身不花")
		IceRoad.walk(r)
		t.eq([r.ice_road.at, chill.level, cd.left()], [IceRoad.CHEST, mini(5, start + 1), left - 1], "第一格")
		var was := chill.level
		var back := _copy(r)
		t.eq([back.ice_road, ChillModule.of(back).level], [r.ice_road, was], "读档还在原处")
		back.dispose()
		IceRoad.walk(r)
		t.eq([chill.level, cd.left()], [was, left - 2], "不管箱子：这一格不升，倒计时照扣")
		t.check(not IceRoad.can_melt(r) and not IceRoad.can_melt(_copy(r)), "走过了就开不了，读档也一样")
		IceRoad.walk(r)
		t.eq([chill.level, vit - r.vitality.current, cd.left()], [say.level, say.vitality, say.left], "和预告一样")
		t.eq(chill.steps, 1, "平时攒的步数不动")
		t.check(not IceRoad.walk(r), "到头了")
		var total := r.travel.clock.total
		var to: int = r.ice_road.to
		t.check(IceRoad.depart(r) and r.travel.current_id == to and r.travel.clock.total == total, "上岸：在对岸，不另扣")
		t.check(r.ice_road.done and not IceRoad.inside(r) and not IceRoad.can_enter(r), "合上了")
		t.eq(_copy(r).ice_road, r.ice_road, "读档也合着")
		r.dispose()


static func run_chest(t: TestCase) -> void:
	t.begin("HIDDEN-03 · 箱子：烧一件材料开，出稀有以上一件；只能开一次；没材料、贵重物、锁着的不行")
	var c := CS._content()
	var r := _at_door(c)
	var chill := ChillModule.of(r)
	_empty(r)
	IceRoad.enter(r)
	t.check(not IceRoad.melt(r, 0), "还没走到")
	IceRoad.walk(r)
	t.eq(IceRoad.fuel(r).size(), 0, "没有材料")
	var idol := _give(r, &"wooden_idol")
	var sword := _give(r, &"shortsword")
	t.check(IceRoad.fuel(r).is_empty() and not IceRoad.melt(r, idol.uid) and not IceRoad.melt(r, sword.uid), "木雕神像和武器不拿来烧")
	r.board.remove(idol.uid)
	r.board.remove(sword.uid)
	var rope := _give(r, &"rope_coil")
	rope.set_locked(true)
	t.check(IceRoad.fuel(r).is_empty(), "锁着的不烧")
	rope.set_locked(false)
	var twin := _give(r, &"rope_coil")
	var count := func() -> int: return r.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"rope_coil").reduce(func(n: int, i: ItemInstance) -> int: return n + i.stack_count(), 0)
	var had: int = count.call()
	t.check(twin != null and IceRoad.fuel(r).size() == 1, "同一种只列一件")
	var level := chill.level
	var total := r.travel.clock.total
	t.check(IceRoad.melt(r, IceRoad.fuel(r)[0].uid), "烤开")
	t.eq([count.call(), chill.level, r.travel.clock.total], [had - 1, level, total], "只少一件，不花时间")
	t.check(r.pending_loot != null and r.pending_loot.item_count() == 1 and String(r.pending_loot.items()[0].def.id) == r.ice_road.item, "战利品里就是它")
	t.check(not IceRoad.walk(r), "战利品没收完不走")
	r.pending_loot = null
	t.check(not IceRoad.can_melt(r) and not IceRoad.can_melt(_copy(r)), "只开一次，读档也一样")
	IceRoad.walk(r)
	t.eq(chill.level, level + 1, "开了箱子，这一格照升")
	r.dispose()


static func run_limits(t: TestCase) -> void:
	t.begin("HIDDEN-03 · 走到一半时间或体力用完就是行动失败；手炉先抵，预告也算进去")
	var c := CS._content()
	var late := _at_door(c)
	late.travel.clock.spend(CountdownModule.of(late).left() - 1)
	IceRoad.enter(late)
	t.check(IceRoad.walk(late) and late.is_over() and ChillModule.of(late).level == 0, "时间用完")
	late.dispose()
	var weak := _at_door(c)
	ChillModule.of(weak).level = 5
	weak.vitality.change(1 - weak.vitality.current, &"test")
	IceRoad.enter(weak)
	t.check(IceRoad.walk(weak) and weak.is_over(), "体力用完")
	weak.dispose()
	var warm := _at_door(c)
	var chill := ChillModule.of(warm)
	var stock := [1]
	chill.spare = func(nth: int, commit: bool) -> bool:
		if nth >= stock[0]:
			return false
		if commit:
			stock[0] -= 1
		return true
	t.eq(IceRoad.forecast(warm, false).level, 1, "预告：两级里抵一级")
	t.eq(stock[0], 1, "只算不动")
	IceRoad.enter(warm)
	for i in 3:
		IceRoad.walk(warm)
	t.eq([chill.level, stock[0]], [1, 0], "真走一样")
	warm.dispose()


static func run_saves(t: TestCase) -> void:
	t.begin("HIDDEN-03 · 存档：写出再读回一样；坏档和旧档当没有")
	var c := CS._content()
	var r := _at_door(c)
	IceRoad.enter(r)
	IceRoad.walk(r)
	t.eq(IceRoad.read(r, JSON.parse_string(JSON.stringify(r.ice_road))), r.ice_road, "来回一样")
	for row in [["node", 99999], ["to", 99999], ["to", r.ice_road.node], ["at", 4], ["at", 1.5], ["at", true], ["at", -1], ["item", "no_such"], ["item", 3],
			["entered", false], ["done", true], ["found", 1], ["opened", "x"]]:
		var bad: Dictionary = r.ice_road.duplicate(true)
		bad[row[0]] = row[1]
		t.check(IceRoad.read(r, bad).is_empty(), "拒绝 %s=%s" % row)
	var old := r.to_dict()
	old.erase("ice_road")
	var copy := RunState.from_dict(old, r.chapter, r.items, r.enemies, r.sets)
	t.check(copy.ice_road.is_empty(), "旧档不补")
	copy.dispose()
	r.dispose()
