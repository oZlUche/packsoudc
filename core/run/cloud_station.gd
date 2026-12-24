## HIDDEN-05 云上驿站：雷鸣山径的隐藏区（设计稿 docs/plans/2026-12-23-ridge-hidden.md）。
##
## 每局四分之一概率，挂在中间几层的一个普通搜索点上；搜完那个点认出入口（以前进去过的一开始就认得）。
## 里面四个格子，不进大图的节点表。吊篮去下面一层、自己挑点；栈道去上面第二层、随机一个点。走了一边另一边就断。
## 整份状态是 [member RunState.cloud] 这个字典，每一下都落盘，读档不能反悔
class_name CloudStation
extends RefCounted

const CHANCE := 25
const BASKET_COST := 1
const PLANK_COST := 1
## 栈道往上几层
const PLANK_ROWS := 2

enum { ENTRY, HALL, BASKET, PLANK }
const OUTSIDE := -1
const LINKS := {ENTRY: [HALL], HALL: [ENTRY, BASKET, PLANK], BASKET: [HALL], PLANK: [HALL]}


static func is_chapter(run: RunState) -> bool:
	return run != null and run.chapter != null and run.chapter.id == &"thunder_ridge" and run.chapter.profile == &"" \
		and run.chapter.map_source != null and run.chapter.map_source.mode == MapSource.Mode.RANDOM


#region 投放
## 开局落位时掷一次。只读大图，不改；随机数自己一条
static func offer(run: RunState, learned: bool) -> Dictionary:
	if not is_chapter(run) or run.travel == null or run.map == null:
		return {}
	var rng := _rng(run.run_seed)
	if not _hit(rng):
		return {}
	var spots := sites(run)
	if spots.is_empty():
		return {}
	return {"node": spots[rng.randi_range(0, spots.size() - 1)], "found": learned, "entered": false, "at": OUTSIDE, "side": -1, "done": false}


