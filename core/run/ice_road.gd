## HIDDEN-03 冰下的路：冰封渡口的隐藏区（设计稿 docs/plans/2026-12-23-ford-hidden.md）。
##
## 每局四分之一概率，挂在一岸的一个普通搜索点上，出口是对岸的一个普通点，开局就定好；认入口的做法和 [StillLoft] 一样。
## 里面四个格子一条路走到底，不能回头，也没有猎手：每走一格花一步行动钟、升 1 级寒意（满级照扣体力）。
## 中间那格有只冻住的箱子：烧一件可燃材料开它，或者不管它赶紧走（下一格不升寒意）。
## 整份状态是 [member RunState.ice_road] 这个字典，每一下都落盘，读档不能反悔
class_name IceRoad
extends RefCounted

const CHANCE := 25
const STEP_COST := 1
const Patch := preload("res://core/run/scavenger_patch.gd")

enum { HOLE, CHEST, DEEP, EXIT }
const OUTSIDE := -1


#region 投放
static func is_chapter(run: RunState) -> bool:
	return run.chapter != null and run.chapter.id == &"frozen_ford"


## 开局落位时掷一次。只读大图，不改；随机数自己一条
static func offer(run: RunState, learned: bool) -> Dictionary:
	if not is_chapter(run) or run.travel == null or run.items == null or ChillModule.of(run) == null:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ice_road:%d" % run.run_seed)
	if rng.randi_range(0, 99) >= CHANCE:
		return {}
	var pairs := _pairs(run)
	if pairs.is_empty():
		return {}
	var pair: Array = pairs[rng.randi_range(0, pairs.size() - 1)]
	var prize := _prize(run, run.map.get_node(pair[0]), rng)
	if prize == "":
		return {}
	return {"node": pair[0], "to": pair[1], "found": learned, "entered": false, "at": OUTSIDE, "item": prize, "opened": false, "done": false}


## 哪一岸：-1 左岸、1 右岸、0 在河上
static func bank(run: RunState, id: int) -> int:
	var walls: Array = run.map.layout_meta.get("walls", [])
	return 0 if walls.is_empty() else signi(int(run.map.get_node(id).layout.get("col", walls[0])) - int(walls[0]))


## 普通点：搜索、休息、商店，身上只有照章程发的内容。右岸每个点都带着「不出林地」，不算特别
static func _plain(n: MapNode) -> bool:
	if n.type not in [&"search", &"rest", &"shop"] or NodeEvents.effective_type(n) != n.type:
		return false
	return n.content.get("event", "") in ["", String(n.type) + "_default"] \
		and n.content.keys().all(func(key: String) -> bool: return key in ["event", "search_kind", "resource_kinds", "no_kinds"])


## [入口, 出口] 的全部配法：入口是走得到的普通搜索点；出口是对岸离它最近（先比层、再比列）、从那儿走得到撤离点的普通点
static func _pairs(run: RunState) -> Array:
	var extracts := run.map.node_ids().filter(func(id: int) -> bool: return run.map.get_node(id).type == &"extract")
	var taken: Array = run.locked_store.get("sites", []) + GuardianRack._guard_ids(run).keys() + run.map.entry_ids + run.map.goal_ids
	taken.append_array([run.race.get("target", -1), run.travel.current_id])
	var plain: Array[int] = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if _plain(n) and not n.is_visited() and id not in taken and bank(run, id) != 0:
			plain.append(id)
	var out: Array = []
	for id in plain:
		if run.map.get_node(id).type != &"search" or LockedStore._path(run, run.travel.current_id, [id], []).is_empty():
			continue
		var here: Dictionary = run.map.get_node(id).layout
		var best := -1
		var least := 1 << 30
		for to in plain:
			var there: Dictionary = run.map.get_node(to).layout
			var gap := absi(int(there["row"]) - int(here["row"])) * 100 + absi(int(there["col"]) - int(here["col"]))
			if bank(run, to) == -bank(run, id) and gap < least and not LockedStore._path(run, to, extracts, []).is_empty():
				best = to
				least = gap
		if best >= 0:
			out.append([id, best])
	return out


## 箱子里那一件：能搜出来的东西里稀有以上的，档次权重和在入口那个点上搜一样
static func _prize(run: RunState, node: MapNode, rng: RandomNumberGenerator) -> String:
	var rules := run.events.rules.search if run.events != null and run.events.rules != null else null
	if rules == null:
		return ""
	var pool := SearchSession.candidates(rules, run.items).filter(func(id: StringName) -> bool: return run.items.get_def(id).rarity >= 2)
	var i := MapRng.pick_index(SearchSession.item_weights(pool, rules, run.items, run.events.depth_at(node), node.danger, {}), rng)
	return String(pool[i]) if i >= 0 else ""
#endregion


#region 进出
## 站在入口那个点上，而且这个点的事已经了结
static func _here(run: RunState) -> bool:
	if run == null or run.ice_road.is_empty() or not StillLoft.settled(run):
		return false
	var n := run.current_node()
	return n != null and n.id == run.ice_road.node and n.is_visited() and not n.content.get("revisit_event", false)


## 搜完那个点回到地图时问一次：认出入口了没有。返回这一次是不是新认出来的
static func notice(run: RunState) -> bool:
	if not _here(run) or run.ice_road.found:
		return false
	run.ice_road.found = true
	return true


