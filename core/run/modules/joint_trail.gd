## JOINT-04（docs/plans/2026-12-15-joint-rewards.md 第一节）：两种看野兽的联合服务，给 [JointModule] 用的规则。只看不改敌人。
##
## - 生态分布图：一片活动区 = 一个有野兽的普通战斗点，加上挨着它的点；只说这一片哪种野兽最多，不说在哪个点上。
##   一档标最近的两片；二档可以改挑一种野兽，标它最近的一片；三档再标一条绕开这几片、去撤离点的路。绕行只走看得清的点。
## - 兽径护田：交一件普通作物，看旁边一个还看不清的点（二档两个）有没有野兽、靠不靠近兽群；三档每个方向再往前看一个点。
##   看的是随机点就当场揭开。
class_name JointTrail
extends RefCounted

const AREAS := 2
## 兽径护田看到的
const BEAST := "beast"
const NEAR := "near"
const NONE := "none"


## 这个点上守着的野兽（没有 = 空）：只算普通战斗，去过的不算
static func beast_at(run: RunState, id: int) -> StringName:
	var node := run.map.get_node(id)
	if node == null or node.is_visited() or NodeEvents.effective_type(node) != &"battle":
		return &""
	var def := run.enemies.enemy(StringName(String(node.content.get("enemy", "")))) if run.enemies != null else null
	return def.id if def != null and def.species == &"beast" else &""


#region 生态分布图
## 走得到、还在的野兽：近的在前 [{"node", "beast", "steps"}]
static func beasts(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	for id in run.map.node_ids():
		if dist.has(id) and id != run.travel.current_id and beast_at(run, id) != &"":
			out.append({"node": id, "beast": beast_at(run, id), "steps": int(dist[id])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["steps"]) < int(b["steps"]) if a["steps"] != b["steps"] else int(a["node"]) < int(b["node"]))
	return out


## 图上有哪几种，近的在前
static func kinds(run: RunState) -> Array[StringName]:
	var out: Array[StringName] = []
	for b in beasts(run):
		if not out.has(b["beast"]):
			out.append(b["beast"])
	return out


## 标哪几片 [{"beast", "nodes"}]。[param want] = 只标这一种最近的一片；空 = 最近的 [constant AREAS] 片，互不重叠
static func areas(run: RunState, want: StringName = &"") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var taken := {}
	for b in beasts(run):
		if want != &"" and b["beast"] != want:
			continue
		var nodes: Array[int] = [int(b["node"])]
		nodes.append_array(run.map.neighbors(int(b["node"])))
		if nodes.any(func(id: int) -> bool: return taken.has(id)):
			continue
		for id in nodes:
			taken[id] = true
		nodes.sort()
		out.append({"beast": String(want if want != &"" else most_common(run, nodes, b["beast"])), "nodes": nodes})
		if out.size() >= (1 if want != &"" else AREAS):
			break
	return out


## 这几个点里最多的那种；一样多时取 [param first]
static func most_common(run: RunState, nodes: Array[int], first: StringName) -> StringName:
	var count := {}
	for id in nodes:
		var who := beast_at(run, id)
		if who != &"":
			count[who] = int(count.get(who, 0)) + 1
	var best := first
	for who: StringName in count:
		if int(count[who]) > int(count.get(best, 0)):
			best = who
	return best


## 绕开 [param avoid] 去最近的撤离点，只走看得清的点：{"path": [点号…], "extra": 比直走多几步}；绕不开 = 空
static func detour(run: RunState, avoid: Array) -> Dictionary:
	var from := run.travel.current_id
	var straight := RoadSketchModule.nearest_exit(run, from)
	if straight.is_empty():
		return {}
	var back := {from: -1}
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		var node := run.map.get_node(at)
		if at != from and NodeEvents.effective_type(node) == &"extract" and not run.hooks.extract_closed(node):
			var path: Array[int] = []
			while at != from:
				path.push_front(at)
				at = int(back[at])
			return {"path": path, "extra": path.size() - int(straight["steps"])}
		for next in MapNavigator.available_moves(run.map, at):
			if not back.has(next) and not avoid.has(next) and not JointServices.is_unknown(run.map.get_node(next)):
				back[next] = at
				queue.append(next)
	return {}
#endregion


#region 兽径护田
## 还看不清的点：没揭开的随机点，或者看不出是谁的战斗点
static func unseen(run: RunState, id: int) -> bool:
	var node := run.map.get_node(id)
	return not node.is_visited() and (JointServices.is_unknown(node) or NodeTooltip.hides_enemy(run, node))


## 旁边看不清的点
static func ways(run: RunState) -> Array[int]:
	var out: Array[int] = []
	for id in MapNavigator.available_moves(run.map, run.travel.current_id):
		if unseen(run, id) and not out.has(id):
			out.append(id)
	out.sort()
	return out


## 从 [param way] 再往前的一个点：先挑看不清的，没有 = -1
static func beyond(run: RunState, way: int) -> int:
	var here := run.travel.current_id
	var around := MapNavigator.available_moves(run.map, here)
	var best := -1
	for id in MapNavigator.available_moves(run.map, way):
		if id == here or around.has(id) or run.map.get_node(id).is_visited():
			continue
		if best < 0 or (unseen(run, id) and not unseen(run, best)) or (unseen(run, id) == unseen(run, best) and id < best):
			best = id
	return best


## 看一个点：随机点当场揭开，再说有没有野兽
static func look(run: RunState, id: int) -> String:
	var node := run.map.get_node(id)
	if JointServices.is_unknown(node):
		run.events.reveal(node)
	if beast_at(run, id) != &"":
		return BEAST
	return NEAR if run.map.neighbors(id).any(func(n: int) -> bool: return n != run.travel.current_id and beast_at(run, n) != &"") else NONE
#endregion
