## AREA-EVEN-01：主图一趟带出多少，小型区域和隐藏区照这把尺子比：
##   godot --headless --path . --script res://tools/sim/side_ruler.gd -- map <章节> <局数> [从第几局起]
##   …… side_ruler.gd -- side <区域> <趟数>
## 小型区域：随便走的、最会走的各走这么多趟，记值多少、点和拖一共几下（双击搬一件算一下）
##   …… side_ruler.gd -- hidden <主图> <处数>
## 隐藏区：找到这么多处，随便走的、最会走的各走一遍，记里面拿到的值多少、花几步行动钟、几下
## 主图：中图、普通难度、白天、没有天候，战斗都当打赢了，只看搜刮（机器人就是 [code]encumbrance_sim.gd[/code] 那一个）。
## 每局一行：多带出多少（撤离时的价值减出发时的）、用掉几步行动钟、走了几步。金币不算
extends "res://tools/sim/encumbrance_sim.gd"

const CAP := 2000     # 单件最多按这么多算：偶尔一件唯一或传说会盖过整张图


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	if args[0] == "side":
		_side(String(args[1]), int(args[2]))
		quit()
		return
	if args[0] == "hidden":
		_hidden(String(args[1]), int(args[2]))
		quit()
		return
	var chapter := String(args[1])
	var n := int(args[2])
	var from := int(args[3]) if args.size() > 3 else 0
	c = TestSupport.load_content(chapter, ["buffs", "events", "faiths", "recipes", "loadouts", "characters", "hunter_defs", "difficulties", "meta_rules"])
	var kit: LoadoutDef = c.loadouts.filter(func(l: LoadoutDef) -> bool: return l.id == &"standard")[0]
	for d in c.difficulties:
		if d.id == &"normal":
			difficulty = d
	var who: Array = c.characters.filter(func(x: CharacterDef) -> bool: return x.id in [&"marcus", &"brutus", &"andreus"])
	var start: Array = who.map(func(x: CharacterDef) -> int: return _start(kit, x))
	for i in range(from, from + n):
		var seed_ := 1000 + i * 7919
		rng.seed = seed_ * 31 + 7
		var rec := _one_run(&"medium", who[i % who.size()], kit, seed_)
		var sum := 0
		for it: Array in rec.get("items", []):
			sum += mini(int(it[6]), CAP)
		print("MAP ", JSON.stringify({"map": chapter, "seed": seed_, "out": rec.get("extracted", false), "why": rec.get("why", rec.get("error", "")),
			"worth": sum - int(start[i % who.size()]), "steps": rec.get("steps", 0), "left": rec.get("left", 0), "nodes": rec.get("nodes", {})}))
	quit()


func _prepare(f: GameFlow) -> void:
	FS.pass_tutorials(f)
	f.meta.grant_unlock(StringName("main:" + String(c.chapter.id)))


## 出发时背包里已经有的值多少
func _start(kit: LoadoutDef, ch: CharacterDef) -> int:
	var f := FS.flow(c, "encsim", hp)
	_prepare(f)
	var run := f.begin(c.chapter, kit, 1, [] as Array[int], ch, [], difficulty, &"medium")
	var sum := 0
	for inst: ItemInstance in run.board.items():
		sum += mini(ItemValue.of(inst.def), CAP)
	FS.cleanup("encsim")
	return sum


#region 小型区域
## 两种走法：随便走的不翻东西、不回头、见什么拿什么；最会走的看得出哪样值钱，也肯腾地方
const WAYS := ["随便走", "最会走"]
const HOME_BEFORE := {"old_well": &"tangled_wood", "moving_day": &"sunken_mine", "empty_market": &"frozen_ford"}

var _ops := 0


func _side(area: String, trips: int) -> void:
	var f := NodeTrial.new_flow("user://side_ruler")
	f.meta.grant_unlock(StringName("main:" + String(HOME_BEFORE[area])))
	f.meta.core_clears.append(HOME_BEFORE[area])
	f.skip_prologue()
	for way in WAYS.size():
		var worth: Array[int] = []
		var ops: Array[int] = []
		for s in trips:
			f.meta.side_waits.clear()
			_ops = 0
			rng.seed = s
			f.begin(f.chapter_of(StringName(area)), null, s + 1)
			f.resume()
			while f.screen == GameFlow.Screen.EVENT:
				f.choose_event(0)
				f.resume()
				_ops += 1
			match area:
				"old_well":
					worth.append(_well(f, way == 1))
				"moving_day":
					worth.append(_moving(f, way == 1))
				"empty_market":
					worth.append(_market(f, way == 1))
			worth[-1] += _parting(f.run, StringName(area), way == 1)
			ops.append(_ops)
		print("%s · %s：平均 %d，中位 %d；%.1f 下，最多 %d" % [area, WAYS[way], _mean(worth), _middle(worth), _mean(ops), ops.max()])
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