static func inside(run: RunState) -> bool:
	return run != null and not run.ice_road.is_empty() and int(run.ice_road.at) != OUTSIDE


static func can_enter(run: RunState) -> bool:
	return _here(run) and bool(run.ice_road.found) and not run.ice_road.done and not inside(run)


static func enter(run: RunState) -> bool:
	if not can_enter(run):
		return false
	run.ice_road.at = HOLE
	run.ice_road.entered = true
	return true


static func can_walk(run: RunState) -> bool:
	return inside(run) and StillLoft.settled(run) and int(run.ice_road.at) < EXIT


## 下一格会不会升寒意：没碰箱子、赶紧走的那一格不升
static func next_climbs(run: RunState) -> bool:
	return int(run.ice_road.at) != CHEST or bool(run.ice_road.opened)


## 往前一格：先花行动钟，再升寒意。时间或体力用完就是行动失败
static func walk(run: RunState) -> bool:
	if not can_walk(run):
		return false
	var cold := next_climbs(run)
	run.ice_road.at += 1
	run.travel.wait(STEP_COST, &"ice_road")
	var cd := CountdownModule.of(run)
	if cd != null:
		cd.evaluate_status()
	var chill := ChillModule.of(run)
	if cold and chill != null and not run.is_over():
		chill.climb()
	return true


## 从现在起走到对岸会怎样，只算不动：{level, vitality, steps, left}。[param open] = 开不开箱子；left = 到时还剩几步倒计时，-1 = 没有倒计时
static func forecast(run: RunState, open: bool) -> Dictionary:
	var at := maxi(HOLE, int(run.ice_road.at))
	var climbs := EXIT - at
	if at <= CHEST and not open:
		climbs -= 1
	var chill := ChillModule.of(run)
	var out := chill.climb_forecast(climbs) if chill != null else {"level": 0, "vitality": 0}
	out["steps"] = (EXIT - at) * STEP_COST
	var cd := CountdownModule.of(run)
	out["left"] = maxi(0, cd.limit() - cd.spent_at(run.travel.clock.total + int(out["steps"]))) if cd != null and cd.has_countdown() else -1
	return out


static func can_depart(run: RunState) -> bool:
	return inside(run) and StillLoft.settled(run) and run.ice_road.at == EXIT


## 从出口上到对岸：这一处就此合上。走事件挪人的那条路，不花行动点
static func depart(run: RunState) -> bool:
	if not can_depart(run):
		return false
	run.ice_road.at = OUTSIDE
	run.ice_road.done = true
	SidePick.offer(run, &"ice_road")
	run.relocate(MoveIntent.teleport(run.travel.current_id, run.ice_road.to, 0))
	return true
#endregion


#region 箱子
static func can_melt(run: RunState) -> bool:
	return inside(run) and StillLoft.settled(run) and run.ice_road.at == CHEST and not run.ice_road.opened


## 背包里能拿来烤箱子的材料，同一种只列一件；贵重物（木雕神像、织锦挂毯）不算材料，不拿来烧
static func fuel(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var chill := ChillModule.of(run)
	if chill == null:
		return out
	var seen := {}
	for i in run.board.items():
		var inst := i as ItemInstance
		if not seen.has(inst.def.id) and inst.def.id not in chill.rule.fuel_items and chill.why_not(inst) == "":
			seen[inst.def.id] = true
			out.append(inst)
	return out


## 烧掉一件材料开箱，走战利品屏
static func melt(run: RunState, uid: int) -> bool:
	if not can_melt(run):
		return false
	var pick := fuel(run).filter(func(i: ItemInstance) -> bool: return i.uid == uid)
	var def := run.items.get_def(StringName(run.ice_road.item))
	if pick.is_empty() or def == null or not Patch._consume_one(run.board, pick[0]):
		return false
	run.ice_road.opened = true
	var box := GridInventory.new(Vector2i(6, 4), 0, false)
	box.try_add(ItemInstance.create(def), true)
	run._offer_loot(box)
	return true
#endregion


#region 存档
## 读回来的不合法就当这一局没有这条路
static func read(run: RunState, raw: Variant) -> Dictionary:
	if not raw is Dictionary or not is_chapter(run) or run.map == null or run.travel == null:
		return {}
	var d := raw as Dictionary
	for key: String in ["node", "to", "at"]:
		if not (d.get(key) is int or d.get(key) is float) or float(d[key]) != floorf(float(d[key])):
			return {}
	for key: String in ["found", "entered", "opened", "done"]:
		if not d.get(key) is bool:
			return {}
	if not d.get("item") is String or run.items.get_def(StringName(d.item)) == null:
		return {}
	var s := {"node": int(d.node), "to": int(d.to), "found": d.found, "entered": d.entered, "at": int(d.at), "item": d.item, "opened": d.opened, "done": d.done}
	if not run.map.has_node(s.node) or not run.map.has_node(s.to) or run.map.get_node(s.node).type != &"search":
		return {}
	if bank(run, s.node) == 0 or bank(run, s.to) != -bank(run, s.node) or s.at < OUTSIDE or s.at > EXIT:
		return {}
	if s.at != OUTSIDE and (s.done or s.node != run.travel.current_id):
		return {}
	if (s.at != OUTSIDE or s.opened or s.done) and not (s.entered and s.found):
		return {}
	if (s.opened and s.at == HOLE) or (s.entered and s.at == OUTSIDE and not s.done):
		return {}
	return s
#endregion
