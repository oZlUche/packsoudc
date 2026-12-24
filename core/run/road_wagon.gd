## EXTRACT-01 顺路的货车（设计稿 docs/plans/2026-12-24-ways-out.md 第一节）。
##
## 每局三成概率，图上中段一个普通休息点停着一辆货车，停到倒计时走过六成。走到那儿能搭车离开：成功撤离、不收钱，
## 但只带得走摆进 4×4 车厢的（[WagonBed]），其余的当场算丢。搭车不算击败首领，也不开下一档难度。
## 账是 [member RunState.wagon]：{"node", "until"（倒计时走到多少就开走）, "seen"}；没有为空。点的内容里另记一个 [constant KEY]，别的特殊点靠它避开
class_name RoadWagon
extends RefCounted

const CHANCE := 30
const STAY := 0.6
## 中段：离出发点的步数占最远那个点的几成
const NEAR := 0.25
const FAR := 0.7
const KEY := "wagon"
const REASON := &"wagon"
## 测试关掉它：固定种子的老用例验的是商队等别的东西，不该因为这一局掷中货车而改
static var allowed := true
const GamblerTable := preload("res://core/run/roles/gambler_table.gd")


#region 投放
## 开局落位时掷一次；随机数自己一条，没掷中什么也不碰
static func offer(run: RunState) -> Dictionary:
	if not allowed or run.chapter == null or run.travel == null or run.chapter.profile != &"" or FieldRest.is_tutorial(run):
		return {}
	var cd := CountdownModule.of(run)
	if cd == null or not cd.has_countdown():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("road_wagon:%d" % run.run_seed)
	if rng.randi_range(0, 99) >= CHANCE:
		return {}
	var until := floori(cd.limit() * STAY)
	var stops := sites(run, until)
	if stops.is_empty():
		return {}
	var node: int = stops[rng.randi_range(0, stops.size() - 1)]
	run.map.get_node(node).content[KEY] = true
	return {"node": node, "until": until, "seen": false}


## 能停车的点：中段、还没去过、开走之前走得到的普通休息点。有单向路的图（雷鸣山径）只停在半山以下
static func sites(run: RunState, until: int) -> Array[int]:
	var here := run.travel.current_id
	var steps := MapNavigator.distance_map(run.map, here)
	var top := 1
	for id in steps:
		top = maxi(top, int(steps[id]))
	var climb := HunterSystem.has_one_way_roads(run.map)
	var rows := CloudStation.row_count(run) if climb else 0
	var shut := {}
	for id in run.map.node_ids():
		if NodeEvents.effective_type(run.map.get_node(id)) in [&"extract", &"core"]:
			shut[id] = true
	var cd := CountdownModule.of(run)
	var out: Array[int] = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if not steps.has(id) or not CaravanStop.ordinary(n) or n.is_visited() or id in run.map.entry_ids or id in run.map.goal_ids:
			continue
		if not n.content.is_empty() and n.content.keys() != ["event"]:
			continue
		if climb:
			if CloudStation.row_of(n) * 2 >= rows:
				continue
		elif steps[id] < top * NEAR or steps[id] > top * FAR:
			continue
		var cost := CaravanStop._cost_to_stop(run.map, here, id, shut)
		if cost >= 0 and cd.spent_at(run.travel.clock.total + cost * maxi(1, run.travel.action_cost_mult)) < until:
			out.append(id)
	return out
#endregion


#region 车还在不在
## 还停多久；没有车、开走了是 0
static func left(run: RunState) -> int:
	var cd := CountdownModule.of(run) if run != null and not run.wagon.is_empty() else null
	return maxi(0, int(run.wagon["until"]) - cd.spent()) if cd != null else 0


## 地图上看不看得见：走到过相邻的点（或者就在那儿）以后一直看得见，车走了就没了
static func visible_to_player(run: RunState) -> bool:
	if left(run) <= 0:
		return false
	if not run.wagon["seen"] and run.travel != null:
		var here := run.travel.current_id
		var at := int(run.wagon["node"])
		run.wagon["seen"] = here == at or run.map.neighbors(here).has(at) or run.map.neighbors(at).has(here)
	return run.wagon["seen"]


## 站在车旁边、手头没有别的事
static func can_board(run: RunState) -> bool:
	return left(run) > 0 and run.travel != null and run.travel.current_id == int(run.wagon["node"]) \
		and StillLoft.settled(run) and GamblerTable.hand(run).is_empty()
#endregion


#region 离开
## 没装上车、会丢掉的（固定在身上的、结算时收回的不算；没付钱的和受托的也列）
static func left_behind(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for inst: ItemInstance in run.board.items():
		if not (inst.is_pinned() or inst.is_issued() or run.issued_by_record(inst)):
			out.append(inst)
	return out


static func worth(list: Array[ItemInstance]) -> int:
	var sum := 0
	for inst in list:
		sum += ItemValue.of_instance(inst)
	return sum


## 开车：没装上的留在路边，车厢里的照原样摆成带回去的那块棋盘，照撤离结算。走不了返回 false
static func depart(run: RunState) -> bool:
	var bed := run.cart as WagonBed
	if bed == null or not can_board(run):
		return false
	run.reconcile_owned()
	var old := run.board
	var fresh := GridInventory.new(Vector2i(maxi(old.size.x, WagonBed.SIZE.x), maxi(old.size.y, WagonBed.SIZE.y)), old.id, true)
	fresh.loose_cells = true
	var pinned: Array[ItemInstance] = []
	for inst: ItemInstance in MineCart.unpack(old):
		if inst.is_pinned():
			pinned.append(inst)
		else:
			run.storage.insert(inst)
	for inst: ItemInstance in MineCart.bags_first(bed.empty()):
		if not fresh.place(inst, inst.origin, inst.rotation):
			push_error("RoadWagon: uid %d 装不回去，留在路边" % inst.uid)
			run.storage.insert(inst)
	for inst in pinned:
		if not fresh.try_add(inst):
			run.storage.insert(inst)
	for y in fresh.size.y:     # 车厢外面不能再塞东西
		for x in fresh.size.x:
			if (x >= WagonBed.SIZE.x or y >= WagonBed.SIZE.y) and fresh.cell_uid(Vector2i(x, y)) == GridInventory.EMPTY_UID:
				fresh.set_blocked(Vector2i(x, y), true)
	run.cart = null
	run.board = fresh
	run.events.board = fresh
	return run.leave_early(REASON)
#endregion


static func read(run: RunState, raw: Variant) -> Dictionary:
	if not raw is Dictionary or run.map == null:
		return {}
	var d := raw as Dictionary
	for key: String in ["node", "until"]:
		if not (d.get(key) is int or d.get(key) is float) or float(d[key]) != floorf(float(d[key])):
			return {}
	if not d.get("seen") is bool or not run.map.has_node(int(d.node)) or run.map.get_node(int(d.node)).type != &"rest" or int(d.until) <= 0:
		return {}
	return {"node": int(d.node), "until": int(d.until), "seen": d.seen}
