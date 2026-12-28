## ROLE-EVENT-01 每个角色自己的事件（docs/plans/2026-12-26-role-events.md）：只有对应的角色碰得到，一趟至多一则。
##
## 不动地图生成：普通事件正要弹出来的时候才决定换不换（[method opening]）。一趟里第一则 [constant FIRST] 的机会，第二则必换；
## 上一趟没碰到，第一则就必换。信、日志、修桥这些不在普通事件表里的不会被顶掉，也不计数。
## 哪几则是谁的写在 [method RoleRun.own_events]。
##
## 这一趟的账在 layout_meta（[constant KEY]，跟着换图走）：{"plain": 碰过几则普通事件, "met": 换过了, "promise": 约了下一趟, "stars": [在第几张图拿的, 那张图多改几次, 之后每张图多改几次]}。
## 留给下一趟的是局外旗标 [method flag]：[constant DUE] 上一趟没碰到、[constant PROMISED] 约好了
class_name RoleEvents
extends RefCounted

const KEY := "role_event"
## 节点内容：这个点已经数过了（先回地图、读档再弹都不重掷）
const SEEN := "role_event_seen"
const FIRST := 0.7
const DUE := 1
const PROMISED := 2


static func flag(character: StringName) -> StringName:
	return StringName("role_event_due:%s" % character)


static func _owed(run: RunState) -> int:
	return run.meta.flag(flag(run.character_id)) if run.meta != null else 0


static func _pool(run: RunState) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(RoleRun.of(run).own_events(_owed(run) == PROMISED).filter(func(id: StringName) -> bool: return run.event_defs.has(id)))
	return out


## 教学、演练、固定地图没有这一套
static func active(run: RunState) -> bool:
	return run != null and run.map != null and LinkedTrip.formal_map(run) and not _pool(run).is_empty()


## [param node] 正要按 [param type] 弹一则事件
static func opening(run: RunState, node: MapNode, type: StringName) -> void:
	if type != &"event" or node.content.has(SEEN) or not active(run) or not _plain(run, node):
		return
	var state: Dictionary = run.map.layout_meta.get(KEY, {})
	if state.get("met", false):
		return
	node.content[SEEN] = true
	state["plain"] = int(state.get("plain", 0)) + 1
	run.map.layout_meta[KEY] = state
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("role_event:%d:%d" % [run.run_seed, node.id])
	if state["plain"] < 2 and _owed(run) == 0 and rng.randf() >= FIRST:
		return
	var pool := _pool(run)
	node.content["event"] = String(pool[rng.randi_range(0, pool.size() - 1)])
	state["met"] = true


## 普通事件：在普通事件表里、不是成组的，这个点上没插着木棍，也不是委托标着的
static func _plain(run: RunState, node: MapNode) -> bool:
	if node.content.has("event_group") or run.event_defs.has(FellMark.waiting(node)):
		return false
	var comm := CommissionModule.of(run)
	if comm != null and not comm.tracks.at(node.id).is_empty():
		return false
	var id := String(node.content.get("event", ""))
	if id == "":
		id = String(EventPlacer.pick_for(node, &"event", run.node_rules, run.map))
	return (run.node_rules.events_by_type.get("event", {}) as Dictionary).has(id)


## 事件里选了（后果 [RoleEventTurn]）
static func turn(run: RunState, o: RoleEventTurn) -> void:
	var state: Dictionary = run.map.layout_meta.get(KEY, {})
	match o.what:
		&"stars":
			state["stars"] = [_leg(run), o.here, o.later]
		&"promise":
			state["promise"] = true
	run.map.layout_meta[KEY] = state


static func _leg(run: RunState) -> int:
	return int(run.link.get("leg", 1))


## 【改星】这张图多几次
static func extra_stars(run: RunState) -> int:
	var got: Array = (run.map.layout_meta.get(KEY, {}) as Dictionary).get("stars", [])
	return int(got[1 if int(got[0]) == _leg(run) else 2]) if got.size() == 3 else 0


## 这一趟结束：没碰到的、约好的留给下一趟
static func ending(run: RunState) -> void:
	if run.meta == null or not active(run):
		return
	var state: Dictionary = run.map.layout_meta.get(KEY, {})
	var left := PROMISED if state.get("promise", false) else 0 if state.get("met", false) else maxi(DUE, _owed(run))
	run.meta.set_flag(flag(run.character_id), left)