## 离开前那一次三选一（[SidePick]）：随便走的闭眼拿，最会走的拿最值钱的。
func _parting(run: RunState, where: StringName, smart: bool) -> int:
	run.side_pick = {}
	if _old() or not SidePick.offer(run, where):
		return 0
	_ops += 2     # 挑、确认
	var values: Array = run.side_pick.items.map(func(id: String) -> int: return _worth(run.items.get_def(StringName(id))))
	return values.max() if smart else values[rng.randi_range(0, values.size() - 1)]


## 命令最后写 old = 照改之前的样子算
static func _old() -> bool:
	return OS.get_cmdline_user_args()[-1] == "old"


static func _mean(list: Array[int]) -> float:
	return list.reduce(func(a: int, b: int) -> int: return a + b, 0) / float(maxi(1, list.size()))


static func _middle(list: Array[int]) -> int:
	var sorted := list.duplicate()
	sorted.sort()
	@warning_ignore("integer_division")
	return sorted[sorted.size() / 2]


static func _worth(d: ItemDef) -> int:
	return mini(ItemValue.of(d), CAP) if d != null else 0


func _move(from: GridInventory, uid: int, to: GridInventory) -> bool:
	if not InventoryService.transfer_auto(from, uid, to):
		return false
	_ops += 1
	return true
#endregion


#region 旧井
var _from: Dictionary = {}     # 编号 → 哪一层拿的


func _well(f: GameFlow, smart: bool) -> int:
	var m := WellModule.of(f.run)
	_from.clear()
	while m.next_id() >= 0:
		f.well_down()
		_ops += 1
		_grab(f, m, smart)
	while smart and m.depth() == m.bottom() and m.ground.item_count() > 0 and m.rings_left() > 0 and CountdownModule.of(f.run).left() > 1:
		f.well_wait()
		_ops += 1
		_grab(f, m, smart)
	f.well_up()
	_ops += 2     # 上去、回营地
	return m.sent.reduce(func(sum: int, i: StringName) -> int: return sum + _worth(f.items.get_def(i)), 0)


func _grab(f: GameFlow, m: WellModule, smart: bool) -> void:
	var list := m.ground.items().duplicate()
	if smart:
		list.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return _guess(a) > _guess(b))
	var one_by_one := _ops
	var kept := list.size()
	for inst: ItemInstance in list:
		var pail := m.pail if m.pail_here() and m.rings_left() > 0 else null
		if (pail != null and _move(m.ground, inst.uid, pail)) or _move(m.ground, inst.uid, m.sack):
			_from[inst.uid] = m.depth()
		elif smart:
			_swap(m, inst, pail if pail != null else m.sack)
	if not _old() and _ops - one_by_one == kept and m.ground.item_count() == 0:
		_ops = one_by_one + 1     # 三件都放得下：按一下「全部拾取」
	# 最会走的：第一次铃随便用，剩下两次留给没有光的那几层。随便走的：桶差不多满了就拉
	if m.can_ring() and m.pail.free_cell_count() <= 4 and (not smart or m.rings_left() > 2 or m.is_dark()) or m.depth() == m.bottom():
		if f.well_ring():
			_ops += 1


## 放不下就扔掉浅两层以上拿的，腾地方给它
func _swap(m: WellModule, inst: ItemInstance, to: GridInventory) -> void:
	var old: Array = to.items().filter(func(i: ItemInstance) -> bool: return int(_from.get(i.uid, 0)) <= m.depth() - 2)
	old.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return int(_from[a.uid]) < int(_from[b.uid]))
	while not old.is_empty() and not to.can_admit(inst.def):
		to.remove((old.pop_front() as ItemInstance).uid)
		_ops += 1
	if _move(m.ground, inst.uid, to):
		_from[inst.uid] = m.depth()


func _guess(i: ItemInstance) -> float:
	return float(i.def.cell_count()) if WellThings.is_shade(i.def) else ItemValue.of(i.def) / float(i.def.cell_count())
#endregion


#region 搬家
## 随便走的：点了名的先搬，别的有空就搬，都放第一个塞得下的地方。最会走的：四条都做到（装车照能找到的最好一种摆法算）
func _moving(f: GameFlow, smart: bool) -> int:
	var m := MovingModule.of(f.run)
	for at: int in m.rooms:
		_ops += 2     # 走过去、收起来
		var ground: GridInventory = m.rooms[at]
		var list: Array = ground.items().duplicate()
		list.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return _named(m, a) and not _named(m, b))
		for inst: ItemInstance in list:
			var key := HouseThings.key_of(inst)
			if (m.notes.has("his") and HouseThings.HIS.has(key)) or (not _named(m, inst) and m.load_cells() >= m.rule.load_min):
				continue
			_move(ground, inst.uid, m.cart)
	if smart:
		_repack(m)
	_ops += 3     # 走回门口、结账、回营地
	var sum := 0
	for i in m.picks():
		var values := m.offer(i).map(_worth)
		sum += values.max() if smart else values[rng.randi_range(0, values.size() - 1)]
		_ops += 2 if _old() else 1     # 挑；以前每件都要确认一次
	var gift := 0
	for key in m.left_behind():
		var give := HouseThings.gift(key)
		gift = maxi(gift, _worth(f.items.get_def(give["id"])) * int(give["count"]))
	_ops += 2     # 挑送的那件、确认
	return sum + gift + m.row_coins()