static func _rng(run_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("cloud_station:%d" % run_seed)
	return rng


static func _hit(rng: RandomNumberGenerator) -> bool:
	return rng.randi_range(0, 99) < CHANCE


## 能挂入口的点：中间几层（不含最下面一层、山顶和山顶下一层）、走得到、没有别的特殊用处的搜索点
static func sites(run: RunState) -> Array[int]:
	var top := row_count(run) - 1
	var reach := MapGenerator.reachable_from(run.map, [run.travel.current_id] as Array[int])
	var taken: Array = run.locked_store.get("sites", []) + run.library.get("nodes", []) + [run.race.get("target", -1)]
	var out: Array[int] = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"search" or not InvertedLibrary._ordinary(n) or n.is_visited() or n.content.has("caravan_until"):
			continue
		if row_of(n) < 1 or row_of(n) > top - 2 or not reach.has(id) or id in taken or id in run.map.entry_ids:
			continue
		out.append(id)
	return out


static func row_of(n: MapNode) -> int:
	return int(n.layout.get("row", 0))


static func row_count(run: RunState) -> int:
	var top := 0
	for id in run.map.node_ids():
		top = maxi(top, row_of(run.map.get_node(id)))
	return top + 1
#endregion


#region 进出
static func _quiet(run: RunState) -> bool:
	return run != null and not run.cloud.is_empty() and StillLoft.settled(run)


## 站在入口那个点上，而且这个点的事已经了结
static func _here(run: RunState) -> bool:
	var n := run.current_node() if _quiet(run) else null
	return n != null and n.id == run.cloud.node and n.is_visited() and not n.content.get("revisit_event", false)


## 搜完那个点回到地图时问一次：认出入口了没有。返回这一次是不是新认出来的
static func notice(run: RunState) -> bool:
	if not _here(run) or run.cloud.found:
		return false
	run.cloud.found = true
	return true


static func inside(run: RunState) -> bool:
	return run != null and not run.cloud.is_empty() and int(run.cloud.at) != OUTSIDE


static func can_enter(run: RunState) -> bool:
	return _here(run) and bool(run.cloud.found) and not run.cloud.done and not inside(run)


static func enter(run: RunState) -> bool:
	if not can_enter(run):
		return false
	run.cloud.at = ENTRY
	run.cloud.entered = true
	return true


## 从入口原路出去：还能再进来，选过的那一边不变
static func leave(run: RunState) -> bool:
	if not inside(run) or not _quiet(run) or run.cloud.at != ENTRY:
		return false
	run.cloud.at = OUTSIDE
	return true


static func locked(run: RunState, slot: int) -> bool:
	return (slot == PLANK and run.cloud.side == BASKET) or (slot == BASKET and run.cloud.side == PLANK)


## 这一边现在为什么走不了："" = 走得了；`row` 没有那一层、`spot` 那一层没有合适的点、`life` 体力付不起
static func blocked(run: RunState, slot: int) -> StringName:
	match slot:
		BASKET:
			return &"spot" if below(run).is_empty() else &""
		PLANK:
			if row_of(run.map.get_node(run.cloud.node)) + PLANK_ROWS >= row_count(run) - 1:
				return &"row"
			if above(run).is_empty():
				return &"spot"
			return &"life" if run.vitality.current <= PLANK_COST else &""
	return &""


static func can_walk(run: RunState, slot: int) -> bool:
	return inside(run) and _quiet(run) and slot in LINKS[int(run.cloud.at)] and not locked(run, slot) and blocked(run, slot) == &""


## 在里面走一格，不花行动点。走进吊篮或栈道，另一边就断了
static func walk(run: RunState, slot: int) -> bool:
	if not can_walk(run, slot):
		return false
	run.cloud.at = slot
	if slot in [BASKET, PLANK]:
		run.cloud.side = slot
	return true
#endregion


#region 两个去处
## 吊篮能落的点：下面一层，没去过、没被淹
static func below(run: RunState) -> Array[int]:
	return _landings(run, -1)


## 栈道能落的点：上面第二层
static func above(run: RunState) -> Array[int]:
	var all := _landings(run, PLANK_ROWS)
	var free: Array[int] = []
	for id in all:
		if run.hunters == null or not run.hunters.hunters.any(func(h: Hunter) -> bool: return h.alive and h.node_id == id):
			free.append(id)
	return free if not free.is_empty() else all


static func _landings(run: RunState, up: int) -> Array[int]:
	var row := row_of(run.map.get_node(run.cloud.node)) + up
	var out: Array[int] = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if row_of(n) != row or n.is_visited() or n.type in [&"elite", &"core", &"extract"]:
			continue
		if run.travel.erosion != null and run.travel.erosion.is_eroded(n):
			continue
		if leads_out(run, id):
			out.append(id)
	return out


## 从这个点往上，绕开守着路的猎手，还走得到首领或开着的撤离点
static func leads_out(run: RunState, id: int) -> bool:
	var cd := CountdownModule.of(run)
	var seen := {id: true}
	if run.hunters != null:
		for h: Hunter in run.hunters.hunters:
			if h.alive and h.guarding:
				if h.node_id == id:
					return false
				seen[h.node_id] = true
	var queue: Array[int] = [id]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		for next in MapNavigator.available_moves(run.map, at):
			if not seen.has(next):
				seen[next] = true
				queue.append(next)
		var n := run.map.get_node(at)
		if n.type == &"core" and not n.is_visited():
			return true
		if NodeEvents.effective_type(n) == &"extract" and not (cd != null and cd.extract_closed(n)):
			return true
	return false


## 栈道这一次通到哪个点：种子定的，读档不变
static func plank_node(run: RunState) -> int:
	var all := above(run)
	return all[absi(hash("cloud_plank:%d" % run.run_seed)) % all.size()] if not all.is_empty() else -1


## 坐吊篮花的倒计时：和别的传送同一个算法（超重加倍）
static func basket_cost(run: RunState, to: int) -> int:
	return run.travel.cost_of(MoveIntent.teleport(run.travel.current_id, to, BASKET_COST))


## 坐吊篮下到挑的那个点。这一处就此合上
static func ride(run: RunState, to: int) -> bool:
	if not inside(run) or not _quiet(run) or run.cloud.at != BASKET or to not in below(run):
		return false
	return _go(run, to, BASKET_COST)


## 走栈道上去
static func climb(run: RunState) -> bool:
	if not inside(run) or not _quiet(run) or run.cloud.at != PLANK or blocked(run, PLANK) != &"":
		return false
	var to := plank_node(run)
	run.vitality.spend(PLANK_COST, &"cloud_plank")
	if not _go(run, to, 0):
		return false
	SidePick.offer(run, &"cloud")     # 栈道跳过一层，少搜一个点；吊篮那边多搜一个点
	return true


static func _go(run: RunState, to: int, cost: int) -> bool:
	run.cloud.at = OUTSIDE
	run.cloud.done = true
	return run.relocate(MoveIntent.teleport(run.travel.current_id, to, cost))
#endregion


#region 存档
## 读回来的不合法就当这一局没有驿站
static func read(run: RunState, raw: Variant) -> Dictionary:
	if not raw is Dictionary or not is_chapter(run) or run.map == null or run.travel == null:
		return {}
	var d := raw as Dictionary
	for key: String in ["node", "at", "side"]:
		if not (d.get(key) is int or d.get(key) is float) or float(d[key]) != floorf(float(d[key])):
			return {}
	for key: String in ["found", "entered", "done"]:
		if not d.get(key) is bool:
			return {}
	var s := {"node": int(d.node), "found": d.found, "entered": d.entered, "at": int(d.at), "side": int(d.side), "done": d.done}
	if not run.map.has_node(s.node) or run.map.get_node(s.node).type != &"search":
		return {}
	if s.at < OUTSIDE or s.at > PLANK or s.side not in [-1, BASKET, PLANK]:
		return {}
	if (s.at in [BASKET, PLANK] and s.side != s.at) or (s.at != OUTSIDE and (s.done or s.node != run.travel.current_id)):
		return {}
	if (s.at != OUTSIDE or s.side != -1 or s.done) and not (s.entered and s.found):
		return {}
	if s.done and s.side == -1:
		return {}
	return s
#endregion
