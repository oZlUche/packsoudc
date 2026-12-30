## HIDDEN-04 老班房：200 个种子的出现率与选址、走动扣钟、二选一、矿车装卸与送达、关闭和被淹、工具柜、出口、坏档
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const SEEDS := 200


## 隐藏区重掷要和开局那次一样，所以这里不放后来才换上去的三种搜索点（SEARCH-01）
static func _chapter() -> ChapterDef:
	return preload("res://tests/run/p04_formal.gd").route_chapter(load("res://data/chapters/sunken_mine.tres") as ChapterDef)


static func _start(c: TestSupport.Content, seed_: int, learned := false, on := true) -> RunState:
	var r := RunState.start(_chapter(), seed_, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], CS._character(c, &"marcus"))
	if r == null:
		return null
	r.library_enabled = on
	r.store_enabled = true
	r.bunkhouse_learned = learned
	r.pick_spawn(r.map.entry_ids[0])
	return r


static func _copy(r: RunState) -> RunState:
	return RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, r.items, r.enemies, r.sets)


static func _free_extract(r: RunState) -> MapNode:
	for id in r.map.node_ids():
		var n := r.map.get_node(id)
		if n.type == &"extract" and PaidExtracts.fee_of(n) == 0:
			return n
	return null


static func run_seeds(t: TestCase) -> void:
	t.begin("HIDDEN-04 · 200 个种子：约四分之一有班房，挂在中层以下的普通搜索点，大图一字不变")
	var c := CS._content()
	var hits := 0
	var made := 0
	var odd := []
	for i in SEEDS:
		var r := _start(c, i + 1)
		if r == null:
			continue
		made += 1
		var before := JSON.stringify(r.map.to_dict())
		if Bunkhouse.offer(r, false) != r.bunkhouse or JSON.stringify(r.map.to_dict()) != before or not r.loft.is_empty() or not r.ice_road.is_empty() or not r.library.is_empty():
			odd.append(i + 1)
		if not r.bunkhouse.is_empty():
			hits += 1
			var n := r.map.get_node(r.bunkhouse.node)
			if n.type != &"search" or n.id in r.locked_store.get("sites", []) or int(n.layout.row) * 2 < int(r.map.layout_meta.rows) - 1 or r.bunkhouse.items.size() != 3:
				odd.append(i + 1)
			for id: String in r.bunkhouse.items:
				var d := r.items.get_def(StringName(id))
				if d.rarity < 2 or not r.items.ids().has(StringName(id)):
					odd.append(i + 1)
		if i < 24:
			var off := _start(c, i + 1, false, false)
			if JSON.stringify(off.map.to_dict()) != before or not off.bunkhouse.is_empty():
				odd.append(i + 1)
			off.dispose()
		if i == 0:
			t.check(Bunkhouse.pool(r).size() >= 6, "工具柜的池子：%s" % [Bunkhouse.pool(r)])
		r.dispose()
	t.eq(made, SEEDS, "都开得了局")
	print("bunkhouse hits ", hits)
	t.check(hits >= 36 and hits <= 64, "出现 %d / %d" % [hits, SEEDS])
	t.eq(odd, [], "重掷一样、选址和东西合法、关着的局地图相同")


## 有班房的一局，人已经站在入口、点搜过了
static func _at_door(c: TestSupport.Content, learned := true, from := 1) -> RunState:
	for i in range(from, from + 80):
		var r := _start(c, i, learned)
		if r != null and not r.bunkhouse.is_empty():
			var n := r.map.get_node(r.bunkhouse.node)
			n.state = MapNode.State.VISITED
			r.travel.current_id = n.id
			r.travel.history.append(n.id)
			r.hunters = null
			return r
		if r != null:
			r.dispose()
	return null


static func _to(r: RunState, slots: Array) -> bool:
	for s: int in slots:
		if not Bunkhouse.walk(r, s):
			return false
	return true