## 随手摆完还差几条的，换几百种摆法找最好的一种。多花的手按「每件重摆一次」算
func _repack(m: MovingModule) -> void:
	var keys: Array = []
	for board: GridInventory in [m.cart] + m.rooms.values():
		keys.append_array(board.items().map(HouseThings.key_of))
	var best := m.picks()
	for _try in 600:
		if best >= m.notes.size():
			return
		var cart := GridInventory.new(m.rule.cart, 0, false)
		var order := MapRng.shuffled(keys, rng)
		order.sort_custom(func(a: String, b: String) -> bool: return _note_of(m, a) and not _note_of(m, b))
		for key: String in order:
			if (m.notes.has("his") and HouseThings.HIS.has(key)) or (not _note_of(m, key) and HouseNotes.taken(HouseNotes.car_of(cart)).size() >= m.rule.load_min):
				continue
			var inst := ItemInstance.create(HouseThings.def(key))
			for _spot in 12:
				if cart.place(inst, Vector2i(rng.randi_range(0, m.rule.cart.x - 1), rng.randi_range(0, m.rule.cart.y - 1)), rng.randi_range(0, 3)):
					break
		var was := m.cart
		m.cart = cart
		if m.picks() > best:
			best = m.picks()
			_ops += was.item_count()
		else:
			m.cart = was


static func _note_of(m: MovingModule, key: String) -> bool:
	return m.notes.has(key) or (m.notes.has("pots") and HouseThings.POTS.has(key))


static func _named(m: MovingModule, inst: ItemInstance) -> bool:
	return _note_of(m, HouseThings.key_of(inst))
#endregion


#region 集市
const LOOP := [8, 7, 4, 1, 2, 3, 6, 5]


## 都绕一圈，每摊直接拿一件，站起来的都打赢：随便走的闭眼拿，最会走的拿最值钱的。只换不拿的，总价值不会变多
func _market(f: GameFlow, smart: bool) -> int:
	var sum := 0
	for id: int in LOOP:
		var stall := LanternStall.new(f.run.map.get_node(id), f.run.economy, f.items, f.run.wallet, LanternModule.of(f.run).rule.table)
		var values := stall.board.items().map(func(i: ItemInstance) -> int: return _worth(i.def))
		_ops += 4     # 走过去、拿、确认、收起
		if values.is_empty():
			continue
		sum += values.max() if smart else values[rng.randi_range(0, values.size() - 1)]
	return sum
#endregion


#region 隐藏区
const HIDDEN := {&"free_mode": &"library", &"clockwork_hourglass": &"loft", &"sunken_mine": &"bunkhouse", &"frozen_ford": &"ice_road",
	&"tangled_wood": &"root_house", &"stranded_hulk": &"rolling_hold"}


func _hidden(chapter: String, want: int) -> void:
	var f := NodeTrial.new_flow("user://side_ruler")
	f.meta.grant_unlock(StringName("main:" + chapter))
	f.skip_prologue()
	var seen := 0
	var got := {"worth": [[], []], "ops": [[], []], "clock": [[], []]}
	var s := 0
	while seen < want and s < want * 12:
		s += 1
		rng.seed = s
		var run := f.begin(f.chapter_of(StringName(chapter)), null, s, [] as Array[int], null, [], f.difficulties[0], &"medium")
		if run.travel.current_id < 0:
			run.library_enabled = true
			f.pick_spawn(run.map.entry_ids[0])
		var ways := _hideout(run)
		if ways.is_empty():
			continue
		seen += 1
		for way in 2:
			_ops = 0
			ways[way][0] += _parting(run, HIDDEN[run.chapter.id], way == 1)
			ways[way][1] += _ops
			for i in 3:
				var key: String = ["worth", "ops", "clock"][i]
				got[key][way].append(int(ways[way][i]))
	for way in WAYS.size():
		var list: Array[Array] = []
		for key: String in ["worth", "ops", "clock"]:
			var one: Array[int] = []
			one.assign(got[key][way])
			list.append(one)
		print("%s 隐藏区 · %s：%d 处（%d 局），平均 %d，中位 %d；%.1f 下；%.1f 步行动钟" % [chapter, WAYS[way], seen, s, _mean(list[0]), _middle(list[0]), _mean(list[1]), _mean(list[2])])
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


