## HIDDEN-02 停摆夹层：机关沙漏的隐藏区（设计稿 docs/plans/2026-12-23-hourglass-hidden.md）。
##
## 每局四分之一概率，挂在一个普通搜索点上；搜完那个点认出入口（以前进去过的一开始就认得）。
## 里面是自己的五个格子，不进大图的节点表，所以有没有它，大图都一样；在里面走不动行动钟、猎手也不动。
## 整份状态是 [member RunState.loft] 这个字典，每一下都落盘，读档不能反悔
class_name StillLoft
extends RefCounted

const CHANCE := 25
const WIND := 6
const SEARCH_COST := 1

enum { ENTRY, FORK, CLOCK, CABINET, EXIT }
const OUTSIDE := -1
const LINKS := {ENTRY: [FORK], FORK: [ENTRY, CLOCK, CABINET], CLOCK: [FORK, EXIT], CABINET: [FORK, EXIT], EXIT: [CLOCK, CABINET]}


#region 投放
## 开局落位时掷一次。只读大图，不改；随机数自己一条
static func offer(run: RunState, learned: bool) -> Dictionary:
	if not HourglassStation.is_chapter(run) or run.travel == null or run.items == null:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("still_loft:%d" % run.run_seed)
	if rng.randi_range(0, 99) >= CHANCE:
		return {}
	var cd := CountdownModule.of(run)
	if cd == null or not cd.has_countdown():
		return {}
	var sites := _sites(run)
	var parts := pool(run)
	if sites.is_empty() or parts.size() < 3:
		return {}
	var node: int = sites[rng.randi_range(0, sites.size() - 1)]
	var picks: Array[String] = []
	while picks.size() < 3:
		picks.append(parts.pop_at(rng.randi_range(0, parts.size() - 1)))
	return {"node": node, "found": learned, "entered": false, "at": OUTSIDE, "side": -1, "items": picks, "taken": "", "wound": 0, "done": false}


static func _sites(run: RunState) -> Array[int]:
	var taken: Array = [run.hourglass_station_node, run.guardian_rack_node, run.clock_vent_node, run.magus_lamp_node, run.race.get("target", -1)]
	taken.append_array(run.locked_store.get("sites", []))
	taken.append_array(GuardianRack._guard_ids(run).keys())
	var out: Array[int] = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"search" or not InvertedLibrary._ordinary(n) or n.content.has("caravan_until") or n.is_visited():
			continue
		if id in taken or id in run.map.entry_ids or id in run.map.goal_ids:
			continue
		if not LockedStore._path(run, run.travel.current_id, [id], []).is_empty():
			out.append(id)
	return out


## 发条柜里会有的：随机来源里稀有以上的机关零件
static func pool(run: RunState) -> Array[String]:
	var out: Array[String] = []
	for id: StringName in run.items.ids():
		var d := run.items.get_def(id)
		if d != null and d.has_tag(&"component") and d.rarity >= 2:
			out.append(String(id))
	out.sort()
	return out
#endregion


#region 进出
static func _quiet(run: RunState) -> bool:
	return run != null and not run.loft.is_empty() and settled(run)


## 地图上空着，也没有在等信号烟（冰下的路也问它）
static func settled(run: RunState) -> bool:
	return idle(run) and not SignalSmoke.burning(run)


## 地图上空着：没有事件、战斗、搜刮、战利品等着
static func idle(run: RunState) -> bool:
	if run.phase != RunState.Phase.ON_MAP or run.travel == null or run.travel.is_holding():
		return false
	var ev := run.events
	if ev == null or not ev.pending.is_empty() or not ev.pending_battle.is_empty() or not ev.pending_ransom.is_empty():
		return false
	return not run.has_held_after_hunter() and ev.current_search == null and ev.current_shop == null and run.pending_loot == null


## 站在入口那个点上，而且这个点的事已经了结
static func _here(run: RunState) -> bool:
	var n := run.current_node() if _quiet(run) else null
	return n != null and n.id == run.loft.node and n.is_visited() and not n.content.get("revisit_event", false)


## 搜完那个点回到地图时问一次：认出入口了没有。返回这一次是不是新认出来的
static func notice(run: RunState) -> bool:
	if not _here(run) or run.loft.found:
		return false
	run.loft.found = true
	return true


static func inside(run: RunState) -> bool:
	return run != null and not run.loft.is_empty() and int(run.loft.at) != OUTSIDE


static func can_enter(run: RunState) -> bool:
	return _here(run) and bool(run.loft.found) and not run.loft.done and not inside(run)


static func enter(run: RunState) -> bool:
	if not can_enter(run):
		return false
	run.loft.at = ENTRY
	run.loft.entered = true
	return true


## 从入口原路出去：还能再进来，选过的那一边不变
static func leave(run: RunState) -> bool:
	if not inside(run) or not _quiet(run) or run.loft.at != ENTRY:
		return false
	run.loft.at = OUTSIDE
	return true


static func locked(run: RunState, slot: int) -> bool:
	return (slot == CLOCK and run.loft.side == CABINET) or (slot == CABINET and run.loft.side == CLOCK)


static func can_walk(run: RunState, slot: int) -> bool:
	return inside(run) and _quiet(run) and slot in LINKS[int(run.loft.at)] and not locked(run, slot)


## 在里面走一格：行动钟不走。走进停住的钟或发条柜，另一边就锁上
static func walk(run: RunState, slot: int) -> bool:
	if not can_walk(run, slot):
		return false
	run.loft.at = slot
	if slot in [CLOCK, CABINET]:
		run.loft.side = slot
	return true