static func _give(r: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(r.items.get_def(id))
	return inst if r.board.try_add(inst) else null


static func _empty(r: RunState) -> void:
	for i in r.board.items().duplicate():
		if MetaState.keeps(i.def):
			r.board.remove(i.uid)


static func run_inside(t: TestCase) -> void:
	t.begin("HIDDEN-04 · 里面：每走一格扣一步，去了一边另一边锁上，读档也反悔不了；时间用完就是失败")
	var c := CS._content()
	var r := _at_door(c, false)
	var cd := CountdownModule.of(r)
	t.check(not Bunkhouse.can_enter(r) and Bunkhouse.notice(r) and not Bunkhouse.notice(r), "搜完才认出来，只说一次")
	var left := cd.left()
	t.check(Bunkhouse.enter(r) and not r.step_to(r.travel.available_moves()[0]) and cd.left() == left, "进门不扣，进去之后大图走不了")
	t.check(not Bunkhouse.walk(r, Bunkhouse.CART), "不能跳格")
	t.check(_to(r, [Bunkhouse.BUNKS, Bunkhouse.CART]) and cd.left() == left - 2, "走两格扣两步")
	for s: RunState in [r, _copy(r)]:
		t.check(Bunkhouse.walk(s, Bunkhouse.BUNKS) and not Bunkhouse.can_walk(s, Bunkhouse.TOOLS), "工具柜锁上了（读档后同样）")
	r.travel.clock.spend(cd.left() - 1)
	t.check(Bunkhouse.walk(r, Bunkhouse.CART) and r.is_over(), "时间用完")
	r.dispose()


static func run_cart(t: TestCase) -> void:
	t.begin("HIDDEN-04 · 矿车：装车、撤回、推走，走到免费撤离点捡回来，件数、附魔、次数都不变")
	var c := CS._content()
	var r := _at_door(c)
	_empty(r)
	t.check(not Bunkhouse.can_load(r), "没走到矿车")
	Bunkhouse.enter(r)
	_to(r, [Bunkhouse.BUNKS, Bunkhouse.CART])
	var target := Bunkhouse.cart_target(r)
	var spot := _free_extract(r)
	t.eq([target.node, target.why], [spot.id, ""], "送到免费撤离点")
	t.check(target.closes == CountdownModule.of(r).left() - PaidExtracts.closes_at(spot), "写的关闭步数对得上")
	var ore := _give(r, &"iron_ore")
	var sword := _give(r, &"shortsword")
	var loan := _give(r, &"rope_coil")
	sword.state["enchant_test"] = {"n": 3}
	var ground := ItemInstance.create(r.items.get_def(&"rope_coil"))
	r.storage.insert(ground)
	var home := [sword.origin, sword.rotation]
	r.cart = MineCart.make(r)
	var bag: ItemInstance = r.board.items().filter(func(i: ItemInstance) -> bool: return i.def.is_bag)[0]
	loan.state["role_loan"] = true
	t.eq([r.cart.why_not(bag), r.cart.why_not(loan), r.cart.why_not(sword), r.cart.why_not(null)], ["bag", "borrowed", "", "gone"], "包和借来的不行")
	loan.state.erase("role_loan")
	loan.set_locked(true)
	t.eq(r.cart.why_not(loan), "kept", "锁着的不行")
	t.eq(r.cart.why_not(ItemInstance.create(r.items.get_def(&"tower_shield"))), "size", "塔盾要三行，车斗只有两行")
	for i: ItemInstance in [ore, sword, ground]:
		t.check(InventoryService.transfer_auto(r.holder_of(i.uid), i.uid, r.cart.bed), "装上 %s" % i.def.id)
	t.check(ore in r._owned_now(), "车上的还算手上的")
	var saved := _copy(r)
	t.check(saved.cart == null and saved.board.items().size() + saved.storage.item_count() == r.board.items().size() + r.storage.item_count() + 3, "装到一半存档：读回来都在手上")
	saved.dispose()
	t.eq(r.cart.unload(), 0, "撤回")
	t.check(r.board.has_item(sword.uid) and [sword.origin, sword.rotation] == home and r.storage.has_item(ground.uid) and r.cart.bed.item_count() == 0, "各回原处")
	t.check(not Bunkhouse.push(r), "空车不推")
	for i: ItemInstance in [ore, sword]:
		InventoryService.transfer_auto(r.board, i.uid, r.cart.bed)
	var total := r.travel.clock.total
	t.check(Bunkhouse.push(r) and r.bunkhouse.sent and r.travel.clock.total == total, "推走")
	r.cart = null
	t.check(not r.board.has_item(ore.uid) and not Bunkhouse.can_load(r), "不在手上了，只推一次")
	var back := _copy(r)
	for s: RunState in [r, back]:
		var there := NodeStorageModule.of(s).stored_at(spot.id)
		t.eq(there.map(func(i: ItemInstance) -> int: return i.uid), [ore.uid, sword.uid], "都在那个点上")
		_to(s, [Bunkhouse.EXIT])
		Bunkhouse.depart(s)
		s.travel.on_node_event = func(n: MapNode) -> void: n.state = MapNode.State.VISITED
		t.check(s.relocate(MoveIntent.teleport(s.travel.current_id, spot.id, 0)), "到免费撤离点")
		s.arrived.emit(spot.id, true)
		var got := s.storage.get_item(sword.uid)
		t.check(got != null and s.storage.has_item(ore.uid) and int(got.state.enchant_test.n) == 3, "回到地上，状态没变")
		t.eq(NodeStorageModule.of(s).stored_at(spot.id).size(), 0, "没有多出一份")
		s.dispose()


static func run_shut(t: TestCase) -> void:
	t.begin("HIDDEN-04 · 免费撤离点关了、淹了、没有，都推不了车并说得出原因")
	var c := CS._content()
	var r := _at_door(c)
	Bunkhouse.enter(r)
	_to(r, [Bunkhouse.BUNKS, Bunkhouse.CART])
	var spot := _free_extract(r)
	var field := ErosionField.new()
	field.setup(r, ErosionMechanic.new())
	r.travel.retained_erosion = field
	var said: int = Bunkhouse.cart_target(r).flood
	var clock := ActionClock.new()
	clock.total = r.travel.clock.total + said - 1
	field.on_action(clock, r.map)
	t.check(said > 0 and not field.is_eroded(spot), "写着再过 %d 步被淹：差一步还没淹" % said)
	clock.total += 1
	field.on_action(clock, r.map)
	t.check(field.is_eroded(spot), "到了就淹")
	t.eq([Bunkhouse.cart_target(r).why, Bunkhouse.can_load(r)], ["flooded", false], "淹了")
	r.travel.retained_erosion = null
	t.check(Bunkhouse.can_load(r), "没有侵蚀的局不受影响")
	r.travel.clock.spend(int(Bunkhouse.cart_target(r).closes))
	CountdownModule.of(r).evaluate_status()
	t.eq([Bunkhouse.cart_target(r).why, Bunkhouse.can_load(r)], ["closed", false], "关了")
	spot.type = &"search"
	t.eq(Bunkhouse.cart_target(r).why, "none", "没有")
	for why: String in ["none", "closed", "flooded"]:
		t.check(BunkhouseBox.cart_text({"why": why}) != "", "%s 有文案" % why)
	r.dispose()


static func run_tools(t: TestCase) -> void:
	t.begin("HIDDEN-04 · 工具柜：三件挑一件，走战利品屏，只能挑一次")
	var c := CS._content()
	var r := _at_door(c)
	t.check(Bunkhouse.enter(r) and _to(r, [Bunkhouse.BUNKS, Bunkhouse.TOOLS]), "以前进去过：不用认就能进")
	var total := r.travel.clock.total
	var want: String = r.bunkhouse.items[1]
	t.check(not Bunkhouse.take(r, 3) and Bunkhouse.take(r, 1), "挑第二件")
	t.check(r.pending_loot != null and r.pending_loot.item_count() == 1 and String(r.pending_loot.items()[0].def.id) == want and r.travel.clock.total == total, "战利品里就是它")
	t.check(not Bunkhouse.walk(r, Bunkhouse.EXIT), "战利品没收完不走")
	r.pending_loot = null
	t.check(not Bunkhouse.take(r, 0) and not Bunkhouse.can_take(_copy(r)), "只有一次")
	r.dispose()


static func run_exit(t: TestCase) -> void:
	t.begin("HIDDEN-04 · 出口：更浅一层的普通点，没有合适的就回入口；走完合上")
	var c := CS._content()
	var far := 0
	var home := 0
	for i in 8:
		var r := _at_door(c, true, 1 + i * 20)
		var from: int = r.bunkhouse.node
		Bunkhouse.enter(r)
		_to(r, [Bunkhouse.BUNKS, Bunkhouse.TOOLS, Bunkhouse.EXIT])
		var to := Bunkhouse.exit_node(r)
		var total := r.travel.clock.total
		if to >= 0:
			far += 1
			var n := r.map.get_node(to)
			t.check(int(n.layout.row) == int(r.map.get_node(from).layout.row) - 1 and NodeEvents.effective_type(n) in [&"search", &"rest", &"shop"], "落点 %d 合法" % to)
		else:
			home += 1
		t.check(Bunkhouse.depart(r) and r.travel.current_id == (to if to >= 0 else from) and r.travel.clock.total == total, "到位，不另扣")
		t.check(r.bunkhouse.done and not Bunkhouse.can_enter(r), "合上了")
		r.dispose()
	t.check(far > 0, "有通到别处的（%d），有回入口的（%d）" % [far, home])


static func run_saves(t: TestCase) -> void:
	t.begin("HIDDEN-04 · 存档：写出再读回一样；坏档和旧档当没有")
	var c := CS._content()
	var r := _at_door(c)
	Bunkhouse.enter(r)
	Bunkhouse.walk(r, Bunkhouse.BUNKS)
	t.eq(Bunkhouse.read(r, JSON.parse_string(JSON.stringify(r.bunkhouse))), r.bunkhouse, "来回一样")
	for row in [["node", 99999], ["at", 7], ["at", Bunkhouse.CART], ["at", true], ["side", 1], ["sent", true], ["sent", 1], ["items", ["slip_strap"]],
			["taken", r.bunkhouse.items[0]], ["entered", false], ["done", true], ["found", 1]]:
		var bad: Dictionary = r.bunkhouse.duplicate(true)
		bad[row[0]] = row[1]
		t.check(Bunkhouse.read(r, bad).is_empty(), "拒绝 %s=%s" % row)
	var old := r.to_dict()
	old.erase("bunkhouse")
	var copy := RunState.from_dict(old, r.chapter, r.items, r.enemies, r.sets)
	t.check(copy.bunkhouse.is_empty() and copy.cart == null, "旧档不补")
	copy.dispose()
	r.dispose()
