## HIDDEN-04 老班房：沉根矿井的隐藏区（设计稿 docs/plans/2026-12-23-mine-hidden.md）。
##
## 每局四分之一概率，挂在中层以下的一个普通搜索点上；认入口、五个格子怎么连、二选一都和 [StillLoft] 一样，
## 不同的是里面每走一格照扣一步行动钟。矿车那边有一块 4×2 的车斗：摆进去推下去，东西落在免费撤离点的地上；
## 工具柜那边挑一件稀有以上的工具或饰物。
## 状态是 [member RunState.bunkhouse] 这个字典，每一下都落盘；车斗是 [member RunState.cart]
class_name Bunkhouse
extends RefCounted

## 约两成的图中层以下没有合适的搜索点（200 个种子里 39 个），掷 31 实际出现率才接近四分之一
const CHANCE := 31
const STEP_COST := 1
const CART_SIZE := Vector2i(4, 2)

enum { ENTRY, BUNKS, CART, TOOLS, EXIT }
const OUTSIDE := -1
const LINKS := {ENTRY: [BUNKS], BUNKS: [ENTRY, CART, TOOLS], CART: [BUNKS, EXIT], TOOLS: [BUNKS, EXIT], EXIT: [CART, TOOLS]}

## 推不了车的原因
const NO_EXTRACT := "none"
const CLOSED := "closed"
const FLOODED := "flooded"


#region 投放
static func is_chapter(run: RunState) -> bool:
	return run.chapter != null and run.chapter.id == &"sunken_mine"


## 开局落位时掷一次。只读大图，不改；随机数自己一条
static func offer(run: RunState, learned: bool) -> Dictionary:
	if not is_chapter(run) or run.travel == null or run.items == null:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("bunkhouse:%d" % run.run_seed)
	if rng.randi_range(0, 99) >= CHANCE:
		return {}
	var sites := _sites(run)
	var tools := pool(run)
	if sites.is_empty() or tools.size() < 3:
		return {}
	var node: int = sites[rng.randi_range(0, sites.size() - 1)]
	var picks: Array[String] = []
	while picks.size() < 3:
		picks.append(tools.pop_at(rng.randi_range(0, tools.size() - 1)))
	return {"node": node, "found": learned, "entered": false, "at": OUTSIDE, "side": -1, "items": picks, "taken": "", "sent": false, "done": false}


static func _row(run: RunState, id: int) -> int:
	return int(run.map.get_node(id).layout.get("row", 0))


static func _sites(run: RunState) -> Array[int]:
	@warning_ignore("integer_division")
	var middle := int(run.map.layout_meta.get("rows", 0)) / 2
	var taken: Array = run.locked_store.get("sites", []) + GuardianRack._guard_ids(run).keys() + run.map.entry_ids + run.map.goal_ids
	taken.append(run.race.get("target", -1))
	var out: Array[int] = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"search" or not InvertedLibrary._ordinary(n) or n.content.has("caravan_until") or n.is_visited() or id in taken or _row(run, id) < middle:
			continue
		if not LockedStore._path(run, run.travel.current_id, [id], []).is_empty():
			out.append(id)
	return out


## 工具柜里会有的：随机来源里稀有以上的饰物、随身物、搬运工具
static func pool(run: RunState) -> Array[String]:
	var out: Array[String] = []
	for id: StringName in run.items.ids():
		var d := run.items.get_def(id)
		if d != null and d.rarity >= 2 and not d.is_bag and not d.is_commission() and (d.has_tag(&"trinket") or d.has_tag(&"keepsake") or not d.haul.is_empty()):
			out.append(String(id))
	out.sort()
	return out
#endregion


#region 进出
static func _quiet(run: RunState) -> bool:
	return run != null and not run.bunkhouse.is_empty() and StillLoft.settled(run)


## 站在入口那个点上，而且这个点的事已经了结
static func _here(run: RunState) -> bool:
	var n := run.current_node() if _quiet(run) else null
	return n != null and n.id == run.bunkhouse.node and n.is_visited() and not n.content.get("revisit_event", false)


## 搜完那个点回到地图时问一次：认出入口了没有。返回这一次是不是新认出来的
static func notice(run: RunState) -> bool:
	if not _here(run) or run.bunkhouse.found:
		return false
	run.bunkhouse.found = true
	return true


static func inside(run: RunState) -> bool:
	return run != null and not run.bunkhouse.is_empty() and int(run.bunkhouse.at) != OUTSIDE


static func can_enter(run: RunState) -> bool:
	return _here(run) and bool(run.bunkhouse.found) and not run.bunkhouse.done and not inside(run)


static func enter(run: RunState) -> bool:
	if not can_enter(run):
		return false
	run.bunkhouse.at = ENTRY
	run.bunkhouse.entered = true
	return true


## 从入口原路出去：还能再进来，选过的那一边不变
static func leave(run: RunState) -> bool:
	if not inside(run) or not _quiet(run) or run.bunkhouse.at != ENTRY:
		return false
	run.bunkhouse.at = OUTSIDE
	return true


static func locked(run: RunState, slot: int) -> bool:
	return (slot == CART and run.bunkhouse.side == TOOLS) or (slot == TOOLS and run.bunkhouse.side == CART)


static func can_walk(run: RunState, slot: int) -> bool:
	return inside(run) and _quiet(run) and slot in LINKS[int(run.bunkhouse.at)] and not locked(run, slot)


## 在里面走一格，花一步行动钟（时间用完就是行动失败）。走进矿车或工具柜，另一边就锁上
static func walk(run: RunState, slot: int) -> bool:
	if not can_walk(run, slot):
		return false
	run.bunkhouse.at = slot
	if slot in [CART, TOOLS]:
		run.bunkhouse.side = slot
	run.travel.wait(STEP_COST, &"bunkhouse")
	var cd := CountdownModule.of(run)
	if cd != null:
		cd.evaluate_status()
	return true