## [[值多少, 几下, 几步行动钟] 随便走的, 同样三个数 最会走的]。这一局没有就是空的
func _hideout(run: RunState) -> Array:
	var worth := func(id: Variant) -> int: return _worth(run.items.get_def(StringName(String(id))))
	match run.chapter.id:
		&"free_mode":
			if run.library.is_empty():
				return []
			var two: Array = run.library.items.map(worth)
			return [[two[rng.randi_range(0, 1)], 3, 0], [two.max(), 3, 0]]     # 三个点本来就在路上，多花的只是绕路
		&"clockwork_hourglass":
			if run.loft.is_empty():
				return []
			var parts: Array = run.loft.items.map(worth)
			return [[parts[rng.randi_range(0, 2)], 7, StillLoft.SEARCH_COST], [parts.max(), 7, StillLoft.SEARCH_COST]]
		&"sunken_mine":
			if run.bunkhouse.is_empty():
				return []
			var tools: Array = run.bunkhouse.items.map(worth)
			return [[tools[rng.randi_range(0, 2)], 7, 3 * Bunkhouse.STEP_COST], [tools.max(), 7, 3 * Bunkhouse.STEP_COST]]
		&"frozen_ford":
			if run.ice_road.is_empty():
				return []
			return [[0, 5, 3 * IceRoad.STEP_COST], [worth.call(run.ice_road.item), 7, 3 * IceRoad.STEP_COST]]
		&"tangled_wood":
			run.root_house = RootHouse._make(run, run.travel.current_id)
			return [_cut(run, false), _cut(run, true)]
		&"stranded_hulk":
			run.rolling_hold = RollingHold._make(run, run.travel.current_id)
			return [_push(run, false), _push(run, true)]
	return []


## 随便走的：看见露头的就顺着砍，没有就挑还盖得最满的一块。最会走的：五刀拿得到的里最值钱的那一组（地上看得出轮廓）
func _cut(run: RunState, smart: bool) -> Array:
	var items: Array = run.root_house.items
	var worth := func(one: Dictionary) -> int: return _worth(run.items.get_def(StringName(String(one.id)))) * int(one.n)
	var best := 0
	if smart:
		for mask in 1 << items.size():
			var cells: Array = []
			var sum := 0
			for i in items.size():
				if mask >> i & 1:
					cells.append_array(RootHouse.cells_of(run, items[i]))
					sum += worth.call(items[i])
			if sum > best and RootHouse.coverable(cells, RootHouse.CUTS):
				best = sum
		return [best, RootHouse.CUTS + 2, RootHouse.CUTS]
	var open := {}
	for cut in RootHouse.CUTS:
		var spots := []
		var top := -1
		for y in RootHouse.SIZE.y - 1:
			for x in RootHouse.SIZE.x - 1:
				var box := RootHouse.cut_cells(Vector2i(x, y))
				var fresh := box.filter(func(spot: Vector2i) -> bool: return not open.has(spot)).size()
				var known := 0
				for one: Dictionary in items:
					var cells := RootHouse.cells_of(run, one)
					if cells.any(func(spot: Vector2i) -> bool: return open.has(spot)):
						known += cells.filter(func(spot: Vector2i) -> bool: return box.has(spot) and not open.has(spot)).size()
				var score := known * 10 + fresh
				if score > top:
					top = score
					spots.clear()
				if score == top:
					spots.append(box)
		for spot: Vector2i in spots[rng.randi_range(0, spots.size() - 1)]:
			open[spot] = true
	for one: Dictionary in items:
		if RootHouse.cells_of(run, one).all(func(spot: Vector2i) -> bool: return open.has(spot)):
			best += worth.call(one)
	return [best, RootHouse.CUTS + 2, RootHouse.CUTS]


## 随便走的：六次都乱压。最会走的：六次以内拿得到的里最值钱的那一组
func _push(run: RunState, smart: bool) -> Array:
	var room := run.rolling_hold
	var best := 0
	if smart:
		for mask: int in RollingHold.reachable(room, RollingHold.PUSHES):
			var sum := 0
			for i in RollingHold.BOXES.size():
				sum += RollingHold.value_of(run, room.goods[i]) if mask >> i & 1 else 0
			best = maxi(best, sum)
		return [best, RollingHold.PUSHES + 2, RollingHold.PUSHES]
	for i in RollingHold.PUSHES:
		room.boxes = RollingHold.slide(room, rng.randi_range(0, 3))
	for i in RollingHold.BOXES.size():
		best += RollingHold.value_of(run, room.goods[i]) if room.boxes[i].got else 0
	return [best, RollingHold.PUSHES + 2, RollingHold.PUSHES]
#endregion