#endregion


#region 二选一
static func can_wind(run: RunState) -> bool:
	return inside(run) and _quiet(run) and run.loft.at == CLOCK and run.loft.wound == 0 and wind_gain(run) > 0


## 拨回去能多几步：最多 [constant WIND]，不超过这张图开局的数
static func wind_gain(run: RunState) -> int:
	var cd := CountdownModule.of(run)
	return mini(WIND, cd.limit() - cd.left()) if cd != null and cd.has_countdown() else 0


static func wind(run: RunState) -> bool:
	if not can_wind(run):
		return false
	run.loft.wound = wind_gain(run)
	return true


## 拨回来的步数（[method CountdownModule.net_spent_at] 减去它）
static func refund(run: RunState) -> int:
	return int(run.loft.get("wound", 0)) if run != null else 0


static func can_take(run: RunState) -> bool:
	return inside(run) and _quiet(run) and run.loft.at == CABINET and run.loft.taken == ""


## 挑走第 [param index] 件：和外面搜一次一样花倒计时（时间用完就是行动失败，东西也拿不到），再走战利品屏
static func take(run: RunState, index: int) -> bool:
	if not can_take(run) or index < 0 or index >= run.loft.items.size():
		return false
	var def := run.items.get_def(StringName(run.loft.items[index]))
	if def == null:
		return false
	run.loft.taken = run.loft.items[index]
	run.travel.wait(SEARCH_COST, &"search")
	var cd := CountdownModule.of(run)
	if cd != null:
		cd.evaluate_status()
	if run.is_over():
		return true
	var box := GridInventory.new(Vector2i(6, 4), 0, false)
	box.try_add(ItemInstance.create(def), true)
	run._offer_loot(box)
	return true
#endregion


#region 出口
## 出口通向哪：走过的或入口隔壁的普通点里，离开着的撤离点最近、而且比入口更近的那个；没有 = -1（回到入口）
static func exit_node(run: RunState) -> int:
	if run.loft.is_empty():
		return -1
	var from: int = run.loft.node
	var beside := MapNavigator.available_moves(run.map, from)
	var exits: Array = []
	var cd := CountdownModule.of(run)
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if NodeEvents.effective_type(n) == &"extract" and not (cd != null and cd.extract_closed(n)):
			exits.append(id)
	var best := -1
	var least := _far(run, from, exits)
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if id == from or not (n.is_visited() or id in beside) or not _landing(run, n):
			continue
		var d := _far(run, id, exits)
		if d < least:
			least = d
			best = id
	return best


static func _far(run: RunState, from: int, exits: Array) -> int:
	var path := LockedStore._path(run, from, exits, [])
	return path.size() if not path.is_empty() else 1 << 30


static func _landing(run: RunState, n: MapNode) -> bool:
	if NodeEvents.effective_type(n) not in [&"search", &"rest", &"shop"] and not (n.is_visited() and n.type == &"battle"):
		return false
	if run.hunters != null:
		for h in run.hunters.hunters:
			if h.alive and h.node_id == n.id:
				return false
	return true


## 从出口回大图：这一处就此合上。落到别的点走事件挪人的那条路，不花行动点
static func depart(run: RunState) -> bool:
	if not inside(run) or not _quiet(run) or run.loft.at != EXIT:
		return false
	var to := exit_node(run)
	run.loft.at = OUTSIDE
	run.loft.done = true
	if run.loft.taken != "":
		SidePick.offer(run, &"loft")     # 拨钟那边多出来的六步已经够抵
	if to >= 0:
		run.relocate(MoveIntent.teleport(run.travel.current_id, to, 0))
	return true
#endregion


#region 存档
## 读回来的不合法就当这一局没有夹层
static func read(run: RunState, raw: Variant) -> Dictionary:
	if not raw is Dictionary or not HourglassStation.is_chapter(run) or run.map == null or run.travel == null:
		return {}
	var d := raw as Dictionary
	for key: String in ["node", "at", "side", "wound"]:
		if not (d.get(key) is int or d.get(key) is float) or float(d[key]) != floorf(float(d[key])):
			return {}
	for key: String in ["found", "entered", "done"]:
		if not d.get(key) is bool:
			return {}
	if not d.get("items") is Array or d.items.size() != 3 or not d.get("taken") is String:
		return {}
	var s := {"node": int(d.node), "found": d.found, "entered": d.entered, "at": int(d.at), "side": int(d.side), "items": [] as Array[String],
		"taken": d.taken, "wound": int(d.wound), "done": d.done}
	for id in d.items:
		if not id is String or run.items.get_def(StringName(id)) == null or id in s.items:
			return {}
		s.items.append(id)
	if not run.map.has_node(s.node) or run.map.get_node(s.node).type != &"search":
		return {}
	if s.at < OUTSIDE or s.at > EXIT or s.side not in [-1, CLOCK, CABINET] or s.wound < 0 or s.wound > WIND:
		return {}
	if (s.at in [CLOCK, CABINET] and s.side != s.at) or (s.at == EXIT and s.side == -1) or (s.at != OUTSIDE and (s.done or s.node != run.travel.current_id)):
		return {}
	if (s.at != OUTSIDE or s.side != -1 or s.done) and not (s.entered and s.found):
		return {}
	if (s.wound > 0 and s.side != CLOCK) or (s.taken != "" and (s.side != CABINET or s.taken not in s.items)):
		return {}
	return s
#endregion