## 出口通向哪：更浅一层里离入口那一列最近的普通点（没去过的搜索、休息、商店，或打过的战斗点）；没有 = -1（回到入口）
static func exit_node(run: RunState) -> int:
	var best := -1
	var least := 1 << 30
	var from: int = run.bunkhouse.get("node", -1)
	if from < 0:
		return -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		var gap := absi(int(n.layout.get("col", 0)) - int(run.map.get_node(from).layout.get("col", 0)))
		if _row(run, id) == _row(run, from) - 1 and gap < least and StillLoft._landing(run, n):
			best = id
			least = gap
	return best


## 从出口回大图：这一处就此合上。落到别的点走事件挪人的那条路，不花行动点
static func depart(run: RunState) -> bool:
	if not inside(run) or not _quiet(run) or run.bunkhouse.at != EXIT:
		return false
	var to := exit_node(run)
	run.bunkhouse.at = OUTSIDE
	run.bunkhouse.done = true
	if run.bunkhouse.taken != "":
		SidePick.offer(run, &"bunkhouse")     # 推车那边已经多带走一车
	if to >= 0:
		run.relocate(MoveIntent.teleport(run.travel.current_id, to, 0))
	return true
#endregion


#region 工具柜
static func can_take(run: RunState) -> bool:
	return inside(run) and _quiet(run) and run.bunkhouse.at == TOOLS and run.bunkhouse.taken == ""


## 挑走第 [param index] 件，走战利品屏
static func take(run: RunState, index: int) -> bool:
	if not can_take(run) or index < 0 or index >= run.bunkhouse.items.size():
		return false
	var def := run.items.get_def(StringName(run.bunkhouse.items[index]))
	if def == null:
		return false
	run.bunkhouse.taken = run.bunkhouse.items[index]
	var box := GridInventory.new(Vector2i(6, 4), 0, false)
	box.try_add(ItemInstance.create(def), true)
	run._offer_loot(box)
	return true
#endregion


#region 矿车
## 车会送到哪：{node, why, flood, closes}。node = 免费撤离点（没有 -1）；why 空 = 能送；
## flood = 那里再过几步行动钟被淹、closes = 倒计时再走几步那里关闭，-1 = 不会
static func cart_target(run: RunState) -> Dictionary:
	var out := {"node": -1, "why": NO_EXTRACT, "flood": -1, "closes": -1}
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if NodeEvents.effective_type(n) == &"extract" and PaidExtracts.fee_of(n) <= 0 and (out.node < 0 or _row(run, id) < _row(run, out.node)):
			out.node = id
	if out.node < 0:
		return out
	var node := run.map.get_node(out.node)
	var cd := CountdownModule.of(run)
	var field := run.travel.erosion
	if cd != null and cd.extract_closed(node):
		out.why = CLOSED
		return out
	if field != null and field.is_eroded(node):
		out.why = FLOODED
		return out
	out.why = ""
	if cd != null and cd.has_countdown() and PaidExtracts.closes_at(node) >= 0:
		out.closes = cd.left() - PaidExtracts.closes_at(node)
	if field != null and not field.is_total():
		out.flood = field.actions_left() + (node.erosion_band - field.next_band()) * maxi(1, field.mechanic.interval_actions)
	return out


static func can_load(run: RunState) -> bool:
	return inside(run) and _quiet(run) and run.bunkhouse.at == CART and not run.bunkhouse.sent and cart_target(run).why == ""


## 推下去：车斗里的原件挪到免费撤离点的地上，走到那儿再捡。只有一次
static func push(run: RunState) -> bool:
	if not can_load(run) or run.cart == null or run.cart.bed.item_count() == 0:
		return false
	var to: int = cart_target(run).node
	run.reconcile_owned()
	run.leave_on_node(to, run.cart.empty())
	run.bunkhouse.sent = true
	return true
#endregion


#region 存档
## 读回来的不合法就当这一局没有班房
static func read(run: RunState, raw: Variant) -> Dictionary:
	if not raw is Dictionary or not is_chapter(run) or run.map == null or run.travel == null:
		return {}
	var d := raw as Dictionary
	for key: String in ["node", "at", "side"]:
		if not (d.get(key) is int or d.get(key) is float) or float(d[key]) != floorf(float(d[key])):
			return {}
	for key: String in ["found", "entered", "sent", "done"]:
		if not d.get(key) is bool:
			return {}
	if not d.get("items") is Array or d.items.size() != 3 or not d.get("taken") is String:
		return {}
	var s := {"node": int(d.node), "found": d.found, "entered": d.entered, "at": int(d.at), "side": int(d.side), "items": [] as Array[String],
		"taken": d.taken, "sent": d.sent, "done": d.done}
	for id in d.items:
		if not id is String or run.items.get_def(StringName(id)) == null or id in s.items:
			return {}
		s.items.append(id)
	if not run.map.has_node(s.node) or run.map.get_node(s.node).type != &"search":
		return {}
	if s.at < OUTSIDE or s.at > EXIT or s.side not in [-1, CART, TOOLS]:
		return {}
	if (s.at in [CART, TOOLS] and s.side != s.at) or (s.at == EXIT and s.side == -1) or (s.at != OUTSIDE and (s.done or s.node != run.travel.current_id)):
		return {}
	if (s.at != OUTSIDE or s.side != -1 or s.done) and not (s.entered and s.found):
		return {}
	if (s.sent and s.side != CART) or (s.taken != "" and (s.side != TOOLS or s.taken not in s.items)):
		return {}
	return s
#endregion
